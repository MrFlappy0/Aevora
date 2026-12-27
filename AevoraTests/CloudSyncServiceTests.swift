#if !SWIFT_PACKAGE
import Foundation
import CloudKit
import SwiftData
import Testing
@testable import Aevora

private actor ControlledCloudTransport: CloudArchiveTransporting {
    enum Failure: Error { case offline }
    var remote: LocalBackup?
    var recordChangeTag: String?
    var ownerID = "isolated-owner"
    var shouldSuspendFetch = false
    var shouldFailFetch = false
    var legacySource = false
    var lateLegacyArchive: LocalBackup?
    var lateLegacySourceChanged = false
    var lateLegacyChangeTag: String?
    var incrementalChangesEnabled = false
    var nextOwnerError: Error?
    var nextFetchError: Error?
    var nextUploadError: Error?
    var onUploadServerChangeRemote: LocalBackup?
    private var fetchStarted = false
    private var fetchObserver: CheckedContinuation<Void, Never>?
    private var fetchContinuation: CheckedContinuation<Void, Never>?
    private var fetchCountObserver: (after: Int, continuation: CheckedContinuation<Void, Never>)?
    private var changeFetchCountObserver: (after: Int, continuation: CheckedContinuation<Void, Never>)?
    private var shouldSuspendUpload = false
    private var uploadStarted = false
    private var uploadObserver: CheckedContinuation<Void, Never>?
    private var uploadContinuation: CheckedContinuation<Void, Never>?
    private(set) var uploads = 0
    private(set) var fetches = 0
    private(set) var archiveDownloads = 0
    private(set) var changeFetches = 0
    private(set) var remoteAcknowledgements = 0
    private(set) var stopCalls = 0

    init(remote: LocalBackup? = nil, recordChangeTag: String? = nil) {
        self.remote = remote
        self.recordChangeTag = recordChangeTag ?? (remote == nil ? nil : UUID().uuidString)
    }
    func owner() async throws -> String {
        if let error = nextOwnerError {
            nextOwnerError = nil
            throw error
        }
        return ownerID
    }
    func setOwner(_ value: String) { ownerID = value }
    func setRemote(_ value: LocalBackup) { remote = value; recordChangeTag = UUID().uuidString }
    func setNextOwnerError(_ error: Error?) { nextOwnerError = error }
    func setNextFetchError(_ error: Error?) { nextFetchError = error }
    func setIncrementalChangesEnabled(_ enabled: Bool) { incrementalChangesEnabled = enabled }
    func usesIncrementalChanges() async -> Bool { incrementalChangesEnabled }
    func fetchChanges() async throws {
        changeFetches += 1
        if let observer = changeFetchCountObserver, changeFetches > observer.after {
            changeFetchCountObserver = nil
            observer.continuation.resume()
        }
    }
    func acknowledgeRemoteChanges() async throws { remoteAcknowledgements += 1 }
    func stop() async { stopCalls += 1 }
    func setServerRecordChangeRace(updatedRemote: LocalBackup) {
        nextUploadError = CloudTransportError.serverRecordChanged
        onUploadServerChangeRemote = updatedRemote
    }
    func suspendFetch(failing: Bool = false) {
        shouldSuspendFetch = true
        shouldFailFetch = failing
    }
    func waitUntilFetching() async {
        if fetchStarted { return }
        await withCheckedContinuation { fetchObserver = $0 }
    }
    func waitForFetches(after count: Int) async {
        if fetches > count { return }
        await withCheckedContinuation { fetchCountObserver = (count, $0) }
    }
    func waitForChangeFetches(after count: Int) async {
        if changeFetches > count { return }
        await withCheckedContinuation { changeFetchCountObserver = (count, $0) }
    }
    func resumeFetch() { shouldSuspendFetch = false; fetchContinuation?.resume(); fetchContinuation = nil }
    func suspendUpload() { shouldSuspendUpload = true }
    func waitUntilUploading() async {
        if uploadStarted { return }
        await withCheckedContinuation { uploadObserver = $0 }
    }
    func resumeUpload() { shouldSuspendUpload = false; uploadContinuation?.resume(); uploadContinuation = nil }
    func fetch(owner expectedOwner: String, reusing cachedArchive: LocalBackup?,
               recordChangeTag cachedChangeTag: String?) async throws -> CloudArchiveFetch {
        guard expectedOwner == ownerID else { throw CloudTransportError.accountChanged }
        fetches += 1
        if let observer = fetchCountObserver, fetches > observer.after {
            fetchCountObserver = nil
            observer.continuation.resume()
        }
        if let error = nextFetchError {
            nextFetchError = nil
            throw error
        }
        if shouldSuspendFetch {
            await withCheckedContinuation { continuation in
                fetchContinuation = continuation
                fetchStarted = true
                fetchObserver?.resume()
                fetchObserver = nil
            }
        }
        if shouldFailFetch { throw Failure.offline }
        let changedLegacy = lateLegacySourceChanged
        let legacy = changedLegacy ? lateLegacyArchive : nil
        if remote != nil, let recordChangeTag, recordChangeTag == cachedChangeTag, let cachedArchive {
            return CloudArchiveFetch(archive: cachedArchive, recordChangeTag: recordChangeTag,
                usedLegacySource: legacySource || legacy != nil, legacyArchive: legacy,
                legacySourceChanged: changedLegacy, legacySourceChangeTag: lateLegacyChangeTag)
        }
        if remote != nil { archiveDownloads += 1 }
        return CloudArchiveFetch(archive: remote, recordChangeTag: recordChangeTag,
            usedLegacySource: legacySource || legacy != nil, legacyArchive: legacy,
            legacySourceChanged: changedLegacy, legacySourceChangeTag: lateLegacyChangeTag)
    }
    func upload(_ archive: LocalBackup, owner expectedOwner: String) async throws -> String? {
        guard expectedOwner == ownerID else { throw CloudTransportError.accountChanged }
        uploads += 1
        if let error = nextUploadError {
            nextUploadError = nil
            if let updated = onUploadServerChangeRemote {
                remote = updated
                recordChangeTag = UUID().uuidString
                onUploadServerChangeRemote = nil
            }
            throw error
        }
        if shouldSuspendUpload {
            await withCheckedContinuation { continuation in
                uploadContinuation = continuation
                uploadStarted = true
                uploadObserver?.resume()
                uploadObserver = nil
            }
        }
        remote = archive
        recordChangeTag = UUID().uuidString
        legacySource = false
        lateLegacySourceChanged = false
        return recordChangeTag
    }
    func markLegacySource() { legacySource = true }
    func setLateLegacyArchive(_ archive: LocalBackup, changeTag: String = UUID().uuidString) {
        lateLegacyArchive = archive
        lateLegacySourceChanged = true
        lateLegacyChangeTag = changeTag
    }
    func setRemote(_ archive: LocalBackup, changeTag: String = UUID().uuidString) {
        remote = archive
        recordChangeTag = changeTag
    }
}

