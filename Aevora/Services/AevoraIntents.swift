import AppIntents
import Foundation
import SwiftData

enum AevoraCommand: String {
    case start, pause, resume
}

/// Commands are idempotent: replaying "pause" never resumes a paused interval.
@MainActor
enum AevoraCommands {
    @discardableResult
    static func execute(
        _ command: AevoraCommand,
        minutes: Int = 25,
        title: String = "",
        commandID: String? = nil,
        container: ModelContainer? = nil,
        coordinator: CalendarCoordinator? = nil
    ) throws -> FocusCommandOutcome {
        let coordinator = coordinator ?? CalendarCoordinator.shared
        guard let container = container ?? AppPersistence.shared.container else {
            throw FocusIntentError.storageUnavailable
        }
        coordinator.configureRuntime(container: container)
        coordinator.runtime?.process()
        let focusCommand: FocusCommand
        switch command {
        case .start:
            if case .failure(.tooLongUTF8(let actualBytes, let maxBytes)) = TitleValidation.validateOptional(title) {
                throw FocusIntentError.titleTooLong(actualBytes: actualBytes, maxBytes: maxBytes)
            }
            focusCommand = .startFocus(
                attribution: .none,
                fallbackTitle: title,
                focusDuration: min(max(minutes, 1), 180)
            )
        case .pause:
            focusCommand = .pause
        case .resume:
            focusCommand = .resume
        }
        coordinator.focusRequest = UUID()
        do {
            return try coordinator.execute(
                focusCommand,
                context: FocusCommandContext(commandID: commandID),
                in: container.mainContext
            )
        } catch let error as FocusStartPreparationError {
            switch error {
            case .taskMissing: throw FocusIntentError.taskMissing
            case .projectMissing: throw FocusIntentError.projectMissing
            case .titleTooLong(let actualBytes, let maxBytes):
                throw FocusIntentError.titleTooLong(actualBytes: actualBytes, maxBytes: maxBytes)
            }
        }
    }
}

struct StartFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Démarrer une concentration"
    static let description = IntentDescription("Démarre une concentration dans Aevora sans remplacer une session existante.")
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Durée en minutes", default: 25, inclusiveRange: (1, 180))
    var minutes: Int
    @Parameter(title: "Tâche", default: "")
    var task: String

    static var parameterSummary: some ParameterSummary {
        Summary("Se concentrer pendant \(\.$minutes) minutes") { \.$task }
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await AevoraCommands.execute(.start, minutes: minutes, title: task)
        switch outcome {
        case .queued:
            return .result(dialog: "Commande en attente de confirmation iCloud")
        case .executed, .rejected(.duplicateCommand):
            return .result(dialog: "Commande reçue. Consultez Aevora pour son état.")
        case .rejected, .failed:
            throw FocusIntentError.timerBusy
        }
    }
}

struct PauseFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Suspendre le minuteur"
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await AevoraCommands.execute(.pause)
        switch outcome {
        case .queued: return .result(dialog: "Commande en attente de confirmation iCloud")
        case .executed: return .result(dialog: "Minuteur suspendu.")
        case .rejected(.duplicateCommand): return .result(dialog: "Commande reçue. Consultez Aevora pour son état.")
        case .rejected, .failed: throw FocusIntentError.timerBusy
        }
    }
}

struct ResumeFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Reprendre le minuteur"
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await AevoraCommands.execute(.resume)
        switch outcome {
        case .queued: return .result(dialog: "Commande en attente de confirmation iCloud")
        case .executed: return .result(dialog: "Minuteur repris.")
        case .rejected(.duplicateCommand): return .result(dialog: "Commande reçue. Consultez Aevora pour son état.")
        case .rejected, .failed: throw FocusIntentError.timerBusy
        }
    }
}

struct FocusStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Consulter le minuteur"
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    func perform() async throws -> some IntentResult & ReturnsValue<String> {
        let status = await MainActor.run {
            let coordinator = CalendarCoordinator.shared
            if let container = AppPersistence.shared.container {
                coordinator.configureRuntime(container: container)
                coordinator.runtime?.process()
            }
            if let shared = coordinator.sharedFocus, shared.enabled,
               shared.pending || shared.message != nil {
                return shared.status
            }
            let timer = coordinator.timerSession
            if timer.pendingCompletion != nil {
                return String(localized: "Enregistrement en attente")
            }
            let remaining = timer.deadline.map { max(0, Int(ceil($0.timeIntervalSinceNow))) } ?? timer.remainingSeconds
            let label = timer.isBreak ? String(localized: "Pause") : String(localized: "Concentration")
            let state = timer.isRunning ? String(localized: "en cours")
                : (timer.state == .focusPaused || timer.state == .breakPaused
                   ? String(localized: "en suspens") : String(localized: "prêt"))
            return String(localized: "\(label) \(state) : \(remaining / 60) min \(remaining % 60) s")
        }
        return .result(value: status)
    }
}

struct AevoraShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartFocusIntent(),
                    phrases: ["Démarrer une concentration avec \(.applicationName)"],
                    shortTitle: "Se concentrer", systemImageName: "timer")
        AppShortcut(intent: PauseFocusIntent(),
                    phrases: ["Suspendre le minuteur dans \(.applicationName)"],
                    shortTitle: "Suspendre", systemImageName: "pause.fill")
        AppShortcut(intent: ResumeFocusIntent(),
                    phrases: ["Reprendre le minuteur dans \(.applicationName)"],
                    shortTitle: "Reprendre", systemImageName: "play.fill")
        AppShortcut(intent: StartProfileFocusIntent(),
                    phrases: ["Démarrer un profil avec \(.applicationName)"],
                    shortTitle: "Choisir un profil", systemImageName: "slider.horizontal.3")
        AppShortcut(intent: StartTaskFocusIntent(),
                    phrases: ["Choisir une tâche avec \(.applicationName)"],
                    shortTitle: "Choisir une tâche", systemImageName: "checklist")
        AppShortcut(intent: StartProjectFocusIntent(),
                    phrases: ["Choisir un projet avec \(.applicationName)"],
                    shortTitle: "Choisir un projet", systemImageName: "folder")
        AppShortcut(intent: FocusStatusIntent(),
                    phrases: ["Consulter le minuteur dans \(.applicationName)"],
                    shortTitle: "Temps restant", systemImageName: "clock")
    }
}
