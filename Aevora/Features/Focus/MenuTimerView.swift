#if os(macOS)
import SwiftUI
import SwiftData
import AppKit

@MainActor
enum MacTimerActions {
    static func toggle() {
        guard let container = AppPersistence.shared.container else { return }
        let coordinator = CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        let timer = coordinator.timerSession
        if timer.pendingCompletion != nil {
            coordinator.runtime?.finishPending()
        } else if timer.state == .ready {
            do {
                _ = try coordinator.startFocus(attribution: .none, fallbackTitle: "", in: container.mainContext)
            } catch {
                coordinator.appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : ") + error.localizedDescription
            }
        } else {
            coordinator.toggleTimer(taskName: timer.sessionTitle)
        }
    }

    static func addFiveMinutes() {
        let coordinator = CalendarCoordinator.shared
        let calendarEnabled = UserDefaults.standard.bool(forKey: "calendarEnabled")
        guard coordinator.timerSession.addFiveMinutes(updateCalendar: calendarEnabled) else { return }
        if calendarEnabled {
            Task { await coordinator.processPendingCalendarUpdates() }
        }
    }

    static func showMainWindow(using openWindow: OpenWindowAction) {
        let miniTitle = String(localized: "Mini-minuteur")
        if let window = NSApplication.shared.windows.first(where: {
            $0.canBecomeMain && !$0.isSheet && $0.identifier?.rawValue != "mini-timer" && $0.title != miniTitle
        }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
        NSApplication.shared.activate()
        CalendarCoordinator.shared.focusRequest = UUID()
    }
}

struct MacTimerCommands: Commands {
    let isStorageAvailable: Bool
    @Binding var showsMenuBarTimer: Bool
    @Environment(\.openWindow) private var openWindow
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

    private var primaryTitle: LocalizedStringKey {
        if timer.pendingCompletion != nil { return "Réessayer l’enregistrement" }
        if timer.isRunning { return "Suspendre" }
        if timer.state == .ready { return "Démarrer" }
        return timer.state == .breakReady ? "Commencer la pause" : "Reprendre"
    }

    private var canAddTime: Bool {
        timer.pendingCompletion == nil && !timer.isBreak && timer.hasStarted
            && timer.remainingSeconds > 0 && timer.remainingSeconds <= 175 * 60
            && (timer.deadline.map { $0 > .now } ?? true)
    }

    var body: some Commands {
        CommandMenu("Minuteur") {
            Button(primaryTitle, systemImage: timer.pendingCompletion != nil ? "arrow.clockwise" : timer.isRunning ? "pause.fill" : "play.fill") {
                MacTimerActions.toggle()
            }
            .keyboardShortcut(.return, modifiers: [.command, .shift])
            .disabled(!isStorageAvailable)

            Button("Ajouter 5 minutes", systemImage: "plus") { MacTimerActions.addFiveMinutes() }
                .keyboardShortcut("5", modifiers: [.command, .option])
                .disabled(!isStorageAvailable || !canAddTime)

            Divider()
            Button("Ouvrir le minuteur", systemImage: "timer") {
                MacTimerActions.showMainWindow(using: openWindow)
            }
            .keyboardShortcut("1")

            Button("Mini-minuteur", systemImage: "macwindow.on.rectangle") {
                openWindow(id: "mini-timer")
                NSApplication.shared.activate()
            }
            .keyboardShortcut("m", modifiers: [.command, .option])
            .disabled(!isStorageAvailable)

            Divider()
            Toggle("Afficher dans la barre des menus", isOn: $showsMenuBarTimer)
        }
    }
}

/// Identifiable even at rest, without periodic updates until an interval is active.
struct MenuBarTimerLabel: View {
    let isTestHost: Bool
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

    var body: some View {
        if isTestHost || timer.state == .ready {
            HStack(spacing: 4) {
                Image(systemName: "timer")
                Text("Aevora")
            }
        } else if timer.pendingCompletion != nil {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text("Aevora")
            }
        } else if timer.isRunning {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = timer.deadline.map { max(0, Int(ceil($0.timeIntervalSince(context.date)))) } ?? timer.remainingSeconds
                HStack(spacing: 4) {
                    Image(systemName: timer.isBreak ? "leaf.fill" : "timer")
                    Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                        .monospacedDigit()
                }
            }
        } else {
            HStack(spacing: 4) {
                Image(systemName: timer.isBreak ? "leaf.fill" : "pause.fill")
                Text(Duration.seconds(timer.remainingSeconds).formatted(.time(pattern: .minuteSecond)))
                    .monospacedDigit()
            }
        }
    }
}

