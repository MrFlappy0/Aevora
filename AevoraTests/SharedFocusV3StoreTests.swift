import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

struct SharedFocusV3MigrationRecoveryTests {
    @Test func resumesAStillFencedMigrationAfterItsFormerLeaseDeadline() throws {
        let migrationID = UUID()
        let ownerID = UUID()
        let recovered = try SharedFocusV3MigrationRecovery.intentID(
            reservationID: migrationID, ownerID: ownerID,
            expiresAt: Date(timeIntervalSince1970: 1),
            fenceValue: "v3-cutover:" + migrationID.uuidString,
            reviewedInstallationIDs: [ownerID]
        )

        #expect(recovered == migrationID)
    }

    @Test func resumesPinnedReservationWhenTheCalendarFenceWasNotObserved() throws {
        let migrationID = UUID()
        let ownerID = UUID()
        let recovered = try SharedFocusV3MigrationRecovery.intentID(
            reservationID: migrationID, ownerID: ownerID,
            expiresAt: .distantFuture, fenceValue: nil,
            reviewedInstallationIDs: [ownerID]
        )

        #expect(recovered == migrationID)
    }

    @Test func doesNotResumeAnUnrelatedFiniteReservation() throws {
        let reservationID = UUID()
        let staleMigrationID = UUID()
        let recovered = try SharedFocusV3MigrationRecovery.intentID(
            reservationID: reservationID, ownerID: UUID(),
            expiresAt: Date(timeIntervalSince1970: 100),
            fenceValue: "v3-cutover:" + staleMigrationID.uuidString,
            reviewedInstallationIDs: []
        )

        #expect(recovered == nil)
    }

    @Test func refusesToResumeWithoutReviewingTheReservationOwner() {
        let migrationID = UUID()
        #expect(throws: SharedFocusV3Error.migrationProofRequired) {
            try SharedFocusV3MigrationRecovery.intentID(
                reservationID: migrationID, ownerID: UUID(),
                expiresAt: .distantFuture, fenceValue: nil,
                reviewedInstallationIDs: []
            )
        }
    }
}

