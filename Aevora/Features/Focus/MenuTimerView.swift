#if os(macOS)
import SwiftUI
import AppKit

struct MenuTimerView: View {
    let timer: TimerSessionModel
    let onOpen: () -> Void
    let onToggle: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let expired = timer.deadline.map { $0 <= context.date } ?? false
            let seconds = timer.deadline.map { max(0, Int(ceil($0.timeIntervalSince(context.date)))) } ?? timer.remainingSeconds
            VStack(alignment: .leading, spacing: 16) {
                Text(timer.isBreak ? "Pause" : "Concentration")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                    .font(.largeTitle.monospacedDigit())
                    .accessibilityLabel("Temps restant")
                    .accessibilityValue("\(seconds / 60) minutes et \(seconds % 60) secondes")
                Text(timer.pendingCompletion != nil ? "Enregistrement à réessayer."
                     : expired ? "Intervalle terminé. Finalisation en cours."
                     : timer.isRunning ? "En cours"
                     : timer.state == .ready ? "Prêt à démarrer"
                     : timer.state == .breakReady ? "Pause prête" : "En pause")
                    .font(.subheadline).foregroundStyle(.secondary)
                if timer.pendingCompletion != nil {
                    Button("Réessayer l’enregistrement") { CalendarCoordinator.shared.runtime?.finishPending() }
                }
                if timer.hasStarted && !expired && timer.pendingCompletion == nil {
                    Button(timer.isRunning ? "Suspendre" : timer.state == .breakReady ? "Commencer la pause" : "Reprendre",
                           systemImage: timer.isRunning ? "pause.fill" : "play.fill", action: onToggle)
                }
                Text("Fermer la fenêtre laisse le minuteur actif. Quitter Aevora arrête son exécution jusqu’à la prochaine ouverture.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Ouvrir le minuteur", systemImage: "arrow.up.forward.app", action: onOpen)
            }
            .padding(20)
            .frame(width: 280, alignment: .leading)
        }
    }
}

struct MenuTimerAccess: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        MenuTimerView(timer: CalendarCoordinator.shared.timerSession, onOpen: showWindow) {
            let coordinator = CalendarCoordinator.shared
            let timer = coordinator.timerSession
            guard timer.hasStarted, timer.pendingCompletion == nil else { return }
            coordinator.toggleTimer(taskName: timer.sessionTitle)
        }
    }

    private func showWindow() {
        if let window = NSApplication.shared.windows.first(where: { $0.canBecomeMain && !$0.isSheet }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
        NSApplication.shared.activate()
        CalendarCoordinator.shared.focusRequest = UUID()
    }
}
#endif