struct MenuTimerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("breakMinutes") private var breakMinutes = 5
    let timer: TimerSessionModel
    let onOpen: () -> Void
    let onOpenMiniTimer: () -> Void
    let onToggle: () -> Void
    let onAddFiveMinutes: () -> Void

    private var stateTint: Color {
        if timer.pendingCompletion != nil || timer.state == .focusPaused || timer.state == .breakPaused {
            return .orange
        }
        if timer.isBreak { return .green }
        return .accentColor
    }

    private var stateSymbol: String {
        if timer.pendingCompletion != nil { return "exclamationmark.triangle.fill" }
        if timer.state == .focusPaused || timer.state == .breakPaused { return "pause.fill" }
        if timer.isBreak { return "leaf.fill" }
        return "timer"
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let expired = timer.deadline.map { $0 <= context.date } ?? false
            let seconds = timer.deadline.map { max(0, Int(ceil($0.timeIntervalSince(context.date)))) } ?? timer.remainingSeconds
            let progress = timer.intervalProgress(breakMinutes: breakMinutes, now: context.date)
            let canAddFive = timer.hasStarted && !timer.isBreak && !expired && timer.pendingCompletion == nil
                && seconds > 0 && seconds <= 175 * 60
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Label(timer.isBreak ? "Pause" : "Concentration", systemImage: stateSymbol)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(stateTint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(stateTint.opacity(0.12), in: Capsule())
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 4)
                    Text(timer.pendingCompletion != nil ? "Enregistrement à réessayer"
                         : expired ? "Intervalle terminé. Finalisation en cours."
                         : timer.isRunning ? "En cours"
                         : timer.state == .ready ? "Prêt à démarrer"
                         : timer.state == .breakReady ? "Pause prête" : "En pause")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if timer.hasStarted && !timer.isBreak && !timer.sessionTitle.isEmpty {
                    Text(verbatim: timer.sessionTitle)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                            .font(.system(size: 38, weight: .light).monospacedDigit())
                            .contentTransition(reduceMotion ? .identity : .numericText())
                            .accessibilityLabel("Temps restant")
                            .accessibilityValue("\(seconds / 60) minutes et \(seconds % 60) secondes")
                        Spacer(minLength: 8)
                        if let deadline = timer.deadline, timer.isRunning, !expired {
                            Label("Fin à \(deadline.formatted(date: .omitted, time: .shortened))", systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if timer.hasStarted && timer.pendingCompletion == nil {
                        ProgressView(value: progress)
                            .tint(stateTint)
                            .accessibilityHidden(true)
                    }
                }

                if timer.pendingCompletion != nil {
                    Button {
                        CalendarCoordinator.shared.runtime?.finishPending()
                    } label: {
                        Label("Réessayer l’enregistrement", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else if !expired {
                    Button(action: onToggle) {
                        Label(
                            timer.isRunning ? "Suspendre"
                            : timer.state == .breakReady ? "Commencer la pause"
                            : timer.state == .ready ? "Démarrer" : "Reprendre",
                            systemImage: timer.isRunning ? "pause.fill" : "play.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(stateTint)
                    .controlSize(.large)
                }

                HStack(spacing: 8) {
                    if canAddFive {
                        Button("+5 min", action: onAddFiveMinutes)
                            .buttonStyle(.bordered)
                    }
                    Button(action: onOpenMiniTimer) {
                        Label("Mini-minuteur", systemImage: "macwindow.on.rectangle")
                            .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.bordered)
                    .help("Mini-minuteur")
                    .accessibilityLabel("Mini-minuteur")
                    Button(action: onOpen) {
                        Label("Ouvrir le minuteur", systemImage: "arrow.up.forward.app")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Divider()
                Text("Fermer la fenêtre laisse le minuteur actif. Quitter Aevora arrête son exécution jusqu’à la prochaine ouverture.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(18)
            .frame(width: 300, alignment: .leading)
        }
    }
}

struct MenuTimerAccess: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        MenuTimerView(
            timer: CalendarCoordinator.shared.timerSession,
            onOpen: showWindow,
            onOpenMiniTimer: {
                openWindow(id: "mini-timer")
                NSApplication.shared.activate()
            },
            onToggle: {
                MacTimerActions.toggle()
            },
            onAddFiveMinutes: {
                MacTimerActions.addFiveMinutes()
            }
        )
    }

    private func showWindow() {
        MacTimerActions.showMainWindow(using: openWindow)
    }
}

/// Opt-in floating compact timer window on macOS sharing the single coordinator engine.
struct MiniTimerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

    private var stateTint: Color {
        if timer.pendingCompletion != nil || timer.state == .focusPaused || timer.state == .breakPaused {
            return .orange
        }
        if timer.isBreak { return .green }
        return .accentColor
    }

    private var stateSymbol: String {
        if timer.pendingCompletion != nil { return "exclamationmark.triangle.fill" }
        if timer.state == .focusPaused || timer.state == .breakPaused { return "pause.fill" }
        if timer.isBreak { return "leaf.fill" }
        return "timer"
    }

    var body: some View {
        Group {
            if timer.isRunning {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    content(now: context.date)
                }
            } else {
                content(now: .now)
            }
        }
        .frame(width: 248)
        .background(.ultraThinMaterial)
        .gesture(WindowDragGesture())
        .allowsWindowActivationEvents(true)
    }

    private func content(now: Date) -> some View {
        let expired = timer.deadline.map { $0 <= now } ?? false
        let seconds = timer.deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? timer.remainingSeconds
        let progress = timer.intervalProgress(breakMinutes: breakMinutes, now: now)
        let canAddFive = timer.hasStarted && !timer.isBreak && !expired && timer.pendingCompletion == nil
            && seconds > 0 && seconds <= 175 * 60

        return VStack(spacing: 12) {
            HStack(spacing: 6) {
                Label(timer.isBreak ? "Pause" : "Concentration", systemImage: stateSymbol)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(stateTint)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(stateTint.opacity(0.14), in: Capsule())
                Spacer(minLength: 4)
                Button {
                    showMainWindow()
                } label: {
                    Image(systemName: "arrow.up.forward.app")
                        .font(.caption.weight(.semibold))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Ouvrir le minuteur")
                .accessibilityLabel("Ouvrir le minuteur")
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .help("Fermer")
                .accessibilityLabel("Fermer")
            }

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(stateTint.opacity(0.18), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: timer.hasStarted ? progress : 1)
                        .stroke(stateTint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: stateSymbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(stateTint)
                }
                .frame(width: 44, height: 44)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                        .font(.system(size: 32, weight: .light).monospacedDigit())
                        .contentTransition(reduceMotion ? .identity : .numericText())
                        .accessibilityLabel("Temps restant")
                        .accessibilityValue("\(seconds / 60) minutes et \(seconds % 60) secondes")
                    if timer.hasStarted && !timer.isBreak && !timer.sessionTitle.isEmpty {
                        Text(verbatim: timer.sessionTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(timer.pendingCompletion != nil ? "Enregistrement à réessayer"
                             : timer.isRunning ? "En cours"
                             : timer.state == .ready ? "Prêt à démarrer"
                             : timer.state == .breakReady ? "Pause prête" : "En pause")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                if timer.pendingCompletion != nil {
                    Button {
                        CalendarCoordinator.shared.runtime?.finishPending()
                    } label: {
                        Label("Réessayer", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                } else if !expired {
                    Button {
                        let coordinator = CalendarCoordinator.shared
                        guard coordinator.timerSession.pendingCompletion == nil else { return }
                        if coordinator.timerSession.state == .ready {
                            do {
                                _ = try coordinator.startFocus(attribution: .none, fallbackTitle: "")
                            } catch {
                                coordinator.appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : ") + error.localizedDescription
                            }
                        } else {
                            coordinator.toggleTimer(taskName: timer.sessionTitle)
                        }
                    } label: {
                        Label(
                            timer.isRunning ? "Suspendre"
                            : timer.state == .breakReady ? "Commencer la pause"
                            : timer.state == .ready ? "Démarrer" : "Reprendre",
                            systemImage: timer.isRunning ? "pause.fill" : "play.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(stateTint)
                }
                if canAddFive {
                    Button("+5 min") {
                        let coordinator = CalendarCoordinator.shared
                        guard coordinator.timerSession.addFiveMinutes(updateCalendar: calendarEnabled) else { return }
                        if calendarEnabled {
                            Task { await coordinator.processPendingCalendarUpdates() }
                        }
                    }
                    .buttonStyle(.bordered)
                }
            }
            .controlSize(.regular)
            .buttonBorderShape(.capsule)
        }
        .padding(14)
    }

    private func showMainWindow() {
        MacTimerActions.showMainWindow(using: openWindow)
    }
}
#endif
