import Foundation

/// Typed top-level navigation routes across macOS, iOS, and iPadOS.
/// Integer raw values preserve backward compatibility with Handoff payloads.
nonisolated enum AppRoute: Int, Codable, Hashable, CaseIterable, Sendable {
    case focus = 0
    case history = 1
    case settings = 2
    case tasks = 3
    case statistics = 4
    case plan = 5
    case projects = 6
    case review = 7

    init(handoffTab: Int) {
        self = handoffTab == AppRoute.tasks.rawValue ? .tasks : .focus
    }

    var isHandoffEligible: Bool {
        self == .focus || self == .tasks
    }
}

/// Typed incoming deep links supporting both `aevora://` and legacy `pomodoro://` URLs.
nonisolated enum AppIncomingURL: Equatable, Sendable {
    case surfaceCommand(FocusSurfaceCommand)
    case launch(FocusLaunchRequest)

    init?(url: URL) {
        guard let scheme = url.scheme?.lowercased(),
              ["aevora", "pomodoro"].contains(scheme) else {
            return nil
        }
        switch url.host?.lowercased() {
        case "focus":
            guard let command = FocusSurfaceCommand(url: url) else {
                return nil
            }
            self = .surfaceCommand(command)
        case "start":
            guard let request = FocusLaunchRequest(url: url) else {
                return nil
            }
            self = .launch(request)
        default:
            return nil
        }
    }
}

nonisolated enum FocusSemanticTone: Equatable, Sendable {
    case focus
    case recovery
    case attention
}

nonisolated enum FocusPrimaryAction: Equatable, Sendable {
    case startFocus
    case pause
    case resume
    case startBreak
    case retrySave
}

nonisolated enum FocusPresentationPhase: Equatable, Sendable {
    case ready
    case focusing
    case focusPaused
    case breakReady
    case takingBreak
    case breakPaused
    case awaitingFinalization(isBreak: Bool)
    case pendingCompletionSave
}

