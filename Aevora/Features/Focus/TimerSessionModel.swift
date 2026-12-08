import Foundation
import Observation

nonisolated enum TimerState: String, Codable, Sendable {
    case ready
    case focusing
    case focusPaused
    case breakReady
    case takingBreak
    case breakPaused

    var isRunning: Bool {
        self == .focusing || self == .takingBreak
    }

    var isBreak: Bool {
        self == .breakReady || self == .takingBreak || self == .breakPaused
    }

    var hasStarted: Bool {
        self != .ready
    }

    var pausedState: TimerState {
        switch self {
        case .focusing: .focusPaused
        case .takingBreak: .breakPaused
        default: self
        }
    }
}

struct CompletedFocusInterval: Codable, Equatable {
    let id: UUID
    let startedAt: Date
    let completedAt: Date
    let durationMinutes: Int
    let calendarEventIdentifier: String?
    let title: String

    private enum CodingKeys: String, CodingKey {
        case id, startedAt, completedAt, durationMinutes, calendarEventIdentifier, title
    }

    init(
        id: UUID,
        startedAt: Date,
        completedAt: Date,
        durationMinutes: Int,
        calendarEventIdentifier: String?,
        title: String
    ) {
        self.id = id
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.durationMinutes = durationMinutes
        self.calendarEventIdentifier = calendarEventIdentifier
        self.title = title
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        startedAt = try values.decode(Date.self, forKey: .startedAt)
        durationMinutes = max(1, try values.decode(Int.self, forKey: .durationMinutes))
        completedAt = try values.decodeIfPresent(Date.self, forKey: .completedAt)
            ?? startedAt.addingTimeInterval(TimeInterval(durationMinutes) * 60)
        calendarEventIdentifier = try values.decodeIfPresent(String.self, forKey: .calendarEventIdentifier)
        title = try values.decodeIfPresent(String.self, forKey: .title) ?? ""
    }
}

struct PendingCalendarUpdate: Codable, Equatable {
    let identifier: String
    let endDate: Date
}

struct TimerSnapshotRecovery: Identifiable {
    let id: String
    let data: Data
}

struct TimerCycle: Codable, Equatable {
    let sessionsBeforeLongBreak: Int
    let longBreakMinutes: Int
    // Keep the legacy field for snapshots written by earlier versions.
    let autoStart: Bool
    let autoStartBreak: Bool
    let autoStartFocus: Bool

    init(sessionsBeforeLongBreak: Int, longBreakMinutes: Int, autoStart: Bool = false,
         autoStartBreak: Bool? = nil, autoStartFocus: Bool? = nil) {
        self.sessionsBeforeLongBreak = min(max(sessionsBeforeLongBreak, 1), 12)
        self.longBreakMinutes = min(max(longBreakMinutes, 1), 60)
        self.autoStartBreak = autoStartBreak ?? autoStart
        self.autoStartFocus = autoStartFocus ?? autoStart
        self.autoStart = self.autoStartBreak && self.autoStartFocus
    }

    private enum CodingKeys: String, CodingKey {
        case sessionsBeforeLongBreak, longBreakMinutes, autoStart, autoStartBreak, autoStartFocus
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            sessionsBeforeLongBreak: try values.decode(Int.self, forKey: .sessionsBeforeLongBreak),
            longBreakMinutes: try values.decode(Int.self, forKey: .longBreakMinutes),
            autoStart: try values.decodeIfPresent(Bool.self, forKey: .autoStart) ?? false,
            autoStartBreak: try values.decodeIfPresent(Bool.self, forKey: .autoStartBreak),
            autoStartFocus: try values.decodeIfPresent(Bool.self, forKey: .autoStartFocus)
        )
    }
}

enum TimerAdvanceResult {
    case tick
    case focusCompleted(CompletedFocusInterval)
    case breakCompleted
}

@Observable
@MainActor
final class TimerSessionModel {
    private static let recoverySnapshotKeyPrefix = "pomodoro.activeTimer.recovery.v1."

    private(set) var isWithinShortenWindow = false
    private(set) var state: TimerState = .ready
    private(set) var remainingSeconds = 25 * 60
    private(set) var deadline: Date?
    private(set) var activeSegmentStartedAt: Date?
    private(set) var sessionStartedAt: Date?
    private(set) var accumulatedFocusSeconds: TimeInterval = 0
    private(set) var sessionID: UUID?
    private(set) var sessionTitle = ""
    private(set) var sessionCalendarIdentifier: String?
    private(set) var calendarEventIdentifier: String?
    private(set) var pendingCompletion: CompletedFocusInterval?
    private(set) var pendingCalendarDeletionIdentifiers: [String] = []
    private(set) var pendingCalendarUpdates: [PendingCalendarUpdate] = []
    private(set) var pendingCalendarFinalizations: [CompletedFocusInterval] = []
    private(set) var focusMinutesSinceBreak: Int
    private(set) var recoveryMessage: String?
    private(set) var cycle: TimerCycle?
    private(set) var completedFocusCount = 0
    private(set) var lastCompletion: CompletedFocusInterval?
    private(set) var recommendationDeferredUntil: Date?
    private var sharedRecommendationEligible = false
    private var sharedRecommendationDeferredUntil: Date?

