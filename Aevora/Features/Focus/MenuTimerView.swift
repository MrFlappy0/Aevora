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

    static func showMainWindow(using openWindow: OpenWindowAction, route: AppRoute = .focus) {
        let miniTitle = String(localized: "Mini-minuteur")
        if let window = NSApplication.shared.windows.first(where: {
            $0.canBecomeMain && !$0.isSheet && $0.identifier?.rawValue != "mini-timer" && $0.title != miniTitle
        }) {
            window.makeKeyAndOrderFront(nil)
        } else {
            openWindow(id: "main")
        }
        NSApplication.shared.activate()
        if route == .focus {
            CalendarCoordinator.shared.focusRequest = UUID()
        } else {
            CalendarCoordinator.shared.requestedRoute = route
        }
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
                        .frame(minWidth: 48, alignment: .trailing)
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
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.openWindow) private var openWindow
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @Binding private var draft: FocusPreparationDraft
    @Binding private var initialized: Bool
    @State private var contentHeight: CGFloat = 600
    @State private var visible = true
    let coordinator: CalendarCoordinator

    init(coordinator: CalendarCoordinator? = nil, draft: Binding<FocusPreparationDraft>,
         initialized: Binding<Bool> = .constant(true)) {
        self.coordinator = coordinator ?? .shared
        _draft = draft
        _initialized = initialized
    }

    var body: some View {
        Group {
            if visible { content }
            else { Color.clear.frame(width: 348, height: 1) }
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }

    @ViewBuilder
    private var content: some View {
        let timer = coordinator.timerSession
        let profiles = FocusProfile.read(storedProfiles)
        let minutes = profiles.first { $0.id == draft.profileID }?.focusMinutes ?? draft.minutes
        let presentation = FocusPresentation(session: timer, focusMinutes: minutes, breakMinutes: breakMinutes)
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraStatusPill(title: presentation.badgeTitleKey,
                                 systemImage: presentation.stateSymbolName,
                                 role: presentation.semanticRole)
                MacFocusReadout(timer: timer, focusMinutes: minutes, breakMinutes: breakMinutes)
                if presentation.hasActiveLocalWork && !presentation.activeTitle.isEmpty {
                    Text(verbatim: presentation.activeTitle)
                        .font(.subheadline.weight(.medium)).lineLimit(3)
                }
                if let cycle = timer.cycle {
                    Text("Cycle : \(timer.completedFocusCount + 1) / \(cycle.sessionsBeforeLongBreak)")
                        .font(.caption).foregroundStyle(palette.textSecondary)
                }
                Text(presentation.detailedStatusKey)
                    .font(.caption).foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if presentation.phase == .ready {
                    MenuPreparationView(draft: $draft)
                }
                MacFocusControls(coordinator: coordinator, presentation: presentation, draft: draft)
                Divider()
                MenuDailySummary {
                    MacTimerActions.showMainWindow(using: openWindow, route: .history)
                }
                Divider()
                HStack {
                    Button("Mini-minuteur", systemImage: "macwindow.on.rectangle") {
                        openWindow(id: "mini-timer")
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle())
                    Button("Ouvrir le minuteur", systemImage: "arrow.up.forward.app") {
                        MacTimerActions.showMainWindow(using: openWindow)
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                }
            }
            .padding(AevoraSpacing.md)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .frame(width: 348)
        .frame(height: min(contentHeight, 600))
        .foregroundStyle(palette.textPrimary)
        .background(palette.surfacePrimary)
        .onAppear {
            coordinator.runtime?.process()
            guard !initialized else { return }
            draft.minutes = focusMinutes
            // Explicit profile selection applies it; the preferred profile is marked in the picker.
            initialized = true
        }
    }
}

struct MenuTimerAccess: View {
    @Binding var draft: FocusPreparationDraft
    @Binding var initialized: Bool
    var body: some View { MenuTimerView(draft: $draft, initialized: $initialized) }
}

/// The singleton scene owns only a size preference, never timer state.
struct MiniTimerView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("miniTimerExpanded.v1") private var expanded = false
    @AppStorage("miniTimerFloating.v1") private var floating = false
    var coordinator: CalendarCoordinator = .shared
    @State private var contentHeight: CGFloat = 210
    @State private var visible = true

    var body: some View {
        Group {
            if visible { content }
            else { Color.clear.frame(width: expanded ? 320 : 260, height: 1) }
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
    }

    @ViewBuilder
    private var content: some View {
        let timer = coordinator.timerSession
        let presentation = FocusPresentation(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack {
                    AevoraStatusPill(title: presentation.badgeTitleKey,
                                     systemImage: presentation.stateSymbolName,
                                     role: presentation.semanticRole)
                    Spacer(minLength: 4)
                    Button { expanded.toggle() } label: {
                        Label(expanded ? "Réduire" : "Développer", systemImage: expanded ? "chevron.up" : "chevron.down")
                            .labelStyle(.iconOnly)
                    }
                    .help(expanded ? "Réduire" : "Développer")
                    Button { dismiss() } label: { Label("Fermer", systemImage: "xmark").labelStyle(.iconOnly) }
                        .help("Fermer")
                }
                .buttonStyle(.borderless)
                MacFocusReadout(timer: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes, compact: !expanded)
                if !presentation.activeTitle.isEmpty {
                    Text(verbatim: presentation.activeTitle).font(.caption)
                        .foregroundStyle(palette.textSecondary).lineLimit(expanded ? 3 : 1)
                        .help(timer.sessionTitle)
                }
                if expanded || presentation.isPendingCompletionSave {
                    Text(presentation.detailedStatusKey).font(.caption)
                        .foregroundStyle(palette.textSecondary).fixedSize(horizontal: false, vertical: true)
                    MacFocusControls(coordinator: coordinator, presentation: presentation,
                                     draft: FocusPreparationDraft(minutes: focusMinutes))
                } else {
                    MacFocusControls(coordinator: coordinator, presentation: presentation,
                                     draft: FocusPreparationDraft(minutes: focusMinutes), compact: true)
                }
                if expanded {
                    Toggle("Toujours au premier plan", isOn: $floating).font(.caption)
                    Button("Ouvrir le minuteur", systemImage: "arrow.up.forward.app") {
                        MacTimerActions.showMainWindow(using: openWindow)
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                }
            }
            .foregroundStyle(palette.textPrimary)
            .padding(AevoraSpacing.sm + 2)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
        }
        .frame(height: min(contentHeight, 600))
        .frame(width: expanded ? 320 : 260)
        .aevoraFloatingChrome(in: RoundedRectangle(cornerRadius: AevoraRadius.card))
        .allowsWindowActivationEvents(true)
        .background(MiniWindowAttachment())
        .onAppear { coordinator.runtime?.process() }
    }
}
#endif
