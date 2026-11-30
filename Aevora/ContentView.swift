import SwiftUI
import SwiftData
#if canImport(CoreSpotlight)
import CoreSpotlight
#endif

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("liveActivitiesEnabled") private var liveActivitiesEnabled = true
    @AppStorage("surfaceTaskTitleEnabled") private var surfaceTaskTitleEnabled = false
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("breakMinutes") private var breakMinutes = 5
    @AppStorage("appearanceMode") private var appearanceMode = 0
    @AppStorage("notificationSoundEnabled") private var notificationSoundEnabled = true
    @AppStorage("notificationTone.v1") private var notificationTone = "system"
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @AppStorage("calendarBreaksEnabled") private var calendarBreaksEnabled = true
    @AppStorage("selectedCalendarIdentifier") private var selectedCalendarIdentifier = ""
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = false

    let notificationManager: NotificationManager
    let calendarCoordinator: CalendarCoordinator
    @State private var sceneCoordinator: AppSceneCoordinator

    init(notificationManager: NotificationManager, calendarCoordinator: CalendarCoordinator) {
        self.notificationManager = notificationManager
        self.calendarCoordinator = calendarCoordinator
        _sceneCoordinator = State(
            initialValue: AppSceneCoordinator(
                notificationManager: notificationManager,
                calendarCoordinator: calendarCoordinator
            )
        )
    }

    private var calendarManager: CalendarManager { calendarCoordinator.calendarManager }
    private var timerSession: TimerSessionModel { calendarCoordinator.timerSession }
    private var currentPresentation: FocusPresentation {
        FocusPresentation(
            session: timerSession,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes
        )
    }

    private var appMessage: String? {
        get { calendarCoordinator.appMessage }
        nonmutating set { calendarCoordinator.appMessage = newValue }
    }

    @ViewBuilder private var selectedScreen: some View {
        switch sceneCoordinator.selectedRoute {
        case .focus:
            focusScreen
        case .history:
            HistoryScreen(onStartFocus: { sceneCoordinator.selectedRoute = .focus })
        case .settings:
            settingsScreen
        case .tasks:
            taskQueueScreen
        }
    }

    private var focusScreen: some View {
        let presentation = currentPresentation
        return FocusScreen(
            focusMinutes: dialMinutes,
            deadline: timerSession.deadline,
            presentation: presentation,
            cycle: timerSession.cycle,
            completedFocusCount: timerSession.completedFocusCount,
            completion: timerSession.lastCompletion,
            taskName: Binding(
                get: { presentation.isActiveInterval && !presentation.isBreak ? timerSession.sessionTitle : sceneCoordinator.taskName },
                set: { sceneCoordinator.updateDraftTaskTitle($0) }
            ),
            onStartPause: { sceneCoordinator.toggleTimer(in: modelContext) },
            onReset: { sceneCoordinator.requestInterruption(in: modelContext) },
            onNewFocus: { sceneCoordinator.prepareNewFocusAfterBreak(in: modelContext) },
            onSelectProfile: { sceneCoordinator.selectProfile($0, in: modelContext) },
            onOpenSettings: { sceneCoordinator.selectedRoute = .settings },
            onAddTime: { sceneCoordinator.addFiveMinutes(in: modelContext) },
            onOpenTasks: { sceneCoordinator.selectedRoute = .tasks }
        )
    }

    private var taskQueueScreen: some View {
        TaskQueueScreen(
            canPrepare: currentPresentation.canPrepareTaskOrProfile,
            activeFocusProjectID: sceneCoordinator.activeFocusFilter.projectID
        ) { task in
            sceneCoordinator.prepareTask(task, in: modelContext)
        }
    }

    private var settingsScreen: some View {
        SettingsScreen(
            focusMinutes: $focusMinutes,
            breakMinutes: $breakMinutes,
            appearanceMode: $appearanceMode,
            calendarEnabled: $calendarEnabled,
            calendarBreaksEnabled: $calendarBreaksEnabled,
            selectedCalendarIdentifier: $selectedCalendarIdentifier,
            calendarManager: calendarManager,
            notificationsEnabled: $notificationsEnabled,
            notificationManager: notificationManager,
            canRestoreData: { currentPresentation.canRestoreBackup }
        )
    }

    @ViewBuilder private var appNavigation: some View {
        #if os(macOS)
        let presentation = currentPresentation
        NavigationSplitView {
            List(selection: Binding<AppRoute?>(
                get: { sceneCoordinator.selectedRoute },
                set: { sceneCoordinator.selectedRoute = $0 ?? .focus }
            )) {
                Label("Concentration", systemImage: "timer").tag(AppRoute.focus)
                Label("Tâches", systemImage: "checklist").tag(AppRoute.tasks)
                Label("Historique", systemImage: "clock").tag(AppRoute.history)
                Label("Réglages", systemImage: "gearshape").tag(AppRoute.settings)
            }
            .listStyle(.sidebar)
            .navigationTitle("Aevora")
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } detail: {
            selectedScreen
                .safeAreaInset(edge: .bottom) { sessionBar(presentation: presentation) }
        }
        .frame(minWidth: 480, minHeight: 440)
        #else
        let presentation = currentPresentation
        TabView(selection: $sceneCoordinator.selectedRoute) {
            Tab("Concentration", systemImage: "timer", value: AppRoute.focus) { focusScreen }
            Tab("Tâches", systemImage: "checklist", value: AppRoute.tasks) { taskQueueScreen }
            Tab("Historique", systemImage: "clock", value: AppRoute.history) {
                HistoryScreen(onStartFocus: { sceneCoordinator.selectedRoute = .focus })
            }
            Tab("Réglages", systemImage: "gearshape", value: AppRoute.settings) { settingsScreen }
        }
        .tabViewBottomAccessory(isEnabled: sceneCoordinator.selectedRoute != .focus && presentation.isActiveInterval) {
            sessionBar(presentation: presentation)
        }
        #endif
    }

    @ViewBuilder private func sessionBar(presentation: FocusPresentation) -> some View {
        if sceneCoordinator.selectedRoute != .focus && presentation.isActiveInterval {
            let title = presentation.isBreak
                ? String(localized: "Pause")
                : (presentation.activeTitle.isEmpty ? String(localized: "Concentration") : presentation.activeTitle)
            #if os(iOS)
            ActiveSessionBar(
                title: title,
                presentation: presentation,
                isTabAccessory: true,
                onOpen: { sceneCoordinator.selectedRoute = .focus },
                onToggle: { sceneCoordinator.toggleTimer(in: modelContext) }
            )
            #else
            ActiveSessionBar(
                title: title,
                presentation: presentation,
                isTabAccessory: false,
                onOpen: { sceneCoordinator.selectedRoute = .focus },
                onToggle: { sceneCoordinator.toggleTimer(in: modelContext) }
            )
            .padding(.horizontal, 16).padding(.vertical, 10)
            #endif
        }
    }

    private var mainTabs: some View {
        appNavigation
            .preferredColorScheme(appearanceMode == 1 ? .light : appearanceMode == 2 ? .dark : nil)
            .tint(.blue)
            .onOpenURL { url in
                _ = sceneCoordinator.handleOpenURL(url, modelContext: modelContext)
            }
            .onChange(of: calendarCoordinator.focusRequest) { _, _ in
                sceneCoordinator.handleFocusWindowRequest()
            }
            .onChange(of: storedProfiles) { _, _ in
                sceneCoordinator.handleProfilesChanged(modelContext: modelContext)
            }
            .onChange(of: spotlightIndexingEnabled) { _, _ in
                Task { await sceneCoordinator.syncSpotlight(modelContext: modelContext) }
            }
            .onChange(of: sceneCoordinator.selectedRoute) { previous, current in
                sceneCoordinator.handleRouteChange(from: previous, to: current, modelContext: modelContext)
            }
            #if canImport(CoreSpotlight)
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                _ = sceneCoordinator.handleSpotlightActivity(activity, modelContext: modelContext)
            }
            #endif
            .userActivity(FocusHandoffPayload.activityType, isActive: sceneCoordinator.selectedRoute.isHandoffEligible) { activity in
                sceneCoordinator.configureHandoffActivity(activity)
            }
            .onContinueUserActivity(FocusHandoffPayload.activityType) { activity in
                _ = sceneCoordinator.handleHandoffActivity(activity, modelContext: modelContext)
            }
            .onReceive(NotificationCenter.default.publisher(for: FocusFilterState.didChangeNotification)) { _ in
                Task { await sceneCoordinator.refreshFocusFilter(modelContext: modelContext) }
            }
            .onChange(of: liveActivitiesEnabled) { _, _ in TimerSurfaces.shared.reconcile(timerSession) }
            .onChange(of: surfaceTaskTitleEnabled) { _, _ in TimerSurfaces.shared.reconcile(timerSession) }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                Task { await sceneCoordinator.handleSceneDidBecomeActive(modelContext: modelContext) }
            }
            .onChange(of: calendarManager.hasFullAccess) { _, hasAccess in
                guard hasAccess else { return }
                sceneCoordinator.handleCalendarAccessGranted()
            }
            .onChange(of: calendarBreaksEnabled) { _, enabled in
                sceneCoordinator.handleCalendarBreaksPreferenceChanged(isEnabled: enabled)
            }
            .onChange(of: calendarEnabled) { _, isEnabled in
                sceneCoordinator.handleCalendarPreferenceChanged(isEnabled: isEnabled)
            }
    }

    var body: some View {
        lifecycleObservedTabs
            .alert(
                timerSession.isBreak ? "Réinitialiser la pause ?" : "Terminer cette concentration ?",
                isPresented: $sceneCoordinator.showInterruptionChoices
            ) {
                if !timerSession.isBreak {
                    Button("Terminer et conserver") {
                        sceneCoordinator.confirmFinishEarlyAndKeep(in: modelContext)
                    }
                }
                Button("Abandonner sans enregistrer", role: .destructive) {
                    sceneCoordinator.confirmAbandonAndReset(in: modelContext)
                }
                Button("Continuer", role: .cancel) {}
            } message: {
                Text(
                    timerSession.isBreak
                        ? "Cette pause ne crée aucune entrée dans l’historique."
                        : "\(timerSession.interruptionMinutes() ?? 1) min seront enregistrées. Abandonner ne conserve aucune entrée et remet le cycle à zéro. Le temps est figé pendant ce choix."
                )
            }
            .sheet(isPresented: $sceneCoordinator.showBreakRecommendation, onDismiss: {
                if timerSession.shouldRecommendBreak() { timerSession.deferBreakRecommendation() }
            }) {
                BreakRecommendationScreen(
                    onChoose: { minutes in
                        sceneCoordinator.startRecommendedBreak(minutes: minutes, in: modelContext)
                    },
                    onDismiss: {
                        sceneCoordinator.showBreakRecommendation = false
                        timerSession.deferBreakRecommendation()
                    }
                )
            }
            .task { await sceneCoordinator.handleInitialAppearance(modelContext: modelContext) }
            .task(id: timerSession.recommendationDeferredUntil) {
                guard let due = timerSession.recommendationDeferredUntil else { return }
                do {
                    try await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow)))
                    if timerSession.shouldRecommendBreak() { sceneCoordinator.showBreakRecommendation = true }
                } catch {}
            }
            #if os(iOS)
            .sensoryFeedback(.success, trigger: timerSession.lastCompletion?.id) { _, newValue in
                hapticFeedbackEnabled && newValue != nil && scenePhase == .active
            }
            #endif
            .alert("Aevora", isPresented: Binding(
                get: { appMessage != nil },
                set: { if !$0 { appMessage = nil } }
            )) {
                if timerSession.pendingCompletion != nil {
                    Button("Réessayer l’enregistrement") {
                        sceneCoordinator.retryPendingSave(in: modelContext)
                    }
                }
                Button(String(localized: "OK"), role: .cancel) { appMessage = nil }
            } message: {
                Text(appMessage ?? "")
            }
    }

    private var lifecycleObservedTabs: some View {
        mainTabs
            .onChange(of: timerSession.deadline) { _, _ in
                sceneCoordinator.reconcileNotifications()
            }
            .onChange(of: notificationTone) { _, _ in
                sceneCoordinator.reconcileNotifications(force: true)
            }
            .onChange(of: notificationSoundEnabled) { _, _ in
                sceneCoordinator.reconcileNotifications(force: true)
            }
            .onChange(of: notificationsEnabled) { _, enabled in
                if enabled {
                    Task {
                        let granted = await notificationManager.requestAuthorization()
                        guard notificationsEnabled else { return }
                        if !granted { notificationsEnabled = false }
                        sceneCoordinator.reconcileNotifications()
                    }
                } else {
                    sceneCoordinator.reconcileNotifications()
                }
            }
            .onChange(of: focusMinutes) { _, newValue in
                sceneCoordinator.applyFocusDurationChange(newValue, in: modelContext)
            }
            .onChange(of: timerSession.lastCompletion?.id) { _, _ in
                if timerSession.shouldRecommendBreak() { sceneCoordinator.showBreakRecommendation = true }
            }
            .onChange(of: sceneCoordinator.showInterruptionChoices) { _, visible in
                sceneCoordinator.handleInterruptionDialogVisibilityChange(visible, in: modelContext)
            }
    }

    private var dialMinutes: Binding<Int> {
        Binding(
            get: { sceneCoordinator.dialMinutesValue(presentation: currentPresentation) },
            set: { sceneCoordinator.applyDialMinutes($0, in: modelContext) }
        )
    }
}