/// Pure, derived presentation state computed from the single timer engine without creating a second state machine.
nonisolated struct FocusPresentation: Equatable, Sendable {
    let phase: FocusPresentationPhase
    let displayedSeconds: Int
    let progress: Double
    let activeTitle: String
    let completionTitle: String?

    init(
        state: TimerState,
        hasPendingCompletion: Bool,
        remainingSeconds: Int,
        deadline: Date?,
        focusMinutes: Int,
        breakMinutes: Int,
        progress: Double,
        sessionTitle: String = "",
        completionTitle: String? = nil,
        now: Date = .now
    ) {
        let clampedFocusMinutes = min(max(focusMinutes, 1), 180)
        self.progress = min(max(progress, 0), 1)
        self.activeTitle = sessionTitle
        self.completionTitle = completionTitle

        if hasPendingCompletion {
            self.phase = .pendingCompletionSave
            self.displayedSeconds = max(0, remainingSeconds)
            return
        }

        if state.isRunning, let deadline, deadline <= now {
            self.phase = .awaitingFinalization(isBreak: state.isBreak)
            self.displayedSeconds = 0
            return
        }

        switch state {
        case .ready:
            self.phase = .ready
            self.displayedSeconds = clampedFocusMinutes * 60
        case .focusing:
            self.phase = .focusing
            self.displayedSeconds = deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? max(0, remainingSeconds)
        case .focusPaused:
            self.phase = .focusPaused
            self.displayedSeconds = max(0, remainingSeconds)
        case .breakReady:
            self.phase = .breakReady
            self.displayedSeconds = max(0, remainingSeconds)
        case .takingBreak:
            self.phase = .takingBreak
            self.displayedSeconds = deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? max(0, remainingSeconds)
        case .breakPaused:
            self.phase = .breakPaused
            self.displayedSeconds = max(0, remainingSeconds)
        }
    }

    @MainActor
    init(
        session: TimerSessionModel,
        focusMinutes: Int,
        breakMinutes: Int,
        now: Date = .now
    ) {
        self.init(
            state: session.state,
            hasPendingCompletion: session.pendingCompletion != nil,
            remainingSeconds: session.remainingSeconds,
            deadline: session.deadline,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            progress: session.intervalProgress(breakMinutes: breakMinutes, now: now),
            sessionTitle: session.sessionTitle,
            completionTitle: session.lastCompletion?.title,
            now: now
        )
    }

    /// Live presentation for 1 Hz leaf views: while running with a deadline, derives remaining time and progress
    /// without reading `session.remainingSeconds`, avoiding double invalidations with `TimerRuntime` ticks.
    @MainActor
    static func live(
        session: TimerSessionModel,
        focusMinutes: Int,
        breakMinutes: Int,
        now: Date = .now
    ) -> FocusPresentation {
        if session.pendingCompletion != nil || !session.state.isRunning || session.deadline == nil {
            return FocusPresentation(
                session: session,
                focusMinutes: focusMinutes,
                breakMinutes: breakMinutes,
                now: now
            )
        }
        let displayed = session.liveDisplayedSeconds(focusMinutes: focusMinutes, at: now)
        return FocusPresentation(
            state: session.state,
            hasPendingCompletion: false,
            remainingSeconds: displayed,
            deadline: session.deadline,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            progress: session.intervalProgress(breakMinutes: breakMinutes, now: now),
            sessionTitle: session.sessionTitle,
            completionTitle: session.lastCompletion?.title,
            now: now
        )
    }

    /// Coarse presentation for structural containers and controls: avoids 1 Hz `remainingSeconds` and `intervalProgress`
    /// reads while running, updating only on state, deadline, title, or extend-window boundary changes.
    @MainActor
    static func coarse(
        session: TimerSessionModel,
        focusMinutes: Int,
        breakMinutes: Int,
        now: Date = .now
    ) -> FocusPresentation {
        if session.pendingCompletion != nil || !session.state.isRunning {
            return FocusPresentation(
                session: session,
                focusMinutes: focusMinutes,
                breakMinutes: breakMinutes,
                now: now
            )
        }
        let placeholderSeconds: Int
        if session.deadline != nil {
            placeholderSeconds = session.isWithinExtendWindow ? (session.isWithinShortenWindow ? 600 : 60) : 180 * 60
        } else {
            placeholderSeconds = 60
        }
        return FocusPresentation(
            state: session.state,
            hasPendingCompletion: false,
            remainingSeconds: placeholderSeconds,
            deadline: session.deadline,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            progress: 1,
            sessionTitle: session.sessionTitle,
            completionTitle: session.lastCompletion?.title,
            now: now
        )
    }

    var isActiveInterval: Bool {
        phase != .ready
    }

    var isRunning: Bool {
        phase == .focusing || phase == .takingBreak
    }

    var isPaused: Bool {
        phase == .focusPaused || phase == .breakPaused
    }

    var isBreak: Bool {
        switch phase {
        case .breakReady, .takingBreak, .breakPaused, .awaitingFinalization(isBreak: true):
            return true
        case .ready, .focusing, .focusPaused, .awaitingFinalization(isBreak: false), .pendingCompletionSave:
            return false
        }
    }

    var isPendingCompletionSave: Bool {
        phase == .pendingCompletionSave
    }

    var isAwaitingFinalization: Bool {
        if case .awaitingFinalization = phase {
            return true
        }
        return false
    }

    var hasActiveLocalWork: Bool {
        isRunning || isPaused || isPendingCompletionSave || isAwaitingFinalization
    }

    var isFocusDurationAdjustable: Bool {
        phase == .ready || phase == .focusPaused
    }

    var canExtendByFiveMinutes: Bool {
        isActiveInterval && !isBreak && !isPendingCompletionSave && !isAwaitingFinalization
            && displayedSeconds > 0 && displayedSeconds <= 175 * 60
    }

    var canShortenByFiveMinutes: Bool {
        isActiveInterval && !isBreak && !isPendingCompletionSave && !isAwaitingFinalization
            && displayedSeconds > 300
    }

    var canAbandonOrFinish: Bool {
        isActiveInterval && !isPendingCompletionSave
    }

    var canPrepareTaskOrProfile: Bool {
        phase == .ready || phase == .breakReady
    }

    var canRestoreBackup: Bool {
        phase == .ready
    }

    var semanticTone: FocusSemanticTone {
        switch phase {
        case .pendingCompletionSave, .focusPaused, .breakPaused:
            return .attention
        case .breakReady, .takingBreak, .awaitingFinalization(isBreak: true):
            return .recovery
        case .ready, .focusing, .awaitingFinalization(isBreak: false):
            return .focus
        }
    }

    var primaryAction: FocusPrimaryAction? {
        switch phase {
        case .pendingCompletionSave:
            return .retrySave
        case .ready:
            return .startFocus
        case .focusing, .takingBreak:
            return .pause
        case .focusPaused, .breakPaused:
            return .resume
        case .breakReady:
            return .startBreak
        case .awaitingFinalization:
            return nil
        }
    }

    var stateSymbolName: String {
        switch phase {
        case .pendingCompletionSave:
            return "exclamationmark.triangle.fill"
        case .focusPaused, .breakPaused:
            return "pause.fill"
        case .breakReady, .takingBreak, .awaitingFinalization(isBreak: true):
            return "leaf.fill"
        case .ready, .focusing, .awaitingFinalization(isBreak: false):
            return "timer"
        }
    }

    var primaryActionSymbolName: String {
        switch primaryAction {
        case .retrySave:
            return "arrow.clockwise"
        case .pause:
            return "pause.fill"
        case .startFocus, .resume, .startBreak:
            return "play.fill"
        case .none:
            return "timer"
        }
    }

    /// Accessibility duration string without 1 Hz VoiceOver churn while actively counting down.
    /// While running, rounds up to whole minutes (and holds steady under 1 minute) so VoiceOver updates
    /// at most once per minute; when paused, ready, or adjustable, reports exact units in `locale`.
    static func accessibleRemainingDescription(
        seconds: Int,
        isRunning: Bool,
        locale: Locale = .current,
        bundle: Bundle? = nil
    ) -> String {
        let clamped = max(0, seconds)
        if isRunning {
            if clamped >= 60 {
                let roundedMinutes = (clamped + 59) / 60
                return Duration.seconds(roundedMinutes * 60)
                    .formatted(.units(allowed: [.hours, .minutes], width: .wide).locale(locale))
            } else if clamped > 0 {
                let resolvedBundle = bundle ?? .aevoraLocalized(for: locale)
                return String(localized: "Moins d’une minute", bundle: resolvedBundle, locale: locale)
            } else {
                return Duration.seconds(0)
                    .formatted(.units(allowed: [.seconds], width: .wide).locale(locale))
            }
        }
        if clamped == 0 {
            return Duration.seconds(0)
                .formatted(.units(allowed: [.seconds], width: .wide).locale(locale))
        }
        return Duration.seconds(clamped)
            .formatted(.units(allowed: [.hours, .minutes, .seconds], width: .wide).locale(locale))
    }
}