private actor SharedFocusV3FakeRemote: SharedFocusV3Remote {
    private let owner: String
    private let uptime: @Sendable () -> TimeInterval
    private var now = Date(timeIntervalSince1970: 100_000)
    private var storedCanonical: SharedFocusV3Canonical?
    private var tag = 0
    private var storedReceipts: [UUID: SharedFocusV3Receipt] = [:]
    private var calendarOwners: [UUID: UUID] = [:]
    private var nextConflictWinner: SharedFocusV3Canonical?
    private var nextClockError: SharedFocusV3Error?
    private var nextCommandContextError: SharedFocusV3Error?
    private var nextCompareAndSwapError: SharedFocusV3Error?
    private var loseNextReply = false
    private(set) var commandCommitCount = 0
    private(set) var mutationCount = 0

    init(owner: String, uptime: @escaping @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.owner = owner
        self.uptime = uptime
    }

    func account() -> String { owner }

    func current(account: String) throws -> SharedFocusV3RemoteSnapshot? {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        guard let storedCanonical else { return nil }
        return SharedFocusV3RemoteSnapshot(canonical: storedCanonical, changeTag: "change-\(tag)")
    }

    func receipt(commandID: UUID, account: String) throws -> SharedFocusV3Receipt? {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        return storedReceipts[commandID]
    }

    func commandContext(commandID: UUID, account: String) throws -> SharedFocusV3CommandContext {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        if let nextCommandContextError {
            self.nextCommandContextError = nil
            throw nextCommandContextError
        }
        let current = storedCanonical.map {
            SharedFocusV3RemoteSnapshot(canonical: $0, changeTag: "change-\(tag)")
        }
        return SharedFocusV3CommandContext(current: current, receipt: storedReceipts[commandID])
    }

    func reservationContext(account: String) throws -> SharedFocusV3ReservationContext {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        let current = storedCanonical.map {
            SharedFocusV3RemoteSnapshot(canonical: $0, changeTag: "change-\(tag)")
        }
        return SharedFocusV3ReservationContext(
            current: current,
            clock: SharedFocusV3ClockSample(serverNow: now, receivedUptime: uptime(), uncertainty: 0.1)
        )
    }

    func serverClock(account: String) throws -> SharedFocusV3ClockSample {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        if let nextClockError {
            self.nextClockError = nil
            throw nextClockError
        }
        return SharedFocusV3ClockSample(
            serverNow: now,
            receivedUptime: uptime(),
            uncertainty: 0.1
        )
    }

    func claimCalendar(sessionID: UUID, installationID: UUID, account: String) throws -> Bool {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        if let prior = calendarOwners[sessionID] { return prior == installationID }
        calendarOwners[sessionID] = installationID
        return true
    }

    func compareAndSwap(
        canonical: SharedFocusV3Canonical,
        expectedChangeTag: String?,
        receipt: SharedFocusV3Receipt?,
        account: String
    ) throws -> SharedFocusV3RemoteSnapshot {
        guard account == owner else { throw SharedFocusV3Error.accountChanged }
        if let receipt, let prior = storedReceipts[receipt.command.id] {
            guard prior == receipt else { throw SharedFocusV3Error.commandIdentityConflict }
            guard let storedCanonical else { throw SharedFocusV3Error.receiptMissing }
            return SharedFocusV3RemoteSnapshot(canonical: storedCanonical, changeTag: "change-\(tag)")
        }
        if let nextCompareAndSwapError {
            self.nextCompareAndSwapError = nil
            throw nextCompareAndSwapError
        }
        if let winner = nextConflictWinner {
            nextConflictWinner = nil
            storedCanonical = winner
            tag += 1
            throw SharedFocusV3Error.conflict
        }
        let currentTag = storedCanonical == nil ? nil : "change-\(tag)"
        guard currentTag == expectedChangeTag else { throw SharedFocusV3Error.conflict }
        storedCanonical = canonical
        tag += 1
        mutationCount += 1
        if let receipt {
            storedReceipts[receipt.command.id] = receipt
            commandCommitCount += 1
        }
        if loseNextReply {
            loseNextReply = false
            throw SharedFocusV3Error.unavailable
        }
        return SharedFocusV3RemoteSnapshot(canonical: canonical, changeTag: "change-\(tag)")
    }

    func loseNextCommitReply() { loseNextReply = true }

    func conflictNextCommit(with winner: SharedFocusV3Canonical) {
        nextConflictWinner = winner
    }

    func failNextClock(_ error: SharedFocusV3Error) { nextClockError = error }
    func failNextCommandContext(_ error: SharedFocusV3Error) { nextCommandContextError = error }
    func failNextCompareAndSwap(_ error: SharedFocusV3Error) { nextCompareAndSwapError = error }

    func advanceServerTime(by seconds: TimeInterval) { now.addTimeInterval(seconds) }
    func canonicalValue() -> SharedFocusV3Canonical? { storedCanonical }
    func receiptValue(_ id: UUID) -> SharedFocusV3Receipt? { storedReceipts[id] }
}

private final class SharedFocusV3TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: TimeInterval

    init(_ value: TimeInterval) { self.value = value }

    var uptime: TimeInterval {
        lock.lock()
        defer { lock.unlock() }
        return value
    }

    func advance(by seconds: TimeInterval) {
        lock.lock()
        value += seconds
        lock.unlock()
    }
}

private struct SharedFocusV3PendingFixture: Encodable {
    let command: SharedFocusCommand
    var title: String? = nil
    var minutes: Int? = nil
    var expected: SharedFocusState? = nil
    var detail: WorkspaceArchive.Detail? = nil
    var organization: SessionOrganizationSnapshot? = nil
    var plan: SharedFocusPlan? = nil
    var prepared: Bool? = nil
}

private struct SharedFocusV3ReservationFixture: Encodable {
    var formatVersion: Int? = nil
    let archiveReservation: UUID
    var ownerID: UUID? = nil
    var fence: UUID? = nil
    var expiresAt: Date? = nil
    let state: SharedFocusState
}

struct SharedFocusV3StoreTests {
    private let owner = "v3-test-owner"
    private let install = UUID()
    private let origin = UUID()
    private let now = Date(timeIntervalSince1970: 100_000)

