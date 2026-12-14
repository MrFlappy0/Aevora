#if !SWIFT_PACKAGE
import CloudKit
import Foundation
import SwiftData
import Testing
@testable import Aevora

private actor SharedFocusTestTransport: SharedFocusTransporting {
    nonisolated let containerIdentifier: String
    private var fetchContinuation: CheckedContinuation<Void, Never>?
    private var fetchObserver: CheckedContinuation<Void, Never>?
    private var reservationContinuation: CheckedContinuation<Void, Never>?
    private var reservationObserver: CheckedContinuation<Void, Never>?
    private var releaseContinuation: CheckedContinuation<Void, Never>?
    private var releaseObserver: CheckedContinuation<Void, Never>?
    private var nextFetchObserver: (after: Int, continuation: CheckedContinuation<Void, Never>)?
    private var nextChangesObserver: (after: Int, continuation: CheckedContinuation<Void, Never>)?
    private var changesContinuations: [CheckedContinuation<Void, Never>] = []
    private var suspendNextFetch = false
    private var suspendedChanges = 0
    private var nextChangesError: Error?
    private var persistentChangesError: Error?
    private var suspendNextReservation = false
    private var suspendNextRelease = false
    private var leaseUptime: TimeInterval?
    private var fetching = false
    func suspendFetch() { suspendNextFetch = true }
    func suspendReservation() { suspendNextReservation = true }
    func suspendRelease() { suspendNextRelease = true }
    func setLeaseUptime(_ value: TimeInterval) { leaseUptime = value }
    func waitForReservation() async {
        if reservationContinuation != nil { return }
        await withCheckedContinuation { reservationObserver = $0 }
    }
    func resumeReservation() { reservationContinuation?.resume(); reservationContinuation = nil }
    func waitForRelease() async {
        if releaseContinuation != nil { return }
        await withCheckedContinuation { releaseObserver = $0 }
    }
    func resumeRelease() { releaseContinuation?.resume(); releaseContinuation = nil }
    func waitForFetch(after count: Int) async {
        if fetchCount > count { return }
        await withCheckedContinuation { nextFetchObserver = (count, $0) }
    }
    func waitForFetch() async {
        if fetching { return }
        await withCheckedContinuation { fetchObserver = $0 }
    }
    func resumeFetch() { fetchContinuation?.resume(); fetchContinuation = nil }
    func suspendNextChanges(count: Int = 1) { suspendedChanges += max(0, count) }
    func waitForChanges(after count: Int) async {
        if changesCount > count { return }
        await withCheckedContinuation { nextChangesObserver = (count, $0) }
    }
    func resumeNextChanges() {
        guard !changesContinuations.isEmpty else { return }
        changesContinuations.removeFirst().resume()
    }
    func setChanges(_ states: [SharedFocusState]) { changeResults = states }
    func failNextChanges(_ error: Error) { nextChangesError = error }
    func setPersistentChangesError(_ error: Error?) { persistentChangesError = error }
    var current: SharedFocusState?
    var receipts: [SharedFocusState] = []
    private var sentCommands: [(id: UUID, account: String)] = []
    var loseNextReply = false
    var nextFetchError: Error?
    var nextSendError: Error?
    var fetchCount = 0
    private(set) var changesCount = 0
    private var changeResults: [SharedFocusState]?
    var scope = "account"
    var now = Date(timeIntervalSince1970: 100_000)
    var reservation: UUID?
    var reservationFence: UUID?
    var reservationExpiresAt: Date?
    var failRelease = false
    var loseNextReservationReply = false
    init(containerIdentifier: String = "iCloud.test.aevora") {
        self.containerIdentifier = containerIdentifier
    }
    func account() -> String { scope }
    func changeAccount() { scope = "other" }
    func setAccount(_ value: String) { scope = value }
    func sentCommandCount(id: UUID, account: String) -> Int {
        sentCommands.filter { $0.id == id && $0.account == account }.count
    }
    func loseReply() { loseNextReply = true }
    func elapse(_ seconds: Double) { now += seconds }
    func setReleaseFailure(_ value: Bool) { failRelease = value }
    func loseReservationReply() { loseNextReservationReply = true }
    func failNextFetch(_ error: Error) { nextFetchError = error }
    func failNextSend(_ error: Error) { nextSendError = error }

    func reserveArchive(id: UUID, account: String) async throws -> SharedFocusCloudStore.ArchiveLease {
        let suspendReply = suspendNextReservation
        suspendNextReservation = false
        guard current?.terminal != false || current == nil else { throw SharedFocusError.notApplicable }
        if reservation == id, let reservationFence, let reservationExpiresAt, now < reservationExpiresAt {
            let lease = SharedFocusCloudStore.ArchiveLease(fence: reservationFence, expiresAt: reservationExpiresAt, serverNow: now,
                        receivedUptime: leaseUptime ?? ProcessInfo.processInfo.systemUptime, uncertainty: 0)
            if suspendReply { await suspendReservationResponse() }
            return lease
        }
        if reservation != nil {
            guard let reservationExpiresAt, now >= reservationExpiresAt else { throw SharedFocusError.conflict }
        }
        reservation = id
        let fence = UUID()
        reservationFence = fence
        reservationExpiresAt = now.addingTimeInterval(SharedFocusCloudStore.ArchiveReservation.leaseDuration)
        if loseNextReservationReply {
            loseNextReservationReply = false
            throw SharedFocusError.unavailable
        }
        let lease = SharedFocusCloudStore.ArchiveLease(fence: fence, expiresAt: reservationExpiresAt!, serverNow: now,
                     receivedUptime: leaseUptime ?? ProcessInfo.processInfo.systemUptime, uncertainty: 0)
        if suspendReply { await suspendReservationResponse() }
        return lease
    }

    private func suspendReservationResponse() async {
        await withCheckedContinuation { continuation in
            reservationContinuation = continuation
            reservationObserver?.resume(); reservationObserver = nil
        }
    }

    func releaseArchive(id: UUID, fence: UUID, account: String) async throws {
        if suspendNextRelease {
            suspendNextRelease = false
            await withCheckedContinuation { continuation in
                releaseContinuation = continuation
                releaseObserver?.resume(); releaseObserver = nil
            }
        }
        guard !failRelease else { throw SharedFocusError.unavailable }
        if reservation == id, reservationFence == fence {
            reservation = nil
            reservationFence = nil
            reservationExpiresAt = nil
        }
    }
    private func receipt() -> SharedFocusCloudStore.Receipt {
        .init(state: current, serverNow: now, receivedUptime: ProcessInfo.processInfo.systemUptime,
              uncertainty: 0, archiveReservationActive: reservation != nil)
    }
    func fetch(account: String, resampleClock: Bool) async throws -> SharedFocusCloudStore.Receipt {
        fetchCount += 1
        if let waiter = nextFetchObserver, fetchCount > waiter.after {
            nextFetchObserver = nil
            waiter.continuation.resume()
        }
        if let nextFetchError {
            self.nextFetchError = nil
            throw nextFetchError
        }
        if suspendNextFetch {
            suspendNextFetch = false
            await withCheckedContinuation { continuation in
                fetchContinuation = continuation; fetching = true
                fetchObserver?.resume(); fetchObserver = nil
            }
        }
        return receipt()
    }
    func start(id: UUID, device: String, title: String, minutes: Int, commandID: UUID,
               expected: SharedFocusState?, detail: WorkspaceArchive.Detail?,
               organization: SessionOrganizationSnapshot?, plan: SharedFocusPlan?, prepared: Bool, account: String) throws -> SharedFocusCloudStore.Receipt {
        guard reservation == nil else { throw SharedFocusError.conflict }
        if current?.id == id, current?.acceptedCommandIDs.contains(commandID) == true { return receipt() }
        guard expected == current, current?.terminal != false else { throw SharedFocusError.conflict }
        current = try .start(id: id, originID: UUID(), device: device, title: title, minutes: minutes,
                             commandID: commandID, serverNow: now, detail: detail, organization: organization,
                             plan: plan, prepared: prepared, previous: current)
        return receipt()
    }
    func send(_ command: SharedFocusCommand, account: String) throws -> SharedFocusCloudStore.Receipt {
        sentCommands.append((command.id, account))
        if let nextSendError {
            self.nextSendError = nil
            throw nextSendError
        }
        guard let state = current else { throw SharedFocusError.staleSession }
        if state.id != command.sessionID,
           let finished = receipts.first(where: { $0.id == command.sessionID && $0.acceptedCommandIDs.contains(command.id) }) {
            return .init(state: finished, serverNow: now, receivedUptime: ProcessInfo.processInfo.systemUptime,
                         uncertainty: 0, historical: true)
        }
        current = try state.applying(command, serverNow: now)
        if let current, current.terminal, !receipts.contains(where: { $0.id == current.id }) { receipts.append(current) }
        if loseNextReply { loseNextReply = false; throw SharedFocusError.unavailable }
        return receipt()
    }
    func changes(account: String, since token: CKServerChangeToken?) async throws -> (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool) {
        changesCount += 1
        if let observer = nextChangesObserver, changesCount > observer.after {
            nextChangesObserver = nil
            observer.continuation.resume()
        }
        if suspendedChanges > 0 {
            suspendedChanges -= 1
            await withCheckedContinuation { continuation in
                changesContinuations.append(continuation)
            }
        }
        if let persistentChangesError { throw persistentChangesError }
        if let nextChangesError {
            self.nextChangesError = nil
            throw nextChangesError
        }
        return (changeResults ?? receipts, nil, false)
    }
}