    var displayedRecommendationDeferredUntil: Date? {
        hasSharedAuthority ? sharedRecommendationDeferredUntil : recommendationDeferredUntil
    }
    private(set) var currentBreakTotalSeconds: Int?
    private(set) var activeAttributionTarget: FocusAttributionTarget?
    private(set) var transitionGeneration: UInt64 = 0
    private(set) var isWithinExtendWindow = false

    @ObservationIgnored var onTransition: (() -> Void)?

    private let defaults: UserDefaults
    private let storageKey = "pomodoro.activeTimer.v1"
    private var canPersistSnapshot = true

    static func recoverySnapshots(defaults: UserDefaults = .standard) -> [TimerSnapshotRecovery] {
        defaults.dictionaryRepresentation()
            .compactMap { key, value -> TimerSnapshotRecovery? in
                guard key.hasPrefix(recoverySnapshotKeyPrefix), let data = value as? Data else { return nil }
                return TimerSnapshotRecovery(id: key, data: data)
            }
            .sorted { $0.id < $1.id }
    }

    var isRunning: Bool { state.isRunning }
    var isBreak: Bool { state.isBreak }
    var hasStarted: Bool { state.hasStarted }
    var protectedAttributionSessionIDs: Set<UUID> {
        Set([sessionID, pendingCompletion?.id].compactMap { $0 })
    }

    /// Live seconds remaining for leaf display views without subscribing callers to 1 Hz `remainingSeconds` writes while running.
    func liveDisplayedSeconds(focusMinutes: Int, at now: Date = .now) -> Int {
        if pendingCompletion != nil { return max(0, remainingSeconds) }
        if state == .ready { return Self.clampedMinutes(focusMinutes) * 60 }
        if state.isRunning, let deadline {
            return max(0, Int(ceil(deadline.timeIntervalSince(now))))
        }
        return max(0, remainingSeconds)
    }