    private func testStore(
        at directory: URL,
        remote: SharedFocusV3FakeRemote,
        installationID: UUID? = nil,
        uptime: @escaping @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
    ) throws -> (SharedFocusV3Store, SharedFocusV3Journal, SharedFocusV3Scope) {
        let scope = try SharedFocusV3Scope(containerIdentifier: "iCloud.test.aevora", ownerRecordName: owner)
        let journal = try SharedFocusV3Journal(
            scope: scope,
            fileURL: directory.appendingPathComponent("journal.json")
        )
        let store = try SharedFocusV3Store(
            scope: scope,
            installationID: installationID ?? install,
            remote: remote,
            journal: journal,
            uptime: uptime,
            automaticallyRetries: false
        )
        return (store, journal, scope)
    }

    private func startCommand(
        id: UUID = UUID(), sessionID: UUID = UUID(), expectedRevision: Int64 = 0,
        expectedSessionID: UUID? = nil, title: String = "V3 test"
    ) -> SharedFocusV3Command {
        SharedFocusV3Command(start: SharedFocusV3Start(
            commandID: id,
            sessionID: sessionID,
            expectedSessionID: expectedSessionID,
            expectedRevision: expectedRevision,
            originID: origin,
            device: "Mac",
            title: title,
            minutes: 25,
            detail: nil,
            organization: nil,
            plan: nil,
            prepared: false
        ))
    }

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("SharedFocusV3-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    @Test func duplicateCommandIDReturnsTheSameAtomicReceiptWithoutASecondMutation() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, _, _) = try testStore(at: directory, remote: remote)
        let command = startCommand()

        let first = try await store.submit(command)
        let replay = try await store.submit(command)

        #expect(first == replay)
        #expect(await remote.commandCommitCount == 1)
        #expect(await remote.mutationCount == 1)
    }