@MainActor private final class ArchiveApplicationGate {
    var allowed = false
}

@Suite @MainActor
struct CloudSyncServiceTests {
    @Test func transientBackoffUsesBoundedJitter() {
        #expect(CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: 1, jitterValue: 0) == 48)
        #expect(CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: 1, jitterValue: 0.5) == 60)
        #expect(abs(CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: 2, jitterValue: 1) - 144) < 0.0001)
        #expect(CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: 20, jitterValue: 1) == 600)
        #expect(CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: 1, jitterValue: .nan) == 60)
    }

    @Test
    func testHostHasNoLiveCloudTransport() throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(CloudSyncService.configuredIdentifier == nil)
        let archive = CloudSyncService(defaults: defaults)
        #expect(!archive.isAvailable)
    }

    @Test(arguments: [CKError.Code.badContainer, .permissionFailure, .missingEntitlement, .invalidArguments])
    func configurationErrorsPreserveTheirDiagnostic(code: CKError.Code) async throws {
        let error = CKError(code)
        let mapped = CloudKitTransportErrorMapper.map(error)
        #expect((mapped as? CKError)?.code == code)
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let transport = ControlledCloudTransport()
        await transport.setNextOwnerError(mapped)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        #expect(service.syncState == .error(error.localizedDescription))
        #expect(await transport.fetches == 0)
        #expect(await transport.uploads == 0)
    }

    @Test func temporarilyUnavailableAccountUsesBoundedAutomaticRetry() async throws {
        let suite = "Aevora.CloudTemporaryAccount.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let retryAfter: TimeInterval = 120
        let cloudError = CKError(.accountTemporarilyUnavailable,
                                 userInfo: [CKErrorRetryAfterKey: retryAfter])
        let mapped = CloudKitTransportErrorMapper.map(cloudError) as? CloudTransportError
        #expect(mapped == .rateLimited(retryAfterSeconds: retryAfter))

        let fakeUptime: TimeInterval = 20_000
        let transport = ControlledCloudTransport()
        await transport.setNextOwnerError(cloudError)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
                                       uptime: { fakeUptime }, canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()

        if case .rateLimited = service.syncState { } else {
            Issue.record("Temporary account availability should retain bounded automatic retry, got \(service.syncState)")
        }
        #expect(defaults.integer(forKey: "cloudSyncTransientRetryFailureCount.v1") == 1)
        #expect(defaults.bool(forKey: "cloudSyncAutomaticRetryPaused.v1") == false)
        #expect(await transport.fetches == 0)
    }

    @Test func accountStatusAndWrappedCloudKitErrorsKeepTheirRecoveryClass() throws {
        #expect(CloudKitAccountAvailability.failure(for: .available) == nil)
        #expect(CloudKitAccountAvailability.failure(for: .noAccount) == .notAuthenticated)
        #expect(CloudKitAccountAvailability.failure(for: .restricted) == .accountRestricted)
        #expect(CloudKitAccountAvailability.failure(for: .couldNotDetermine) == .rateLimited(retryAfterSeconds: nil))

        let rateLimited = CKError(.requestRateLimited, userInfo: [CKErrorRetryAfterKey: 180.0])
        let batchMarker = CKError(.batchRequestFailed)
        let partial = CKError(.partialFailure, userInfo: [CKPartialErrorsByItemIDKey: [
            CKRecord.ID(recordName: "limited"): rateLimited,
            CKRecord.ID(recordName: "batch"): batchMarker
        ]])
        #expect(CloudKitErrorRetryClassifier.isRetryable(partial))
        #expect(CloudKitErrorRetryClassifier.retryAfterSeconds(in: partial) == 180)
        #expect(CloudKitTransportErrorMapper.map(partial) as? CloudTransportError == .rateLimited(retryAfterSeconds: 180))
        #expect(CloudKitErrorRetryClassifier.isRetryable(CKError(.operationCancelled)))

        let rejectedItem = CKError(.invalidArguments)
        let permanentPartial = CKError(.partialFailure, userInfo: [CKPartialErrorsByItemIDKey: [
            CKRecord.ID(recordName: "rejected"): rejectedItem,
            CKRecord.ID(recordName: "batch"): batchMarker
        ]])
        #expect(!CloudKitErrorRetryClassifier.isRetryable(permanentPartial))
        #expect((CloudKitTransportErrorMapper.map(permanentPartial) as? CKError)?.code == .invalidArguments)
        #expect(CloudKitTransportErrorMapper.map(CKError(.serverResponseLost)) as? CloudTransportError == .networkUnavailable)
    }

    private func container() throws -> ModelContainer {
        try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private func emptyArchive() -> LocalBackup {
        LocalBackup(sessions: [], tasks: [], projects: [], organization: [],
                    preferences: .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                       dailyGoalMinutes: 0, autoStartBreak: false, autoStartFocus: false,
                                       immersionAutomatically: false))
    }

    @Test func firstLegacyReadPublishesV3EvenWhenTheArchiveIsUnchanged() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.markLegacySource()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()

        #expect(await transport.uploads == 1)
        #expect(service.lastSyncedAt != nil)
    }

    @Test func lateLegacyAdditionsMergeIntoV3Automatically() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        var legacy = emptyArchive()
        let id = UUID()
        legacy.projects = [.init(id: id, name: "Ajout hors ligne V2")]
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setLateLegacyArchive(legacy)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()

        let migrated = try #require(await transport.remote)
        #expect(migrated.projects == legacy.projects)
        #expect(await transport.uploads == 1)
        #expect(service.syncState == .synced(try #require(service.lastSyncedAt)))
    }

    @Test func lateLegacyConflictWaitsForChoiceAndCanResumeMigration() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let projectID = UUID()
        var current = emptyArchive()
        current.projects = [.init(id: projectID, name: "Version V3")]
        var legacy = emptyArchive()
        legacy.projects = [.init(id: projectID, name: "Version hors ligne V2")]
        let transport = ControlledCloudTransport(remote: current)
        await transport.setLateLegacyArchive(legacy)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()

        if case .conflict(let count) = service.syncState {
            #expect(count == 1)
        } else {
            Issue.record("Expected a reviewable V2/V3 conflict")
        }
        #expect(await transport.uploads == 0)
        #expect(service.conflictDetails.first?.localSummary == "Version V3")
        #expect(service.conflictDetails.first?.remoteSummary == "Version hors ligne V2")

        await service.synchronize(preferRemote: true)

        let resolved = try #require(await transport.remote)
        #expect(resolved.projects.first?.name == "Version hors ligne V2")
        #expect(await transport.uploads == 1)
    }

    @Test func legacyArchiveUpgradesAutomaticallyAndMergesLateOfflineEdits() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let baseline = directory.appendingPathComponent("baseline.json")
        let schema = Schema(versionedSchema: PomodoroSchemaV3.self)
        let store = try ModelContainer(for: schema,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let local = FocusProject(name: "3.1 local")
        store.mainContext.insert(local)
        try store.mainContext.save()
        defaults.set(40, forKey: "focusMinutes")

        let initial = emptyArchive()
        let legacyID = UUID()
        var lastLegacy = initial
        lastLegacy.projects = [.init(id: legacyID, name: "3.0 reconnecté")]
        let transport = ControlledCloudTransport(remote: initial)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        // A concurrent 3.0 write wins the first upload; automatic upgrade must retry and merge it.
        await transport.setServerRecordChangeRace(updatedRemote: lastLegacy)
        await service.synchronize()
        let upgraded = try #require(await transport.remote)
        #expect(upgraded.formatVersion == 2)
        #expect(await transport.uploads == 2)
        #expect(Set(upgraded.projects.map(\.id)) == [local.id, legacyID])
        #expect(upgraded.workspace?.portablePreferences?["focusMinutes"] != nil)

        // Another device updates after editing a copy of the old archive offline.
        let offlineStore = try ModelContainer(for: schema,
                                              configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let offlineProject = FocusProject(id: legacyID, name: "3.0 modifié hors ligne")
        offlineStore.mainContext.insert(offlineProject)
        try offlineStore.mainContext.save()
        let offlineBaseline = directory.appendingPathComponent("offline.json")
        try lastLegacy.encoded().write(to: offlineBaseline, options: .atomic)
        let offlineSuite = suite + ".offline"
        let offlineDefaults = try #require(UserDefaults(suiteName: offlineSuite))
        defer { offlineDefaults.removePersistentDomain(forName: offlineSuite) }
        offlineDefaults.set(true, forKey: "cloudSyncEnabled.v1")
        offlineDefaults.set("iCloud.test:isolated-owner", forKey: "cloudSyncBaselineArchiveOwner.v1")
        let offline = CloudSyncService(defaults: offlineDefaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: offlineBaseline, canApplyArchive: { true })
        offline.configure(container: offlineStore)
        await offline.synchronize()
        let merged = try #require(await transport.remote)
        #expect(merged.formatVersion == 2)
        #expect(merged.workspace == upgraded.workspace)
        #expect(merged.projects.count == 2)
        #expect(merged.projects.first { $0.id == legacyID }?.name == "3.0 modifié hors ligne")
        #expect(merged.projects.contains { $0.id == local.id })
    }

    @Test func unchangedPollingDoesNotUploadOrRewriteTheBaseline() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let baseline = directory.appendingPathComponent("baseline.json")
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        let oldDate = Date(timeIntervalSince1970: 100_000)
        try FileManager.default.setAttributes([.modificationDate: oldDate], ofItemAtPath: baseline.path)
        await service.synchronize()
        #expect(await transport.fetches == 2)
        #expect(await transport.uploads == 0)
        let attributes = try FileManager.default.attributesOfItem(atPath: baseline.path)
        #expect(attributes[.modificationDate] as? Date == oldDate)
    }

    @Test func persistedBaselineSkipsAssetDownloadUntilCloudRecordChanges() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let baseline = directory.appendingPathComponent("baseline.json")
        let initialTag = "record-tag-1"
        let firstTransport = ControlledCloudTransport(remote: emptyArchive(), recordChangeTag: initialTag)
        let first = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: firstTransport,
                                     baselineURL: baseline, canApplyArchive: { true })
        first.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await first.synchronize()
        #expect(await firstTransport.archiveDownloads == 1)
        let storedTag = try #require(defaults.string(forKey: "cloudSyncBaselineRecordChangeTag.v1"))
        #expect(defaults.string(forKey: "cloudSyncBaselineRecordOwner.v1") == "iCloud.test:isolated-owner")
        let storedBaseline = try LocalBackup.decode(Data(contentsOf: baseline))
        #expect(try storedBaseline.encodedCloudArchive().count == (try Data(contentsOf: baseline)).count)

        // A fresh service and transport model a process restart: only the local baseline and
        // its account-bound change tag survive, so an unchanged remote CKAsset is not read.
        defaults.set(false, forKey: "cloudSyncEnabled.v1")
        let secondTransport = ControlledCloudTransport(remote: await firstTransport.remote,
                                                        recordChangeTag: storedTag)
        let second = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: secondTransport,
                                      baselineURL: baseline, canApplyArchive: { true })
        let secondStore = try container()
        second.configure(container: secondStore)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await second.synchronize()
        #expect(await secondTransport.archiveDownloads == 0)
        #expect(await secondTransport.fetches == 1)

        var changedRemote = emptyArchive()
        changedRemote.projects = [.init(id: UUID(), name: "Ajout distant")]
        await secondTransport.setRemote(changedRemote, changeTag: "record-tag-2")
        await second.synchronize()
        #expect(await secondTransport.archiveDownloads == 1)
        #expect(try secondStore.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 1)
    }

    @Test func archiveFallbackFollowsForegroundScenesButNotificationsRemainIndependent() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
                                       pollingIntervalOverride: { 0.01 },
                                       canApplyArchive: { true })
        service.configure(container: try container())
        #expect(await transport.fetches == 0)

        let sceneID = UUID()
        service.updateScenePresence(sceneID: sceneID, isActive: true)
        await transport.waitForFetches(after: 0)
        await transport.waitForFetches(after: 1)
        service.updateScenePresence(sceneID: sceneID, isActive: false)
        try await Task.sleep(for: .milliseconds(30))
        let stoppedCount = await transport.fetches
        try await Task.sleep(for: .milliseconds(30))
        #expect(await transport.fetches == stoppedCount)

        // APNs / explicit invalidations still run their one-shot fetch with no foreground scene.
        await service.remoteDataChanged()
        #expect(await transport.fetches == stoppedCount + 1)
    }

    @Test func incrementalForegroundFallbackFetchesChangesWithoutRepeatingArchiveSync() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setIncrementalChangesEnabled(true)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
                                       pollingIntervalOverride: { 0.01 }, canApplyArchive: { true })
        service.configure(container: try container())
        let sceneID = UUID()
        service.updateScenePresence(sceneID: sceneID, isActive: true)
        await transport.waitForChangeFetches(after: 2)
        #expect(await transport.fetches == 1)
        let changeFetchesBeforeDeactivate = await transport.changeFetches

        service.updateScenePresence(sceneID: sceneID, isActive: false)
        try await Task.sleep(for: .milliseconds(40))
        #expect(await transport.changeFetches == changeFetchesBeforeDeactivate)
    }

    @Test func v3InvalidationFetchesIncrementalChangesWithoutArchiveRead() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let transport = ControlledCloudTransport()
        await transport.setIncrementalChangesEnabled(true)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
                                       canApplyArchive: { true })
        service.configure(container: try container())

        await service.receiveV3Invalidation()

        #expect(await transport.changeFetches == 1)
        #expect(await transport.fetches == 0)
    }

    @Test func localWriteBlocksSyncAndIsRecheckedAfterFetch() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let gate = ArchiveApplicationGate()
        var remote = emptyArchive()
        remote.projects = [.init(id: UUID(), name: "Projet distant")]
        let transport = ControlledCloudTransport(remote: remote)
        let store = try container()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       canApplyArchive: { gate.allowed })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        #expect(await transport.fetches == 0)
        gate.allowed = true
        await transport.suspendFetch()
        let pending = Task { await service.synchronize() }
        await transport.waitUntilFetching()
        gate.allowed = false
        await transport.resumeFetch()
        await pending.value
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 0)
        #expect(service.syncState == .pausedForTimer)
        #expect(service.status == String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement."))
    }

    @Test func obsoleteFailureCannotReplaceDisabledStatus() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let transport = ControlledCloudTransport()
        await transport.suspendFetch(failing: true)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let pending = Task { await service.synchronize() }
        await transport.waitUntilFetching()
        service.setEnabled(false)
        let disabledStatus = service.status
        await transport.resumeFetch()
        await pending.value
        #expect(service.status == disabledStatus)
        #expect(!service.isEnabled)
        #expect(!service.isSyncing)
        #expect(await transport.uploads == 0)
    }

    @Test func localWriteStartingDuringUploadDefersMergeAndBaseline() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let baseline = directory.appendingPathComponent("baseline.json")
        var remote = emptyArchive()
        remote.projects = [.init(id: UUID(), name: "Projet distant")]
        let transport = ControlledCloudTransport(remote: remote)
        await transport.suspendUpload()
        let store = try container()
        store.mainContext.insert(FocusProject(name: "Projet local"))
        try store.mainContext.save()
        let gate = ArchiveApplicationGate()
        gate.allowed = true
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { gate.allowed })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let pending = Task { await service.synchronize() }
        await transport.waitUntilUploading()
        gate.allowed = false
        await transport.resumeUpload()
        await pending.value
        let projects = try store.mainContext.fetch(FetchDescriptor<FocusProject>())
        #expect(projects.count == 1)
        #expect(projects.first?.name == "Projet local")
        #expect(!FileManager.default.fileExists(atPath: baseline.path))
        #expect(service.syncState == .pausedForTimer)
        #expect(service.status == String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement."))
    }

    @Test func oneConflictDoesNotBlockTheRestAndCanBeSettledLater() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let shared = UUID()
        var remote = emptyArchive()
        remote.projects = [.init(id: shared, name: "Départ")]
        let transport = ControlledCloudTransport(remote: remote)
        let store = try container()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()

        let local = try #require(try store.mainContext.fetch(FetchDescriptor<FocusProject>()).first)
        local.name = "Mac"
        let here = FocusProject(name: "Ajouté ici")
        store.mainContext.insert(here)
        try store.mainContext.save()
        var other = try #require(await transport.remote)
        other.projects = [.init(id: shared, name: "iPhone"), .init(id: UUID(), name: "Ajouté là-bas")]
        await transport.setRemote(other)

        await service.synchronize()

        #expect(service.syncState == .conflict(count: 1))
        var names = try #require(await transport.remote).projects.map(\.name)
        #expect(Set(names) == ["iPhone", "Ajouté là-bas", "Ajouté ici"])
        var here2 = try ModelContext(store).fetch(FetchDescriptor<FocusProject>()).map(\.name)
        #expect(Set(here2) == ["Mac", "Ajouté là-bas", "Ajouté ici"])

        // A later automatic pass keeps the conflict open without touching either side.
        await service.synchronize()
        #expect(service.conflictDetails.count == 1)
        #expect(Set(try #require(await transport.remote).projects.map(\.name)) == Set(names))

        let conflict = try #require(service.conflictDetails.first)
        await service.synchronize(choices: [conflict.id: false])

        #expect(service.conflicts.isEmpty)
        names = try #require(await transport.remote).projects.map(\.name)
        here2 = try ModelContext(store).fetch(FetchDescriptor<FocusProject>()).map(\.name)
        #expect(Set(names) == ["Mac", "Ajouté là-bas", "Ajouté ici"])
        #expect(Set(here2) == Set(names))
    }

    @Test func remoteChangesApplyLocallyWithoutUploadingThemAgain() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        var remote = emptyArchive()
        let projectID = UUID()
        remote.projects = [.init(id: projectID, name: "Projet distant")]
        let transport = ControlledCloudTransport(remote: remote)
        let store = try container()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: store)
        await service.remoteDataChanged()
        #expect(await transport.fetches == 0)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.remoteDataChanged()
        let projects = try store.mainContext.fetch(FetchDescriptor<FocusProject>())
        #expect(projects.count == 1)
        #expect(projects.first?.id == projectID)
        #expect(await transport.uploads == 0)
        projects.first?.name = "Modification locale"
        try store.mainContext.save()
        await service.remoteDataChanged()
        #expect(await transport.uploads == 1)
        #expect(await transport.remote?.projects.first?.name == "Modification locale")
        await service.remoteDataChanged()
        #expect(await transport.uploads == 1)
    }

    @Test func accountChangeDisablesSyncWithoutUploadingOrRemovingLocalData() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set("iCloud.test:previous-owner", forKey: "cloudSyncOwner.v1")
        let transport = ControlledCloudTransport()
        let store = try container()
        store.mainContext.insert(FocusProject(name: "À conserver"))
        try store.mainContext.save()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: FileManager.default.temporaryDirectory.appendingPathComponent(suite),
                                       canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        #expect(!service.isEnabled)
        #expect(service.syncState == .accountChanged)
        #expect(await transport.fetches == 0)
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 1)
    }

    @Test func sameAccountAvailabilityNotificationResumesARecoverablePause() async throws {
        let suite = "Aevora.CloudAccountAvailable.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        defaults.set("iCloud.test:isolated-owner", forKey: "cloudSyncOwner.v1")
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setNextOwnerError(CloudTransportError.notAuthenticated)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: try container())

        await service.synchronize()
        #expect(service.syncState == .waitingForAccount)
        #expect(service.isEnabled)
        #expect(!defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))

        await service.handleAccountChange()
        #expect(service.isEnabled)
        #expect(!defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        #expect(await transport.fetches == 1)
        if case .synced = service.syncState { } else { Issue.record("Same-account availability should resume the saved opt-in") }
    }

    @Test func unownedPersistedBaselineCannotOverwriteDataAfterAccountChange() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }

        let projectID = UUID()
        var staleBaseline = emptyArchive()
        staleBaseline.projects = [.init(id: projectID, name: "Valeur locale conservée")]
        let baselineURL = directory.appendingPathComponent("baseline.json")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try staleBaseline.encoded().write(to: baselineURL, options: .atomic)

        // Simulate a previous reactivation that persisted the new owner before its
        // first successful sync, while an old baseline file survived account cleanup.
        defaults.set("iCloud.test:nouvel-owner", forKey: "cloudSyncOwner.v1")
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        var remote = emptyArchive()
        remote.projects = [.init(id: projectID, name: "Valeur du nouvel iCloud")]
        let transport = ControlledCloudTransport(remote: remote)
        await transport.setOwner("nouvel-owner")
        let store = try container()
        store.mainContext.insert(FocusProject(id: projectID, name: "Valeur locale conservée"))
        try store.mainContext.save()

        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baselineURL, canApplyArchive: { true })
        service.configure(container: store)
        await service.synchronize()

        #expect(service.syncState == .conflict(count: 1))
        #expect(service.conflictDetails.first?.localSummary == "Valeur locale conservée")
        #expect(service.conflictDetails.first?.remoteSummary == "Valeur du nouvel iCloud")
        #expect(try store.mainContext.fetch(FetchDescriptor<FocusProject>()).first?.name == "Valeur locale conservée")
        #expect(await transport.uploads == 0)
    }

    @Test func accountNotificationInvalidatesAnInFlightFetchBeforeApplyingOrUploading() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        defaults.set("iCloud.test:isolated-owner", forKey: "cloudSyncOwner.v1")
        var remote = emptyArchive()
        remote.projects = [.init(id: UUID(), name: "Ancien compte")]
        let transport = ControlledCloudTransport(remote: remote)
        await transport.suspendFetch()
        let store = try container()
        let baseline = directory.appendingPathComponent("baseline.json")
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let pending = Task { await service.synchronize() }
        await transport.waitUntilFetching()
        await transport.setOwner("new-owner")
        await service.handleAccountChange()
        await transport.resumeFetch()
        await pending.value
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 0)
        #expect(!FileManager.default.fileExists(atPath: baseline.path))
        #expect(!service.isEnabled)
        #expect(service.syncState == .accountChanged)
        #expect(defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        // The requested follow-up verifies the owner and locks sync for reactivation.
        await service.synchronize()
        #expect(service.syncState == .accountChanged)
        #expect(!service.isEnabled)
    }

    @Test func serverRecordChangedRetriesFetchAndMergesBothDevices() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let baseline = directory.appendingPathComponent("baseline.json")

        let transport = ControlledCloudTransport(remote: emptyArchive())
        let store = try container()
        let localProject = FocusProject(name: "Projet local")
        store.mainContext.insert(localProject)
        try store.mainContext.save()

        var concurrentRemote = emptyArchive()
        concurrentRemote.projects = [.init(id: UUID(), name: "Projet autre appareil")]
        await transport.setServerRecordChangeRace(updatedRemote: concurrentRemote)

        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()

        #expect(await transport.fetches == 2)
        #expect(await transport.uploads == 2)
        let savedProjects = try store.mainContext.fetch(FetchDescriptor<FocusProject>())
        #expect(savedProjects.count == 2)
        #expect(Set(savedProjects.map(\.name)) == ["Projet local", "Projet autre appareil"])
        if case .synced = service.syncState {
            #expect(service.lastSyncedAt != nil)
        } else {
            Issue.record("Expected synced state after automatic serverRecordChanged retry")
        }
    }

    @Test func rateLimitedSetsBackoffAndManualSyncRespectsServerRetryAfter() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: 120))
        var fakeUptime: TimeInterval = 10_000

        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"),
                                       uptime: { fakeUptime }, canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize(source: .polling)
        #expect(await transport.fetches == 1)

        // Local edits are automatic attempts too and must respect the server's delay.
        await service.synchronize(source: .event)
        #expect(await transport.fetches == 1)
        if case .rateLimited(let retryAt) = service.syncState {
            #expect(retryAt > .now)
        } else {
            Issue.record("Expected rateLimited sync state")
        }
        #expect(!service.canManuallySynchronize)

        // Subsequent automatic polling respects backoff and does not hammer CloudKit.
        await service.synchronize(source: .polling)
        #expect(await transport.fetches == 1)

        // Manual retry may bypass local backoff, but CloudKit's server minimum still applies.
        await service.synchronize()
        #expect(await transport.fetches == 1)
        fakeUptime += 120
        await service.synchronize()
        #expect(await transport.fetches == 2)
        if case .synced = service.syncState { } else {
            Issue.record("Expected synced state after manual retry")
        }
    }

    @Test func failedSafetyCopyBlocksTheApply() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // A plain file where the copies folder belongs makes every copy fail.
        try Data().write(to: directory.appendingPathComponent("SafetyCopies"))
        var remote = emptyArchive()
        remote.projects = [.init(id: UUID(), name: "Distant")]
        let transport = ControlledCloudTransport(remote: remote)
        let store = try container()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()

        #expect(try store.mainContext.fetch(FetchDescriptor<FocusProject>()).isEmpty)
        #expect(service.lastSyncedAt == nil)
    }

    @Test func updateRequiredKeepsLocalDataAndDoesNotStayPausedAfterRelaunch() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        store.mainContext.insert(FocusProject(name: "À conserver"))
        try store.mainContext.save()
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setNextFetchError(CloudTransportError.updateRequired)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()

        #expect(service.syncState == .updateRequired)
        #expect(service.syncState.hasAttention)
        #expect(service.lastSyncedAt == nil)
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetch(FetchDescriptor<FocusProject>()).count == 1)
        #expect(defaults.object(forKey: "cloudSyncAutomaticRetryPaused.v1") == nil)
    }

    @Test func perConflictChoicesApplyOnlyWhileTheReviewedDataIsUnchanged() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let project = FocusProject(name: "Mac")
        let store = try container()
        store.mainContext.insert(project)
        try store.mainContext.save()
        var remote = emptyArchive()
        remote.projects = [.init(id: project.id, name: "iPhone")]
        let transport = ControlledCloudTransport(remote: remote)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        let key = try #require(service.conflictDetails.first?.id)

        var changed = remote
        changed.projects = [.init(id: project.id, name: "iPad")]
        await transport.setRemote(changed)
        await service.synchronize(choices: [key: true])
        #expect(await transport.uploads == 0)
        #expect(service.syncState == .conflict(count: 1))

        await service.synchronize(choices: [key: true])
        #expect(service.conflicts.isEmpty)
        #expect(try store.mainContext.fetch(FetchDescriptor<FocusProject>()).first?.name == "iPad")
    }

    @Test func portablePreferenceConflictRequiresExplicitChoiceAndAppliesOnlySelectedValue() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        func preference(_ minutes: Int) throws -> Data {
            try PropertyListSerialization.data(fromPropertyList: ["focusMinutes": minutes], format: .binary, options: 0)
        }

        defaults.set(60, forKey: "focusMinutes")
        let store = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        var baseline = try BackupStore.snapshot(in: store.mainContext, defaults: defaults)
        baseline.workspace = WorkspaceArchive(portablePreferences: ["focusMinutes": try preference(25)])
        baseline.formatVersion = 2
        var remote = baseline
        remote.workspace?.portablePreferences?["focusMinutes"] = try preference(38)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try baseline.encoded().write(to: directory.appendingPathComponent("baseline.json"), options: .atomic)
        #expect(try PortablePreferences.decoded(try #require(baseline.workspace?.portablePreferences?["focusMinutes"]), key: "focusMinutes") as? Int == 25)
        #expect(try PortablePreferences.decoded(try #require(remote.workspace?.portablePreferences?["focusMinutes"]), key: "focusMinutes") as? Int == 38)
        let local = try BackupStore.snapshot(in: store.mainContext, defaults: defaults)
        #expect(try PortablePreferences.decoded(try #require(local.workspace?.portablePreferences?["focusMinutes"]), key: "focusMinutes") as? Int == 60)
        #expect(try CloudMerge.merge(local: CloudMerge.prepare(local), remote: remote, baseline: baseline).conflicts.count == 1)
        let transport = ControlledCloudTransport(remote: remote)
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()
        #expect(service.syncState == .conflict(count: 1))
        #expect(service.conflictDetails.first?.localSummary == "60 min")
        #expect(service.conflictDetails.first?.remoteSummary == "38 min")
        // Each side keeps its own value until the choice is made.
        let held = try #require(await transport.remote?.workspace?.portablePreferences?["focusMinutes"])
        #expect(try PortablePreferences.decoded(held, key: "focusMinutes") as? Int == 38)
        #expect(try PortablePreferences.decoded(PortablePreferences.snapshot(defaults)["focusMinutes"]!, key: "focusMinutes") as? Int == 60)
        let uploads = await transport.uploads
        let acknowledgements = await transport.remoteAcknowledgements

        await service.synchronize(preferRemote: true)
        #expect(await transport.uploads == uploads)
        #expect(try PortablePreferences.decoded(PortablePreferences.snapshot(defaults)["focusMinutes"]!, key: "focusMinutes") as? Int == 38)
        #expect(service.conflicts.isEmpty)
        #expect(service.syncState != .conflict(count: 1))
        #expect(await transport.remoteAcknowledgements == acknowledgements + 1)
    }

    @Test func transientRetrySurvivesServiceRecreationAndUptimeReset() async throws {
        let suite = "Aevora.CloudTransientRetryReboot.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        var fakeUptime: TimeInterval = 10_000
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let firstTransport = ControlledCloudTransport(remote: emptyArchive())
        await firstTransport.setNextFetchError(CloudTransportError.networkUnavailable)
        let first = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: firstTransport,
                                     baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime },
                                     canApplyArchive: { true }, retryJitter: { 0.5 })
        first.configure(container: store)
        await first.synchronize(source: .polling)
        #expect(await firstTransport.fetches == 1)
        #expect(defaults.integer(forKey: "cloudSyncTransientRetryFailureCount.v1") == 1)

        fakeUptime = 5
        let reopenedTransport = ControlledCloudTransport(remote: emptyArchive())
        let reopened = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: reopenedTransport,
                                        baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime },
                                        canApplyArchive: { true }, retryJitter: { 0.5 })
        reopened.configure(container: store)
        await reopened.synchronize(source: .event)
        #expect(await reopenedTransport.fetches == 0)
        fakeUptime += 59.99
        await reopened.synchronize(source: .event)
        #expect(await reopenedTransport.fetches == 0)
        fakeUptime += 0.02
        await reopened.synchronize(source: .event)
        #expect(await reopenedTransport.fetches == 1)
        if case .synced = reopened.syncState { } else { Issue.record("Expected transient retry after its restored deadline") }
        #expect(defaults.object(forKey: "cloudSyncTransientRetryFailureCount.v1") == nil)
    }

    @Test func transientFailuresContinueAutomaticallyAfterLegacyBound() async throws {
        let suite = "Aevora.CloudRetryBound.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        let failureCount = 12
        var fakeUptime: TimeInterval = 20_000
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime },
                                       canApplyArchive: { true }, retryJitter: { 0 })
        service.configure(container: store)
        for failure in 1...failureCount {
            await transport.setNextFetchError(CloudTransportError.networkUnavailable)
            await service.synchronize(source: .polling)
            if failure < failureCount {
                fakeUptime += CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: failure, jitterValue: 0)
            }
        }
        #expect(await transport.fetches == failureCount)
        #expect(defaults.integer(forKey: "cloudSyncTransientRetryFailureCount.v1") == failureCount)
        let reopened = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                        baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime },
                                        canApplyArchive: { true }, retryJitter: { 0 })
        reopened.configure(container: store)
        await reopened.synchronize(source: .event)
        #expect(await transport.fetches == failureCount)
        fakeUptime += CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: failureCount, jitterValue: 0)
        await reopened.synchronize(source: .event)
        #expect(await transport.fetches == failureCount + 1)
        if case .synced = reopened.syncState { } else { Issue.record("Automatic recovery should resume after the persisted backoff") }
    }

    @Test func serverRetryAfterStillGatesRetryAfterManyFailures() async throws {
        let suite = "Aevora.CloudRetryBoundServerDeadline.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        let retrySeconds: TimeInterval = 90
        let failureCount = 8
        var fakeUptime: TimeInterval = 30_000
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime },
                                       canApplyArchive: { true }, retryJitter: { 0 })
        service.configure(container: store)

        for failure in 1...failureCount {
            if failure == failureCount {
                await transport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: retrySeconds))
            } else {
                await transport.setNextFetchError(CloudTransportError.networkUnavailable)
            }
            await service.synchronize(source: .polling)
            if failure < failureCount {
                fakeUptime += CloudSyncRetryPolicy.transientBackoffSeconds(failureCount: failure, jitterValue: 0)
            }
        }

        #expect(await transport.fetches == failureCount)
        #expect(!service.canManuallySynchronize)
        let nextAttemptPrefix = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
        #expect(service.status.contains(nextAttemptPrefix))
        #expect(defaults.double(forKey: "cloudSyncServerRetryDeadlineUptime.v1") == fakeUptime + retrySeconds)

        let reopened = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                        baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime },
                                        canApplyArchive: { true }, retryJitter: { 0 })
        reopened.configure(container: store)
        #expect(!reopened.canManuallySynchronize)
        #expect(reopened.status.contains(nextAttemptPrefix))
        await reopened.synchronize()
        #expect(await transport.fetches == failureCount)

        fakeUptime += retrySeconds + 0.01
        #expect(reopened.canManuallySynchronize)
        await reopened.synchronize()
        #expect(await transport.fetches == failureCount + 1)
        if case .synced = reopened.syncState { } else {
            Issue.record("Manual retry should become available after the server minimum elapsed")
        }
    }

    @Test func serverRetryAfterUsesMonotonicDeadlineForAutomaticTriggers() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let retrySeconds: TimeInterval = 500
        await transport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: retrySeconds))
        var fakeUptime: TimeInterval = 10_000
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime }, canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize(source: .polling)
        #expect(await transport.fetches == 1)
        await service.synchronize(source: .event)
        #expect(await transport.fetches == 1)
        fakeUptime += retrySeconds - 0.01
        await service.synchronize(source: .event)
        #expect(await transport.fetches == 1)
        let scheduledEarly = try #require(service.scheduleSync(immediate: true))
        await scheduledEarly.value
        #expect(await transport.fetches == 1)
        fakeUptime += 0.02
        let scheduledAfterWindow = try #require(service.scheduleSync(immediate: true))
        await scheduledAfterWindow.value
        #expect(await transport.fetches == 2)
    }

    @Test func serverRetryAfterSurvivesServiceRecreation() async throws {
        let suite = "Aevora.CloudRetryRestart.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        var fakeUptime: TimeInterval = 10_000
        let firstTransport = ControlledCloudTransport(remote: emptyArchive())
        await firstTransport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: 90))
        let first = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: firstTransport,
                                     baselineURL: directory.appendingPathComponent("baseline.json"),
                                     uptime: { fakeUptime }, canApplyArchive: { true })
        first.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await first.synchronize(source: .polling)
        #expect(await firstTransport.fetches == 1)

        fakeUptime += 30
        let reopenedTransport = ControlledCloudTransport(remote: emptyArchive())
        let reopened = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: reopenedTransport,
                                        baselineURL: directory.appendingPathComponent("baseline.json"),
                                        uptime: { fakeUptime }, canApplyArchive: { true })
        reopened.configure(container: store)
        if case .rateLimited = reopened.syncState { } else {
            Issue.record("A restored server retry deadline should remain visible after service recreation")
        }
        await reopened.synchronize()
        #expect(await reopenedTransport.fetches == 0)

        fakeUptime += 60.01
        await reopened.synchronize()
        #expect(await reopenedTransport.fetches == 1)
        if case .synced = reopened.syncState { } else {
            Issue.record("Expected sync after the persisted server minimum elapsed")
        }
    }

    @Test func serverRetryAfterSurvivesSyncOptOutAndReactivation() async throws {
        let suite = "Aevora.CloudRetryOptOut.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        var fakeUptime: TimeInterval = 10_000
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let retrySeconds: TimeInterval = 90
        await transport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: retrySeconds))
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"),
                                       uptime: { fakeUptime }, canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize(source: .polling)
        #expect(await transport.fetches == 1)
        service.setEnabled(false)
        service.setEnabled(true)
        await service.synchronize()
        #expect(await transport.fetches == 1)

        fakeUptime += retrySeconds + 0.01
        await service.synchronize()
        #expect(await transport.fetches == 2)
    }

    @Test func accountRecoveryDoesNotClearPersistedServerRetryDeadline() async throws {
        let suite = "Aevora.CloudRetryAccountRecovery.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let observed: TimeInterval = 10_000
        let retrySeconds: TimeInterval = 120
        defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        defaults.set(observed, forKey: "cloudSyncServerRetryObservedUptime.v1")
        defaults.set(observed + retrySeconds, forKey: "cloudSyncServerRetryDeadlineUptime.v1")
        var fakeUptime = observed + 10
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
            baselineURL: directory.appendingPathComponent("baseline.json"), uptime: { fakeUptime }, canApplyArchive: { true })
        service.configure(container: try container())

        #expect(service.syncState == .accountChanged)
        #expect(defaults.double(forKey: "cloudSyncServerRetryDeadlineUptime.v1") == observed + retrySeconds)
        service.setEnabledFromUI(true)
        await service.synchronize()
        #expect(await transport.fetches == 0)

        fakeUptime = observed + retrySeconds + 0.01
        await service.synchronize()
        #expect(await transport.fetches == 1)
    }

    @Test func explicitOptInRemainsAvailableAfterAccountChangeFlagWithoutSharedOutbox() async throws {
        let suite = "Aevora.CloudExplicitOptIn.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test",
            transport: ControlledCloudTransport(), canApplyArchive: { true })
        defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")

        #expect(!service.isEnabled)
        #expect(service.canEnableModeFromUI)

        service.setEnabledFromUI(true)

        #expect(!defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        #expect(service.isEnabled)
    }

    @Test func serverRetryAfterRebasesAfterUptimeReset() async throws {
        let suite = "Aevora.CloudRetryReboot.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let store = try container()
        var fakeUptime: TimeInterval = 10_000
        let firstTransport = ControlledCloudTransport(remote: emptyArchive())
        await firstTransport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: 90))
        let first = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: firstTransport,
                                     baselineURL: directory.appendingPathComponent("baseline.json"),
                                     uptime: { fakeUptime }, canApplyArchive: { true })
        first.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await first.synchronize(source: .polling)

        fakeUptime = 5
        let reopenedTransport = ControlledCloudTransport(remote: emptyArchive())
        let reopened = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: reopenedTransport,
                                        baselineURL: directory.appendingPathComponent("baseline.json"),
                                        uptime: { fakeUptime }, canApplyArchive: { true })
        reopened.configure(container: store)
        await reopened.synchronize()
        #expect(await reopenedTransport.fetches == 0)

        fakeUptime += 90.01
        await reopened.synchronize()
        #expect(await reopenedTransport.fetches == 1)
    }

    @Test func notAuthenticatedAndQuotaExceededReportDedicatedStates() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let transport = ControlledCloudTransport(remote: emptyArchive())
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
        service.configure(container: try container())
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await transport.setNextOwnerError(CloudTransportError.notAuthenticated)
        await service.synchronize()
        #expect(service.syncState == .waitingForAccount)
        #expect(!service.status.contains("Sauvegarde refusée"))

        await transport.setNextFetchError(CloudTransportError.quotaExceeded)
        await service.synchronize()
        #expect(service.syncState == .quotaExceeded)
        #expect(service.syncState.hasAttention)
    }

    @Test func networkUnavailablePreservesLocalTasksAndReportsOffline() async throws {
        let suite = "Aevora.CloudNetworkFailure.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }

        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setNextFetchError(CloudTransportError.networkUnavailable)
        let store = try container()
        let task = FocusTask(title: "Conserver localement")
        store.mainContext.insert(task)
        try store.mainContext.save()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"),
                                       canApplyArchive: { true }, retryJitter: { 0 })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize(source: .polling)

        #expect(service.syncState == .offline)
        #expect(await transport.fetches == 1)
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetch(FetchDescriptor<FocusTask>()).map(\.title) == ["Conserver localement"])
        #expect(service.lastSyncedAt == nil)
    }

    @Test func invalidRemoteArchiveKeepsLocalDataAndNeverReportsSuccess() async throws {
        let suite = "Aevora.CloudInvalidArchive.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }

        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setNextFetchError(CloudTransportError.invalidArchive("Archive illisible"))
        let store = try container()
        let task = FocusTask(title: "Donnée à garder")
        store.mainContext.insert(task)
        try store.mainContext.save()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"),
                                       canApplyArchive: { true }, retryJitter: { 0.5 })
        let recoveryMessage = String(localized: String.LocalizationValue(
            "L’archive iCloud est illisible. Les données locales sont intactes ; une réparation de l’archive distante est nécessaire avant toute nouvelle synchronisation."),
            bundle: Bundle.aevoraLocalized(for: .current), locale: .current)
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize(source: .polling)

        if case .error(let reason) = service.syncState {
            #expect(reason == "Archive illisible")
        } else {
            Issue.record("An invalid remote archive must remain an explicit error")
        }
        #expect(await transport.fetches == 1)
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetch(FetchDescriptor<FocusTask>()).map(\.title) == ["Donnée à garder"])
        #expect(service.lastSyncedAt == nil)
        #expect(service.status.contains(recoveryMessage))
        await service.synchronize(source: .event)
        #expect(await transport.fetches == 1)
    }

    @Test func conflictChangeDuringReviewRefreshesDetailsInsteadOfClearingMessage() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }

        let projectID = UUID()
        var base = emptyArchive()
        base.projects = [.init(id: projectID, name: "Initial")]
        let baselineURL = directory.appendingPathComponent("baseline.json")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try base.encoded().write(to: baselineURL, options: .atomic)

        var remote = base
        remote.projects[0].name = "Version iCloud 1"
        let transport = ControlledCloudTransport(remote: remote)
        let store = try container()
        let project = FocusProject(id: projectID, name: "Version locale")
        store.mainContext.insert(project)
        try store.mainContext.save()

        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baselineURL, canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        await service.synchronize()
        #expect(service.conflicts.count == 1)
        #expect(service.conflictDetails.count == 1)
        #expect(service.conflictDetails.first?.localSummary == "Version locale")
        #expect(service.conflictDetails.first?.remoteSummary == "Version iCloud 1")

        // Remote changes again before user confirms resolution.
        var remote2 = remote
        remote2.projects[0].name = "Version iCloud 2"
        _ = try await transport.upload(remote2, owner: await transport.owner())
        await service.synchronize(preferRemote: true)

        #expect(service.conflicts.count == 1)
        #expect(service.conflictDetails.first?.remoteSummary == "Version iCloud 2")
        #expect(service.status == String(localized: "Les données ont changé. Vérifie les conflits actualisés puis confirme à nouveau."))
    }

    @Test func archiveSyncIsAllowedDuringFocusAndBreakButNotPendingCompletion() throws {
        let suite = "Aevora.CloudTimerGate.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        #expect(coordinator.canSynchronizeArchive)

        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Test", calendarIdentifier: "", now: start)
        #expect(coordinator.canSynchronizeArchive)

        _ = timer.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        #expect(timer.state == .breakReady)
        #expect(timer.pendingCompletion != nil)
        #expect(!coordinator.canSynchronizeArchive)

        let completed = try #require(timer.pendingCompletion)
        _ = timer.acknowledgeCompletion(id: completed.id)
        #expect(timer.state == .breakReady)
        #expect(timer.pendingCompletion == nil)
        #expect(coordinator.canSynchronizeArchive)
    }

    @Test func localEditDuringUploadDefersMergeWithoutOverwritingLocalChanges() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let baseline = directory.appendingPathComponent("baseline.json")

        var remote = emptyArchive()
        remote.projects = [.init(id: UUID(), name: "Projet distant")]
        let transport = ControlledCloudTransport(remote: remote)
        await transport.suspendUpload()

        let store = try container()
        store.mainContext.insert(FocusProject(name: "Projet initial"))
        try store.mainContext.save()

        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { true })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")

        let pending = Task { await service.synchronize() }
        await transport.waitUntilUploading()

        store.mainContext.insert(FocusProject(name: "Édition locale pendant envoi"))
        try store.mainContext.save()

        await transport.resumeUpload()
        await pending.value

        for _ in 0..<200 {
            if await transport.fetches >= 2 && !service.isSyncing { break }
            await Task.yield()
        }
        let localNames = try Set(store.mainContext.fetch(FetchDescriptor<FocusProject>()).map(\.name))
        #expect(localNames == ["Projet distant", "Projet initial", "Édition locale pendant envoi"])
        #expect(await transport.fetches >= 2)
        #expect(!service.isSyncing)
        #expect(service.lastSyncedAt != nil)
        #expect(FileManager.default.fileExists(atPath: baseline.path))
        let remoteNames = Set((await transport.remote)?.projects.map(\.name) ?? [])
        #expect(remoteNames == ["Projet distant", "Projet initial", "Édition locale pendant envoi"])
    }
}
#endif