@MainActor struct SharedFocusControllerTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: Schema(PomodoroSchemaV3.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    @Test func legacyJournalDecodesWithoutRetryFields() throws {
        let legacy = Data(#"{"enabled":true}"#.utf8)
        let journal = try JSONDecoder().decode(SharedFocusController.Journal.self, from: legacy)
        #expect(journal.enabled)
        #expect(journal.retryFailureCount == nil)
        #expect(journal.serverRetryDeadlineUptime == nil)
        #expect(journal.automaticRetryPaused == nil)
        #expect(journal.containerIdentifier == nil)
    }

    @Test func transientRetrySurvivesJournalRestartAndUptimeReset() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        var fakeUptime: TimeInterval = 10_000
        let first = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0.5 })
        first.setEnabled(true)
        await first.synchronize()
        await transport.failNextFetch(CKError(.networkUnavailable))
        await first.remoteDataChanged()
        #expect(await transport.fetchCount == 2)

        fakeUptime = 5
        let reopened = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0.5 })
        await reopened.remoteDataChanged()
        #expect(await transport.fetchCount == 2)
        fakeUptime += 59.99
        await reopened.remoteDataChanged()
        #expect(await transport.fetchCount == 2)
        fakeUptime += 0.02
        await reopened.remoteDataChanged()
        #expect(await transport.fetchCount == 3)
        let journal = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(journal.retryFailureCount == 0)
    }

    @Test func retryAfterSurvivesJournalRestartAndRemainsServerMinimum() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let retrySeconds: TimeInterval = 500
        await transport.failNextFetch(CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: retrySeconds]))
        var fakeUptime: TimeInterval = 10_000
        let first = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0 })
        first.setEnabled(true)
        await first.synchronize()
        #expect(await transport.fetchCount == 1)

        fakeUptime = 10
        let reopened = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0 })
        await reopened.remoteDataChanged()
        await reopened.synchronize()
        #expect(await transport.fetchCount == 1)
        fakeUptime += retrySeconds - 0.01
        await reopened.synchronize()
        #expect(await transport.fetchCount == 1)
        fakeUptime += 0.02
        await reopened.synchronize()
        #expect(await transport.fetchCount == 2)
    }

    @Test func retryAfterSurvivesSharedFocusOptOutAndReactivation() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let retrySeconds: TimeInterval = 90
        await transport.failNextFetch(CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: retrySeconds]))
        var fakeUptime: TimeInterval = 1_000
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0.5 })
        controller.setEnabled(true)
        await controller.synchronize()
        #expect(await transport.fetchCount == 1)

        controller.suspendForCloudOptOut()
        let suspendedJournal = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(suspendedJournal.serverRetryDeadlineUptime == 1_000 + retrySeconds)
        defaults.removeObject(forKey: "unifiedCloudReactivationRequired.v1")
        controller.setEnabled(true)
        await controller.synchronize()
        #expect(await transport.fetchCount == 1)

        fakeUptime += retrySeconds + 0.01
        await controller.synchronize()
        #expect(await transport.fetchCount == 2)
    }

    @Test func cloudOptOutReleasesSharedAuthorityAndKeepsLocalFocusUsable() async throws {
        let suite = "SharedFocusOptOutLocal.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let timer = TimerSessionModel(defaults: defaults)
        let controller = SharedFocusController(timer: timer, context: storage.mainContext,
            defaults: defaults, transport: SharedFocusTestTransport(), storageURL: url,
            automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        #expect(controller.canStartFocus)

        controller.suspendForCloudOptOut()

        #expect(!controller.enabled)
        #expect(!defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        #expect(!timer.hasSharedAuthority)
        #expect(timer.startOrPause(focusMinutes: 25, breakMinutes: 5,
                                   taskTitle: "Local après opt-out", calendarIdentifier: "") != nil)
    }

    @Test func containerChangeFencesRetainedSharedCommand() async throws {
        let suite = "SharedFocusContainerFence.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let originalTransport = SharedFocusTestTransport(containerIdentifier: "iCloud.original")
        let original = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: originalTransport,
            storageURL: url, automaticallyPolls: false)
        original.setEnabled(true)
        await original.synchronize()
        let commandID = UUID()
        try original.start(id: UUID(), title: "Retenue", minutes: 25, detail: nil,
                           organization: nil, commandID: commandID)

        let changedTransport = SharedFocusTestTransport(containerIdentifier: "iCloud.changed")
        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: changedTransport,
            storageURL: url, automaticallyPolls: false)
        await restored.resumeOnOriginalAccount()

        #expect(restored.requiresOriginalAccountReactivation)
        #expect(!restored.canVerifyOriginalAccountReactivation)
        #expect(restored.hasPendingCommand)
        #expect(defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        #expect(await changedTransport.sentCommandCount(id: commandID, account: "account") == 0)
    }

    @Test func remoteArchiveReservationBlocksStartWithoutSavingTaskAttributionUntilReleased() async throws {
        let suite = "SharedFocusStartPreflight.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let timer = TimerSessionModel(defaults: defaults)
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: timer, context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url,
            automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        #expect(controller.canStartFocus)
        let reservationID = UUID()
        let lease = try await transport.reserveArchive(id: reservationID, account: "account")
        await controller.synchronize()
        #expect(controller.archiveReservationActive)
        #expect(!controller.canStartFocus)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults,
            publishesSurfaces: false, sharedFocusController: controller)
        let task = FocusTask(title: "À conserver")
        storage.mainContext.insert(task)
        try storage.mainContext.save()

        #expect(throws: SharedFocusError.unavailable) {
            try coordinator.startFocus(attribution: .task(task.id), fallbackTitle: task.title,
                                       in: storage.mainContext)
        }
        #expect(throws: SharedFocusError.unavailable) {
            try controller.start(id: UUID(), title: task.title, minutes: 25, detail: nil,
                                 organization: nil, commandID: UUID())
        }
        #expect(!controller.hasPendingCommand)
        #expect(try storage.mainContext.fetchCount(FetchDescriptor<SessionOrganization>()) == 0)
        #expect(try storage.mainContext.fetchCount(FetchDescriptor<SessionDetail>()) == 0)
        try await transport.releaseArchive(id: reservationID, fence: lease.fence, account: "account")
        await controller.synchronize()
        #expect(!controller.archiveReservationActive)
        #expect(controller.canStartFocus)
    }

    @Test func transientRetriesContinuePastFormerLimitAfterRelaunch() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        var fakeUptime: TimeInterval = 10_000
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0.5 })
        controller.setEnabled(true)
        await controller.synchronize()
        for failure in 1...10 {
            await transport.failNextFetch(CKError(.networkUnavailable))
            await controller.remoteDataChanged()
            if failure < 10 { fakeUptime += 300 }
        }
        let failedFetchCount = await transport.fetchCount
        let failed = try JSONDecoder().decode(SharedFocusController.Journal.self,
            from: Data(contentsOf: url))
        let deadline = try #require(failed.retryDeadlineUptime)
        #expect(failed.retryFailureCount == 10)
        #expect(failed.automaticRetryPaused == false)
        #expect(controller.blockingMessage == nil)
        let reopened = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0.5 })
        fakeUptime = deadline - 0.01
        await reopened.remoteDataChanged()
        #expect(await transport.fetchCount == failedFetchCount)
        fakeUptime = deadline + 0.01
        await reopened.remoteDataChanged()
        #expect(await transport.fetchCount == failedFetchCount + 1)
        let recovered = try JSONDecoder().decode(SharedFocusController.Journal.self,
            from: Data(contentsOf: url))
        #expect(recovered.retryFailureCount == 0)
        #expect(recovered.automaticRetryPaused == false)
    }

    @Test func permanentReadFailureStopsPollingButOffersManualRetry() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let permanentErrorMessage = String(localized: String.LocalizationValue(
            "Erreur permanente de synchronisation. Vérifie le compte, les droits ou la configuration avant de relancer ; les données locales et commandes en attente sont conservées."),
            bundle: Bundle.aevoraLocalized(for: .current), locale: .current)
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await transport.failNextFetch(CKError(.permissionFailure))
        await controller.synchronize()
        #expect(controller.automaticRetryPaused)
        #expect(controller.canManuallyRetry)
        #expect(controller.blockingMessage?.contains(permanentErrorMessage) == true)
        await controller.remoteDataChanged()
        #expect(await transport.fetchCount == 1)
    }

    @Test func relaunchResumesLegacyHistoryRetryOnlyWhenServerDeadlineProvesItWasTransient() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        var oldTransient = SharedFocusController.Journal()
        oldTransient.historyRetryFailureCount = 8
        oldTransient.historyRetryPaused = true
        oldTransient.historyRetryObservedUptime = 10_000
        oldTransient.historyRetryDeadlineUptime = 10_500
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(oldTransient).write(to: url, options: .atomic)

        let transient = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: SharedFocusTestTransport(),
            storageURL: url, automaticallyPolls: false, uptime: { 10_100 })
        let resumed = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(resumed.historyRetryPaused == false)
        #expect(resumed.historyRetryDeadlineUptime == 10_500)
        _ = transient

        var oldPermanent = SharedFocusController.Journal()
        oldPermanent.historyRetryFailureCount = 8
        oldPermanent.historyRetryPaused = true
        try JSONEncoder().encode(oldPermanent).write(to: url, options: .atomic)
        let permanent = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: SharedFocusTestTransport(),
            storageURL: url, automaticallyPolls: false, uptime: { 10_100 })
        let stillPaused = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(stillPaused.historyRetryPaused == true)
        _ = permanent
    }

    @Test func automaticPollingSlowsAtRestAndBacksOffOnFailures() {
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: true, rejectedCommand: false,
            consecutiveFailures: 0, retryAfter: nil) == 2)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: false, hasActiveSession: true, rejectedCommand: false,
            consecutiveFailures: 0, retryAfter: nil) == 15)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: false, hasActiveSession: false, rejectedCommand: false,
            consecutiveFailures: 0, retryAfter: nil) == 60)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: false, hasActiveSession: false, hasArchiveReservation: true,
            rejectedCommand: false, consecutiveFailures: 0, retryAfter: nil) == 2)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: false, rejectedCommand: false,
            consecutiveFailures: 3, retryAfter: nil) == 16)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: false, rejectedCommand: false,
            consecutiveFailures: 8, retryAfter: nil) == 256)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: false, rejectedCommand: false,
            consecutiveFailures: 8, retryAfter: 500) == 500)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: false, rejectedCommand: true,
            consecutiveFailures: 0, retryAfter: nil) == 60)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: false, hasActiveSession: false, hasVisibleFocus: true,
            rejectedCommand: false, consecutiveFailures: 0, retryAfter: nil) == 5)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: false, hasActiveSession: true, hasVisibleFocus: true,
            rejectedCommand: false, consecutiveFailures: 0, retryAfter: nil) == 5)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: true, hasVisibleFocus: true,
            rejectedCommand: false, consecutiveFailures: 0, retryAfter: nil) == 2)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: false, hasActiveSession: false, hasVisibleFocus: true,
            rejectedCommand: false, consecutiveFailures: 0, retryAfter: 500) == 500)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: false, rejectedCommand: false,
            consecutiveFailures: -4, retryAfter: nil) == 2)
        #expect(SharedFocusController.automaticRetryWakeDelay(
            localBackoff: 2, transientDeadline: nil, serverDeadline: 510, now: 10) == 300)
        #expect(SharedFocusController.automaticRetryWakeDelay(
            localBackoff: 2, transientDeadline: nil, serverDeadline: 510, now: 310) == 200)
        #expect(SharedFocusController.automaticRetryWakeDelay(
            localBackoff: 60, transientDeadline: nil, serverDeadline: nil,
            historyDeadline: 105, now: 100) == 5)
        #expect(SharedFocusController.automaticRetryWakeDelay(
            localBackoff: 500, transientDeadline: nil, serverDeadline: nil, now: 10) == 300)
    }

    @Test func networkWakeRequiresOfflineToOnlineTransition() {
        #expect(!CloudReachabilityMonitor.isReconnect(previouslySatisfied: nil, currentlySatisfied: true))
        #expect(!CloudReachabilityMonitor.isReconnect(previouslySatisfied: true, currentlySatisfied: true))
        #expect(!CloudReachabilityMonitor.isReconnect(previouslySatisfied: true, currentlySatisfied: false))
        #expect(CloudReachabilityMonitor.isReconnect(previouslySatisfied: false, currentlySatisfied: true))
    }

    @Test func pollingFollowsForegroundFocusSceneLifecycle() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: true)
        controller.setEnabled(true)
        try await Task.sleep(for: .milliseconds(50))
        #expect(await transport.fetchCount == 0)

        let sceneID = UUID()
        controller.updateScenePresence(sceneID: sceneID, isActive: true, focusVisible: true)
        await transport.waitForFetch(after: 0)
        #expect(await transport.fetchCount == 1)
        controller.updateScenePresence(sceneID: sceneID, isActive: false, focusVisible: false)
        try await Task.sleep(for: .milliseconds(50))
        #expect(await transport.fetchCount == 1)
    }

    @Test func cancelledHistoryTaskCannotClearReactivatedHistorySlot() async throws {
        let suite = "SharedFocusHistoryGeneration.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }

        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        await transport.suspendNextChanges(count: 2)
        controller.setEnabled(true)

        let firstSync = Task { await controller.synchronize() }
        await transport.waitForChanges(after: 0)
        await firstSync.value

        controller.setEnabled(false)
        controller.setEnabled(true)
        let startedAt = Date(timeIntervalSince1970: 100_000)
        let finished = SharedFocusState(id: UUID(), originID: UUID(), originDevice: "Mac",
            title: "Historique", startedAt: startedAt, phase: .completed, remainingSeconds: 0,
            accumulatedSeconds: 60, completedAt: startedAt.addingTimeInterval(60))
        await transport.setChanges([finished])

        let secondSync = Task { await controller.synchronize() }
        await transport.waitForChanges(after: 1)
        await transport.resumeNextChanges() // Release the cancelled task first.
        for _ in 0..<4 { await Task.yield() }

        // A still-running new history task owns the slot. A stale completion must not
        // make this synchronization start a third history request.
        await controller.synchronize()
        #expect(await transport.changesCount == 2)

        await transport.resumeNextChanges()
        await secondSync.value
        for _ in 0..<4 { await Task.yield() }
        let sessions = try storage.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(sessions.count == 1)
        #expect(sessions.first?.sessionID == finished.id)
    }

    @Test func historyFeedTransientFailurePersistsBackoffAndResumes() async throws {
        let suite = "SharedFocusHistoryRetry.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }

        let storage = try container()
        let transport = SharedFocusTestTransport()
        await transport.failNextChanges(CKError(.networkUnavailable))
        var fakeUptime: TimeInterval = 10_000
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0 })
        controller.setEnabled(true)
        await controller.synchronize()
        await transport.waitForChanges(after: 0)
        for _ in 0..<32 {
            if controller.historyFailureMessage != nil { break }
            await Task.yield()
        }

        let failure = try #require(controller.historyFailureMessage)
        #expect(!failure.isEmpty)
        let persisted = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(persisted.historyRetryFailureCount == 1)
        let deadline = try #require(persisted.historyRetryDeadlineUptime)

        // A newly constructed controller restores both the warning and its backoff.
        let reopened = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0 })
        #expect(reopened.historyFailureMessage == failure)
        fakeUptime = deadline + 1
        await reopened.remoteDataChanged()
        await transport.waitForChanges(after: 1)
        for _ in 0..<32 {
            if reopened.historyFailureMessage == nil { break }
            await Task.yield()
        }
        #expect(await transport.changesCount == 2)
        #expect(reopened.historyFailureMessage == nil)
        let recovered = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(recovered.historyRetryFailureCount == nil)
        #expect(recovered.historyRetryPaused != true)
    }

    @Test func historyRetriesPastFormerLimitAndHonorServerRetryAfter() async throws {
        let suite = "SharedFocusHistoryRetryAfter.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }

        let storage = try container()
        let transport = SharedFocusTestTransport()
        var fakeUptime: TimeInterval = 20_000
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0 })
        controller.setEnabled(true)

        for attempt in 1...10 {
            if attempt > 1 {
                let previous = try JSONDecoder().decode(SharedFocusController.Journal.self,
                    from: Data(contentsOf: url))
                fakeUptime = try #require(previous.historyRetryDeadlineUptime) + 1
                for _ in 0..<128 {
                    if controller.canManuallyRetryHistory { break }
                    await Task.yield()
                }
                #expect(controller.canManuallyRetryHistory)
            }
            let error: CKError
            if attempt == 10 {
                error = CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: 500.0])
            } else {
                error = CKError(.networkUnavailable)
            }
            await transport.failNextChanges(error)
            await controller.synchronize()
            await transport.waitForChanges(after: attempt - 1)
            for _ in 0..<128 {
                let current = try JSONDecoder().decode(SharedFocusController.Journal.self,
                    from: Data(contentsOf: url))
                if current.historyRetryFailureCount == attempt { break }
                await Task.yield()
            }
            let current = try JSONDecoder().decode(SharedFocusController.Journal.self,
                from: Data(contentsOf: url))
            #expect(current.historyRetryFailureCount == attempt)
            if attempt < 10 {
                #expect(!controller.canManuallyRetryHistory)
            }
        }

        let exhausted = try JSONDecoder().decode(SharedFocusController.Journal.self,
            from: Data(contentsOf: url))
        let deadline = try #require(exhausted.historyRetryDeadlineUptime)
        #expect(exhausted.historyRetryPaused == false)
        #expect(deadline - fakeUptime == 500)
        let reopened = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0 })
        #expect(reopened.historyFailureMessage == controller.historyFailureMessage)
        #expect(!reopened.canManuallyRetryHistory)
        await reopened.remoteDataChanged()
        #expect(await transport.changesCount == 10)
        fakeUptime = deadline - 0.01
        #expect(!reopened.canManuallyRetryHistory)
        fakeUptime = deadline + 0.01
        #expect(reopened.canManuallyRetryHistory)
    }

    @Test func malformedHistoryFeedPausesWithoutBlockingFocusAndCanBeRetried() async throws {
        let suite = "SharedFocusHistoryPermanent.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }

        let storage = try container()
        let transport = SharedFocusTestTransport()
        await transport.setPersistentChangesError(SharedFocusError.invalid)
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        await transport.waitForChanges(after: 0)
        for _ in 0..<32 {
            if controller.historyFailureMessage != nil { break }
            await Task.yield()
        }

        #expect(controller.historyFailureMessage != nil)
        #expect(controller.canManuallyRetry)
        #expect(controller.canStartFocus)
        let persisted = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(persisted.historyRetryPaused == true)
        await controller.remoteDataChanged()
        #expect(await transport.changesCount == 1) // The permanent page is not hammered by polling.

        await transport.setPersistentChangesError(nil)
        await controller.retryHistory()
        await transport.waitForChanges(after: 1)
        for _ in 0..<32 {
            if controller.historyFailureMessage == nil { break }
            await Task.yield()
        }
        #expect(controller.historyFailureMessage == nil)
        #expect(await transport.changesCount == 2)
        #expect(controller.canStartFocus)
    }

    @Test func expiredHistoryTokenTriggersOneResetAndRetry() async throws {
        let suite = "SharedFocusHistoryCursorReset.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }

        let storage = try container()
        let transport = SharedFocusTestTransport()
        await transport.failNextChanges(CKError(.changeTokenExpired))
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        await transport.waitForChanges(after: 0)
        await transport.waitForChanges(after: 1)
        for _ in 0..<32 { await Task.yield() }

        #expect(await transport.changesCount == 2)
        #expect(controller.historyFailureMessage == nil)
    }

    @Test func failedHistoryCursorResetSurfacesRecoveryWithoutBlockingFocus() async throws {
        let suite = "SharedFocusHistoryCursorWrite.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: url.deletingLastPathComponent())
        }

        let storage = try container()
        let transport = SharedFocusTestTransport()
        await transport.failNextChanges(CKError(.changeTokenExpired))
        await transport.suspendNextChanges()
        var failCursorReset = false
        let writer: (URL, Data) throws -> Void = { destination, data in
            let candidate = try JSONDecoder().decode(SharedFocusController.Journal.self, from: data)
            if failCursorReset && candidate.changeToken == nil && candidate.historyFailureMessage == nil {
                throw CocoaError(.fileWriteNoPermission)
            }
            try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true)
            try data.write(to: destination, options: .atomic)
        }
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, journalWriter: writer)
        controller.setEnabled(true)
        let synchronization = Task { await controller.synchronize() }
        await transport.waitForChanges(after: 0)
        failCursorReset = true
        await transport.resumeNextChanges()
        await synchronization.value
        for _ in 0..<32 {
            if controller.historyFailureMessage != nil { break }
            await Task.yield()
        }

        let expectedRecoveryMessage = String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez.")
        #expect(controller.historyFailureMessage == expectedRecoveryMessage)
        #expect(controller.canStartFocus)
        let persisted = try JSONDecoder().decode(SharedFocusController.Journal.self, from: Data(contentsOf: url))
        #expect(persisted.historyFailureMessage == expectedRecoveryMessage)
        #expect(await transport.changesCount == 1)
    }

    @Test func serverRetryAfterCannotBeShortenedByJitterOrAnotherTrigger() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let retrySeconds: TimeInterval = 500
        await transport.failNextFetch(CKError(.serviceUnavailable, userInfo: [CKErrorRetryAfterKey: retrySeconds]))
        var fakeUptime: TimeInterval = 1_000
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime })
        controller.setEnabled(true)
        await controller.synchronize()
        #expect(await transport.fetchCount == 1)

        // A notification or another automatic/manual trigger must retain the user's intent without retrying early.
        await controller.remoteDataChanged()
        await controller.synchronize()
        #expect(await transport.fetchCount == 1)
        #expect(SharedFocusController.automaticPollingIntervalSeconds(
            hasPendingCommand: true, hasActiveSession: true, rejectedCommand: false,
            consecutiveFailures: 0, retryAfter: retrySeconds) == retrySeconds)

        fakeUptime += retrySeconds - 0.01
        await controller.synchronize()
        #expect(await transport.fetchCount == 1)
        fakeUptime += 0.02
        await controller.synchronize()
        #expect(await transport.fetchCount == 2)
    }

    @Test func manualRetryWaitsForServerRetryAfterWithPendingCommand() async throws {
        let suite = "SharedFocusManualRetryAfter.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let retrySeconds: TimeInterval = 90
        var fakeUptime: TimeInterval = 10_000
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime }, retryJitter: { 0.5 })
        controller.setEnabled(true)
        await controller.synchronize()

        let sessionID = UUID()
        try controller.start(id: sessionID, title: "Focus", minutes: 25, detail: nil,
            organization: nil, commandID: UUID())
        await controller.synchronize()
        let commandID = UUID()
        try controller.enqueue(.pause, id: commandID)
        await transport.failNextSend(CKError(.serviceUnavailable,
            userInfo: [CKErrorRetryAfterKey: retrySeconds]))
        await controller.synchronize()

        #expect(controller.hasPendingCommand)
        #expect(!controller.canManuallyRetry)
        #expect(await transport.sentCommandCount(id: commandID, account: "account") == 1)

        fakeUptime += retrySeconds - 0.01
        #expect(!controller.canManuallyRetry)
        fakeUptime += 0.02
        #expect(controller.canManuallyRetry)
        #expect(controller.hasPendingCommand)
        #expect(await transport.sentCommandCount(id: commandID, account: "account") == 1)
    }

    @Test func commandQueuedDuringFetchSurvivesReadAndRestart() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        await transport.suspendFetch()
        let read = Task { await controller.synchronize() }
        await transport.waitForFetch()
        let id = UUID()
        try controller.start(id: id, title: "Queued", minutes: 25, detail: nil, organization: nil, commandID: UUID())
        await transport.resumeFetch()
        await read.value
        #expect(controller.pending)
        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        #expect(restored.pending)
        await restored.synchronize()
        #expect(!restored.pending)
        #expect(restored.state?.id == id)
        restored.suspendForAccountChange()
        restored.activateUnifiedIfIdle()
        #expect(defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        #expect(restored.checkedAt == nil)
    }

    @Test func retiredProjectionConsentNeverEnablesSharedAuthority() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        defaults.set(true, forKey: "activeSessionSharingEnabled.v1")
        let storage = try container()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: SharedFocusTestTransport(),
            storageURL: url, automaticallyPolls: false)
        #expect(!controller.enabled)
        #expect(defaults.bool(forKey: "activeSessionSharingEnabled.v1"))
        controller.setEnabled(false)
        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: SharedFocusTestTransport(),
            storageURL: url, automaticallyPolls: false)
        #expect(!restored.enabled)
    }

    @Test func archiveAndRemoteStartAreMutuallyExclusiveAcrossLostReleaseAndRestart() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let transport = SharedFocusTestTransport()
        let storage = try container()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        await transport.setReleaseFailure(true)
        var writes = 0
        try await controller.withArchiveReservation { writes += 1 }
        #expect(controller.pending)
        await #expect(throws: SharedFocusError.conflict) {
            _ = try await transport.start(id: UUID(), device: "iPhone", title: "Work", minutes: 25,
                commandID: UUID(), expected: nil, detail: nil, organization: nil, plan: nil,
                prepared: false, account: "account")
        }
        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        await transport.setReleaseFailure(false)
        await restored.synchronize()
        #expect(!restored.pending)
        #expect(writes == 1)
        _ = try await transport.start(id: UUID(), device: "iPhone", title: "Work", minutes: 25,
            commandID: UUID(), expected: nil, detail: nil, organization: nil, plan: nil,
            prepared: false, account: "account")
        await #expect(throws: SharedFocusError.notApplicable) {
            try await restored.withArchiveReservation { writes += 1 }
        }
        #expect(writes == 1)
    }

    @Test func expiredArchiveReservationCanBeFencedFromItsPreviousOwner() async throws {
        let transport = SharedFocusTestTransport()
        let oldOwnerReservation = UUID()
        let oldFence = try await transport.reserveArchive(id: oldOwnerReservation, account: "account").fence

        await transport.elapse(SharedFocusCloudStore.ArchiveReservation.leaseDuration + 1)
        let recoveredReservation = UUID()
        let recoveredFence = try await transport.reserveArchive(id: recoveredReservation, account: "account").fence
        #expect(recoveredFence != oldFence)

        try await transport.releaseArchive(id: oldOwnerReservation, fence: oldFence, account: "account")
        #expect(await transport.reservation == recoveredReservation)
        await #expect(throws: SharedFocusError.conflict) {
            _ = try await transport.reserveArchive(id: UUID(), account: "account")
        }

        try await transport.releaseArchive(id: recoveredReservation, fence: recoveredFence, account: "account")
        #expect(await transport.reservation == nil)
    }

    @Test func sameReservationIdentityGetsNewFenceAfterLeaseExpires() async throws {
        let transport = SharedFocusTestTransport()
        let id = UUID()
        let first = try await transport.reserveArchive(id: id, account: "account")
        let replay = try await transport.reserveArchive(id: id, account: "account")
        #expect(replay.fence == first.fence)

        await transport.elapse(SharedFocusCloudStore.ArchiveReservation.leaseDuration + 1)
        let renewed = try await transport.reserveArchive(id: id, account: "account")
        #expect(renewed.fence != first.fence)
        try await transport.releaseArchive(id: id, fence: first.fence, account: "account")
        #expect(await transport.reservationFence == renewed.fence)
        try await transport.releaseArchive(id: id, fence: renewed.fence, account: "account")
        #expect(await transport.reservation == nil)
    }

    @Test func invalidationDuringArchiveReservationTriggersImmediateFollowUpFetch() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()

        await transport.suspendReservation()
        let transaction = Task { try await controller.withArchiveReservation { } }
        await transport.waitForReservation()
        await controller.remoteDataChanged()
        await transport.resumeReservation()
        try await transaction.value
        let fetchCount = await transport.fetchCount
        await transport.waitForFetch(after: fetchCount)
        #expect(await transport.fetchCount == fetchCount + 1)
    }

    @Test func invalidationDuringArchiveReleaseTriggersImmediateFollowUpFetch() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()

        let fetchCount = await transport.fetchCount
        await transport.suspendRelease()
        let transaction = Task { try await controller.withArchiveReservation { } }
        await transport.waitForRelease()
        await controller.remoteDataChanged()
        await transport.resumeRelease()
        try await transaction.value
        await transport.waitForFetch(after: fetchCount)
        #expect(await transport.fetchCount == fetchCount + 1)
    }

    @Test func expiredAcquisitionReplyCannotRunLocalMutation() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        var fakeUptime: TimeInterval = 5_000
        await transport.setLeaseUptime(fakeUptime)
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false, uptime: { fakeUptime })
        controller.setEnabled(true)
        await controller.synchronize()

        await transport.suspendReservation()
        var writes = 0
        let transaction = Task { try await controller.withArchiveReservation { writes += 1 } }
        await transport.waitForReservation()
        await transport.elapse(SharedFocusCloudStore.ArchiveReservation.leaseDuration + 1)
        fakeUptime += SharedFocusCloudStore.ArchiveReservation.leaseDuration + 1
        await transport.resumeReservation()
        await #expect(throws: SharedFocusError.conflict) { try await transaction.value }
        #expect(writes == 0)
    }

    @Test func concurrentArchiveRecoveryHasOneWinner() async throws {
        let transport = SharedFocusTestTransport()
        _ = try await transport.reserveArchive(id: UUID(), account: "account")
        await transport.elapse(SharedFocusCloudStore.ArchiveReservation.leaseDuration + 1)

        func acquire(_ id: UUID) async -> (UUID, UUID?, SharedFocusError?) {
            do { return (id, try await transport.reserveArchive(id: id, account: "account").fence, nil) }
            catch let error as SharedFocusError { return (id, nil, error) }
            catch { return (id, nil, .unavailable) }
        }
        let firstID = UUID(), secondID = UUID()
        async let first = acquire(firstID)
        async let second = acquire(secondID)
        let outcomes = await [first, second]
        let winners = outcomes.filter { $0.1 != nil }
        let losers = outcomes.filter { $0.1 == nil }
        #expect(winners.count == 1)
        #expect(losers.count == 1)
        #expect(losers.first?.2 == .conflict)
        if let winner = winners.first, let fence = winner.1 {
            #expect(await transport.reservation == winner.0)
            try await transport.releaseArchive(id: winner.0, fence: fence, account: "account")
        }
    }

    @Test func lostArchiveReservationReplyRestartsAndReleasesWithoutReplayingMutation() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let transport = SharedFocusTestTransport()
        let storage = try container()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        await transport.loseReservationReply()
        var writes = 0
        await #expect(throws: SharedFocusError.unavailable) {
            try await controller.withArchiveReservation { writes += 1 }
        }
        #expect(controller.pending)
        #expect(!controller.hasPendingCommand)
        #expect(writes == 0)

        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        await restored.synchronize()
        #expect(!restored.pending)
        #expect(await transport.reservation == nil)
        #expect(writes == 0)
    }

    @Test func invalidationDuringRestoredReservationReleaseTriggersImmediateFollowUpFetch() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let transport = SharedFocusTestTransport()
        let storage = try container()
        let original = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        original.setEnabled(true)
        await original.synchronize()

        await transport.loseReservationReply()
        await #expect(throws: SharedFocusError.unavailable) {
            try await original.withArchiveReservation { }
        }
        #expect(original.pending)
        #expect(!original.hasPendingCommand)
        let initialFetchCount = await transport.fetchCount

        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults),
            context: storage.mainContext, defaults: defaults, transport: transport,
            storageURL: url, automaticallyPolls: false)
        await transport.suspendRelease()
        let recovery = Task { await restored.synchronize() }
        await transport.waitForRelease()
        await restored.remoteDataChanged()
        await transport.resumeRelease()
        await recovery.value
        await transport.waitForFetch(after: initialFetchCount + 1)
        #expect(await transport.fetchCount == initialFetchCount + 2)
        #expect(!restored.pending)
    }

    @Test func archiveLeaseUsesConservativeServerClockUncertaintyAndLegacyDate() throws {
        let state = SharedFocusState(id: UUID(), originID: UUID(), originDevice: "Mac", title: "Aevora",
            startedAt: Date(timeIntervalSince1970: 0), phase: .abandoned, remainingSeconds: 0,
            completedAt: Date(timeIntervalSince1970: 0))
        let reservation = SharedFocusCloudStore.ArchiveReservation(
            archiveReservation: UUID(), ownerID: UUID(), fence: UUID(),
            expiresAt: Date(timeIntervalSince1970: 600), state: state)

        #expect(!reservation.isExpired(serverNow: Date(timeIntervalSince1970: 650), uncertainty: 100, recordModifiedAt: nil))
        #expect(reservation.isExpired(serverNow: Date(timeIntervalSince1970: 701), uncertainty: 100, recordModifiedAt: nil))
        let legacyPayload = try JSONSerialization.data(withJSONObject: [
            "archiveReservation": UUID().uuidString,
            "state": try JSONSerialization.jsonObject(with: JSONEncoder().encode(state))
        ])
        let legacyReservation = try JSONDecoder().decode(SharedFocusCloudStore.ArchiveReservation.self, from: legacyPayload)
        #expect(!legacyReservation.isExpired(serverNow: Date(timeIntervalSince1970: 1_199), uncertainty: 200,
                                             recordModifiedAt: Date(timeIntervalSince1970: 500)))
        #expect(legacyReservation.isExpired(serverNow: Date(timeIntervalSince1970: 1_301), uncertainty: 200,
                                            recordModifiedAt: Date(timeIntervalSince1970: 500)))
    }

    @Test func v3CutoverSealRemainsReadableAndUnexpiredToV2Clients() throws {
        let epoch = Date(timeIntervalSince1970: 0)
        let state = SharedFocusState(id: UUID(), originID: UUID(), originDevice: "Mac", title: "Aevora",
            startedAt: epoch, phase: .abandoned, remainingSeconds: 0, completedAt: epoch)
        let reservation = SharedFocusCloudStore.ArchiveReservation(
            archiveReservation: UUID(), ownerID: UUID(), fence: UUID(),
            expiresAt: Date.now.addingTimeInterval(SharedFocusCloudStore.ArchiveReservation.leaseDuration),
            state: state
        )

        let sealed = try reservation.sealedForV3Cutover()
        let encoded = try JSONEncoder().encode(sealed)
        let decoded = try JSONDecoder().decode(SharedFocusCloudStore.ArchiveReservation.self, from: encoded)

        #expect(decoded.isSupported)
        #expect(decoded.archiveReservation == reservation.archiveReservation)
        #expect(decoded.ownerID == reservation.ownerID)
        #expect(decoded.fence == reservation.fence)
        #expect(decoded.state == state)
        #expect(decoded.expiresAt == .distantFuture)
        #expect(!decoded.isExpired(
            serverNow: Date(timeIntervalSince1970: 4_102_444_800), uncertainty: 60,
            recordModifiedAt: Date(timeIntervalSince1970: 4_102_444_800)
        ))
    }

    @Test func sharedStartPreservesNewerDraftUntilConfirmation() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults), context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        let id = UUID(), activityID = UUID()
        var detail = WorkspaceArchive.Detail(id: id)
        detail.notes = "First draft"; detail.activityID = activityID
        defaults.set(detail.notes, forKey: "focusPreparationNote.v1")
        defaults.set(activityID.uuidString, forKey: "selectedFocusActivityID.v1")
        try controller.start(id: id, title: "Shared", minutes: 25, detail: detail, organization: nil, commandID: UUID())
        #expect(defaults.string(forKey: "focusPreparationNote.v1") == "First draft")
        defaults.set("Newer draft", forKey: "focusPreparationNote.v1")
        await controller.synchronize()
        #expect(defaults.string(forKey: "focusPreparationNote.v1") == "Newer draft")
        #expect(defaults.string(forKey: "selectedFocusActivityID.v1") == nil)
    }

    @Test func sharedNoteRetryAfterLostReplyKeepsOneCommand() async throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults), context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        let id = UUID()
        try controller.start(id: id, title: "Shared", minutes: 25, detail: nil, organization: nil, commandID: UUID())
        await controller.synchronize()
        let state = try #require(controller.state)
        var detail = WorkspaceArchive.Detail(id: id)
        detail.notes = "Offline note"
        try controller.updateDetail(detail, expectedRevision: state.revision)
        await transport.loseReply()
        await controller.synchronize()
        #expect(controller.pending)
        let restarted = SharedFocusController(timer: TimerSessionModel(defaults: defaults), context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url, automaticallyPolls: false)
        await restarted.synchronize()
        #expect(!restarted.pending)
        #expect(restarted.state?.detail?.notes == "Offline note")
        #expect(restarted.state?.revision == state.revision + 1)
    }

    @Test func lostCompletionReplyRestartsAndSavesExactlyOnce() async throws {
        let suite = "shared-focus-test-" + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let directory = FileManager.default.temporaryDirectory.appending(path: suite)
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "journal.json")
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let timer = TimerSessionModel(defaults: defaults)
        let controller = SharedFocusController(timer: timer, context: storage.mainContext, defaults: defaults,
            transport: transport, storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        let id = UUID()
        try controller.start(id: id, title: "Common", minutes: 25, detail: nil, organization: nil, commandID: UUID())
        #expect(controller.pending)
        #expect(timer.state == .ready)
        await controller.synchronize()
        #expect(timer.sessionID == id)
        #expect(timer.state == .focusing)
        await transport.elapse(61)
        await transport.loseReply()
        try controller.enqueue(.finish)
        await controller.synchronize()
        #expect(controller.pending)
        #expect(try storage.mainContext.fetchCount(FetchDescriptor<PomodoroSession>()) == 0)
        let restoredTimer = TimerSessionModel(defaults: defaults)
        let restored = SharedFocusController(timer: restoredTimer, context: storage.mainContext, defaults: defaults,
            transport: transport, storageURL: url, automaticallyPolls: false)
        #expect(restored.pending)
        let successorID = UUID()
        let completed = await transport.current
        _ = try await transport.start(id: successorID, device: "iPad", title: "Next", minutes: 25,
                                      commandID: UUID(), expected: completed, detail: nil, organization: nil,
                                      plan: nil, prepared: false, account: "account")
        await restored.synchronize()
        #expect(restored.state?.id == successorID)
        #expect(restoredTimer.sessionID == successorID)
        await restored.synchronize()
        let sessions = try storage.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(sessions.count == 1)
        #expect(sessions.first?.sessionID == id)
        #expect(sessions.first?.durationMinutes == 2)
        #expect(!restored.pending)
        #expect(restoredTimer.state == .focusing)
    }

    @Test func accountChangeRetainsCommandAndCannotStartLocalTimer() async throws {
        let suite = "shared-focus-test-" + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let timer = TimerSessionModel(defaults: defaults)
        let controller = SharedFocusController(timer: timer, context: storage.mainContext, defaults: defaults,
            transport: transport, storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        try controller.start(id: UUID(), title: "Common", minutes: 10, detail: nil, organization: nil, commandID: UUID())
        await transport.changeAccount()
        await controller.synchronize()
        #expect(controller.pending)
        #expect(controller.message != nil)
        #expect(!controller.canManuallyRetry)
        #expect(controller.requiresOriginalAccountReactivation)
        #expect(controller.checkedAt == nil)
        #expect(defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))
        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults), context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url, automaticallyPolls: false)
        #expect(restored.blockingMessage == controller.blockingMessage)
        #expect(restored.requiresOriginalAccountReactivation)
        #expect(timer.startOrPause(focusMinutes: 10, breakMinutes: 5, taskTitle: "Local", calendarIdentifier: "") == nil)
        #expect(timer.advance(to: .distantFuture, focusMinutes: 10, breakMinutes: 5) == nil)
        #expect(timer.pendingCompletion == nil)
        #expect(try storage.mainContext.fetchCount(FetchDescriptor<PomodoroSession>()) == 0)
    }

    @Test func retainedCommandResumesOnlyAfterExplicitOriginalAccountVerification() async throws {
        let suite = "shared-focus-recovery-" + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        let url = FileManager.default.temporaryDirectory.appending(path: suite + "/journal.json")
        defer { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let storage = try container()
        let transport = SharedFocusTestTransport()
        let controller = SharedFocusController(timer: TimerSessionModel(defaults: defaults), context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url, automaticallyPolls: false)
        controller.setEnabled(true)
        await controller.synchronize()
        let sessionID = UUID()
        try controller.start(id: sessionID, title: "Focus", minutes: 10, detail: nil, organization: nil, commandID: UUID())
        await controller.synchronize()
        #expect(controller.state?.terminal == false)

        let commandID = UUID()
        try controller.enqueue(.pause, id: commandID)
        await transport.changeAccount()
        await controller.synchronize()
        #expect(controller.requiresOriginalAccountReactivation)
        #expect(controller.hasPendingCommand)

        let restored = SharedFocusController(timer: TimerSessionModel(defaults: defaults), context: storage.mainContext,
            defaults: defaults, transport: transport, storageURL: url, automaticallyPolls: false)
        await restored.resumeOnOriginalAccount()
        #expect(restored.requiresOriginalAccountReactivation)
        #expect(restored.canVerifyOriginalAccountReactivation)
        #expect(restored.hasPendingCommand)
        #expect(await transport.sentCommandCount(id: commandID, account: "other") == 0)
        #expect(defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"))

        await transport.setAccount("account")
        await restored.resumeOnOriginalAccount()
        #expect(!restored.requiresOriginalAccountReactivation)
        #expect(!restored.hasPendingCommand)
        #expect(await transport.sentCommandCount(id: commandID, account: "account") == 1)
        #expect(defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") == false)
    }
    @Test func threeDevicesConvergeDespiteStaleCommandsAndLostReply() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let names = ["iPhone", "Mac", "iPad"]
        let suites = names.map { _ in UUID().uuidString }
        let defaults = try suites.map { try #require(UserDefaults(suiteName: $0)) }
        defer {
            for (store, suite) in zip(defaults, suites) { store.removePersistentDomain(forName: suite) }
            try? FileManager.default.removeItem(at: root)
        }
        let transport = SharedFocusTestTransport()
        let stores = try names.map { _ in try container() }
        let timers = defaults.map { TimerSessionModel(defaults: $0) }
        let devices = names.indices.map { index in
            SharedFocusController(timer: timers[index], context: stores[index].mainContext, defaults: defaults[index],
                transport: transport, storageURL: root.appending(path: names[index] + ".json"), automaticallyPolls: false)
        }
        let phone = devices[0], mac = devices[1], pad = devices[2]
        for device in devices { device.setEnabled(true); await device.synchronize() }

        let id = UUID()
        try phone.start(id: id, title: "Shared", minutes: 25, detail: nil, organization: nil, commandID: UUID())
        for device in devices { await device.remoteDataChanged() }
        #expect(timers.allSatisfy { $0.sessionID == id })

        var detail = pad.state?.detail ?? .init(id: id)
        detail.notes = "Shared note"
        try pad.updateDetail(detail, expectedRevision: try #require(pad.state).revision)
        await pad.synchronize()
        await phone.remoteDataChanged()
        await mac.remoteDataChanged()
        #expect(devices.allSatisfy { $0.state?.detail?.notes == "Shared note" })

        await transport.elapse(61)
        try mac.enqueue(.pause)
        await mac.synchronize()
        await pad.remoteDataChanged()
        #expect(timers[2].state == .focusPaused)
        try phone.enqueue(.addFive)
        try pad.enqueue(.setPausedFocusDuration, minutes: 20)
        await pad.synchronize()
        await phone.synchronize()
        #expect(phone.canResolveConflict && phone.pending)
        await phone.resolveConflict()
        #expect(!phone.pending && timers[0].remainingSeconds == 1_200)
        #expect(pad.state?.accumulatedSeconds == 61)

        await transport.elapse(600)
        try pad.enqueue(.resume)
        await pad.synchronize()
        try pad.enqueue(.removeFive)
        await pad.synchronize()
        #expect(pad.state?.remainingSeconds == 900)
        try pad.enqueue(.addFive)
        await pad.synchronize()
        #expect(pad.state?.remainingSeconds == 1_200)

        await transport.elapse(60)
        await mac.synchronize()
        await transport.loseReply()
        try mac.enqueue(.finish)
        await mac.synchronize()
        #expect(mac.pending && timers[1].state == .focusing)
        for device in devices { await device.synchronize(); await device.synchronize() }
        #expect(devices.allSatisfy { !$0.pending })
        #expect(timers.allSatisfy { $0.state == .ready && $0.remainingSeconds == 1_500 })
        for store in stores {
            let history = try store.mainContext.fetch(FetchDescriptor<PomodoroSession>())
            #expect(history.count == 1)
            #expect(history.first?.sessionID == id && history.first?.durationMinutes == 3)
        }

        let abandonedID = UUID()
        try mac.start(id: abandonedID, title: "Discarded", minutes: 25, detail: nil,
                      organization: nil, commandID: UUID())
        await mac.synchronize()
        await phone.remoteDataChanged()
        await pad.remoteDataChanged()
        try pad.enqueue(.abandon)
        await pad.synchronize()
        await phone.remoteDataChanged()
        await mac.remoteDataChanged()
        #expect(devices.allSatisfy { $0.state?.id == abandonedID && $0.state?.phase == .abandoned })
    }

}
#endif