#Preview {
    ContentView(notificationManager: NotificationManager(), calendarCoordinator: CalendarCoordinator())
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
}

private struct ActiveSessionBar: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    let title: String
    let presentation: FocusPresentation
    var isTabAccessory: Bool = false
    let onOpen: () -> Void
    let onToggle: () -> Void

    private var stateTint: Color { presentation.semanticTone.color }
    private var stateSymbol: String { presentation.stateSymbolName }
    private var remainingSeconds: Int { presentation.displayedSeconds }
    private var needsSaving: Bool { presentation.isPendingCompletionSave }
    private var toggleAccessibilityLabel: LocalizedStringKey {
        presentation.primaryAction?.titleKey ?? "Suspendre"
    }

    var body: some View {
        let content = VStack(spacing: isTabAccessory ? 2 : 0) {
            HStack(spacing: isTabAccessory ? 10 : 12) {
                Button(action: onOpen) {
                    HStack(spacing: isTabAccessory ? 8 : 10) {
                        Image(systemName: stateSymbol)
                            .font((isTabAccessory ? Font.caption : Font.subheadline).weight(.semibold))
                            .foregroundStyle(stateTint)
                            .frame(width: isTabAccessory ? 28 : 34, height: isTabAccessory ? 28 : 34)
                            .background(stateTint.opacity(0.14), in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: isTabAccessory ? 1 : 3) {
                            Text(title)
                                .font((isTabAccessory ? Font.footnote : Font.subheadline).weight(.semibold))
                                .lineLimit(dynamicTypeSize.isAccessibilitySize && !isTabAccessory ? nil : 1)
                            Text(presentation.compactStatusKey)
                                .font(isTabAccessory ? .caption2 : .caption)
                                .foregroundStyle(needsSaving ? .orange : .secondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Revenir au minuteur")
                if !dynamicTypeSize.isAccessibilitySize && !needsSaving {
                    Text(Duration.seconds(remainingSeconds).formatted(.time(pattern: .minuteSecond)))
                        .font((isTabAccessory ? Font.subheadline : Font.title3).weight(.medium).monospacedDigit())
                        .contentTransition(.numericText())
                        .accessibilityLabel("Temps restant")
                        .accessibilityValue("\(remainingSeconds / 60) minutes et \(remainingSeconds % 60) secondes")
                }
                Button(action: onToggle) {
                    Image(systemName: presentation.primaryActionSymbolName)
                        .font((isTabAccessory ? Font.caption : Font.subheadline).weight(.semibold))
                        .foregroundStyle(stateTint)
                        .frame(width: isTabAccessory ? 32 : 36, height: isTabAccessory ? 32 : 36)
                        .background(stateTint.opacity(0.14), in: Circle())
                        .frame(minWidth: isTabAccessory ? 34 : 44, minHeight: isTabAccessory ? 34 : 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(toggleAccessibilityLabel)
            }
            .padding(.leading, isTabAccessory ? 12 : 12)
            .padding(.trailing, isTabAccessory ? 8 : 8)
            .padding(.top, isTabAccessory ? 4 : 8)
            .padding(.bottom, isTabAccessory ? (needsSaving ? 4 : 1) : 8)
            if !needsSaving {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(stateTint.opacity(0.15))
                        Capsule()
                            .fill(stateTint.opacity(0.85))
                            .frame(width: proxy.size.width * presentation.progress)
                    }
                }
                .frame(height: isTabAccessory ? 2 : 3)
                .padding(.horizontal, isTabAccessory ? 20 : 16)
                .padding(.bottom, isTabAccessory ? 3 : 6)
                .accessibilityHidden(true)
            }
        }

        if isTabAccessory && dynamicTypeSize.isAccessibilitySize {
            compactAccessory
        } else if isTabAccessory {
            content
        } else {
            content
                .background {
                    if reduceTransparency {
                        RoundedRectangle(cornerRadius: 22).fill(.background)
                    }
                }
                .glassEffect(reduceTransparency ? .identity : .regular, in: RoundedRectangle(cornerRadius: 22))
                .frame(maxWidth: 600)
                .frame(maxWidth: .infinity)
        }
    }

    // The system accessory stays 48 pt tall. At accessibility sizes, show the
    // countdown on one line; the full title and state remain available to VoiceOver.
    private var compactAccessory: some View {
        HStack(spacing: 8) {
            Button(action: onOpen) {
                HStack(spacing: 8) {
                    Image(systemName: stateSymbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(stateTint)
                        .accessibilityHidden(true)
                    Text(Duration.seconds(remainingSeconds).formatted(.time(pattern: .minuteSecond)))
                        .font(.caption2.monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: title + ", " + presentation.compactStatusDescription))
            .accessibilityValue("\(remainingSeconds / 60) minutes et \(remainingSeconds % 60) secondes")
            .accessibilityHint("Revenir au minuteur")

            Button(action: onToggle) {
                Image(systemName: presentation.primaryActionSymbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(stateTint)
                    .frame(width: 32, height: 32)
                    .background(stateTint.opacity(0.14), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(toggleAccessibilityLabel)
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .frame(height: 48)
    }
}

#Preview("Commandes de session") {
    let deadline = Date.now.addingTimeInterval(1125)
    ActiveSessionBar(
        title: "Préparer la présentation",
        presentation: FocusPresentation(
            state: .focusing,
            hasPendingCompletion: false,
            remainingSeconds: 1125,
            deadline: deadline,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0.75,
            sessionTitle: "Préparer la présentation"
        ),
        onOpen: {},
        onToggle: {}
    )
    .padding(20)
    .frame(width: 420, height: 130)
}