    private func updateExtendWindow(at now: Date = .now) {
        let eligible: Bool
        if pendingCompletion == nil, state == .focusing || state == .focusPaused {
            let liveRemaining = (state.isRunning ? deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } : nil) ?? remainingSeconds
            eligible = liveRemaining > 0 && liveRemaining <= 175 * 60
        } else {
            eligible = false
        }
        let canShorten = pendingCompletion == nil && (state == .focusing || state == .focusPaused)
            && ((state.isRunning ? deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } : nil) ?? remainingSeconds) > 300
        if isWithinShortenWindow != canShorten { isWithinShortenWindow = canShorten }
        if isWithinExtendWindow != eligible {
            isWithinExtendWindow = eligible
        }
    }

    /// Remaining fraction (0...1) for the active focus or break interval, used purely for visual progress indicators.
    func intervalProgress(breakMinutes: Int, now: Date = .now) -> Double {
        guard hasStarted else { return 1 }
        let liveRemaining: Int = if state.isRunning, let deadline {
            max(0, Int(ceil(deadline.timeIntervalSince(now))))
        } else {
            remainingSeconds
        }
        if isBreak {
            if state == .breakReady {
                return 1
            }
            let fallbackBreakMinutes = (cycle != nil && completedFocusCount == 0)
                ? (cycle?.longBreakMinutes ?? breakMinutes)
                : breakMinutes
            let total = Double(max(liveRemaining, currentBreakTotalSeconds ?? (Self.clampedBreakMinutes(fallbackBreakMinutes) * 60)))
            guard total > 0 else { return 0 }
            return min(max(Double(liveRemaining) / total, 0), 1)
        }
        let liveSegment: TimeInterval = (state == .focusing)
            ? max(0, min(now, deadline ?? now).timeIntervalSince(activeSegmentStartedAt ?? now))
            : 0
        let elapsed = accumulatedFocusSeconds + liveSegment
        let total = max(Double(liveRemaining), elapsed + Double(liveRemaining))
        guard total > 0 else { return 0 }
        return min(max(Double(liveRemaining) / total, 0), 1)
    }

    var shouldAutomaticallyStartCurrentInterval: Bool {
        guard pendingCompletion == nil, let cycle else { return false }
        switch state {
        case .breakReady: return cycle.autoStartBreak
        case .ready: return lastCompletion != nil && cycle.autoStartFocus
        default: return false
        }
    }

    init(defaults: UserDefaults = .standard, now: Date = .now) {
        self.defaults = defaults
        let focusCounterKey = "pomodoro.focusMinutesSinceBreak.v1"
        if defaults.object(forKey: focusCounterKey) != nil {
            self.focusMinutesSinceBreak = max(0, defaults.integer(forKey: focusCounterKey))
        } else {
            self.focusMinutesSinceBreak = max(0, defaults.integer(forKey: "focusSinceBreak"))
            defaults.set(self.focusMinutesSinceBreak, forKey: focusCounterKey)
        }
        if !hasSharedAuthority { restoreSnapshot(at: now) }
    }

    var hasSharedAuthority: Bool { defaults.bool(forKey: "sharedFocusAuthority.v2") }

    /// Display adapter only: completion is materialized from a confirmed shared receipt.
    func applyShared(_ shared: SharedFocusState, serverNow: Date, localNow: Date = .now) {
        guard hasSharedAuthority else { return }
        if shared.terminal { state = .ready }
        else if shared.isBreak {
            state = shared.phase == .prepared ? .breakReady : (shared.phase == .paused ? .breakPaused : .takingBreak)
        } else { state = shared.phase == .paused || shared.phase == .prepared ? .focusPaused : .focusing }
        currentBreakTotalSeconds = shared.isBreak ? (shared.recommendedBreakMinutes ?? shared.plan?.duration ?? 5) * 60 : nil
        sharedRecommendationEligible = (shared.recommendationMinutes ?? 0) >= 90
            && shared.plan?.cyclesEnabled != true
            && ((shared.terminal && (shared.phase != .completed || shared.plan?.successor() == nil))
                || (shared.isBreak && shared.phase == .prepared))
        sharedRecommendationDeferredUntil = shared.recommendationDeferredUntil.map {
            localNow.addingTimeInterval($0.timeIntervalSince(serverNow))
        }
        sessionID = shared.terminal ? nil : shared.id
        sessionTitle = shared.title
        sessionStartedAt = shared.startedAt
        remainingSeconds = shared.terminal
            ? Self.clampedMinutes(defaults.object(forKey: "focusMinutes") as? Int ?? 25) * 60
            : shared.remaining(at: serverNow)
        deadline = shared.deadline.map { localNow.addingTimeInterval($0.timeIntervalSince(serverNow)) }
        activeSegmentStartedAt = nil
        accumulatedFocusSeconds = shared.focusedSeconds(at: serverNow)
        pendingCompletion = nil
        cycle = nil
        transitionGeneration &+= 1
        updateExtendWindow(at: localNow)
        // Shared authority and its private state live in a separate atomic journal, never format 4.
        onTransition?()
    }

    func configureCycle(_ cycle: TimerCycle?) {
        guard !hasSharedAuthority else { return }
        guard state == .ready, pendingCompletion == nil else { return }
        guard self.cycle != cycle else { return }
        completedFocusCount = 0
        self.cycle = cycle
        transitionGeneration &+= 1
        persistSnapshot()
    }

    @discardableResult
    func startOrPause(
        focusMinutes: Int,
        breakMinutes: Int,
        taskTitle: String,
        calendarIdentifier: String,
        sessionID proposedSessionID: UUID = UUID(),
        attributionTarget: FocusAttributionTarget = .none,
        now: Date = .now
    ) -> UUID? {
        guard !hasSharedAuthority else { return nil }
        if state.isRunning {
            synchronizeRemainingTime(at: now)
            guard remainingSeconds > 0 else { return nil }
            if state == .focusing, let segmentStart = activeSegmentStartedAt {
                let segmentEnd = min(now, deadline ?? now)
                accumulatedFocusSeconds += max(0, segmentEnd.timeIntervalSince(segmentStart))
                activeSegmentStartedAt = nil
            }
            state = state.pausedState
            deadline = nil
            transitionGeneration &+= 1
            updateExtendWindow(at: now)
            persistSnapshot()
            return nil
        }

        guard pendingCompletion == nil else { return nil }

        let isNewFocusSession = state == .ready
        if isNewFocusSession {
            lastCompletion = nil
            currentBreakTotalSeconds = nil
            remainingSeconds = Self.clampedMinutes(focusMinutes) * 60
            sessionStartedAt = now
            accumulatedFocusSeconds = 0
            sessionID = proposedSessionID
            activeAttributionTarget = attributionTarget
            sessionTitle = taskTitle
            sessionCalendarIdentifier = calendarIdentifier
            calendarEventIdentifier = nil
            state = .focusPaused
        } else if state == .breakReady {
            if cycle == nil {
                remainingSeconds = Self.clampedBreakMinutes(breakMinutes) * 60
            }
            currentBreakTotalSeconds = remainingSeconds
            state = .breakPaused
        }

        let startsFocus = state == .focusPaused
        deadline = now.addingTimeInterval(TimeInterval(remainingSeconds))
        state = startsFocus ? .focusing : .takingBreak
        activeSegmentStartedAt = startsFocus ? now : nil
        transitionGeneration &+= 1
        updateExtendWindow(at: now)
        persistSnapshot()
        return isNewFocusSession ? sessionID : nil
    }

    /// A recommended pause starts explicitly, with the duration the person selected.
    @discardableResult
    func startRecommendedBreak(minutes: Int, now: Date = .now) -> Bool {
        guard !hasSharedAuthority else { return false }
        guard (state == .ready || state == .breakReady), pendingCompletion == nil else { return false }
        remainingSeconds = Self.clampedBreakMinutes(minutes) * 60
        currentBreakTotalSeconds = remainingSeconds
        state = .takingBreak
        deadline = now.addingTimeInterval(TimeInterval(remainingSeconds))
        activeSegmentStartedAt = nil
        transitionGeneration &+= 1
        updateExtendWindow(at: now)
        persistSnapshot()
        return true
    }

    /// Skip a ready break without abandoning the completed cycle progress.
    @discardableResult
    func prepareFocusAfterBreak(focusMinutes: Int) -> Bool {
        guard !hasSharedAuthority else { return false }
        guard state == .breakReady, pendingCompletion == nil else { return false }
        state = .ready
        currentBreakTotalSeconds = nil
        activeAttributionTarget = nil
        remainingSeconds = Self.clampedMinutes(focusMinutes) * 60
        transitionGeneration &+= 1
        updateExtendWindow()
        persistSnapshot()
        return true
    }

    func clearActiveAttributionTarget() {
        guard activeAttributionTarget != nil else { return }
        activeAttributionTarget = nil
        persistSnapshot()
    }

    /// Adds remaining time without changing active time already measured or cycle progress.
    @discardableResult
    func addFiveMinutes(at now: Date = .now, updateCalendar: Bool = true) -> Bool {
        guard !hasSharedAuthority else { return false }
        guard pendingCompletion == nil, state == .focusing || state == .focusPaused else { return false }
        let remaining = deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? remainingSeconds
        guard remaining > 0, remaining <= 175 * 60 else { return false }
        remainingSeconds = remaining + 300
        if let deadline { self.deadline = deadline.addingTimeInterval(300) }
        transitionGeneration &+= 1
        updateExtendWindow(at: now)
        if updateCalendar, let identifier = calendarEventIdentifier {
            recordCalendarUpdate(identifier: identifier,
                                 endDate: self.deadline ?? now.addingTimeInterval(Double(remainingSeconds)))
        } else {
            persistSnapshot()
        }
        return true
    }

    /// Shortens only the remaining interval; measured active segments stay intact.
    /// Keep a strictly positive remainder so adjustment never completes a session.
    @discardableResult
    func removeFiveMinutes(at now: Date = .now, updateCalendar: Bool = true) -> Bool {
        guard !hasSharedAuthority else { return false }
        guard pendingCompletion == nil, state == .focusing || state == .focusPaused else { return false }
        let remaining = deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? remainingSeconds
        guard remaining > 300 else { return false }
        remainingSeconds = remaining - 300
        if let deadline { self.deadline = deadline.addingTimeInterval(-300) }
        transitionGeneration &+= 1
        updateExtendWindow(at: now)
        if updateCalendar, let identifier = calendarEventIdentifier {
            recordCalendarUpdate(identifier: identifier,
                                 endDate: self.deadline ?? now.addingTimeInterval(Double(remainingSeconds)))
        } else {
            persistSnapshot()
        }
        return true
    }

    /// Uses exactly the same rounding and segment boundaries as the durable completion.
    func interruptionMinutes(at now: Date = .now) -> Int? {
        guard pendingCompletion == nil, state == .focusing || state == .focusPaused else { return nil }
        let active = activeSegmentStartedAt.map {
            max(0, min(now, deadline ?? now).timeIntervalSince($0))
        } ?? 0
        return max(1, Int(ceil((accumulatedFocusSeconds + active) / 60)))
    }

    func shouldRecommendBreak(at now: Date = .now) -> Bool {
        if hasSharedAuthority {
            return sharedRecommendationEligible && (sharedRecommendationDeferredUntil.map { $0 <= now } ?? true)
        }
        return cycle == nil && focusMinutesSinceBreak >= 90 && pendingCompletion == nil
            && (state == .ready || state == .breakReady)
            && (recommendationDeferredUntil.map { $0 <= now } ?? true)
    }

    func deferBreakRecommendation(at now: Date = .now) {
        guard !hasSharedAuthority else { return }
        recommendationDeferredUntil = now.addingTimeInterval(15 * 60)
        persistSnapshot()
    }

    func setFocusDuration(_ minutes: Int) {
        guard state == .ready || state == .focusPaused else { return }
        guard !hasSharedAuthority || state == .ready else { return }
        let seconds = Self.clampedMinutes(minutes) * 60
        guard seconds != remainingSeconds else { return }
        remainingSeconds = seconds
        transitionGeneration &+= 1
        updateExtendWindow()
        if hasSharedAuthority { onTransition?() } else { persistSnapshot() }
    }

    func setCalendarEventIdentifier(_ identifier: String?) {
        guard calendarEventIdentifier != identifier else { return }
        calendarEventIdentifier = identifier
        persistSnapshot()
    }

    func advance(
        to now: Date = .now,
        focusMinutes: Int,
        breakMinutes: Int
    ) -> TimerAdvanceResult? {
        guard !hasSharedAuthority, state.isRunning, let deadline else { return nil }
        remainingSeconds = max(0, Int(ceil(deadline.timeIntervalSince(now))))
        guard remainingSeconds == 0 else {
            updateExtendWindow(at: now)
            return .tick
        }

        self.deadline = nil
        if state == .takingBreak {
            state = .ready
            currentBreakTotalSeconds = nil
            remainingSeconds = Self.clampedMinutes(focusMinutes) * 60
            activeSegmentStartedAt = nil
            transitionGeneration &+= 1
            updateExtendWindow(at: now)
            persistSnapshot()
            return .breakCompleted
        }

        if let segmentStart = activeSegmentStartedAt {
            accumulatedFocusSeconds += max(0, deadline.timeIntervalSince(segmentStart))
        }
        activeSegmentStartedAt = nil

        let completed = CompletedFocusInterval(
            id: sessionID ?? UUID(),
            startedAt: sessionStartedAt ?? deadline,
            completedAt: deadline,
            durationMinutes: max(1, Int(ceil(accumulatedFocusSeconds / 60))),
            calendarEventIdentifier: calendarEventIdentifier,
            title: sessionTitle
        )

        state = .breakReady
        currentBreakTotalSeconds = nil
        let isLongBreak = cycle.map { (completedFocusCount + 1) % $0.sessionsBeforeLongBreak == 0 } ?? false
        remainingSeconds = (isLongBreak ? (cycle?.longBreakMinutes ?? breakMinutes) : Self.clampedBreakMinutes(breakMinutes)) * 60
        pendingCompletion = completed
        transitionGeneration &+= 1
        persistSnapshot()
        return .focusCompleted(completed)
    }

    /// Preserve the active time already spent when the person ends a focus interval early.
    @discardableResult
    func finishFocusEarly(at now: Date = .now, breakMinutes: Int) -> CompletedFocusInterval? {
        guard !hasSharedAuthority else { return nil }
        guard pendingCompletion == nil, state == .focusing || state == .focusPaused else { return nil }
        if state == .focusPaused {
            // advance() shares the same durable completion path, without adding a paused segment.
            activeSegmentStartedAt = nil
        }
        deadline = min(deadline ?? now, now)
        state = .focusing
        guard case .focusCompleted(let completed) = advance(to: now, focusMinutes: 25, breakMinutes: breakMinutes) else {
            return nil
        }
        return completed
    }

    @discardableResult
    func acknowledgeCompletion(id: UUID) -> Bool {
        guard let completed = pendingCompletion, completed.id == id else { return false }
        let (total, overflow) = focusMinutesSinceBreak.addingReportingOverflow(completed.durationMinutes)
        focusMinutesSinceBreak = overflow ? Int.max : total
        if completed.calendarEventIdentifier != nil,
           !pendingCalendarFinalizations.contains(where: { $0.id == completed.id }) {
            pendingCalendarFinalizations.append(completed)
        }
        if let cycle {
            completedFocusCount = (completedFocusCount + 1) % cycle.sessionsBeforeLongBreak
        }
        lastCompletion = completed
        pendingCompletion = nil
        sessionID = nil
        sessionStartedAt = nil
        activeSegmentStartedAt = nil
        accumulatedFocusSeconds = 0
        sessionTitle = ""
        sessionCalendarIdentifier = nil
        calendarEventIdentifier = nil
        transitionGeneration &+= 1
        updateExtendWindow()
        persistSnapshot()
        return shouldRecommendBreak()
    }

    func resetFocusSinceBreak() {
        focusMinutesSinceBreak = 0
        recommendationDeferredUntil = nil
        persistSnapshot()
    }

    @discardableResult
    func reset(focusMinutes: Int, breakMinutes: Int) -> String? {
        guard !hasSharedAuthority else { return nil }
        guard pendingCompletion == nil else { return nil }

        let eventIdentifier = calendarEventIdentifier
        if let eventIdentifier, !eventIdentifier.isEmpty {
            pendingCalendarDeletionIdentifiers.append(eventIdentifier)
            pendingCalendarUpdates.removeAll { $0.identifier == eventIdentifier }
        }

        state = .ready
        lastCompletion = nil
        currentBreakTotalSeconds = nil
        activeAttributionTarget = nil
        completedFocusCount = 0
        remainingSeconds = Self.clampedMinutes(focusMinutes) * 60
        deadline = nil
        activeSegmentStartedAt = nil
        sessionStartedAt = nil
        accumulatedFocusSeconds = 0
        sessionID = nil
        sessionTitle = ""
        sessionCalendarIdentifier = nil
        calendarEventIdentifier = nil
        transitionGeneration &+= 1
        updateExtendWindow()
        persistSnapshot()
        return eventIdentifier
    }

    func recordCalendarUpdate(identifier: String, endDate: Date) {
        guard !identifier.isEmpty,
              !pendingCalendarDeletionIdentifiers.contains(identifier),
              !pendingCalendarFinalizations.contains(where: { $0.calendarEventIdentifier == identifier }) else { return }
        pendingCalendarUpdates.removeAll { $0.identifier == identifier }
        pendingCalendarUpdates.append(PendingCalendarUpdate(identifier: identifier, endDate: endDate))
        persistSnapshot()
    }

    func acknowledgeCalendarUpdate(identifier: String, endDate: Date? = nil) {
        pendingCalendarUpdates.removeAll {
            $0.identifier == identifier && (endDate == nil || $0.endDate == endDate)
        }
        persistSnapshot()
    }

    func acknowledgeCalendarDeletion(identifier: String) {
        pendingCalendarDeletionIdentifiers.removeAll { $0 == identifier }
        persistSnapshot()
    }

    func acknowledgeCalendarFinalization(sessionID: UUID) {
        pendingCalendarFinalizations.removeAll { $0.id == sessionID }
        persistSnapshot()
    }

    private func synchronizeRemainingTime(at now: Date) {
        guard let deadline else { return }
        remainingSeconds = max(0, Int(ceil(deadline.timeIntervalSince(now))))
    }

    private func persistSnapshot() {
        guard !hasSharedAuthority, canPersistSnapshot else { return }
        let snapshot = TimerSnapshot(
            state: state,
            // The deadline is authoritative while running, including after a clock rollback.
            remainingSeconds: state.isRunning ? min(remainingSeconds, 10_800) : remainingSeconds,
            deadline: deadline,
            activeSegmentStartedAt: activeSegmentStartedAt,
            sessionStartedAt: sessionStartedAt,
            accumulatedFocusSeconds: accumulatedFocusSeconds,
            sessionID: sessionID,
            sessionTitle: sessionTitle,
            sessionCalendarIdentifier: sessionCalendarIdentifier,
            calendarEventIdentifier: calendarEventIdentifier,
            pendingCompletion: pendingCompletion,
            pendingCalendarDeletionIdentifiers: pendingCalendarDeletionIdentifiers,
            pendingCalendarUpdates: pendingCalendarUpdates,
            pendingCalendarFinalizations: pendingCalendarFinalizations,
            focusMinutesSinceBreak: focusMinutesSinceBreak,
            cycle: cycle,
            completedFocusCount: completedFocusCount,
            lastCompletion: lastCompletion,
            recommendationDeferredUntil: recommendationDeferredUntil,
            breakTotalSeconds: currentBreakTotalSeconds,
            attributionTarget: activeAttributionTarget
        )
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: storageKey)
        onTransition?()
    }

    private func restoreSnapshot(at now: Date) {
        guard let data = defaults.data(forKey: storageKey) else { return }
        guard let snapshot = try? JSONDecoder().decode(TimerSnapshot.self, from: data),
              snapshot.formatVersion <= TimerSnapshot.currentFormatVersion,
              (0...10_800).contains(snapshot.remainingSeconds),
              snapshot.breakTotalSeconds.map({ (1...10_800).contains($0) }) ?? true,
              snapshot.formatVersion > 0,
              [snapshot.deadline, snapshot.activeSegmentStartedAt, snapshot.sessionStartedAt, snapshot.recommendationDeferredUntil]
                .compactMap({ $0 }).allSatisfy({ $0.timeIntervalSinceReferenceDate.isFinite && abs($0.timeIntervalSinceReferenceDate) < 1e12 }),
              snapshot.accumulatedFocusSeconds.isFinite,
              snapshot.accumulatedFocusSeconds >= 0,
              snapshot.accumulatedFocusSeconds < Double(Int.max / 120) else {
            // Keep the original bytes before making room for a new snapshot. This also
            // protects snapshots written by a newer app version that this build cannot decode.
            quarantineSnapshot(data)
            recoveryMessage = String(localized: "L’état précédent du minuteur était illisible. Une nouvelle session peut être démarrée ; l’historique reste conservé.")
            return
        }

        cycle = snapshot.cycle
        completedFocusCount = cycle.map { min(max(snapshot.completedFocusCount, 0), $0.sessionsBeforeLongBreak - 1) } ?? 0
        state = snapshot.state
        remainingSeconds = snapshot.remainingSeconds
        deadline = snapshot.deadline
        activeSegmentStartedAt = snapshot.activeSegmentStartedAt
        sessionStartedAt = snapshot.sessionStartedAt
        accumulatedFocusSeconds = snapshot.accumulatedFocusSeconds
        sessionID = snapshot.sessionID
        sessionTitle = snapshot.sessionTitle
        sessionCalendarIdentifier = snapshot.sessionCalendarIdentifier
        calendarEventIdentifier = snapshot.calendarEventIdentifier
        lastCompletion = snapshot.lastCompletion
        recommendationDeferredUntil = snapshot.recommendationDeferredUntil
        currentBreakTotalSeconds = (state == .takingBreak || state == .breakPaused) ? snapshot.breakTotalSeconds : nil
        activeAttributionTarget = snapshot.attributionTarget
        pendingCompletion = snapshot.pendingCompletion
        pendingCalendarDeletionIdentifiers = snapshot.pendingCalendarDeletionIdentifiers
        pendingCalendarUpdates = snapshot.pendingCalendarUpdates
        pendingCalendarFinalizations = snapshot.pendingCalendarFinalizations
        if let restoredFocusMinutes = snapshot.focusMinutesSinceBreak {
            focusMinutesSinceBreak = max(0, restoredFocusMinutes)
        }

        if pendingCompletion != nil {
            state = .breakReady
            deadline = nil
            activeSegmentStartedAt = nil
        } else if !state.isRunning {
            deadline = nil
            activeSegmentStartedAt = nil
        }

        if state == .focusing || state == .focusPaused, sessionID == nil {
            // Give a legacy snapshot one durable identity before any external effect is retried.
            sessionID = UUID()
        }

        if state.isRunning {
            guard let deadline else {
                state = state.pausedState
                activeSegmentStartedAt = nil
                persistSnapshot()
                return
            }
            if state == .focusing, activeSegmentStartedAt == nil {
                activeSegmentStartedAt = sessionStartedAt
                    ?? deadline.addingTimeInterval(-TimeInterval(snapshot.remainingSeconds))
            }
            remainingSeconds = max(0, Int(ceil(deadline.timeIntervalSince(now))))
        }
        updateExtendWindow(at: now)
        persistSnapshot()
    }

    private func quarantineSnapshot(_ data: Data) {
        let recoveryKey = Self.recoverySnapshotKeyPrefix + UUID().uuidString
        defaults.set(data, forKey: recoveryKey)
        guard defaults.data(forKey: recoveryKey) == data else {
            canPersistSnapshot = false
            return
        }
        defaults.removeObject(forKey: storageKey)
    }

    private static func clampedBreakMinutes(_ minutes: Int) -> Int {
        min(max(minutes, 1), 30)
    }

    private static func clampedMinutes(_ minutes: Int) -> Int {
        min(max(minutes, 1), 180)
    }
}