    @Test func reusingAReceiptedCommandIDForDifferentInputIsRejected() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, journal, _) = try testStore(at: directory, remote: remote)
        let command = startCommand()
        _ = try await store.submit(command)
        let changed = startCommand(id: command.id, sessionID: command.sessionID, title: "Different")

        await #expect(throws: SharedFocusV3Error.commandIdentityConflict) {
            try await store.submit(changed)
        }
        #expect(try await journal.recoveryState().pendingCommand == nil)
        #expect(await remote.commandCommitCount == 1)
    }

    @Test func lostReplyIsRecoveredFromTheRemoteReceiptAfterJournalRestart() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let clock = SharedFocusV3TestClock(100)
        let (firstStore, firstJournal, scope) = try testStore(
            at: directory, remote: remote, uptime: { clock.uptime }
        )
        let command = startCommand()
        await remote.loseNextCommitReply()

        await #expect(throws: SharedFocusV3Error.unavailable) {
            try await firstStore.submit(command)
        }
        #expect(try await firstJournal.recoveryState().pendingCommand == command)

        let restartedJournal = try SharedFocusV3Journal(
            scope: scope,
            fileURL: directory.appendingPathComponent("journal.json")
        )
        let restartedStore = try SharedFocusV3Store(
            scope: scope,
            installationID: install,
            remote: remote,
            journal: restartedJournal,
            uptime: { clock.uptime },
            automaticallyRetries: false
        )
        #expect(try await restartedStore.resumePendingCommand() == nil)
        clock.advance(by: 2)
        let recovered = try #require(await restartedStore.resumePendingCommand())
        let persistedReceipt = await remote.receiptValue(command.id)
        #expect(recovered == persistedReceipt)
        #expect(try await restartedJournal.recoveryState().pendingCommand == nil)
        #expect(await remote.commandCommitCount == 1)
    }

    @Test func retryBackoffSurvivesRestartAndRecoveryUsesInjectedClock() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let clock = SharedFocusV3TestClock(100)
        let (firstStore, firstJournal, scope) = try testStore(
            at: directory, remote: remote, uptime: { clock.uptime }
        )
        let command = startCommand()
        await remote.loseNextCommitReply()
        await #expect(throws: SharedFocusV3Error.unavailable) {
            try await firstStore.submit(command)
        }
        let firstState = try await firstJournal.recoveryState()
        #expect(firstState.retryAttempt == 1)
        #expect(firstState.retryObservedUptime == 100)
        #expect(firstState.retryDeadlineUptime == 102)

        let restartedJournal = try SharedFocusV3Journal(
            scope: scope, fileURL: directory.appendingPathComponent("journal.json")
        )
        let restartedStore = try SharedFocusV3Store(
            scope: scope,
            installationID: install,
            remote: remote,
            journal: restartedJournal,
            uptime: { clock.uptime },
            automaticallyRetries: false
        )
        await restartedStore.startRecovery()
        #expect(try await restartedJournal.recoveryState().pendingCommand == command)
        clock.advance(by: 2)
        await restartedStore.startRecovery()
        #expect(try await restartedJournal.recoveryState().pendingCommand == nil)
        #expect(await remote.commandCommitCount == 1)
    }

    @Test func transientRecoveryFailureRemainsEligibleForAnotherRecoveryAttempt() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let clock = SharedFocusV3TestClock(100)
        let (store, journal, _) = try testStore(
            at: directory, remote: remote, uptime: { clock.uptime }
        )
        let command = startCommand()
        try await journal.enqueue(command)
        await remote.failNextCommandContext(.unavailable)

        #expect(await store.startRecovery() == false)
        #expect(try await journal.recoveryState().pendingCommand == command)
        clock.advance(by: 2)
        #expect(await store.startRecovery() == true)
        #expect(try await journal.recoveryState().pendingCommand == nil)
        #expect(await remote.commandCommitCount == 1)
    }

    @Test func unreadableJournalDoesNotCountRecoveryAsComplete() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try SharedFocusV3Scope(containerIdentifier: "iCloud.test.aevora", ownerRecordName: owner)
        let fileURL = directory.appendingPathComponent("journal.json")
        try Data("{corrupt".utf8).write(to: fileURL)
        let journal = try SharedFocusV3Journal(scope: scope, fileURL: fileURL)
        let store = try SharedFocusV3Store(
            scope: scope, installationID: install,
            remote: SharedFocusV3FakeRemote(owner: owner), journal: journal,
            automaticallyRetries: false
        )

        #expect(await store.startRecovery() == false)
        await #expect(throws: SharedFocusV3Error.journalCorrupt) {
            try await journal.recoveryState()
        }
    }

    @Test func uncertainClockKeepsCommandWithoutAutomaticRetry() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, journal, _) = try testStore(at: directory, remote: remote)
        let command = startCommand()
        await remote.failNextClock(.uncertainClock)

        await #expect(throws: SharedFocusV3Error.uncertainClock) {
            try await store.submit(command)
        }
        let waiting = try await journal.recoveryState()
        #expect(waiting.pendingCommand == command)
        #expect(waiting.retryAttempt == 0)
        #expect(waiting.retryObservedUptime == nil && waiting.retryDeadlineUptime == nil)

        let receipt = try #require(await store.resumePendingCommand())
        #expect(receipt.command == command)
        #expect(await remote.commandCommitCount == 1)
    }

    @Test func longServerRetryAfterRebasesAfterBootAndWakesInBoundedSlices() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let oldBootClock = SharedFocusV3TestClock(1_000)
        let (firstStore, _, scope) = try testStore(
            at: directory, remote: remote, uptime: { oldBootClock.uptime }
        )
        let command = startCommand()
        let serverDelay: TimeInterval = 3 * 24 * 60 * 60
        await remote.failNextCompareAndSwap(.retryable(retryAfter: serverDelay))
        await #expect(throws: SharedFocusV3Error.retryable(retryAfter: serverDelay)) {
            try await firstStore.submit(command)
        }
        let sourceJournal = try SharedFocusV3Journal(
            scope: scope, fileURL: directory.appendingPathComponent("journal.json")
        )
        let source = try await sourceJournal.recoveryState()
        #expect(source.retryObservedUptime == 1_000)
        #expect(source.retryDeadlineUptime == 1_000 + serverDelay)

        let rebootedClock = SharedFocusV3TestClock(20)
        let restartedJournal = try SharedFocusV3Journal(
            scope: scope, fileURL: directory.appendingPathComponent("journal.json")
        )
        let restartedStore = try SharedFocusV3Store(
            scope: scope,
            installationID: install,
            remote: remote,
            journal: restartedJournal,
            uptime: { rebootedClock.uptime },
            automaticallyRetries: false
        )
        await restartedStore.startRecovery()
        let rebased = try await restartedJournal.recoveryState()
        #expect(rebased.retryObservedUptime == 20)
        #expect(rebased.retryDeadlineUptime == 20 + serverDelay)
        #expect(SharedFocusV3Store.retrySleepSlice(remaining: serverDelay) == 300)
        #expect(await remote.commandCommitCount == 0)

        rebootedClock.advance(by: serverDelay - 1)
        await restartedStore.startRecovery()
        #expect(try await restartedJournal.recoveryState().pendingCommand == command)
        #expect(await remote.commandCommitCount == 0)
        rebootedClock.advance(by: 1)
        await restartedStore.startRecovery()
        #expect(try await restartedJournal.recoveryState().pendingCommand == nil)
        #expect(await remote.commandCommitCount == 1)
    }

    @Test func staleCASConflictMovesExactCommandToReviewAndAllowsFreshCommand() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, journal, _) = try testStore(at: directory, remote: remote)
        let start = try await store.submit(startCommand())
        let initial = start.state
        let competing = SharedFocusCommand(
            id: UUID(), sessionID: initial.id, expectedRevision: initial.revision, action: .addFive
        )
        let winnerState = try initial.applying(competing, serverNow: now.addingTimeInterval(10))
        let winner = SharedFocusV3Canonical(generation: start.acceptedGeneration + 1, state: winnerState)
        await remote.conflictNextCommit(with: winner)
        let pause = SharedFocusV3Command(command: SharedFocusCommand(
            id: UUID(), sessionID: initial.id, expectedRevision: initial.revision, action: .pause
        ))

        await #expect(throws: SharedFocusV3Error.staleCommand) {
            try await store.submit(pause)
        }
        let rejected = try await journal.recoveryState()
        #expect(rejected.pendingCommand == nil)
        #expect(rejected.rejectedCommands == [pause])
        #expect(await remote.canonicalValue() == winner)
        #expect(await remote.commandCommitCount == 1)

        let freshPause = SharedFocusV3Command(command: SharedFocusCommand(
            id: UUID(), sessionID: winnerState.id, expectedRevision: winnerState.revision, action: .pause
        ))
        let accepted = try await store.submit(freshPause)
        #expect(accepted.command == freshPause)
        #expect(try await journal.recoveryState().rejectedCommands == [pause])
        #expect(await remote.commandCommitCount == 2)
    }

    @Test func orphanedArchiveReservationAutoClearsAfterServerLeaseExpires() async throws {
        enum Failure: Error { case disk }
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let clock = SharedFocusV3TestClock(100)
        let remote = SharedFocusV3FakeRemote(owner: owner, uptime: { clock.uptime })
        let (initialStore, _, scope) = try testStore(
            at: directory, remote: remote, uptime: { clock.uptime }
        )
        let start = try await initialStore.submit(startCommand())
        let finish = SharedFocusV3Command(command: SharedFocusCommand(
            id: UUID(), sessionID: start.state.id, expectedRevision: start.state.revision, action: .finish
        ))
        let completed = try await initialStore.submit(finish)

        // Simulate process death after the remote lease CAS, before its local
        // journal confirmation can be written.
        let brokenJournal = try SharedFocusV3Journal(
            scope: scope,
            fileURL: directory.appendingPathComponent("broken-journal.json"),
            writer: { _, _ in throw Failure.disk }
        )
        let brokenStore = try SharedFocusV3Store(
            scope: scope, installationID: install, remote: remote, journal: brokenJournal,
            uptime: { clock.uptime }, automaticallyRetries: false
        )
        await #expect(throws: SharedFocusV3Journal.JournalError.writeFailed) {
            try await brokenStore.reserveArchive(id: UUID())
        }
        let orphan = try #require(await remote.canonicalValue()?.reservation)

        let restarted = try testStore(at: directory, remote: remote, uptime: { clock.uptime })
        let nextStart = startCommand(
            expectedRevision: completed.state.revision,
            expectedSessionID: completed.state.id,
            title: "Après expiration"
        )
        do {
            _ = try await restarted.0.submit(nextStart)
            Issue.record("An unexpired remote reservation must defer the command")
        } catch let error as SharedFocusV3Error {
            guard case .retryable(let delay) = error else {
                Issue.record("Expected a retryable lease wait, got \(error)")
                return
            }
            #expect((delay ?? 0) >= SharedFocusV3Reservation.leaseDuration)
        }
        #expect(try await restarted.1.recoveryState().pendingCommand == nextStart)
        #expect(await remote.canonicalValue()?.reservation == orphan)

        clock.advance(by: SharedFocusV3Reservation.leaseDuration + 3)
        await remote.advanceServerTime(by: SharedFocusV3Reservation.leaseDuration + 3)
        let recovered = try #require(await restarted.0.resumePendingCommand())
        #expect(recovered.command == nextStart)
        #expect(recovered.state.title == "Après expiration")
        #expect(await remote.canonicalValue()?.reservation == nil)
    }

    @Test func staleReservationReleaseCannotReleaseANewerFence() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, _, _) = try testStore(at: directory, remote: remote)
        let start = try await store.submit(startCommand())
        let finish = SharedFocusV3Command(command: SharedFocusCommand(
            id: UUID(), sessionID: start.state.id, expectedRevision: start.state.revision, action: .finish
        ))
        _ = try await store.submit(finish)

        let first = try await store.reserveArchive(id: UUID())
        #expect(await remote.canonicalValue()?.reservation == first)
        await remote.advanceServerTime(by: SharedFocusV3Reservation.leaseDuration + 2)
        let second = try await store.reserveArchive(id: UUID())
        #expect(second.fence != first.fence)

        try await store.releaseArchive(first)
        #expect(await remote.canonicalValue()?.reservation == second)
        try await store.releaseArchive(second)
        #expect(await remote.canonicalValue()?.reservation == nil)
    }

    @Test func shadowMigrationRequiresExplicitProofAndSurvivesRestartIdempotently() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, _, scope) = try testStore(at: directory, remote: remote)
        let v2State = try SharedFocusState.start(
            originID: origin, device: "Mac", title: "Legacy", minutes: 20,
            commandID: UUID(), serverNow: now
        )
        var detail = WorkspaceArchive.Detail(id: v2State.id)
        detail.notes = "Keep verbatim"
        let pendingCommand = SharedFocusCommand(
            id: UUID(), sessionID: v2State.id, expectedRevision: v2State.revision,
            action: .updateDetail, detail: detail
        )
        let pendingPayload = try JSONEncoder().encode(SharedFocusV3PendingFixture(command: pendingCommand))
        let installationID = UUID()
        let snapshot = try SharedFocusV3V2Snapshot(
            containerIdentifier: scope.containerIdentifier,
            ownerRecordName: scope.ownerRecordName,
            currentChangeTag: "v2-current-tag",
            records: [SharedFocusV3V2Record(
                recordName: "current", recordType: "AevoraActiveSession",
                changeTag: "v2-current-tag", payload: try JSONEncoder().encode(v2State)
            )],
            localPendingCommands: [SharedFocusV3V2PendingCommand(
                installationID: installationID,
                commandID: pendingCommand.id,
                sessionID: pendingCommand.sessionID,
                expectedRevision: pendingCommand.expectedRevision,
                payload: pendingPayload
            )]
        )
        let proof = SharedFocusV3OperatorProof(
            evidenceReference: "synthetic inventory run 01",
            reviewedInstallationIDs: [installationID],
            capturedPendingCommandIDs: [pendingCommand.id],
            sourceCurrentChangeTag: "v2-current-tag",
            noUnrepresentedV2Outboxes: true
        )
        let stage = try SharedFocusV3MigrationStage(
            migrationID: UUID(), sourceSnapshot: snapshot, operatorProof: proof
        )

        #expect(throws: SharedFocusV3Error.migrationProofRequired) {
            try SharedFocusV3OperatorProof(
                evidenceReference: "",
                reviewedInstallationIDs: [],
                capturedPendingCommandIDs: [],
                sourceCurrentChangeTag: "v2-current-tag",
                noUnrepresentedV2Outboxes: false
            ).validate(for: snapshot)
        }
        let first = try await store.stageShadowMigration(stage)
        let replay = try await store.stageShadowMigration(stage)
        #expect(first == replay)

        let restartedJournal = try SharedFocusV3Journal(
            scope: scope, fileURL: directory.appendingPathComponent("journal.json")
        )
        #expect(try await restartedJournal.shadowMigration(id: stage.migrationID) == stage)
        #expect(await remote.mutationCount == 0)
        #expect(stage.mode == .shadowOnly)
        #expect(snapshot.localPendingCommands[0].payload == pendingPayload)
    }

    @Test func v2CalendarClaimUsesSessionIdentityAndPreservesOwnerPayload() throws {
        let sessionID = UUID()
        let ownerID = UUID()
        let claim = SharedFocusV3V2Record(
            recordName: "calendar-" + sessionID.uuidString,
            recordType: "AevoraActiveSession",
            changeTag: "calendar-tag",
            payload: Data(ownerID.uuidString.utf8)
        )
        let snapshot = try SharedFocusV3V2Snapshot(
            containerIdentifier: "iCloud.com.example.Aevora",
            ownerRecordName: "owner-record",
            currentChangeTag: nil,
            records: [claim],
            localPendingCommands: []
        )
        try snapshot.validate()

        let malformed = SharedFocusV3V2Record(
            recordName: "calendar-not-a-session-uuid",
            recordType: "AevoraActiveSession",
            changeTag: "calendar-tag",
            payload: Data(ownerID.uuidString.utf8)
        )
        #expect(throws: SharedFocusV3Error.invalid) {
            try SharedFocusV3V2Snapshot(
                containerIdentifier: "iCloud.com.example.Aevora",
                ownerRecordName: "owner-record",
                currentChangeTag: nil,
                records: [malformed],
                localPendingCommands: []
            )
        }
    }

    @Test func cutoverRefusesShadowStageBeforeRemoteMutation() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let remote = SharedFocusV3FakeRemote(owner: owner)
        let (store, _, scope) = try testStore(at: directory, remote: remote)
        let snapshot = try SharedFocusV3V2Snapshot(
            containerIdentifier: scope.containerIdentifier,
            ownerRecordName: scope.ownerRecordName,
            currentChangeTag: nil,
            records: [],
            localPendingCommands: []
        )
        let proof = SharedFocusV3OperatorProof(
            evidenceReference: "review-01", reviewedInstallationIDs: [origin],
            capturedPendingCommandIDs: [], sourceCurrentChangeTag: nil,
            noUnrepresentedV2Outboxes: true
        )
        let shadow = try SharedFocusV3MigrationStage(
            migrationID: UUID(), sourceSnapshot: snapshot, operatorProof: proof
        )

        await #expect(throws: SharedFocusV3Error.migrationProofRequired) {
            try await store.activateMigration(shadow)
        }
        #expect(await remote.mutationCount == 0)
    }

    @Test func v2ReservationWireAcceptsLegacyV1AndRejectsIncompleteV2() throws {
        let state = try SharedFocusState.start(
            originID: origin, device: "Mac", title: "Legacy lease", minutes: 20,
            commandID: UUID(), serverNow: now
        )
        let legacyData = try JSONEncoder().encode(SharedFocusV3ReservationFixture(
            archiveReservation: UUID(), state: state
        ))
        let legacy = try JSONDecoder().decode(SharedFocusV3V2ReservationSnapshot.self, from: legacyData)
        try legacy.validate()
        #expect(legacy.formatVersion == 1)

        let incompleteV2 = try JSONEncoder().encode(SharedFocusV3ReservationFixture(
            formatVersion: 2,
            archiveReservation: UUID(),
            ownerID: nil,
            fence: nil,
            expiresAt: nil,
            state: state
        ))
        #expect(throws: SharedFocusV3Error.invalid) {
            try JSONDecoder().decode(SharedFocusV3V2ReservationSnapshot.self, from: incompleteV2).validate()
        }
    }
}
