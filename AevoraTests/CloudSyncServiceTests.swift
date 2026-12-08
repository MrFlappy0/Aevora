#if !SWIFT_PACKAGE
import Foundation
import CloudKit
import SwiftData
import Testing
@testable import Aevora

private actor ControlledCloudTransport: CloudArchiveTransporting {
    enum Failure: Error { case offline }
    var remote: LocalBackup?
    var ownerID = "isolated-owner"
    var shouldSuspendFetch = false
    var shouldFailFetch = false
    var nextOwnerError: Error?
    var nextFetchError: Error?
    var nextUploadError: Error?
    var onUploadServerChangeRemote: LocalBackup?
    private var fetchStarted = false
    private var fetchObserver: CheckedContinuation<Void, Never>?
    private var fetchContinuation: CheckedContinuation<Void, Never>?
    private var shouldSuspendUpload = false
    private var uploadStarted = false
    private var uploadObserver: CheckedContinuation<Void, Never>?
    private var uploadContinuation: CheckedContinuation<Void, Never>?
    private(set) var uploads = 0
    private(set) var fetches = 0

    init(remote: LocalBackup? = nil) { self.remote = remote }
    func owner() async throws -> String {
        if let error = nextOwnerError {
            nextOwnerError = nil
            throw error
        }
        return ownerID
    }
    func setOwner(_ value: String) { ownerID = value }
    func setNextOwnerError(_ error: Error?) { nextOwnerError = error }
    func setNextFetchError(_ error: Error?) { nextFetchError = error }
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
    func resumeFetch() { fetchContinuation?.resume(); fetchContinuation = nil }
    func suspendUpload() { shouldSuspendUpload = true }
    func waitUntilUploading() async {
        if uploadStarted { return }
        await withCheckedContinuation { uploadObserver = $0 }
    }
    func resumeUpload() { shouldSuspendUpload = false; uploadContinuation?.resume(); uploadContinuation = nil }
    func fetch() async throws -> LocalBackup? {
        fetches += 1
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
        return remote
    }
    func upload(_ archive: LocalBackup) async throws {
        uploads += 1
        if let error = nextUploadError {
            nextUploadError = nil
            if let updated = onUploadServerChangeRemote {
                remote = updated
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
    }
}

@MainActor private final class ArchiveApplicationGate {
    var allowed = false
}

@Suite @MainActor
struct CloudSyncServiceTests {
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
        let mapped = CloudArchiveTransport.mapCKError(error)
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

    @Test func accountNotificationInvalidatesAnInFlightFetchBeforeApplyingOrUploading() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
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
        service.handleAccountChange()
        await transport.resumeFetch()
        await pending.value
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 0)
        #expect(!FileManager.default.fileExists(atPath: baseline.path))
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

    @Test func rateLimitedSetsBackoffForPollingWhileManualSyncRetriesImmediately() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let transport = ControlledCloudTransport(remote: emptyArchive())
        await transport.setNextFetchError(CloudTransportError.rateLimited(retryAfterSeconds: 120))

        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: directory.appendingPathComponent("baseline.json"), canApplyArchive: { true })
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

        // Subsequent automatic polling respects backoff and does not hammer CloudKit.
        await service.synchronize(source: .polling)
        #expect(await transport.fetches == 1)

        // Manual retry resets backoff and succeeds.
        await service.synchronize()
        #expect(await transport.fetches == 2)
        if case .synced = service.syncState { } else {
            Issue.record("Expected synced state after manual retry")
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
        fakeUptime += 0.02
        await service.synchronize(source: .event)
        #expect(await transport.fetches == 2)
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
        try await transport.upload(remote2)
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
