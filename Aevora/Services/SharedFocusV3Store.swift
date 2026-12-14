import Foundation
import OSLog

nonisolated struct SharedFocusV3RemoteSnapshot: Equatable, Sendable {
    let canonical: SharedFocusV3Canonical
    let changeTag: String
}

nonisolated struct SharedFocusV3CommandContext: Sendable {
    let current: SharedFocusV3RemoteSnapshot?
    let receipt: SharedFocusV3Receipt?
}

nonisolated struct SharedFocusV3ReservationContext: Sendable {
    let current: SharedFocusV3RemoteSnapshot?
    let clock: SharedFocusV3ClockSample
}

/// A remote implementation must atomically save canonical state and its command
/// receipt in one conditional operation. A terminal state is archived in that
/// same operation; implementations never delete V2 or V3 records.
nonisolated protocol SharedFocusV3Remote: Sendable {
    func account() async throws -> String
    /// Reads the cutover marker without creating a zone or writing CloudKit.
    func activationSnapshot(account: String) async throws -> SharedFocusV3RemoteSnapshot?
    func activateMigration(_ stage: SharedFocusV3MigrationStage, account: String) async throws
        -> SharedFocusV3RemoteSnapshot
    func current(account: String) async throws -> SharedFocusV3RemoteSnapshot?
    func receipt(commandID: UUID, account: String) async throws -> SharedFocusV3Receipt?
    /// Fetches current state and the idempotency receipt in one CloudKit batch.
    func commandContext(commandID: UUID, account: String) async throws -> SharedFocusV3CommandContext
    /// Fetches the lease owner and server clock concurrently after zone preparation.
    func reservationContext(account: String) async throws -> SharedFocusV3ReservationContext
    func serverClock(account: String) async throws -> SharedFocusV3ClockSample
    func claimCalendar(sessionID: UUID, installationID: UUID, account: String) async throws -> Bool
    func compareAndSwap(
        canonical: SharedFocusV3Canonical,
        expectedChangeTag: String?,
        receipt: SharedFocusV3Receipt?,
        account: String
    ) async throws -> SharedFocusV3RemoteSnapshot
}

nonisolated extension SharedFocusV3Remote {
    func activationSnapshot(account: String) async throws -> SharedFocusV3RemoteSnapshot? {
        try await current(account: account)
    }

    func activateMigration(_ stage: SharedFocusV3MigrationStage, account: String) async throws
        -> SharedFocusV3RemoteSnapshot {
        throw SharedFocusV3Error.migrationProofRequired
    }
}

