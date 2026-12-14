import Foundation

/// Durable, scope-bound local state for the isolated Shared Focus V3 lane.
/// One pending command is retained verbatim until its remote receipt is read back.
actor SharedFocusV3Journal {
    nonisolated struct State: Codable, Equatable, Sendable {
        static let currentFormatVersion = 4

        let formatVersion: Int
        let scope: SharedFocusV3Scope
        var canonical: SharedFocusV3Canonical?
        var pendingCommand: SharedFocusV3Command?
        /// Rejected stale commands remain inspectable until explicitly resolved.
        var rejectedCommands: [SharedFocusV3Command]
        var lastReceipt: SharedFocusV3Receipt?
        var localReservation: SharedFocusV3Reservation?
        var migrationStages: [SharedFocusV3MigrationStage]
        /// Scheduler metadata only; it is never used to decide session authority.
        var retryAttempt: Int
        var retryObservedUptime: TimeInterval?
        var retryDeadlineUptime: TimeInterval?

        init(scope: SharedFocusV3Scope) {
            formatVersion = Self.currentFormatVersion
            self.scope = scope
            canonical = nil
            pendingCommand = nil
            rejectedCommands = []
            lastReceipt = nil
            localReservation = nil
            migrationStages = []
            retryAttempt = 0
            retryObservedUptime = nil
            retryDeadlineUptime = nil
        }

        func validate(for expectedScope: SharedFocusV3Scope) throws {
            guard formatVersion == Self.currentFormatVersion, scope == expectedScope else {
                throw SharedFocusV3Error.scopeMismatch
            }
            try scope.validate()
            try canonical?.validate()
            try pendingCommand?.validate()
            guard rejectedCommands.count <= 64,
                  Set(rejectedCommands.map(\.id)).count == rejectedCommands.count else {
                throw SharedFocusV3Error.journalCorrupt
            }
            for command in rejectedCommands { try command.validate() }
            try lastReceipt?.validate()
            try localReservation?.validate()
            let retryPairIsValid: Bool
            switch (retryObservedUptime, retryDeadlineUptime) {
            case (nil, nil): retryPairIsValid = true
            case let (observed?, deadline?):
                retryPairIsValid = observed.isFinite && observed >= 0
                    && deadline.isFinite && deadline > observed
            default: retryPairIsValid = false
            }
            guard (0...1_000_000).contains(retryAttempt), retryPairIsValid,
                  Set(migrationStages.map(\.migrationID)).count == migrationStages.count else {
                throw SharedFocusV3Error.journalCorrupt
            }
            for stage in migrationStages { try stage.validate() }
            if localReservation != canonical?.reservation {
                throw SharedFocusV3Error.journalCorrupt
            }
        }
    }

    nonisolated enum JournalError: Error, Equatable, Sendable {
        case fileTooLarge
        case writeFailed
    }

    typealias Writer = @Sendable (URL, Data) throws -> Void

    nonisolated static let maximumFileBytes = 160 * 1_048_576

    let scope: SharedFocusV3Scope
    let fileURL: URL
    private let writer: Writer?
    private var cachedState: State?

    init(scope: SharedFocusV3Scope, fileURL: URL, writer: Writer? = nil) throws {
        try scope.validate()
        self.scope = scope
        self.fileURL = fileURL
        self.writer = writer
    }

    static func fileURL(baseDirectory: URL, scope: SharedFocusV3Scope) -> URL {
        baseDirectory.appendingPathComponent("shared-focus-v3.\(scope.fileComponent).json", isDirectory: false)
    }

    func recoveryState() throws -> State {
        try loadState()
    }

    func enqueue(_ command: SharedFocusV3Command) throws {
        try command.validate()
        var state = try loadState()
        if let rejected = state.rejectedCommands.first(where: { $0.id == command.id }) {
            guard rejected == command else { throw SharedFocusV3Error.commandIdentityConflict }
            throw SharedFocusV3Error.staleCommand
        }
        if let prior = state.lastReceipt, prior.command.id == command.id,
           prior.command != command {
            throw SharedFocusV3Error.commandIdentityConflict
        }
        if let pending = state.pendingCommand {
            guard pending.id == command.id else { throw SharedFocusV3Error.pendingCommand }
            guard pending == command else { throw SharedFocusV3Error.commandIdentityConflict }
            return
        }
        state.pendingCommand = command
        state.retryAttempt = 0
        state.retryObservedUptime = nil
        state.retryDeadlineUptime = nil
        try persist(state)
    }

    /// Moves a command known not to have committed into a durable review list.
    /// The exact payload remains available, while a stale revision no longer
    /// blocks a fresh command forever.
    func rejectPendingCommand(id: UUID) throws {
        var state = try loadState()
        guard let command = state.pendingCommand else { throw SharedFocusV3Error.pendingCommand }
        guard command.id == id else { throw SharedFocusV3Error.pendingCommand }
        if let existing = state.rejectedCommands.first(where: { $0.id == id }) {
            guard existing == command else { throw SharedFocusV3Error.commandIdentityConflict }
        } else {
            guard state.rejectedCommands.count < 64 else { throw SharedFocusV3Error.reviewCapacityExceeded }
            state.rejectedCommands.append(command)
        }
        state.pendingCommand = nil
        state.retryAttempt = 0
        state.retryObservedUptime = nil
        state.retryDeadlineUptime = nil
        try persist(state)
    }

    /// Called only after the client has surfaced the stale-command conflict.
    func resolveRejectedCommand(id: UUID) throws {
        var state = try loadState()
        let remaining = state.rejectedCommands.filter { $0.id != id }
        guard remaining.count != state.rejectedCommands.count else { return }
        state.rejectedCommands = remaining
        try persist(state)
    }

    func acknowledge(_ receipt: SharedFocusV3Receipt) throws {
        try receipt.validate()
        var state = try loadState()
        if let prior = state.lastReceipt, prior.command.id == receipt.command.id {
            guard prior == receipt else { throw SharedFocusV3Error.commandIdentityConflict }
        }
        guard let pending = state.pendingCommand else {
            guard state.lastReceipt?.command == receipt.command else { throw SharedFocusV3Error.receiptMissing }
            return
        }
        guard pending == receipt.command else {
            throw pending.id == receipt.command.id
                ? SharedFocusV3Error.commandIdentityConflict
                : SharedFocusV3Error.pendingCommand
        }
        state.canonical = SharedFocusV3Canonical(
            generation: receipt.acceptedGeneration,
            state: receipt.state,
            sourceV2SnapshotID: state.canonical?.sourceV2SnapshotID
        )
        state.lastReceipt = receipt
        state.pendingCommand = nil
        state.localReservation = nil
        state.retryAttempt = 0
        state.retryObservedUptime = nil
        state.retryDeadlineUptime = nil
        try persist(state)
    }

    @discardableResult
    func recordRetryableFailure(nowUptime: TimeInterval, requestedDelay: TimeInterval?) throws -> TimeInterval {
        guard nowUptime.isFinite, nowUptime >= 0 else { throw SharedFocusV3Error.invalid }
        var state = try loadState()
        guard state.pendingCommand != nil else { throw SharedFocusV3Error.pendingCommand }
        let nextAttempt = min(state.retryAttempt + 1, 1_000_000)
        let exponent = min(max(nextAttempt - 1, 0), 7)
        let backoff = min(300, 2 * pow(2, Double(exponent)))
        let serverDelay: Double? = requestedDelay.flatMap { value in
            value.isFinite && value > 0 ? value : nil
        }
        let delay = max(backoff, serverDelay ?? 0)
        let deadline = nowUptime + delay
        guard deadline.isFinite, deadline > nowUptime else { throw SharedFocusV3Error.invalid }
        state.retryAttempt = nextAttempt
        state.retryObservedUptime = nowUptime
        state.retryDeadlineUptime = deadline
        try persist(state)
        return delay
    }

    /// Restores a monotonic retry deadline. If uptime reset after reboot, wait
    /// the full remaining interval again rather than trusting wall-clock time.
    func retryDeadline(currentUptime: TimeInterval) throws -> TimeInterval? {
        guard currentUptime.isFinite, currentUptime >= 0 else { throw SharedFocusV3Error.invalid }
        var state = try loadState()
        guard let observed = state.retryObservedUptime,
              let deadline = state.retryDeadlineUptime else { return nil }
        if currentUptime < observed {
            let remaining = deadline - observed
            let rebased = currentUptime + remaining
            guard rebased.isFinite, rebased > currentUptime else { throw SharedFocusV3Error.journalCorrupt }
            state.retryObservedUptime = currentUptime
            state.retryDeadlineUptime = rebased
            try persist(state)
            return rebased
        }
        guard deadline > currentUptime else {
            state.retryObservedUptime = nil
            state.retryDeadlineUptime = nil
            try persist(state)
            return nil
        }
        return deadline
    }

    func saveCanonical(_ canonical: SharedFocusV3Canonical) throws {
        try canonical.validate()
        var state = try loadState()
        state.canonical = canonical
        if canonical.reservation == nil { state.localReservation = nil }
        else { state.localReservation = canonical.reservation }
        try persist(state)
    }

    func saveLocalReservation(_ reservation: SharedFocusV3Reservation) throws {
        try reservation.validate()
        var state = try loadState()
        guard state.canonical?.reservation == reservation else { throw SharedFocusV3Error.journalCorrupt }
        state.localReservation = reservation
        try persist(state)
    }

    func clearLocalReservation(id: UUID, fence: UUID) throws {
        var state = try loadState()
        guard state.localReservation?.id == id, state.localReservation?.fence == fence else { return }
        state.localReservation = nil
        try persist(state)
    }

    func clearRetrySchedule() throws {
        var state = try loadState()
        guard state.retryAttempt != 0 || state.retryObservedUptime != nil || state.retryDeadlineUptime != nil else { return }
        state.retryAttempt = 0
        state.retryObservedUptime = nil
        state.retryDeadlineUptime = nil
        try persist(state)
    }

    /// Captures a validated source and external inventory evidence locally. It
    /// does not contact V2/V3 CloudKit, change the V2 authority, or cut over.
    @discardableResult
    func stageShadowMigration(_ stage: SharedFocusV3MigrationStage) throws -> SharedFocusV3MigrationStage {
        try stage.validate()
        var state = try loadState()
        if let existing = state.migrationStages.first(where: { $0.migrationID == stage.migrationID }) {
            guard existing == stage else { throw SharedFocusV3Error.migrationSnapshotMismatch }
            return existing
        }
        state.migrationStages.append(stage)
        state.migrationStages.sort { $0.migrationID.uuidString < $1.migrationID.uuidString }
        try persist(state)
        return stage
    }

    func shadowMigration(id: UUID) throws -> SharedFocusV3MigrationStage? {
        try loadState().migrationStages.first { $0.migrationID == id }
    }

    private func loadState() throws -> State {
        if let cachedState { return cachedState }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            let initial = State(scope: scope)
            try initial.validate(for: scope)
            cachedState = initial
            return initial
        }
        do {
            let data = try Data(contentsOf: fileURL, options: [.mappedIfSafe])
            guard data.count <= Self.maximumFileBytes else { throw JournalError.fileTooLarge }
            let state = try JSONDecoder().decode(State.self, from: data)
            try state.validate(for: scope)
            cachedState = state
            return state
        } catch let error as SharedFocusV3Error {
            throw error
        } catch let error as JournalError {
            throw error
        } catch {
            // Corrupt bytes are retained for diagnosis/recovery; never reset them.
            throw SharedFocusV3Error.journalCorrupt
        }
    }

    private func persist(_ next: State) throws {
        try next.validate(for: scope)
        let data: Data
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            data = try encoder.encode(next)
        } catch {
            throw JournalError.writeFailed
        }
        guard data.count <= Self.maximumFileBytes else { throw JournalError.fileTooLarge }
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            if let writer { try writer(fileURL, data) }
            else { try data.write(to: fileURL, options: .atomic) }
        } catch {
            // Keep the previous in-memory and on-disk snapshot intact.
            throw JournalError.writeFailed
        }
        cachedState = next
    }
}
