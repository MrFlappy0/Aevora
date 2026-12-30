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
    @AppStorage("calendarIncludeSessionNotes.v1") private var calendarIncludeSessionNotes = false
    @AppStorage("selectedCalendarIdentifier") private var selectedCalendarIdentifier = ""
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = false

    let notificationManager: NotificationManager
    let calendarCoordinator: CalendarCoordinator
    @State private var showsWelcome = false
    @State private var sceneCoordinator: AppSceneCoordinator
    @State private var sharedFocusSceneID = UUID()
    #if os(macOS)
    @State private var sidebarVisibility: NavigationSplitViewVisibility = .automatic
    #endif
    @State private var focusImmersed = false
    @State private var today = Date.now
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showsPalette = false

    init(notificationManager: NotificationManager, calendarCoordinator: CalendarCoordinator) {
        self.notificationManager = notificationManager
        self.calendarCoordinator = calendarCoordinator
        _sceneCoordinator = State(
            initialValue: AppSceneCoordinator(
                notificationManager: notificationManager,
                calendarCoordinator: calendarCoordinator,
                defaults: calendarCoordinator.defaults
            )
        )
    }

    private var calendarManager: CalendarManager { calendarCoordinator.calendarManager }
    private var timerSession: TimerSessionModel { calendarCoordinator.timerSession }
    private var currentPresentation: FocusPresentation {
        FocusPresentation.coarse(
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
            todayScreen
        case .plan:
            planScreen
        case .projects:
            ProjectsScreen()
        case .history:
            HistoryScreen(onStartFocus: { sceneCoordinator.selectedRoute = .focus })
        case .settings:
            settingsScreen
        case .tasks:
            taskQueueScreen
        case .statistics, .review:
            statisticsScreen
        }
    }

    private var statisticsScreen: some View {
        StatisticsScreen(showsWeeklyReview: Binding(
            get: { sceneCoordinator.selectedRoute == .review },
            set: { sceneCoordinator.selectedRoute = $0 ? .review : .statistics }
        ), onStartFocus: { sceneCoordinator.selectedRoute = .focus })
    }

    /// Keep the timer anchored when the day panel disappears.
    private var todayScreen: some View {
        GeometryReader { geometry in
            let showsDay = !focusImmersed && geometry.size.width >= 660 && geometry.size.height >= 480
                && !typeSize.isAccessibilitySize && timerSession.state == .ready && timerSession.pendingCompletion == nil
            HStack(spacing: 0) {
                focusScreen(showsDay: showsDay)
                    .frame(maxWidth: .infinity)
                    .modifier(ImmersiveDark(active: focusImmersed))
                if showsDay {
                    Divider()
                    DayTimelineView(day: calendar.startOfDay(for: today))
                        .frame(width: min(520, max(310, geometry.size.width * 0.43)))
                }
            }
        }
        .historyDayRefresh($today)
        .onPreferenceChange(FocusImmersionKey.self) { immersed in
            guard focusImmersed != immersed else { return }
            focusImmersed = immersed
            #if os(macOS)
            sidebarVisibility = immersed ? .detailOnly : .all
            #endif
        }
    }

    private var planScreen: some View {
        PlanContainer(onStartTask: { task in
            sceneCoordinator.prepareTask(task, in: modelContext)
            sceneCoordinator.selectedRoute = .focus
        }, canPrepare: canPrepareTaskOrProfile, navigate: { sceneCoordinator.selectedRoute = $0 })
    }

    private func focusScreen(showsDay: Bool) -> some View {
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
            onRemoveTime: { sceneCoordinator.removeFiveMinutes(in: modelContext) },
            onOpenTasks: { sceneCoordinator.selectedRoute = .tasks },
            onSelectTask: { sceneCoordinator.prepareTask($0, in: modelContext) },
            liveTimer: timerSession,
            isDayColumnVisible: showsDay
        )
    }

    private var canPrepareTaskOrProfile: Bool {
        timerSession.pendingCompletion == nil
            && (timerSession.state == .ready || timerSession.state == .breakReady)
    }

    private var hasActiveSessionBar: Bool {
        sceneCoordinator.selectedRoute != .focus
            && (timerSession.pendingCompletion != nil || timerSession.state != .ready)
    }

    private var taskQueueScreen: some View {
        TaskQueueScreen(
            canPrepare: canPrepareTaskOrProfile,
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
            calendarIncludeSessionNotes: $calendarIncludeSessionNotes,
            selectedCalendarIdentifier: $selectedCalendarIdentifier,
            calendarManager: calendarManager,
            notificationsEnabled: $notificationsEnabled,
            notificationManager: notificationManager,
            canRestoreData: { currentPresentation.canRestoreBackup && calendarCoordinator.sharedDataIsIdle }
        )
    }

    @ViewBuilder private var appNavigation: some View {
        #if os(macOS)
        GeometryReader { geometry in
        NavigationSplitView(columnVisibility: $sidebarVisibility) {
            List(selection: Binding<AppRoute?>(
                get: { sceneCoordinator.selectedRoute == .review ? .statistics : sceneCoordinator.selectedRoute },
                set: { if let route = $0 { sceneCoordinator.selectedRoute = route } }
            )) {
                Section {
                    Label("Aujourd’hui", systemImage: "timer").tag(AppRoute.focus)
                    Label("Plan", systemImage: "calendar").tag(AppRoute.plan)
                    Label("Tâches", systemImage: "checklist").tag(AppRoute.tasks)
                    Label("Projets", systemImage: "folder").tag(AppRoute.projects)
                }
                Section {
                    Label("Statistiques", systemImage: "chart.bar").tag(AppRoute.statistics)
                    Label("Sessions", systemImage: "clock.arrow.circlepath").tag(AppRoute.history)
                    Label("Réglages", systemImage: "gearshape").tag(AppRoute.settings)
                }
                SidebarProjects()
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    SidebarSyncFooter()
                    Button { showsPalette = true } label: {
                        HStack {
                            Label("Palette de commandes", systemImage: "magnifyingglass")
                            Spacer()
                            Text(verbatim: "⌘K").foregroundStyle(.secondary)
                        }
                        .padding(10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(6)
                }
            }
            .listStyle(.sidebar)
            .navigationTitle("Aevora")
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
        } detail: {
            selectedScreen
                .safeAreaInset(edge: .bottom) {
                    if hasActiveSessionBar {
                        ActiveSessionBarContainer(
                            timerSession: timerSession,
                            focusMinutes: focusMinutes,
                            breakMinutes: breakMinutes,
                            isTabAccessory: false,
                            onOpen: { sceneCoordinator.selectedRoute = .focus },
                            onToggle: { sceneCoordinator.toggleTimer(in: modelContext) }
                        )
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    }
                }
        }
        .navigationSplitViewStyle(.balanced)
        .onChange(of: geometry.size.width < 700, initial: true) { _, compact in
            sidebarVisibility = compact ? .detailOnly : .all
        }
        }
        .frame(minWidth: 480, minHeight: 440)
        #else
        TabView(selection: Binding(get: { sceneCoordinator.selectedRoute.parentTab },
                                   set: { sceneCoordinator.selectedRoute = $0 })) {
            Tab("Aujourd’hui", systemImage: "timer", value: AppRoute.focus) { todayScreen }
            Tab("Plan", systemImage: "calendar", value: AppRoute.plan) { planScreen }
            Tab("Statistiques", systemImage: "chart.bar", value: AppRoute.statistics) {
                statisticsScreen
            }
            Tab("Sessions", systemImage: "list.bullet", value: AppRoute.history) {
                HistoryScreen(onStartFocus: { sceneCoordinator.selectedRoute = .focus })
            }
            Tab("Réglages", systemImage: "gearshape", value: AppRoute.settings) { settingsScreen }
        }
        .tabViewStyle(.sidebarAdaptable)
        .sheet(isPresented: Binding(
            get: { sceneCoordinator.selectedRoute == .tasks || sceneCoordinator.selectedRoute == .projects },
            set: { if !$0 && [.tasks, .projects].contains(sceneCoordinator.selectedRoute) { sceneCoordinator.selectedRoute = .plan } }
        )) {
            selectedScreen
                .safeAreaInset(edge: .top) {
                    if sceneCoordinator.selectedRoute == .tasks || sceneCoordinator.selectedRoute == .projects {
                        HStack {
                            Spacer()
                            Button("Fermer") { sceneCoordinator.selectedRoute = sceneCoordinator.selectedRoute.parentTab }
                                .padding(.horizontal)
                                .frame(minHeight: 44)
                        }
                    }
                }
        }
        .tabViewBottomAccessory(isEnabled: hasActiveSessionBar) {
            ActiveSessionBarContainer(
                timerSession: timerSession,
                focusMinutes: focusMinutes,
                breakMinutes: breakMinutes,
                isTabAccessory: true,
                onOpen: { sceneCoordinator.selectedRoute = .focus },
                onToggle: { sceneCoordinator.toggleTimer(in: modelContext) }
            )
        }
        #endif
    }

    private func prepareSession(title: String, minutes: Int) {
        if timerSession.state == .ready, timerSession.pendingCompletion == nil {
            sceneCoordinator.updateDraftTaskTitle(title)
            dialMinutes.wrappedValue = minutes
        }
        sceneCoordinator.selectedRoute = .focus
    }

    private var commandPalette: some View {
        let routes: [(AppRoute, String, String)] = [
            (.focus, String(localized: "Aujourd’hui"), "timer"),
            (.plan, String(localized: "Plan"), "calendar"),
            (.tasks, String(localized: "Tâches"), "checklist"),
            (.statistics, String(localized: "Statistiques"), "chart.bar"),
            (.history, String(localized: "Sessions"), "list.bullet"),
            (.projects, String(localized: "Projets"), "folder"),
            (.review, String(localized: "Bilan"), "checkmark"),
            (.settings, String(localized: "Réglages"), "gearshape")
        ]
        let presentation = currentPresentation
        var commands = routes.map { route, title, symbol in
            CommandPalette.Command(id: "route-\(route.rawValue)", title: title, symbol: symbol) {
                sceneCoordinator.selectedRoute = route
            }
        }
        if let action = presentation.primaryAction {
            commands.insert(CommandPalette.Command(id: "toggle", title: action.localizedCommand,
                                                    symbol: presentation.primaryActionSymbolName) {
                guard currentPresentation.primaryAction == action else { return }
                sceneCoordinator.selectedRoute = .focus
                sceneCoordinator.toggleTimer(in: modelContext)
            }, at: 0)
        }
        return CommandPalette(
            commands: commands, canPrepare: canPrepareTaskOrProfile,
            onPrepareTask: { task in
                if canPrepareTaskOrProfile { sceneCoordinator.prepareTask(task, in: modelContext) }
                sceneCoordinator.selectedRoute = .focus
            }
        )
    }

    private var mainTabs: some View {
        appNavigation
            .environment(\.prepareSession, SessionPreparation(perform: prepareSession))
            .background {
                Button("Palette de commandes") { showsPalette = true }
                    .keyboardShortcut("k", modifiers: .command)
                    .hidden()
            }
            .sheet(isPresented: $showsPalette) { commandPalette }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
            .onAppear { updateSharedFocusScenePresence() }
            .onDisappear {
                calendarCoordinator.sharedFocus?.updateScenePresence(
                    sceneID: sharedFocusSceneID, isActive: false, focusVisible: false
                )
                CloudSyncService.shared.updateScenePresence(sceneID: sharedFocusSceneID, isActive: false)
            }
            .onOpenURL { url in
                _ = sceneCoordinator.handleOpenURL(url, modelContext: modelContext)
            }
            .onChange(of: calendarCoordinator.requestedRoute, initial: true) { _, route in
                guard let route else { return }
                sceneCoordinator.selectedRoute = route
                calendarCoordinator.requestedRoute = nil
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
                updateSharedFocusScenePresence()
                sceneCoordinator.handleRouteChange(from: previous, to: current, modelContext: modelContext)
            }
            #if canImport(CoreSpotlight)
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                _ = sceneCoordinator.handleSpotlightActivity(activity, modelContext: modelContext)
            }
            #endif
            .modifier(DemoSeed())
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
                updateSharedFocusScenePresence()
                guard phase == .active else { return }
                Task { await sceneCoordinator.handleSceneDidBecomeActive(modelContext: modelContext) }
                Task { await PlusStore.shared.start() }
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

    private func updateSharedFocusScenePresence() {
        let isActive = scenePhase == .active
        calendarCoordinator.sharedFocus?.updateScenePresence(
            sceneID: sharedFocusSceneID,
            isActive: isActive,
            focusVisible: isActive && sceneCoordinator.selectedRoute == .focus
        )
        CloudSyncService.shared.updateScenePresence(sceneID: sharedFocusSceneID, isActive: isActive)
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
                if calendarCoordinator.sharedFocus?.enabled == true {
                    Text("Le temps continue jusqu’à la confirmation iCloud. Conserver enregistre les segments actifs ; abandonner ne conserve aucune concentration.")
                } else { Text(
                    timerSession.isBreak
                        ? "Cette pause ne crée aucune entrée dans l’historique."
                        : "\(timerSession.interruptionMinutes() ?? 1) min seront enregistrées. Abandonner ne conserve aucune entrée et remet le cycle à zéro. Le temps est figé pendant ce choix."
                ) }
            }
            .sheet(isPresented: $sceneCoordinator.showBreakRecommendation, onDismiss: {
                if timerSession.shouldRecommendBreak(), calendarCoordinator.sharedFocus?.pending != true {
                    sceneCoordinator.deferBreakRecommendation(in: modelContext)
                }
            }) {
                BreakRecommendationScreen(
                    onChoose: { minutes in
                        sceneCoordinator.startRecommendedBreak(minutes: minutes, in: modelContext)
                    },
                    onDismiss: {
                        sceneCoordinator.deferBreakRecommendation(in: modelContext)
                    }
                )
            }
            #if os(iOS)
            .fullScreenCover(isPresented: $showsWelcome) { WelcomeExperience() }
            #else
            .sheet(isPresented: $showsWelcome) { WelcomeExperience() }
            #endif
            .task {
                if let count = try? modelContext.fetchCount(FetchDescriptor<PomodoroSession>()) {
                    PlusStore.shared.recordEligibility(hasHistory: count > 0)
                }
                await PlusStore.shared.start()
            }
            .task {
                await sceneCoordinator.handleInitialAppearance(modelContext: modelContext)
                updateSharedFocusScenePresence()
                showsWelcome = calendarCoordinator.defaults.string(forKey: "welcome31.status") == "pending"
                    && !timerSession.hasStarted && timerSession.pendingCompletion == nil
            }
            .task(id: timerSession.displayedRecommendationDeferredUntil) {
                guard let due = timerSession.displayedRecommendationDeferredUntil else { return }
                do {
                    try await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow)))
                    if timerSession.shouldRecommendBreak() { sceneCoordinator.showBreakRecommendation = true }
                } catch {}
            }
            .onChange(of: timerSession.shouldRecommendBreak()) { _, available in
                if timerSession.hasSharedAuthority {
                    sceneCoordinator.showBreakRecommendation = available && calendarCoordinator.sharedFocus?.pending != true
                }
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
            .onChange(of: timerSession.state, initial: true) { _, newState in
                #if os(iOS)
                AppShield.shared.update(focusing: newState == .focusing)
                #endif
                if newState == .ready {
                    sceneCoordinator.resetCompletedFreePreparationIfReady()
                    sceneCoordinator.applyFocusFilterProfileIfReady(in: modelContext)
                }
            }
            .onChange(of: timerSession.lastCompletion) { previous, _ in
                sceneCoordinator.resetCompletedFreePreparationIfReady(previousCompletion: previous)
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

private struct ActiveSessionBarContainer: View {
    @Environment(\.locale) private var locale
    let timerSession: TimerSessionModel
    let focusMinutes: Int
    let breakMinutes: Int
    let isTabAccessory: Bool
    let onOpen: () -> Void
    let onToggle: () -> Void

    var body: some View {
        let presentation = FocusPresentation.coarse(
            session: timerSession,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes
        )
        let bundle = Bundle.aevoraLocalized(for: locale)
        let title = presentation.isBreak
            ? String(localized: "Pause", bundle: bundle, locale: locale)
            : (presentation.activeTitle.isEmpty ? String(localized: "Concentration", bundle: bundle, locale: locale) : presentation.activeTitle)
        ActiveSessionBar(
            title: title,
            presentation: presentation,
            isTabAccessory: isTabAccessory,
            liveTimer: timerSession,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            onOpen: onOpen,
            onToggle: onToggle
        )
    }
}

private struct ActiveSessionBar: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @AppStorage("interactionHapticsEnabled.v1") private var interactionHapticsEnabled = true
    #if os(iOS)
    @Environment(\.tabViewBottomAccessoryPlacement) private var accessoryPlacement
    #endif
    @State private var toggleHapticTick = 0
    @State private var isVisible = true
    let title: String
    let presentation: FocusPresentation
    var isTabAccessory: Bool = false
    var liveTimer: TimerSessionModel? = nil
    var focusMinutes: Int = 25
    var breakMinutes: Int = 5
    let onOpen: () -> Void
    let onToggle: () -> Void

    private var role: AevoraSemanticRole { presentation.semanticRole }
    private var stateTint: Color { palette.statusText(for: role) }
    private var stateSymbol: String { presentation.stateSymbolName }
    private var remainingSeconds: Int { presentation.displayedSeconds }
    private var needsSaving: Bool { presentation.isPendingCompletionSave }
    private var usesCompactAccessory: Bool {
        #if os(iOS)
        isTabAccessory && (dynamicTypeSize.isAccessibilitySize || accessoryPlacement == .inline)
        #else
        false
        #endif
    }
    private var toggleAccessibilityLabel: LocalizedStringKey {
        presentation.primaryAction?.titleKey ?? "Suspendre"
    }

    var body: some View {
        let content = VStack(spacing: isTabAccessory ? 2 : 0) {
            HStack(spacing: isTabAccessory ? 10 : AevoraSpacing.sm) {
                Button(action: onOpen) {
                    HStack(spacing: isTabAccessory ? AevoraSpacing.xs : 10) {
                        Image(systemName: stateSymbol)
                            .font((isTabAccessory ? Font.caption : Font.subheadline).weight(.semibold))
                            .foregroundStyle(stateTint)
                            .frame(width: isTabAccessory ? 28 : 34, height: isTabAccessory ? 28 : 34)
                            .background(palette.badgeFill(for: role), in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: isTabAccessory ? 1 : 3) {
                            Text(title)
                                .font((isTabAccessory ? Font.footnote : Font.subheadline).weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(dynamicTypeSize.isAccessibilitySize && !isTabAccessory ? nil : 1)
                            Text(presentation.compactStatusKey)
                                .font(isTabAccessory ? .caption2 : .caption)
                                .foregroundStyle(needsSaving ? palette.statusText(for: .attention) : palette.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Revenir au minuteur")
                if !dynamicTypeSize.isAccessibilitySize && !needsSaving {
                    liveCountdownText(
                        font: (isTabAccessory ? Font.subheadline : Font.title3).weight(.medium).monospacedDigit()
                    )
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityLabel("Temps restant")
                }
                Button {
                    toggleHapticTick += 1
                    onToggle()
                } label: {
                    Image(systemName: presentation.primaryActionSymbolName)
                        .font((isTabAccessory ? Font.caption : Font.subheadline).weight(.semibold))
                        .foregroundStyle(stateTint)
                        .frame(width: isTabAccessory ? 32 : 36, height: isTabAccessory ? 32 : 36)
                        .background(palette.badgeFill(for: role), in: Circle())
                        .frame(minWidth: isTabAccessory ? 44 : AevoraPlatformMetrics.minimumHitTarget, minHeight: isTabAccessory ? 44 : AevoraPlatformMetrics.minimumHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(toggleAccessibilityLabel)
                .disabled(presentation.primaryAction == nil)
            }
            .padding(.leading, AevoraSpacing.sm)
            .padding(.trailing, AevoraSpacing.xs)
            .padding(.top, isTabAccessory ? AevoraSpacing.xxs : AevoraSpacing.xs)
            .padding(.bottom, isTabAccessory ? (needsSaving ? AevoraSpacing.xxs : 1) : AevoraSpacing.xs)
            if !needsSaving {
                liveProgressTrack
                    .padding(.horizontal, isTabAccessory ? AevoraSpacing.lg : AevoraSpacing.md)
                    .padding(.bottom, isTabAccessory ? 3 : 6)
            }
        }

        Group {
            if usesCompactAccessory {
                compactAccessory
            } else if isTabAccessory {
                content
            } else {
                content
                    .aevoraFloatingChrome(in: RoundedRectangle(cornerRadius: AevoraRadius.prominentCard, style: .continuous))
                    .frame(maxWidth: 600)
                    .frame(maxWidth: .infinity)
            }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
        #if os(iOS)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: toggleHapticTick) { _, _ in
            interactionHapticsEnabled
        }
        #endif
    }

    @ViewBuilder
    private func liveCountdownText(font: Font) -> some View {
        let bundle = Bundle.aevoraLocalized(for: locale)
        if let liveTimer, presentation.isRunning, isVisible {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = liveTimer.liveDisplayedSeconds(focusMinutes: focusMinutes, at: context.date)
                Text(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))
                    .font(font)
                    .foregroundStyle(palette.textPrimary)
                    .accessibilityValue(
                        FocusPresentation.accessibleRemainingDescription(
                            seconds: seconds,
                            isRunning: true,
                            locale: locale,
                            bundle: bundle
                        )
                    )
            }
        } else {
            Text(Duration.seconds(remainingSeconds).formatted(.time(pattern: .minuteSecond)))
                .font(font)
                .foregroundStyle(palette.textPrimary)
                .accessibilityValue(
                    FocusPresentation.accessibleRemainingDescription(
                        seconds: remainingSeconds,
                        isRunning: presentation.isRunning,
                        locale: locale,
                        bundle: bundle
                    )
                )
        }
    }

    @ViewBuilder
    private var liveProgressTrack: some View {
        if let liveTimer, presentation.isRunning, isVisible {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                AevoraProgressTrack(
                    progress: liveTimer.intervalProgress(breakMinutes: breakMinutes, now: context.date),
                    role: role,
                    height: isTabAccessory ? 2 : 3
                )
            }
        } else {
            AevoraProgressTrack(
                progress: presentation.progress,
                role: role,
                height: isTabAccessory ? 2 : 3
            )
        }
    }

    // The system accessory stays 48 pt tall. At accessibility sizes, show the
    // countdown on one line; the full title and state remain available to VoiceOver.
    private var compactAccessory: some View {
        HStack(spacing: AevoraSpacing.xs) {
            Button(action: onOpen) {
                HStack(spacing: AevoraSpacing.xs) {
                    Image(systemName: stateSymbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(stateTint)
                        .accessibilityHidden(true)
                    liveCountdownText(font: .caption2.monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                String(
                    localized: "\(title), \(presentation.compactStatusDescription(locale: locale))",
                    bundle: Bundle.aevoraLocalized(for: locale),
                    locale: locale
                )
            )
            .accessibilityHint("Revenir au minuteur")

            Button {
                toggleHapticTick += 1
                onToggle()
            } label: {
                Image(systemName: presentation.primaryActionSymbolName)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(stateTint)
                    .frame(width: 32, height: 32)
                    .background(palette.badgeFill(for: role), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(toggleAccessibilityLabel)
            .disabled(presentation.primaryAction == nil)
        }
        .padding(.leading, AevoraSpacing.md)
        .padding(.trailing, AevoraSpacing.xxs)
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
    .aevoraThemed()
}

private extension AppRoute {
    var parentTab: AppRoute {
        switch self {
        case .tasks, .projects: .plan
        case .review: .statistics
        default: self
        }
    }
}

private extension FocusPrimaryAction {
    var localizedCommand: String {
        switch self {
        case .retrySave: String(localized: "Réessayer l’enregistrement")
        case .startFocus: String(localized: "Démarrer")
        case .pause: String(localized: "Suspendre")
        case .resume: String(localized: "Reprendre")
        case .startBreak: String(localized: "Commencer la pause")
        }
    }
}
