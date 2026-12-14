import Foundation

nonisolated enum FocusCommand: Equatable, Sendable {
    case prepareFocusAfterBreak(focusMinutes: Int? = nil)
    case setFocusDuration(minutes: Int, updateCalendar: Bool? = nil)
    case startFocus(
        attribution: FocusAttributionTarget = .none,
        fallbackTitle: String = "",
        focusDuration: Int? = nil,
        breakDuration: Int? = nil
    )
    case pause
    case resume
    case toggle(
        fallbackTitle: String = "",
        focusDuration: Int? = nil,
        breakDuration: Int? = nil
    )
    case extendByFiveMinutes(updateCalendar: Bool? = nil)
    case shortenByFiveMinutes(updateCalendar: Bool? = nil)
    case finishEarlyAndKeep(breakDuration: Int? = nil)
    case abandonAndReset(focusDuration: Int? = nil, breakDuration: Int? = nil)
    case startRecommendedBreak(
        minutes: Int,
        addToCalendar: Bool? = nil,
        calendarIdentifier: String? = nil
    )
    case deferBreakRecommendation
    case retryPendingSave
}

nonisolated struct FocusCommandContext: Equatable, Sendable {
    var commandID: String?
    var expectedState: TimerState?
    var expectedSessionID: UUID?
    var expectedGeneration: UInt64?
    var expectedDeadline: Date?
    var expectedRemainingSeconds: Int?
    var requiresExpectedDeadline: Bool
    var requiresExpectedRemainingSeconds: Bool
    var requireActiveFocus: Bool
    var now: Date

    init(
        commandID: String? = nil,
        expectedState: TimerState? = nil,
        expectedSessionID: UUID? = nil,
        expectedGeneration: UInt64? = nil,
        expectedDeadline: Date? = nil,
        expectedRemainingSeconds: Int? = nil,
        requiresExpectedDeadline: Bool = false,
        requiresExpectedRemainingSeconds: Bool = false,
        requireActiveFocus: Bool = false,
        now: Date = .now
    ) {
        let trimmed = commandID?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.commandID = trimmed.flatMap { $0.isEmpty ? nil : $0 }
        self.expectedState = expectedState
        self.expectedSessionID = expectedSessionID
        self.expectedGeneration = expectedGeneration
        self.expectedDeadline = expectedDeadline
        self.expectedRemainingSeconds = expectedRemainingSeconds
        self.requiresExpectedDeadline = requiresExpectedDeadline
        self.requiresExpectedRemainingSeconds = requiresExpectedRemainingSeconds
        self.requireActiveFocus = requireActiveFocus
        self.now = now
    }
}

nonisolated enum FocusCommandRejection: Equatable, Sendable {
    case duplicateCommand
    case pendingCompletion
    case staleState(expected: TimerState, actual: TimerState)
    case staleSession(expected: UUID, actual: UUID?)
    case staleGeneration(expected: UInt64, actual: UInt64)
    case staleSnapshot
    case notApplicable
}

nonisolated enum FocusCommandOutcome: Equatable, Sendable {
    case executed(sessionID: UUID?, generation: UInt64)
    case queued
    case rejected(FocusCommandRejection)
    case failed(String?)

    var didExecute: Bool {
        if case .executed = self { return true }
        return false
    }
}

/// Bounded deduplication ledger for non-idempotent or replay-prone surface commands.
nonisolated struct FocusCommandLedger {
    static let defaultStorageKey = "pomodoro.commandLedger.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let maxEntries: Int

    init(
        defaults: UserDefaults = .standard,
        storageKey: String = FocusCommandLedger.defaultStorageKey,
        maxEntries: Int = 64
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.maxEntries = max(1, maxEntries)
    }

    var entries: [String] {
        defaults.stringArray(forKey: storageKey) ?? []
    }

    func contains(_ commandID: String) -> Bool {
        let trimmed = commandID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return entries.contains(trimmed)
    }

    func record(_ commandID: String) {
        let trimmed = commandID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var current = entries
        if let existingIndex = current.firstIndex(of: trimmed) {
            current.remove(at: existingIndex)
        }
        current.append(trimmed)
        if current.count > maxEntries {
            current.removeFirst(current.count - maxEntries)
        }
        defaults.set(current, forKey: storageKey)
    }
}