private struct TimerSnapshot: Codable {
    static let currentFormatVersion = 4

    let formatVersion: Int
    let state: TimerState
    let remainingSeconds: Int
    let deadline: Date?
    let activeSegmentStartedAt: Date?
    let sessionStartedAt: Date?
    let accumulatedFocusSeconds: TimeInterval
    let sessionID: UUID?
    let sessionTitle: String
    let sessionCalendarIdentifier: String?
    let calendarEventIdentifier: String?
    let pendingCompletion: CompletedFocusInterval?
    let pendingCalendarDeletionIdentifiers: [String]
    let pendingCalendarUpdates: [PendingCalendarUpdate]
    let pendingCalendarFinalizations: [CompletedFocusInterval]
    let focusMinutesSinceBreak: Int?
    let cycle: TimerCycle?
    let completedFocusCount: Int
    let lastCompletion: CompletedFocusInterval?
    let recommendationDeferredUntil: Date?
    let breakTotalSeconds: Int?
    let attributionTarget: FocusAttributionTarget?

    private enum CodingKeys: String, CodingKey {
        case formatVersion, state, remainingSeconds, deadline, activeSegmentStartedAt, sessionStartedAt
        case accumulatedFocusSeconds, sessionID, sessionTitle, sessionCalendarIdentifier
        case calendarEventIdentifier, pendingCompletion, pendingCalendarDeletionIdentifiers, pendingCalendarUpdates
        case pendingCalendarFinalizations, focusMinutesSinceBreak, cycle, completedFocusCount
        case lastCompletion, recommendationDeferredUntil, breakTotalSeconds, attributionTarget
    }

