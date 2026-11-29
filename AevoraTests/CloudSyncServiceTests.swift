#if !SWIFT_PACKAGE
import Foundation
import SwiftData
import Testing
@testable import Aevora

private actor ControlledCloudTransport: CloudArchiveTransporting {
    enum Failure: Error { case offline }
    var remote: LocalBackup?
    var ownerID = "isolated-owner"
    var shouldSuspendFetch = false
    var shouldFailFetch = false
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
    func owner() async throws -> String { ownerID }
    func setOwner(_ value: String) { ownerID = value }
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
    func resumeUpload() { uploadContinuation?.resume(); uploadContinuation = nil }
    func fetch() async throws -> LocalBackup? {
        fetches += 1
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

@Suite @MainActor
struct CloudSyncServiceTests {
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

    @Test func activeIntervalBlocksSyncAndIsRecheckedAfterFetch() async throws {
        let suite = "Aevora.CloudTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        var allowed = false
        var remote = emptyArchive()
        remote.projects = [.init(id: UUID(), name: "Projet distant")]
        let transport = ControlledCloudTransport(remote: remote)
        let store = try container()
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       canApplyArchive: { allowed })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        #expect(await transport.fetches == 0)
        allowed = true
        await transport.suspendFetch()
        let pending = Task { await service.synchronize() }
        await transport.waitUntilFetching()
        allowed = false
        await transport.resumeFetch()
        await pending.value
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 0)
        #expect(service.status == String(localized: "Synchronisation en attente de la fin de l’intervalle. Les données restent locales."))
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

    @Test func intervalStartedDuringUploadDefersLocalMergeAndBaseline() async throws {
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
        var allowed = true
        let service = CloudSyncService(defaults: defaults, identifier: "iCloud.test", transport: transport,
                                       baselineURL: baseline, canApplyArchive: { allowed })
        service.configure(container: store)
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        let pending = Task { await service.synchronize() }
        await transport.waitUntilUploading()
        allowed = false
        await transport.resumeUpload()
        await pending.value
        let projects = try store.mainContext.fetch(FetchDescriptor<FocusProject>())
        #expect(projects.count == 1)
        #expect(projects.first?.name == "Projet local")
        #expect(!FileManager.default.fileExists(atPath: baseline.path))
        #expect(service.status == String(localized: "Synchronisation en attente de la fin de l’intervalle. Les données restent locales."))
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
        defaults.set(true, forKey: "cloudSyncEnabled.v1")
        await service.synchronize()
        let projects = try store.mainContext.fetch(FetchDescriptor<FocusProject>())
        #expect(projects.count == 1)
        #expect(projects.first?.id == projectID)
        #expect(await transport.uploads == 0)
        projects.first?.name = "Modification locale"
        try store.mainContext.save()
        await service.synchronize()
        #expect(await transport.uploads == 1)
        #expect(await transport.remote?.projects.first?.name == "Modification locale")
        await service.synchronize()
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
        #expect(await transport.fetches == 0)
        #expect(await transport.uploads == 0)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<FocusProject>()) == 1)
    }
}
#endif
