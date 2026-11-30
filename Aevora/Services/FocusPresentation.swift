import Foundation

/// Typed top-level navigation routes across macOS, iOS, and iPadOS.
/// Integer raw values preserve backward compatibility with Handoff payloads.
nonisolated enum AppRoute: Int, Codable, Hashable, CaseIterable, Sendable {
    case focus = 0
    case history = 1
    case settings = 2
    case tasks = 3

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
        case .startFocus, .resume, .startBreak, .none:
            return "play.fill"
        }
    }
}