    init(
        state: TimerState,
        remainingSeconds: Int,
        deadline: Date?,
        activeSegmentStartedAt: Date?,
        sessionStartedAt: Date?,
        accumulatedFocusSeconds: TimeInterval,
        sessionID: UUID?,
        sessionTitle: String,
        sessionCalendarIdentifier: String?,
        calendarEventIdentifier: String?,
        pendingCompletion: CompletedFocusInterval?,
        pendingCalendarDeletionIdentifiers: [String],
        pendingCalendarUpdates: [PendingCalendarUpdate],
        pendingCalendarFinalizations: [CompletedFocusInterval],
        focusMinutesSinceBreak: Int?,
        cycle: TimerCycle?,
        completedFocusCount: Int,
        lastCompletion: CompletedFocusInterval? = nil,
        recommendationDeferredUntil: Date? = nil,
        breakTotalSeconds: Int? = nil,
        attributionTarget: FocusAttributionTarget? = nil
    ) {
        self.formatVersion = Self.currentFormatVersion
        self.state = state
        self.remainingSeconds = remainingSeconds
        self.deadline = deadline
        self.activeSegmentStartedAt = activeSegmentStartedAt
        self.sessionStartedAt = sessionStartedAt

        self.accumulatedFocusSeconds = accumulatedFocusSeconds
        self.sessionID = sessionID
        self.sessionTitle = sessionTitle
        self.sessionCalendarIdentifier = sessionCalendarIdentifier
        self.calendarEventIdentifier = calendarEventIdentifier
        self.pendingCompletion = pendingCompletion
        self.pendingCalendarDeletionIdentifiers = pendingCalendarDeletionIdentifiers
        self.pendingCalendarUpdates = pendingCalendarUpdates
        self.pendingCalendarFinalizations = pendingCalendarFinalizations
        self.focusMinutesSinceBreak = focusMinutesSinceBreak
        self.cycle = cycle
        self.completedFocusCount = completedFocusCount
        self.lastCompletion = lastCompletion
        self.recommendationDeferredUntil = recommendationDeferredUntil
        self.breakTotalSeconds = breakTotalSeconds
        self.attributionTarget = attributionTarget
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        formatVersion = try values.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 1
        state = try values.decode(TimerState.self, forKey: .state)
        remainingSeconds = try values.decode(Int.self, forKey: .remainingSeconds)
        deadline = try values.decodeIfPresent(Date.self, forKey: .deadline)
        activeSegmentStartedAt = try values.decodeIfPresent(Date.self, forKey: .activeSegmentStartedAt)
        sessionStartedAt = try values.decodeIfPresent(Date.self, forKey: .sessionStartedAt)
        accumulatedFocusSeconds = try values.decodeIfPresent(TimeInterval.self, forKey: .accumulatedFocusSeconds) ?? 0
        sessionID = try values.decodeIfPresent(UUID.self, forKey: .sessionID)
        sessionTitle = try values.decodeIfPresent(String.self, forKey: .sessionTitle) ?? ""
        sessionCalendarIdentifier = try values.decodeIfPresent(String.self, forKey: .sessionCalendarIdentifier)
        calendarEventIdentifier = try values.decodeIfPresent(String.self, forKey: .calendarEventIdentifier)
        pendingCompletion = try values.decodeIfPresent(CompletedFocusInterval.self, forKey: .pendingCompletion)
        pendingCalendarDeletionIdentifiers = try values.decodeIfPresent([String].self, forKey: .pendingCalendarDeletionIdentifiers) ?? []
        pendingCalendarUpdates = try values.decodeIfPresent([PendingCalendarUpdate].self, forKey: .pendingCalendarUpdates) ?? []
        pendingCalendarFinalizations = try values.decodeIfPresent([CompletedFocusInterval].self, forKey: .pendingCalendarFinalizations) ?? []
        focusMinutesSinceBreak = try values.decodeIfPresent(Int.self, forKey: .focusMinutesSinceBreak)
        cycle = try values.decodeIfPresent(TimerCycle.self, forKey: .cycle)
        completedFocusCount = try values.decodeIfPresent(Int.self, forKey: .completedFocusCount) ?? 0
        lastCompletion = try values.decodeIfPresent(CompletedFocusInterval.self, forKey: .lastCompletion)
        recommendationDeferredUntil = try values.decodeIfPresent(Date.self, forKey: .recommendationDeferredUntil)
        breakTotalSeconds = try values.decodeIfPresent(Int.self, forKey: .breakTotalSeconds)
        attributionTarget = try values.decodeIfPresent(FocusAttributionTarget.self, forKey: .attributionTarget)
    }
}
