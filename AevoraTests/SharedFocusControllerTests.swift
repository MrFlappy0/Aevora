#if !SWIFT_PACKAGE
import CloudKit
import Foundation
import SwiftData
import Testing
@testable import Aevora

private actor SharedFocusTestTransport: SharedFocusTransporting {
    var current: SharedFocusState?
    var receipts: [SharedFocusState] = []
    var loseNextReply = false
    var scope = "account"
    var now = Date(timeIntervalSince1970: 100_000)
    var reservation: UUID?
    var failRelease = false
    func account() -> String { scope }
    func changeAccount() { scope = "other" }
    func loseReply() { loseNextReply = true }
    func elapse(_ seconds: Double) { now += seconds }
    func setReleaseFailure(_ value: Bool) { failRelease = value }

    func reserveArchive(id: UUID, account: String) throws {
        guard current?.terminal != false, reservation == nil || reservation == id else {
            throw SharedFocusError.conflict
        }
        reservation = id
    }

    func releaseArchive(id: UUID, account: String) throws {
        guard !failRelease else { throw SharedFocusError.unavailable }
        if reservation == id { reservation = nil }
    }
    private func receipt() -> SharedFocusCloudStore.Receipt {
        .init(state: current, serverNow: now, receivedUptime: ProcessInfo.processInfo.systemUptime, uncertainty: 0)
    }
    func fetch(account: String, resampleClock: Bool) -> SharedFocusCloudStore.Receipt { receipt() }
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
    func changes(account: String, since token: CKServerChangeToken?) -> (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool) {
        (receipts, nil, false)
    }
}

@MainActor struct SharedFocusControllerTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: Schema(PomodoroSchemaV3.models), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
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
        await #expect(throws: SharedFocusError.conflict) {
            try await restored.withArchiveReservation { writes += 1 }
        }
        #expect(writes == 1)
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
        #expect(timer.startOrPause(focusMinutes: 10, breakMinutes: 5, taskTitle: "Local", calendarIdentifier: "") == nil)
        #expect(timer.advance(to: .distantFuture, focusMinutes: 10, breakMinutes: 5) == nil)
        #expect(timer.pendingCompletion == nil)
        #expect(try storage.mainContext.fetchCount(FetchDescriptor<PomodoroSession>()) == 0)
    }
    @Test func twoDevicesUseOneIdentityAndRejectConcurrentAdjustment() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let suiteA = UUID().uuidString, suiteB = UUID().uuidString
        let defaultsA = try #require(UserDefaults(suiteName: suiteA))
        let defaultsB = try #require(UserDefaults(suiteName: suiteB))
        defer {
            defaultsA.removePersistentDomain(forName: suiteA); defaultsB.removePersistentDomain(forName: suiteB)
            try? FileManager.default.removeItem(at: root)
        }
        let storageA = try container(), storageB = try container()
        let transport = SharedFocusTestTransport()
        let timerA = TimerSessionModel(defaults: defaultsA), timerB = TimerSessionModel(defaults: defaultsB)
        let a = SharedFocusController(timer: timerA, context: storageA.mainContext, defaults: defaultsA,
            transport: transport, storageURL: root.appending(path: "a.json"), automaticallyPolls: false)
        let b = SharedFocusController(timer: timerB, context: storageB.mainContext, defaults: defaultsB,
            transport: transport, storageURL: root.appending(path: "b.json"), automaticallyPolls: false)
        a.setEnabled(true); b.setEnabled(true)
        await a.synchronize(); await b.synchronize()
        let id = UUID()
        try a.start(id: id, title: "Shared", minutes: 25, detail: nil, organization: nil, commandID: UUID())
        await a.synchronize(); await b.synchronize()
        #expect(timerA.sessionID == timerB.sessionID)
        await transport.elapse(61)
        try a.enqueue(.pause); await a.synchronize(); await b.synchronize()
        #expect(timerB.state == .focusPaused)
        try b.enqueue(.addFive); try a.enqueue(.removeFive)
        await b.synchronize(); await a.synchronize()
        #expect(a.canResolveConflict)
        #expect(a.pending)
        await a.resolveConflict()
        #expect(!a.pending)
        #expect(timerA.remainingSeconds == timerB.remainingSeconds)
        await transport.elapse(600)
        try b.enqueue(.resume); await b.synchronize(); await a.synchronize()
        await transport.elapse(60)
        try a.enqueue(.finish); await a.synchronize(); await b.synchronize()
        let historyA = try storageA.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        let historyB = try storageB.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(historyA.count == 1 && historyB.count == 1)
        #expect(historyA.first?.sessionID == id && historyB.first?.sessionID == id)
        #expect(historyA.first?.durationMinutes == 3 && historyB.first?.durationMinutes == 3)
    }

}
#endif