/// Durable Shared Focus V3 lane. The app adapter activates it only after the
/// reviewed V2 migration marker is present and the legacy writer fence is sealed.
actor SharedFocusV3Store {
    private static let signposter = OSSignposter(
        subsystem: Bundle.main.bundleIdentifier ?? "com.theonoel.Aevora",
        category: "iCloudSync"
    )

    let scope: SharedFocusV3Scope
    let installationID: UUID
    private let remote: any SharedFocusV3Remote
    private let journal: SharedFocusV3Journal
    private let uptime: @Sendable () -> TimeInterval
    private let automaticallyRetries: Bool
    private var operationInProgress = false
    private var retryTask: Task<Void, Never>?
    private var cachedClockSample: SharedFocusV3ClockSample?

    init(
        scope: SharedFocusV3Scope,
        installationID: UUID,
        remote: any SharedFocusV3Remote,
        journal: SharedFocusV3Journal,
        uptime: @escaping @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
        automaticallyRetries: Bool = true
    ) throws {
        try scope.validate()
        self.scope = scope
        self.installationID = installationID
        self.remote = remote
        self.journal = journal
        self.uptime = uptime
        self.automaticallyRetries = automaticallyRetries
    }

    func submit(_ command: SharedFocusV3Command) async throws -> SharedFocusV3Receipt {
        try beginOperation()
        defer { operationInProgress = false }
        try command.validate()
        try await journal.enqueue(command)
        guard let receipt = try await drainPendingCommand() else { throw SharedFocusV3Error.retryDeferred }
        return receipt
    }

    /// Safe after restart or an uncertain network reply. It checks the remote
    /// receipt first and replays the exact queued command only if no receipt exists.
    func resumePendingCommand() async throws -> SharedFocusV3Receipt? {
        try beginOperation()
        defer { operationInProgress = false }
        let state = try await journal.recoveryState()
        guard state.pendingCommand != nil else { return nil }
        return try await drainPendingCommand()
    }

    /// Call when the dormant V3 lane is activated at app launch or resume. It
    /// restores a pending exact command and its backoff without rebasing it.
    @discardableResult
    func startRecovery() async -> Bool {
        guard !operationInProgress else { return false }
        do {
            let state = try await journal.recoveryState()
            guard state.pendingCommand != nil else { return true }
            if let deadline = try await journal.retryDeadline(currentUptime: uptime()) {
                let delay = deadline - uptime()
                if delay > 0 {
                    scheduleAutomaticRetry(after: delay)
                    return automaticallyRetries
                }
            }
            _ = try await resumePendingCommand()
            return true
        } catch {
            // The durable outbox remains in place. The caller can surface or retry
            // recovery after storage/account availability has been repaired.
            // A transient failure must not be memoized by the transport adapter.
            guard let recoveredState = try? await journal.recoveryState() else { return false }
            return recoveredState.pendingCommand == nil
        }
    }

    func fetchCurrent() async throws -> SharedFocusV3RemoteSnapshot? {
        let account = try await verifiedAccount()
        let snapshot = try await remote.current(account: account)
        try await verifyAccount(account)
        try snapshot?.canonical.validate()
        return snapshot
    }

    /// Reuses a recent server-clock sample for ordinary reads. Commands still
    /// take a fresh sample before applying deadline-sensitive state transitions.
    func clockSample(force: Bool = false) async throws -> SharedFocusV3ClockSample {
        let account = try await verifiedAccount()
        if !force, let cachedClockSample,
           uptime() >= cachedClockSample.receivedUptime,
           uptime() - cachedClockSample.receivedUptime <= 30 {
            return cachedClockSample
        }
        return try await validClock(account: account)
    }

    func releaseArchive(id: UUID, fence: UUID) async throws {
        let state = try await journal.recoveryState()
        guard let reservation = state.localReservation,
              reservation.id == id, reservation.fence == fence else {
            throw SharedFocusV3Error.unavailable
        }
        try await releaseArchive(reservation)
    }

    /// Calendar event ownership is an immutable claim just like V2. A lost
    /// response is resolved by reading the existing owner; claims are never stolen.
    func claimCalendar(sessionID: UUID) async throws -> Bool {
        let account = try await verifiedAccount()
        let ownsClaim = try await remote.claimCalendar(
            sessionID: sessionID, installationID: installationID, account: account
        )
        try await verifyAccount(account)
        return ownsClaim
    }

    func reserveArchive(id: UUID) async throws -> SharedFocusV3Reservation {
        try beginOperation()
        defer { operationInProgress = false }
        let local = try await journal.recoveryState()
        guard local.pendingCommand == nil else { throw SharedFocusV3Error.pendingCommand }
        let account = try await verifiedAccount()
        let context = try await remote.reservationContext(account: account)
        let current = context.current
        let canonical = current?.canonical ?? SharedFocusV3Canonical()
        try canonical.validate()
        let sample = context.clock
        try sample.validate()
        try await verifyAccount(account)
        cachedClockSample = sample

        if let active = canonical.reservation {
            if active.id == id, active.ownerID == installationID,
               !active.isExpired(at: sample, uptime: uptime()) {
                try await journal.saveCanonical(canonical)
                try await journal.saveLocalReservation(active)
                return active
            }
            guard active.isExpired(at: sample, uptime: uptime()) else {
                throw SharedFocusV3Error.reservationActive
            }
        }
        guard canonical.state?.terminal ?? true else { throw SharedFocusV3Error.notApplicable }
        let expiration = sample.serverNow.addingTimeInterval(
            SharedFocusV3Reservation.leaseDuration + sample.uncertainty
        )
        guard expiration.timeIntervalSince1970.isFinite else { throw SharedFocusV3Error.uncertainClock }
        let reservation = SharedFocusV3Reservation(
            id: id, ownerID: installationID, fence: UUID(), expiresAt: expiration, state: canonical.state
        )
        let next = try nextCanonical(from: canonical, reservation: reservation)
        do {
            let saved = try await remote.compareAndSwap(
                canonical: next, expectedChangeTag: current?.changeTag, receipt: nil, account: account
            )
            guard saved.canonical == next else { throw SharedFocusV3Error.receiptMissing }
            try await verifyAccount(account)
            try await journal.saveCanonical(saved.canonical)
            try await journal.saveLocalReservation(reservation)
            return reservation
        } catch SharedFocusV3Error.conflict {
            try await verifyAccount(account)
            if let winner = try await remote.current(account: account),
               let existing = winner.canonical.reservation,
               existing.id == id, existing.ownerID == installationID,
               !existing.isExpired(at: try await validClock(account: account), uptime: uptime()) {
                try await journal.saveCanonical(winner.canonical)
                try await journal.saveLocalReservation(existing)
                return existing
            }
            throw SharedFocusV3Error.conflict
        }
    }

    /// A release is fenced by reservation UUID, installation owner and fence.
    /// A delayed release from an expired owner cannot clear a newer reservation.
    func releaseArchive(_ reservation: SharedFocusV3Reservation) async throws {
        try beginOperation()
        defer { operationInProgress = false }
        try reservation.validate()
        let local = try await journal.recoveryState()
        guard local.pendingCommand == nil else { throw SharedFocusV3Error.pendingCommand }
        let account = try await verifiedAccount()
        guard let current = try await remote.current(account: account),
              current.canonical.reservation == reservation else {
            try await verifyAccount(account)
            try await journal.clearLocalReservation(id: reservation.id, fence: reservation.fence)
            return
        }
        let next = try nextCanonical(from: current.canonical, reservation: nil)
        do {
            let saved = try await remote.compareAndSwap(
                canonical: next, expectedChangeTag: current.changeTag, receipt: nil, account: account
            )
            guard saved.canonical == next else { throw SharedFocusV3Error.receiptMissing }
            try await verifyAccount(account)
            try await journal.saveCanonical(saved.canonical)
            try await journal.clearLocalReservation(id: reservation.id, fence: reservation.fence)
        } catch SharedFocusV3Error.conflict {
            try await verifyAccount(account)
            if let latest = try await remote.current(account: account),
               latest.canonical.reservation != reservation {
                try await journal.saveCanonical(latest.canonical)
                try await journal.clearLocalReservation(id: reservation.id, fence: reservation.fence)
                return
            }
            throw SharedFocusV3Error.conflict
        }
    }

    /// A V2 inventory is only staged in this V3 local journal. This does not
    /// publish the snapshot to CloudKit or change which protocol is authoritative.
    @discardableResult
    func stageShadowMigration(_ stage: SharedFocusV3MigrationStage) async throws -> SharedFocusV3MigrationStage {
        try beginOperation()
        defer { operationInProgress = false }
        try stage.validate()
        guard stage.sourceSnapshot.containerIdentifier == scope.containerIdentifier,
              stage.sourceSnapshot.ownerRecordName == scope.ownerRecordName else {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        return try await journal.stageShadowMigration(stage)
    }

    /// Publishes V3 canonical state only after the external inventory proof is
    /// explicit, the V2 snapshot is scope-bound, and no captured V2 outbox is pending.
    func activateMigration(_ stage: SharedFocusV3MigrationStage) async throws -> SharedFocusV3RemoteSnapshot {
        try beginOperation()
        defer { operationInProgress = false }
        try stage.validate()
        guard stage.mode == .cutoverAuthorized,
              stage.sourceSnapshot.containerIdentifier == scope.containerIdentifier,
              stage.sourceSnapshot.ownerRecordName == scope.ownerRecordName else {
            throw SharedFocusV3Error.migrationProofRequired
        }
        guard stage.sourceSnapshot.localPendingCommands.isEmpty else {
            throw SharedFocusV3Error.pendingCommand
        }
        let local = try await journal.recoveryState()
        guard local.pendingCommand == nil else { throw SharedFocusV3Error.pendingCommand }
        guard local.localReservation == nil else { throw SharedFocusV3Error.reservationActive }
        _ = try await journal.stageShadowMigration(stage)
        let account = try await verifiedAccount()
        let activated = try await remote.activateMigration(stage, account: account)
        try activated.canonical.validate()
        try await verifyAccount(account)
        try await journal.saveCanonical(activated.canonical)
        return activated
    }

    func shadowMigration(id: UUID) async throws -> SharedFocusV3MigrationStage? {
        try await journal.shadowMigration(id: id)
    }

    private func drainPendingCommand() async throws -> SharedFocusV3Receipt? {
        do {
            return try await performPendingCommand()
        } catch {
            guard let retryDelay = Self.retryDelay(for: error) else { throw error }
            let delay = try await journal.recordRetryableFailure(
                nowUptime: uptime(), requestedDelay: retryDelay
            )
            scheduleAutomaticRetry(after: delay)
            throw error
        }
    }

    private func performPendingCommand() async throws -> SharedFocusV3Receipt? {
        guard let pending = try await journal.recoveryState().pendingCommand else {
            throw SharedFocusV3Error.pendingCommand
        }
        let operationName: String
        switch pending.operation {
        case .start:
            operationName = "start"
        case .apply(let command):
            operationName = command.action.rawValue
        }
        let signpostID = Self.signposter.makeSignpostID()
        let signpostState = Self.signposter.beginInterval(
            "Shared Focus Command", id: signpostID,
            "operation \(operationName, privacy: .public)"
        )
        var outcome = "failed"
        defer {
            Self.signposter.endInterval(
                "Shared Focus Command", signpostState,
                "outcome \(outcome, privacy: .public)"
            )
        }
        do {
            let result = try await performPendingCommand(pending)
            outcome = result == nil ? "deferred" : "confirmed"
            return result
        } catch is CancellationError {
            outcome = "cancelled"
            throw CancellationError()
        } catch {
            throw error
        }
    }

    private func performPendingCommand(_ pending: SharedFocusV3Command) async throws
        -> SharedFocusV3Receipt? {
        if let retryDeadline = try await journal.retryDeadline(currentUptime: uptime()),
           retryDeadline > uptime() {
            scheduleAutomaticRetry(after: retryDeadline - uptime())
            return nil
        }
        let account = try await verifiedAccount()
        for conflictAttempt in 0..<3 {
            let context = try await remote.commandContext(commandID: pending.id, account: account)
            if let savedReceipt = context.receipt {
                let receipt = try validate(savedReceipt, for: pending)
                try await verifyAccount(account)
                try await journal.acknowledge(receipt)
                return receipt
            }

            var current = context.current
            var canonical = current?.canonical ?? SharedFocusV3Canonical()
            try canonical.validate()
            let sample = try await validClock(account: account)

            if let reservation = canonical.reservation {
                if reservation.isExpired(at: sample, uptime: uptime()) {
                    // A process may have stopped after acquiring the remote lease
                    // but before recording its fence locally. Expired leases are
                    // cleared with the same generation/change-tag CAS before the
                    // queued command is considered again.
                    let released = try nextCanonical(from: canonical, reservation: nil)
                    do {
                        current = try await remote.compareAndSwap(
                            canonical: released, expectedChangeTag: current?.changeTag,
                            receipt: nil, account: account
                        )
                    } catch SharedFocusV3Error.conflict {
                        if conflictAttempt < 2 { continue }
                        throw SharedFocusV3Error.retryable(retryAfter: nil)
                    }
                    try await verifyAccount(account)
                    canonical = current?.canonical ?? SharedFocusV3Canonical()
                    try canonical.validate()
                } else {
                    let conservativeExpiration = reservation.expiresAt.timeIntervalSince(sample.serverNow)
                        + sample.uncertainty
                    throw SharedFocusV3Error.retryable(retryAfter: max(1, conservativeExpiration))
                }
            }

            if Self.isDefinitelyStale(pending, relativeTo: canonical) {
                try await journal.rejectPendingCommand(id: pending.id)
                throw SharedFocusV3Error.staleCommand
            }

            let nextState: SharedFocusState
            do {
                nextState = try apply(pending, to: canonical, serverNow: sample.serverNow)
            } catch let error as SharedFocusV3Error where error == .conflict || error == .staleSession {
                try await journal.rejectPendingCommand(id: pending.id)
                throw SharedFocusV3Error.staleCommand
            }
            let next = try nextCanonical(from: canonical, state: nextState)
            let receipt = SharedFocusV3Receipt(
                command: pending,
                acceptedGeneration: next.generation,
                acceptedAt: sample.serverNow,
                state: nextState
            )
            try receipt.validate()
            do {
                _ = try await remote.compareAndSwap(
                    canonical: next, expectedChangeTag: current?.changeTag, receipt: receipt, account: account
                )
            } catch SharedFocusV3Error.conflict {
                // A simultaneous exact replay may have won the CAS and saved the
                // receipt. Otherwise retry only while the original revision is
                // still valid; a stale command is retained for review, never rebased.
                try await verifyAccount(account)
                let context = try await remote.commandContext(commandID: pending.id, account: account)
                if let winner = context.receipt {
                    let accepted = try validate(winner, for: pending)
                    try await journal.acknowledge(accepted)
                    return accepted
                }
                let latest = context.current?.canonical ?? SharedFocusV3Canonical()
                try latest.validate()
                if Self.isDefinitelyStale(pending, relativeTo: latest) {
                    try await journal.rejectPendingCommand(id: pending.id)
                    throw SharedFocusV3Error.staleCommand
                }
                if conflictAttempt < 2 { continue }
                throw SharedFocusV3Error.retryable(retryAfter: nil)
            }
            try await verifyAccount(account)
            guard let durableReceipt = try await remote.receipt(commandID: pending.id, account: account) else {
                throw SharedFocusV3Error.receiptMissing
            }
            let accepted = try validate(durableReceipt, for: pending)
            try await verifyAccount(account)
            try await journal.acknowledge(accepted)
            return accepted
        }
        throw SharedFocusV3Error.retryable(retryAfter: nil)
    }

    private func scheduleAutomaticRetry(after delay: TimeInterval) {
        guard automaticallyRetries, retryTask == nil, delay.isFinite, delay > 0 else { return }
        let nanoseconds = UInt64(Self.retrySleepSlice(remaining: delay) * 1_000_000_000)
        retryTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: nanoseconds)
            guard !Task.isCancelled else { return }
            await self?.runScheduledRetry()
        }
    }

    private func runScheduledRetry() async {
        retryTask = nil
        guard !operationInProgress else {
            scheduleAutomaticRetry(after: 1)
            return
        }
        do {
            _ = try await resumePendingCommand()
            let state = try await journal.recoveryState()
            if state.pendingCommand != nil,
               let deadline = try await journal.retryDeadline(currentUptime: uptime()) {
                scheduleAutomaticRetry(after: max(0, deadline - uptime()))
            }
        } catch {
            // Retryable failures schedule the next bounded attempt in drain;
            // conflicts/account changes remain queued for explicit recovery.
        }
    }

    private static func retryDelay(for error: Error) -> TimeInterval? {
        guard let error = error as? SharedFocusV3Error else { return nil }
        switch error {
        case .unavailable, .receiptMissing:
            return 0
        case .retryable(let retryAfter):
            return retryAfter ?? 0
        default:
            return nil
        }
    }

    nonisolated static let maximumRetrySleep: TimeInterval = 300

    nonisolated static func retrySleepSlice(remaining: TimeInterval) -> TimeInterval {
        guard remaining.isFinite, remaining > 0 else { return 0 }
        return min(maximumRetrySleep, remaining)
    }

    nonisolated private static func isDefinitelyStale(
        _ command: SharedFocusV3Command,
        relativeTo canonical: SharedFocusV3Canonical
    ) -> Bool {
        guard let state = canonical.state else {
            switch command.operation {
            case .start(let start):
                return start.expectedRevision != 0 || start.expectedSessionID != nil
            case .apply:
                return true
            }
        }
        // A recent state ID without its durable receipt is ambiguous. Keep the
        // outbox intact instead of claiming the operation was rejected.
        if state.acceptedCommandIDs.contains(command.id) { return false }
        switch command.operation {
        case .start(let start):
            return start.expectedRevision != state.revision
                || start.expectedSessionID != state.id
                || !state.terminal
        case .apply(let action):
            return action.sessionID != state.id || action.expectedRevision != state.revision
        }
    }

    private func apply(
        _ command: SharedFocusV3Command,
        to canonical: SharedFocusV3Canonical,
        serverNow: Date
    ) throws -> SharedFocusState {
        guard canonical.generation < Int64.max else { throw SharedFocusV3Error.invalid }
        if let state = canonical.state, state.acceptedCommandIDs.contains(command.id) {
            // V2 stores a bounded ID list without the original command bytes.
            // Do not guess whether this request is the accepted legacy payload.
            throw SharedFocusV3Error.receiptMissing
        }
        switch command.operation {
        case .start(let start):
            guard start.expectedRevision == (canonical.state?.revision ?? 0),
                  start.expectedSessionID == canonical.state?.id,
                  canonical.state?.terminal ?? true else { throw SharedFocusV3Error.conflict }
            return try SharedFocusState.start(
                id: start.sessionID,
                originID: start.originID,
                device: start.device,
                title: start.title,
                minutes: start.minutes,
                commandID: start.commandID,
                serverNow: serverNow,
                detail: start.detail,
                organization: start.organization,
                plan: start.plan,
                prepared: start.prepared,
                previous: canonical.state
            )
        case .apply(let action):
            guard let state = canonical.state, state.id == action.sessionID else {
                throw SharedFocusV3Error.staleSession
            }
            return try state.applying(action, serverNow: serverNow)
        }
    }

    private func nextCanonical(
        from current: SharedFocusV3Canonical,
        state: SharedFocusState? = nil,
        reservation: SharedFocusV3Reservation? = nil
    ) throws -> SharedFocusV3Canonical {
        guard current.generation < Int64.max - 1 else { throw SharedFocusV3Error.invalid }
        let next = SharedFocusV3Canonical(
            generation: current.generation + 1,
            state: state ?? current.state,
            reservation: reservation,
            sourceV2SnapshotID: current.sourceV2SnapshotID
        )
        try next.validate()
        return next
    }

    private func validate(_ receipt: SharedFocusV3Receipt, for command: SharedFocusV3Command) throws -> SharedFocusV3Receipt {
        try receipt.validate()
        guard receipt.command == command else { throw SharedFocusV3Error.commandIdentityConflict }
        return receipt
    }

    private func validClock(account: String) async throws -> SharedFocusV3ClockSample {
        let sample = try await remote.serverClock(account: account)
        try sample.validate()
        try await verifyAccount(account)
        cachedClockSample = sample
        return sample
    }

    private func verifiedAccount() async throws -> String {
        let account = try await remote.account()
        guard account == scope.ownerRecordName else { throw SharedFocusV3Error.accountChanged }
        return account
    }

    private func verifyAccount(_ expected: String) async throws {
        guard try await remote.account() == expected, expected == scope.ownerRecordName else {
            throw SharedFocusV3Error.accountChanged
        }
    }

    private func beginOperation() throws {
        guard !operationInProgress else { throw SharedFocusV3Error.operationInProgress }
        operationInProgress = true
    }
}
