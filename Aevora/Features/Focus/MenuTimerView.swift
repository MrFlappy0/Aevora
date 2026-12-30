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
            } catch let error as SharedFocusError {
                coordinator.appMessage = error.localizedDescription
            } catch {
                coordinator.appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : \(error.localizedDescription)")
            }
        }
    }

    static func addFiveMinutes() {
        guard let container = AppPersistence.shared.container else { return }
        let coordinator = CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        _ = try? coordinator.execute(.extendByFiveMinutes(), in: container.mainContext)
    }

    static func removeFiveMinutes() {
        guard let container = AppPersistence.shared.container else { return }
        let coordinator = CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        _ = try? coordinator.execute(.shortenByFiveMinutes(), in: container.mainContext)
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
            if window.isMiniaturized {
                window.deminiaturize(nil)
            }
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
        let presentation = FocusPresentation.coarse(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        let primaryTitle: LocalizedStringKey = presentation.primaryAction?.titleKey ?? "Suspendre"
        CommandGroup(replacing: .appSettings) {
            Button("Réglages") {
                MacTimerActions.showMainWindow(using: openWindow, route: .settings)
            }
            .keyboardShortcut(",", modifiers: .command)
            .disabled(!isStorageAvailable)
        }
        CommandMenu("Minuteur") {
            Button(primaryTitle, systemImage: presentation.primaryActionSymbolName) {
                MacTimerActions.toggle()
            }
            .keyboardShortcut(.return, modifiers: [.command, .shift])
            .disabled(!isStorageAvailable)

            Button("Retirer 5 minutes", systemImage: "minus") { MacTimerActions.removeFiveMinutes() }
                .disabled(!isStorageAvailable || !presentation.canShortenByFiveMinutes)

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
    @State private var currentTime = Date()
    private var timer: TimerSessionModel { CalendarCoordinator.shared.timerSession }

    var body: some View {
        let presentation = FocusPresentation.live(
            session: timer,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            now: timer.isRunning ? currentTime : .now
        )
        Group {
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
            } else {
                HStack(spacing: 4) {
                    Image(systemName: presentation.stateSymbolName)
                    Text(Duration.seconds(presentation.displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                        .monospacedDigit()
                }
            }
        }
        .task(id: MenuBarTickKey(isTestHost: isTestHost, isRunning: timer.isRunning, generation: timer.transitionGeneration)) {
            guard !isTestHost, timer.isRunning else { return }
            currentTime = .now
            while !Task.isCancelled && timer.isRunning {
                do {
                    try await Task.sleep(for: .seconds(1))
                } catch {
                    break
                }
                guard !Task.isCancelled && timer.isRunning else { break }
                currentTime = .now
            }
        }
    }
}

private struct MenuBarTickKey: Equatable {
    let isTestHost: Bool
    let isRunning: Bool
    let generation: UInt64
}

struct MenuTimerView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.openWindow) private var openWindow
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @Binding private var draft: FocusPreparationDraft
    @Binding private var initialized: Bool
    @State private var contentHeight: CGFloat = 520
    let coordinator: CalendarCoordinator

    init(coordinator: CalendarCoordinator? = nil, draft: Binding<FocusPreparationDraft>,
         initialized: Binding<Bool> = .constant(true)) {
        self.coordinator = coordinator ?? .shared
        _draft = draft
        _initialized = initialized
    }

    var body: some View {
        let timer = coordinator.timerSession
        let profiles = FocusProfile.read(storedProfiles)
        let activeProfile = profiles.first { $0.id == draft.profileID }
        let minutes = activeProfile?.focusMinutes ?? draft.minutes
        let resolvedBreakMinutes = activeProfile?.breakMinutes ?? breakMinutes
        let presentation = FocusPresentation.coarse(session: timer, focusMinutes: minutes, breakMinutes: resolvedBreakMinutes)

        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(alignment: .center, spacing: 8) {
                    AevoraStatusPill(
                        title: presentation.pillStatusKey,
                        systemImage: presentation.stateSymbolName,
                        role: presentation.semanticRole
                    )
                    Spacer(minLength: 4)
                    if let cycle = timer.cycle {
                        Text("Cycle : \(timer.completedFocusCount + 1) / \(cycle.sessionsBeforeLongBreak)")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                }

                AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
                    VStack(alignment: .leading, spacing: 6) {
                        MacFocusReadout(
                            timer: timer,
                            focusMinutes: minutes,
                            breakMinutes: resolvedBreakMinutes,
                            profileSummary: activeProfile.map { "\($0.name) · \($0.focusMinutes)/\($0.breakMinutes)" }
                        )
                        if presentation.hasActiveLocalWork && !presentation.activeTitle.isEmpty {
                            Text(verbatim: presentation.activeTitle)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(3)
                        } else if presentation.phase == .breakReady, let completed = timer.lastCompletion {
                            HStack(spacing: 5) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(palette.symbolColor(for: .recovery))
                                Text("\(completed.durationMinutes) min enregistrées")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                if !completed.title.isEmpty {
                                    Text(verbatim: "· \(completed.title)")
                                        .font(.caption)
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(1)
                                }
                            }
                        } else if presentation.phase != .ready {
                            Text(presentation.detailedStatusKey)
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                if presentation.phase == .ready {
                    MenuPreparationView(draft: $draft, defaultFocusMinutes: focusMinutes)
                }

                MacFocusControls(coordinator: coordinator, presentation: presentation, draft: draft)

                Rectangle()
                    .fill(palette.separator)
                    .frame(height: 0.75)

                MenuDailySummary {
                    MacTimerActions.showMainWindow(using: openWindow, route: .history)
                }

                Rectangle()
                    .fill(palette.separator)
                    .frame(height: 0.75)

                HStack {
                    Button {
                        openWindow(id: "mini-timer")
                        NSApplication.shared.activate()
                    } label: {
                        Label("Mini-minuteur", systemImage: "macwindow.on.rectangle")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                            .frame(minHeight: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        MacTimerActions.showMainWindow(using: openWindow)
                    } label: {
                        Label("Ouvrir le minuteur", systemImage: "arrow.up.forward.app")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.interactiveLinkText)
                            .frame(minHeight: 24)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                let rounded = ceil(height)
                if abs(contentHeight - rounded) > 0.5 { contentHeight = rounded }
            }
        }
        .onChange(of: timer.state) { _, state in
            if state == .ready, timer.pendingCompletion == nil,
               let completed = timer.lastCompletion, draft.taskID == nil, draft.title == completed.title {
                draft.title = ""
            }
        }
        .onChange(of: timer.lastCompletion) { previous, current in
            if timer.state == .ready, timer.pendingCompletion == nil,
               let completed = current ?? previous, draft.taskID == nil, draft.title == completed.title {
                draft.title = ""
            }
        }
        .frame(width: 368)
        .frame(height: min(max(contentHeight, 120), 600))
        .foregroundStyle(palette.textPrimary)
        .background { FocusBackdrop() }
        .onAppear {
            coordinator.runtime?.process()
            guard !initialized else { return }
            draft.minutes = focusMinutes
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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismiss) private var dismiss
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("miniTimerExpanded.v1") private var expanded = false
    @AppStorage("miniTimerFloating.v1") private var floating = false
    var coordinator: CalendarCoordinator = .shared
    @State private var contentHeight: CGFloat = 210
    @State private var visible = true
    @State private var inlineError: String?

    var body: some View {
        let timer = coordinator.timerSession
        let presentation = FocusPresentation.coarse(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        let forcesVerticalLayout = expanded || dynamicTypeSize.isAccessibilitySize || presentation.isPendingCompletionSave

        Group {
            if forcesVerticalLayout {
                verticalBody(timer: timer, presentation: presentation)
            } else {
                compactHorizontalBody(timer: timer, presentation: presentation)
            }
        }
        .foregroundStyle(palette.textPrimary)
        .aevoraFloatingChrome(in: RoundedRectangle(cornerRadius: forcesVerticalLayout ? AevoraRadius.card : AevoraRadius.card, style: .continuous))
        .allowsWindowActivationEvents(true)
        .background(MiniWindowAttachment())
        .onAppear {
            visible = true
            coordinator.runtime?.process()
        }
        .onDisappear { visible = false }
        .onChange(of: timer.transitionGeneration) { _, _ in inlineError = nil }
    }

    // MARK: - Compact Horizontal Floating Bar

    @ViewBuilder
    private func compactHorizontalBody(timer: TimerSessionModel, presentation: FocusPresentation) -> some View {
        if visible && timer.isRunning {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let live = FocusPresentation.live(session: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes, now: context.date)
                compactHorizontalContent(timer: timer, presentation: live)
            }
        } else {
            compactHorizontalContent(timer: timer, presentation: presentation)
        }
    }

    private func compactHorizontalContent(timer: TimerSessionModel, presentation: FocusPresentation) -> some View {
        let role = presentation.semanticRole
        let expected = FocusSurfaceConfirmation(timer: timer)

        return VStack(alignment: .leading, spacing: 6) {
            if let inlineError {
                AevoraErrorBanner(message: inlineError)
            }
            HStack(spacing: 10) {
                Image(systemName: presentation.stateSymbolName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.symbolColor(for: role))
                    .frame(width: 28, height: 28)
                    .background(palette.badgeFill(for: role), in: Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text(Duration.seconds(presentation.displayedSeconds).formatted(.time(pattern: .minuteSecond)))
                        .font(.title3.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                        .accessibilityLabel("Temps restant")
                        .accessibilityValue(
                            FocusPresentation.accessibleRemainingDescription(
                                seconds: presentation.displayedSeconds,
                                isRunning: presentation.isRunning,
                                locale: locale
                            )
                        )
                    compactSubtitle(presentation: presentation)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if let action = presentation.primaryAction {
                    Button {
                        executeCompactPrimary(action, expected: expected)
                    } label: {
                        Image(systemName: presentation.primaryActionSymbolName)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(palette.interactivePrimaryLabel)
                            .frame(width: 30, height: 30)
                            .background(palette.interactivePrimaryFill(for: role), in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(action.titleKey)
                }

                Button { expanded.toggle() } label: {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Développer")
                .accessibilityLabel("Développer")

                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(palette.textTertiary)
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Fermer")
                .accessibilityLabel("Fermer")
            }

            if presentation.hasActiveLocalWork {
                AevoraProgressTrack(progress: presentation.progress, role: role, height: 3)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(width: 284)
    }

    private func compactSubtitle(presentation: FocusPresentation) -> some View {
        let statusColor = presentation.isPaused ? palette.statusText(for: .attention) : palette.textSecondary
        return Group {
            if !presentation.activeTitle.isEmpty {
                Text(verbatim: "\(presentation.compactStatusDescription(locale: locale)) · \(presentation.activeTitle)")
                    .help(presentation.activeTitle)
            } else {
                Text(presentation.compactStatusKey)
            }
        }
        .font(.caption2.weight(.medium))
        .foregroundStyle(statusColor)
        .lineLimit(1)
    }

    private func executeCompactPrimary(_ action: FocusPrimaryAction, expected: FocusSurfaceConfirmation) {
        do {
            let command: FocusCommand = switch action {
            case .startFocus:
                .startFocus(attribution: .none, fallbackTitle: "", focusDuration: focusMinutes, breakDuration: breakMinutes)
            case .pause:
                .pause
            case .resume, .startBreak:
                .resume
            case .retrySave:
                .retryPendingSave
            }
            let outcome = try coordinator.execute(command, context: expected.context(), in: modelContext)
            switch outcome {
            case .executed, .queued: inlineError = nil
            case .failed(let message): inlineError = message
            case .rejected:
                inlineError = String(
                    localized: "La session a changé. Vérifie son état avant de réessayer.",
                    bundle: Bundle.aevoraLocalized(for: locale),
                    locale: locale
                )
            }
        } catch {
            inlineError = error.localizedDescription
        }
    }

    // MARK: - Expanded / Accessibility / Pending Save Vertical Layout

    private func verticalBody(timer: TimerSessionModel, presentation: FocusPresentation) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(spacing: 8) {
                    AevoraStatusPill(
                        title: presentation.pillStatusKey,
                        systemImage: presentation.stateSymbolName,
                        role: presentation.semanticRole
                    )
                    Spacer(minLength: 4)
                    if !dynamicTypeSize.isAccessibilitySize || expanded {
                        Button { expanded.toggle() } label: {
                            Label(expanded ? "Réduire" : "Développer",
                                  systemImage: expanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                                .labelStyle(.iconOnly)
                                .frame(width: 24, height: 24)
                        }
                        .help(expanded ? "Réduire" : "Développer")
                    }
                    Button { dismiss() } label: {
                        Label("Fermer", systemImage: "xmark")
                            .labelStyle(.iconOnly)
                            .frame(width: 22, height: 22)
                    }
                    .help("Fermer")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(palette.textSecondary)

                MacFocusReadout(timer: timer, focusMinutes: focusMinutes, breakMinutes: breakMinutes, compact: !expanded)

                if !presentation.activeTitle.isEmpty {
                    Text(verbatim: presentation.activeTitle)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 3)
                        .fixedSize(horizontal: false, vertical: dynamicTypeSize.isAccessibilitySize)
                        .help(timer.sessionTitle)
                }

                if presentation.phase != .ready && !presentation.isPendingCompletionSave {
                    Text(presentation.detailedStatusKey)
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                MacFocusControls(
                    coordinator: coordinator,
                    presentation: presentation,
                    draft: FocusPreparationDraft(minutes: focusMinutes),
                    compact: !expanded && !dynamicTypeSize.isAccessibilitySize && !presentation.isPendingCompletionSave,
                    primaryMinHeight: 34
                )

                if expanded {
                    Rectangle()
                        .fill(palette.separator)
                        .frame(height: 0.75)

                    HStack {
                        Toggle("Toujours au premier plan", isOn: $floating)
                            .font(.caption)
                            .toggleStyle(.checkbox)
                        Spacer(minLength: 4)
                        Button {
                            MacTimerActions.showMainWindow(using: openWindow)
                        } label: {
                            Label("Ouvrir le minuteur", systemImage: "arrow.up.forward.app")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.interactiveLinkText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(12)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                let rounded = ceil(height)
                if abs(contentHeight - rounded) > 0.5 { contentHeight = rounded }
            }
        }
        .frame(width: expanded ? 324 : 300)
        .frame(height: min(max(contentHeight, 120), 600))
    }
}
#endif
