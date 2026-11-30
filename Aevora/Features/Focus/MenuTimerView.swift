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
        coordinator.runtime?.process()
        let timer = coordinator.timerSession
        if timer.pendingCompletion != nil {
            _ = try? coordinator.execute(.retryPendingSave, in: container.mainContext)
        } else {
            do {
                _ = try coordinator.execute(
                    .toggle(fallbackTitle: ""),
                    in: container.mainContext
                )
            } catch {
                coordinator.appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : ") + error.localizedDescription
            }
        }
    }

    static func addFiveMinutes() {
        guard let container = AppPersistence.shared.container else { return }
        let coordinator = CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        _ = try? coordinator.execute(.extendByFiveMinutes(), in: container.mainContext)
    }

    static func retryPendingSave() {
        guard let container = AppPersistence.shared.container else { return }
        let coordinator = CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        _ = try? coordinator.execute(.retryPendingSave, in: container.mainContext)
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
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

    var body: some Commands {
        let presentation = FocusPresentation(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        let primaryTitle: LocalizedStringKey = presentation.primaryAction?.titleKey ?? "Suspendre"
        CommandMenu("Minuteur") {
            Button(primaryTitle, systemImage: presentation.primaryActionSymbolName) {
                MacTimerActions.toggle()
            }
            .keyboardShortcut(.return, modifiers: [.command, .shift])
            .disabled(!isStorageAvailable)

            Button("Ajouter 5 minutes", systemImage: "plus") { MacTimerActions.addFiveMinutes() }
                .keyboardShortcut("5", modifiers: [.command, .option])
                .disabled(!isStorageAvailable || !presentation.canExtendByFiveMinutes)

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
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

    var body: some View {
        let presentation = FocusPresentation(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        if isTestHost || presentation.phase == .ready {
            HStack(spacing: 4) {
                Image(systemName: "timer")
                Text("Aevora")
            }
        } else if presentation.isPendingCompletionSave {
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text("Aevora")
            }
        } else if presentation.isRunning {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let live = FocusPresentation(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes, now: context.date)
                HStack(spacing: 4) {
                    Image(systemName: live.stateSymbolName)
                    Text(Duration.seconds(live.displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                        .monospacedDigit()
                }
            }
        } else {
            HStack(spacing: 4) {
                Image(systemName: presentation.stateSymbolName)
                Text(Duration.seconds(presentation.displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                    .monospacedDigit()
            }
        }
    }
}

struct MenuTimerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    let timer: TimerSessionModel
    let onOpen: () -> Void
    let onOpenMiniTimer: () -> Void
    let onToggle: () -> Void
    let onAddFiveMinutes: () -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let presentation = FocusPresentation(
                session: timer,
                focusMinutes: focusMinutes,
                breakMinutes: breakMinutes,
                now: context.date
            )
            let stateTint = presentation.semanticTone.color
            let seconds = presentation.displayedSeconds
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Label(presentation.badgeTitleKey, systemImage: presentation.stateSymbolName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(stateTint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(stateTint.opacity(0.12), in: Capsule())
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 4)
                    Text(presentation.detailedStatusKey)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if presentation.isActiveInterval && !presentation.isBreak && !presentation.activeTitle.isEmpty {
                    Text(verbatim: presentation.activeTitle)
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
                        if let deadline = timer.deadline, presentation.isRunning {
                            Label("Fin à \(deadline.formatted(date: .omitted, time: .shortened))", systemImage: "clock")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if presentation.isActiveInterval && !presentation.isPendingCompletionSave {
                        ProgressView(value: presentation.progress)
                            .tint(stateTint)
                            .accessibilityHidden(true)
                    }
                }

                if presentation.isPendingCompletionSave {
                    Button {
                        MacTimerActions.retryPendingSave()
                    } label: {
                        Label("Réessayer l’enregistrement", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                } else if let primaryAction = presentation.primaryAction {
                    Button(action: onToggle) {
                        Label(primaryAction.titleKey, systemImage: presentation.primaryActionSymbolName)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(stateTint)
                    .controlSize(.large)
                }

                HStack(spacing: 8) {
                    if presentation.canExtendByFiveMinutes {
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
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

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
        let presentation = FocusPresentation(
            session: timer,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            now: now
        )
        let stateTint = presentation.semanticTone.color
        let seconds = presentation.displayedSeconds

        return VStack(spacing: 12) {
            HStack(spacing: 6) {
                Label(presentation.badgeTitleKey, systemImage: presentation.stateSymbolName)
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
                        .trim(from: 0, to: presentation.isActiveInterval ? presentation.progress : 1)
                        .stroke(stateTint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: presentation.stateSymbolName)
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
                    if presentation.isActiveInterval && !presentation.isBreak && !presentation.activeTitle.isEmpty {
                        Text(verbatim: presentation.activeTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(presentation.compactStatusKey)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                if presentation.isPendingCompletionSave {
                    Button {
                        MacTimerActions.retryPendingSave()
                    } label: {
                        Label("Réessayer", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                } else if let primaryAction = presentation.primaryAction {
                    Button {
                        MacTimerActions.toggle()
                    } label: {
                        Label(primaryAction.titleKey, systemImage: presentation.primaryActionSymbolName)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(stateTint)
                }
                if presentation.canExtendByFiveMinutes {
                    Button("+5 min") {
                        MacTimerActions.addFiveMinutes()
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
