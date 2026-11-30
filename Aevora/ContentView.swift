import SwiftUI
import SwiftData
import EventKit
#if canImport(CoreSpotlight)
import CoreSpotlight
#endif
#if canImport(AppIntents)
import AppIntents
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
    let notificationManager: NotificationManager
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @AppStorage("selectedCalendarIdentifier") private var selectedCalendarIdentifier = ""
    let calendarCoordinator: CalendarCoordinator
    private var calendarManager: CalendarManager { calendarCoordinator.calendarManager }
    @AppStorage("calendarBreaksEnabled") private var calendarBreaksEnabled = true

    private var timerSession: TimerSessionModel { calendarCoordinator.timerSession }

    private var remainingSeconds: Int { timerSession.remainingSeconds }
    private var activeSessionID: UUID? { timerSession.sessionID }
    private var activeCalendarEventIdentifier: String? { timerSession.calendarEventIdentifier }
    private var isRunning: Bool { timerSession.isRunning }
    private var isIntervalStarted: Bool { timerSession.hasStarted }
    private var isBreak: Bool { timerSession.isBreak }
    @AppStorage("hapticFeedbackEnabled") private var hapticFeedbackEnabled = false
    @State private var resumeAfterInterruption = false
    @State private var taskName = ""
    @AppStorage("selectedFocusTaskID") private var selectedTaskID = ""
    @State private var selectedTab = 0
    @State private var showBreakRecommendation = false
    @State private var showInterruptionChoices = false
    @State private var activeFocusFilter = FocusFilterState.load()
    @State private var lastAppliedFocusFilterProfileID: String?
    private var appMessage: String? {
        get { calendarCoordinator.appMessage }
        nonmutating set { calendarCoordinator.appMessage = newValue }
    }


    @ViewBuilder private var selectedScreen: some View {
        switch selectedTab {
        case 1: HistoryScreen(onStartFocus: { selectedTab = 0 })
        case 2: settingsScreen
        case 3: taskQueueScreen
        default: focusScreen
        }
    }

    private var focusScreen: some View {
        FocusScreen(
                focusMinutes: dialMinutes,
                deadline: timerSession.deadline,
                remainingSeconds: remainingSeconds,
                isIntervalStarted: isIntervalStarted,
                isRunning: isRunning,
                isBreak: isBreak,
                isPaused: timerSession.state == .focusPaused || timerSession.state == .breakPaused,
                hasPendingCompletion: timerSession.pendingCompletion != nil,
                activeProgress: timerSession.intervalProgress(breakMinutes: breakMinutes),
                cycle: timerSession.cycle,
                completedFocusCount: timerSession.completedFocusCount,
                completion: timerSession.lastCompletion,
                taskName: Binding(
                    get: { isIntervalStarted && !isBreak ? timerSession.sessionTitle : taskName },
                    set: { selectedTaskID = ""; taskName = $0 }
                ),
                onStartPause: toggleTimer,
                onReset: requestInterruption,
                onNewFocus: {
                    guard timerSession.prepareFocusAfterBreak(focusMinutes: focusMinutes) else { return }
                    if let id = UUID(uuidString: selectedTaskID),
                       let task = try? modelContext.fetch(FetchDescriptor<FocusTask>(predicate: #Predicate { $0.id == id })).first,
                       task.completedAt == nil {
                        taskName = task.title
                    } else {
                        if !selectedTaskID.isEmpty { selectedTaskID = "" }
                        taskName = timerSession.lastCompletion?.title ?? taskName
                    }
                },
                onSelectProfile: { profile in
                    guard timerSession.state == .ready, timerSession.pendingCompletion == nil else { return }
                    focusMinutes = profile.focusMinutes
                    breakMinutes = profile.breakMinutes
                    timerSession.setFocusDuration(profile.focusMinutes)
                },
                onOpenSettings: { selectedTab = 2 },
                onAddTime: addFiveMinutes,
                onOpenTasks: { selectedTab = 3 }
            )
    }

    private var canPrepareTask: Bool {
        timerSession.pendingCompletion == nil && (timerSession.state == .ready || timerSession.state == .breakReady)
    }

    private var taskQueueScreen: some View {
        TaskQueueScreen(canPrepare: canPrepareTask, activeFocusProjectID: activeFocusFilter.projectID) { task in
            guard canPrepareTask else { return }
            if timerSession.state == .breakReady {
                guard timerSession.prepareFocusAfterBreak(focusMinutes: focusMinutes) else { return }
            }
            selectedTaskID = task.id.uuidString
            taskName = task.title
            selectedTab = 0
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
                canRestoreData: { timerSession.state == .ready && timerSession.pendingCompletion == nil }
            )
    }

    @ViewBuilder private var appNavigation: some View {
        #if os(macOS)
        NavigationSplitView {
            List(selection: Binding<Int?>(get: { selectedTab }, set: { selectedTab = $0 ?? 0 })) {
                Label("Concentration", systemImage: "timer").tag(0)
                Label("Tâches", systemImage: "checklist").tag(3)
                Label("Historique", systemImage: "clock").tag(1)
                Label("Réglages", systemImage: "gearshape").tag(2)
            }
            .listStyle(.sidebar)
            .navigationTitle("Aevora")
            .navigationSplitViewColumnWidth(min: 180, ideal: 200, max: 240)
        } detail: {
            selectedScreen
                .safeAreaInset(edge: .bottom) { sessionBar }
        }
        .frame(minWidth: 480, minHeight: 440)
        #else
        TabView(selection: $selectedTab) {
            Tab("Concentration", systemImage: "timer", value: 0) { focusScreen }
            Tab("Tâches", systemImage: "checklist", value: 3) { taskQueueScreen }
            Tab("Historique", systemImage: "clock", value: 1) {
                HistoryScreen(onStartFocus: { selectedTab = 0 })
            }
            Tab("Réglages", systemImage: "gearshape", value: 2) { settingsScreen }
        }
        .tabViewBottomAccessory(isEnabled: selectedTab != 0 && isIntervalStarted) { sessionBar }
        #endif
    }

    @ViewBuilder private var sessionBar: some View {
        if selectedTab != 0 && isIntervalStarted {
            #if os(iOS)
            ActiveSessionBar(
                title: isBreak ? "Pause" : (timerSession.sessionTitle.isEmpty ? "Concentration" : timerSession.sessionTitle),
                remainingSeconds: remainingSeconds,
                progress: timerSession.intervalProgress(breakMinutes: breakMinutes),
                isRunning: isRunning,
                isBreak: isBreak,
                needsSaving: timerSession.pendingCompletion != nil,
                isBreakReady: timerSession.state == .breakReady,
                isTabAccessory: true,
                onOpen: { selectedTab = 0 },
                onToggle: toggleTimer
            )
            #else
            ActiveSessionBar(
                title: isBreak ? "Pause" : (timerSession.sessionTitle.isEmpty ? "Concentration" : timerSession.sessionTitle),
                remainingSeconds: remainingSeconds,
                progress: timerSession.intervalProgress(breakMinutes: breakMinutes),
                isRunning: isRunning,
                isBreak: isBreak,
                needsSaving: timerSession.pendingCompletion != nil,
                isBreakReady: timerSession.state == .breakReady,
                isTabAccessory: false,
                onOpen: { selectedTab = 0 },
                onToggle: toggleTimer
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
            guard ["aevora", "pomodoro"].contains(url.scheme ?? "") else { return }
            selectedTab = 0
            if url.host == "focus" {
                if let command = FocusSurfaceCommand(url: url) {
                    calendarCoordinator.runtime?.process()
                    guard timerSession.pendingCompletion == nil,
                          timerSession.sessionID == command.sessionID,
                          !timerSession.isBreak else { return }
                    switch command.action {
                    case .pause:
                        guard timerSession.isRunning,
                              let expected = command.deadline,
                              let current = timerSession.deadline,
                              abs(expected.timeIntervalSince(current)) < 0.001 else { return }
                    case .resume:
                        guard timerSession.state == .focusPaused,
                              command.remainingSeconds == timerSession.remainingSeconds else { return }
                    }
                    calendarCoordinator.toggleTimer(taskName: timerSession.sessionTitle)
                }
                return
            }
            if let request = FocusLaunchRequest(url: url) {
                guard timerSession.state == .ready, timerSession.pendingCompletion == nil else { return }
                if let id = request.profileID {
                    guard let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == id }) else {
                        appMessage = String(localized: "Ce profil n’existe plus. Choisis un autre profil dans Aevora.")
                        return
                    }
                    focusMinutes = profile.focusMinutes
                    breakMinutes = profile.breakMinutes
                    do { try AevoraCommands.execute(.start, minutes: profile.focusMinutes) }
                    catch { appMessage = error.localizedDescription }
                } else {
                    do { try AevoraCommands.execute(.start, minutes: request.minutes) }
                    catch { appMessage = error.localizedDescription }
                }
            }
        }
        .onChange(of: calendarCoordinator.focusRequest) { _, _ in
            selectedTab = 0
            if timerSession.sessionID != nil {
                taskName = timerSession.sessionTitle
                if case .task(let taskID) = timerSession.activeAttributionTarget {
                    selectedTaskID = taskID.uuidString
                } else {
                    selectedTaskID = ""
                }
            }
        }
        .onChange(of: timerSession.pendingCompletion?.id) { _, _ in
            if let completed = timerSession.pendingCompletion {
                Task { await finishInterval(completedFocus: completed) }
            }
        }
        .onChange(of: storedProfiles) { _, _ in
            TimerSurfaces.shared.publishProfiles()
            syncSpotlight()
        }
        .onChange(of: spotlightIndexingEnabled) { _, _ in syncSpotlight() }
        .onChange(of: selectedTab) { previous, _ in
            if previous == 3 { syncSpotlight() }
        }
        #if canImport(CoreSpotlight)
        .onContinueUserActivity(CSSearchableItemActionType) { activity in
            handleSpotlightActivity(activity)
        }
        #endif
        .userActivity(FocusHandoffPayload.activityType, isActive: selectedTab == 0 || selectedTab == 3) { activity in
            configureHandoffActivity(activity)
        }
        .onContinueUserActivity(FocusHandoffPayload.activityType) { activity in
            handleHandoffActivity(activity)
        }
        .onReceive(NotificationCenter.default.publisher(for: FocusFilterState.didChangeNotification)) { _ in
            Task { await refreshFocusFilter() }
        }
        .onChange(of: liveActivitiesEnabled) { _, _ in TimerSurfaces.shared.reconcile(timerSession) }
        .onChange(of: surfaceTaskTitleEnabled) { _, _ in TimerSurfaces.shared.reconcile(timerSession) }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            calendarCoordinator.runtime?.process()
            syncSpotlight()
            Task { await refreshFocusFilter() }
            Task { await CloudSyncService.shared.synchronize(source: .event) }
            Task { await ActiveSessionSync.shared.synchronize() }
            if timerSession.shouldRecommendBreak() { showBreakRecommendation = true }
            TimerSurfaces.shared.reconcile(timerSession, force: true)
            calendarManager.loadIfAuthorized()
            reconcileNotifications(force: true)
            Task {
                await calendarCoordinator.processPendingCalendarDeletions()
                await calendarCoordinator.processPendingCalendarUpdates()
                await calendarCoordinator.processPendingCalendarFinalizations()
            }
            if calendarEnabled,
               isIntervalStarted,
               !isBreak,
               activeCalendarEventIdentifier == nil,
               let sessionID = activeSessionID {
                calendarCoordinator.scheduleCalendarEventCreation(sessionID: sessionID, selectedCalendarIdentifier: selectedCalendarIdentifier)
            }
        }
        .onChange(of: calendarManager.hasFullAccess) { _, hasAccess in
            guard hasAccess else { return }
            Task {
                await calendarCoordinator.processPendingCalendarDeletions()
                await calendarCoordinator.processPendingCalendarUpdates()
                await calendarCoordinator.processPendingCalendarFinalizations()
            }
            if calendarEnabled,
               isIntervalStarted,
               !isBreak,
               activeCalendarEventIdentifier == nil,
               let sessionID = activeSessionID {
                calendarCoordinator.scheduleCalendarEventCreation(sessionID: sessionID, selectedCalendarIdentifier: selectedCalendarIdentifier)
            }
        }
        .onChange(of: calendarBreaksEnabled) { _, enabled in
            if !enabled { calendarCoordinator.cancelPendingBreakCreations() }
        }
        .onChange(of: calendarEnabled) { _, isEnabled in
            if !isEnabled {
                calendarCoordinator.cancelPendingCalendarCreations()
                return
            }
            guard
                  calendarManager.hasFullAccess,
                  isIntervalStarted,
                  !isBreak,
                  activeCalendarEventIdentifier == nil,
                  let sessionID = activeSessionID else { return }
            calendarCoordinator.scheduleCalendarEventCreation(sessionID: sessionID, selectedCalendarIdentifier: selectedCalendarIdentifier)
        }

    }

    var body: some View {
        mainTabs
        .onChange(of: timerSession.deadline) { _, _ in
            reconcileNotifications()
        }
        .onChange(of: notificationTone) { _, _ in reconcileNotifications(force: true) }
        .onChange(of: notificationSoundEnabled) { _, _ in
            reconcileNotifications(force: true)
        }
        .onChange(of: notificationsEnabled) { _, enabled in
            if enabled {
                Task {
                    let granted = await notificationManager.requestAuthorization()
                    guard notificationsEnabled else { return }
                    if !granted { notificationsEnabled = false }
                    reconcileNotifications()
                }
            } else {
                reconcileNotifications()
            }
        }
        .onChange(of: focusMinutes) { _, newValue in
            guard !isRunning, !isBreak else { return }
            timerSession.setFocusDuration(newValue)
            if isIntervalStarted, calendarEnabled, let activeCalendarEventIdentifier {
                let endDate = Date.now.addingTimeInterval(Double(remainingSeconds))
                Task {
                    await calendarCoordinator.updateCalendarEvent(
                        identifier: activeCalendarEventIdentifier,
                        endDate: endDate
                    )
                }
            }
        }
        .onChange(of: timerSession.lastCompletion?.id) { _, _ in
            if timerSession.shouldRecommendBreak() { showBreakRecommendation = true }
        }
        .alert(isBreak ? "Réinitialiser la pause ?" : "Terminer cette concentration ?", isPresented: $showInterruptionChoices) {
            if !isBreak {
                Button("Terminer et conserver") {
                    if let completed = timerSession.finishFocusEarly(breakMinutes: breakMinutes) {
                        Task { await finishInterval(completedFocus: completed) }
                    }
                }
            }
            Button("Abandonner sans enregistrer", role: .destructive, action: resetTimer)
            Button("Continuer", role: .cancel) {}
        } message: {
            Text(isBreak ? "Cette pause ne crée aucune entrée dans l’historique." : "\(timerSession.interruptionMinutes() ?? 1) min seront enregistrées. Abandonner ne conserve aucune entrée et remet le cycle à zéro. Le temps est figé pendant ce choix.")
        }
        .onChange(of: showInterruptionChoices) { _, visible in
            guard !visible, resumeAfterInterruption else { return }
            resumeAfterInterruption = false
            if timerSession.state == .focusPaused || timerSession.state == .breakPaused { toggleTimer() }
        }
        .sheet(isPresented: $showBreakRecommendation, onDismiss: {
            if timerSession.shouldRecommendBreak() { timerSession.deferBreakRecommendation() }
        }) {
            BreakRecommendationScreen(
                onChoose: { minutes in
                    showBreakRecommendation = false
                    let startDate = Date.now
                    guard timerSession.startRecommendedBreak(minutes: minutes, now: startDate) else {
                        appMessage = String(localized: "Une session est déjà en cours. Termine-la avant de démarrer cette pause.")
                        return
                    }
                    timerSession.resetFocusSinceBreak()
                    if calendarEnabled && calendarBreaksEnabled {
                        Task { await calendarCoordinator.addBreakToCalendar(minutes: minutes, selectedCalendarIdentifier: selectedCalendarIdentifier, startingAt: startDate) }
                    }
                },
                onDismiss: {
                    showBreakRecommendation = false
                    timerSession.deferBreakRecommendation()
                }
            )
        }
        .task {
            configureSurfaces()
            if timerSession.state == .ready { timerSession.setFocusDuration(focusMinutes) }
            if timerSession.sessionID != nil {
                taskName = timerSession.sessionTitle
                if case .task(let taskID) = timerSession.activeAttributionTarget {
                    selectedTaskID = taskID.uuidString
                } else {
                    selectedTaskID = ""
                }
            } else if taskName.isEmpty, let completed = timerSession.lastCompletion {
                taskName = completed.title
            }
            reconcileNotifications()
            if let recoveryMessage = timerSession.recoveryMessage {
                appMessage = recoveryMessage
            }
            calendarManager.loadIfAuthorized()
            if calendarManager.hasFullAccess, selectedCalendarIdentifier.isEmpty,
               let defaultCalendar = calendarManager.store.defaultCalendarForNewEvents {
                selectedCalendarIdentifier = defaultCalendar.calendarIdentifier
            }

            if let pending = timerSession.pendingCompletion {
                await finishInterval(completedFocus: pending)
            }
            await calendarCoordinator.processPendingCalendarDeletions()
            await calendarCoordinator.processPendingCalendarUpdates()
            await calendarCoordinator.processPendingCalendarFinalizations()
            if timerSession.shouldRecommendBreak() {
                showBreakRecommendation = true
            }

            if isIntervalStarted,
               !isBreak,
               calendarEnabled,
               activeCalendarEventIdentifier == nil,
               let sessionID = activeSessionID {
                calendarCoordinator.scheduleCalendarEventCreation(sessionID: sessionID, selectedCalendarIdentifier: selectedCalendarIdentifier)
            }
        }
        .task(id: timerSession.recommendationDeferredUntil) {
            guard let due = timerSession.recommendationDeferredUntil else { return }
            do {
                try await Task.sleep(for: .seconds(max(0, due.timeIntervalSinceNow)))
                if timerSession.shouldRecommendBreak() { showBreakRecommendation = true }
            } catch { }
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
            if let pending = timerSession.pendingCompletion {
                Button("Réessayer l’enregistrement") {
                    appMessage = nil
                    Task { await finishInterval(completedFocus: pending) }
                }
            }
            Button(String(localized: "OK"), role: .cancel) { appMessage = nil }
        } message: {
            Text(appMessage ?? "")
        }
    }

    private func configureSurfaces() {
        TimerSurfaces.shared.reconcile(timerSession, force: true)
        syncSpotlight()
        Task { await refreshFocusFilter() }
    }

    private func syncSpotlight() {
        let enabled = spotlightIndexingEnabled
        let profiles = storedProfiles
        Task {
            await SpotlightIndexer.sync(enabled: enabled, profilesData: profiles, modelContext: modelContext)
        }
    }

    private func refreshFocusFilter() async {
        var resolved = FocusFilterState.load()
        #if canImport(AppIntents)
        if let current = try? await AevoraFocusFilterIntent.current {
            resolved = FocusFilterState(profileID: current.profile?.id, projectID: current.project?.id)
            FocusFilterState.store(resolved)
        }
        #endif
        activeFocusFilter = resolved
        guard let profileID = resolved.profileID else {
            lastAppliedFocusFilterProfileID = nil
            return
        }
        guard profileID != lastAppliedFocusFilterProfileID,
              timerSession.state == .ready,
              timerSession.pendingCompletion == nil else { return }
        if let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == profileID }) {
            focusMinutes = profile.focusMinutes
            breakMinutes = profile.breakMinutes
            timerSession.setFocusDuration(profile.focusMinutes)
            lastAppliedFocusFilterProfileID = profileID
        }
    }

    private func configureHandoffActivity(_ activity: NSUserActivity) {
        activity.isEligibleForHandoff = true
        let displayTask = surfaceTaskTitleEnabled && !taskName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? taskName.trimmingCharacters(in: .whitespacesAndNewlines)
            : nil
        activity.title = displayTask ?? (selectedTab == 3 ? String(localized: "Tâches") : String(localized: "Concentration"))
        let payload = FocusHandoffPayload(
            tab: selectedTab,
            focusMinutes: timerSession.state == .ready ? focusMinutes : nil,
            profileID: activeFocusFilter.profileID,
            taskID: UUID(uuidString: selectedTaskID),
            projectID: activeFocusFilter.projectID,
            updatedAt: .now
        )
        activity.userInfo = payload.userInfo()
        activity.needsSave = true
    }

    private func handleHandoffActivity(_ activity: NSUserActivity) {
        guard let payload = FocusHandoffPayload(userInfo: activity.userInfo) else { return }
        selectedTab = payload.tab
        guard canPrepareTask else { return }
        if timerSession.state == .breakReady {
            guard timerSession.prepareFocusAfterBreak(focusMinutes: focusMinutes) else { return }
        }
        if let profileID = payload.profileID,
           let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == profileID }) {
            focusMinutes = profile.focusMinutes
            breakMinutes = profile.breakMinutes
            timerSession.setFocusDuration(profile.focusMinutes)
        } else if let minutes = payload.focusMinutes {
            focusMinutes = minutes
            timerSession.setFocusDuration(minutes)
        }
        if let taskID = payload.taskID {
            let tasks = (try? modelContext.fetch(FetchDescriptor<FocusTask>())) ?? []
            if let task = tasks.first(where: { $0.id == taskID && $0.completedAt == nil }) {
                selectedTaskID = task.id.uuidString
                taskName = task.title
            }
        }
    }

    #if canImport(CoreSpotlight)
    private func handleSpotlightActivity(_ activity: NSUserActivity) {
        guard let target = SpotlightTarget(userActivity: activity) else { return }
        selectedTab = 0
        guard canPrepareTask else { return }
        if timerSession.state == .breakReady {
            guard timerSession.prepareFocusAfterBreak(focusMinutes: focusMinutes) else { return }
        }
        switch target {
        case .profile(let id):
            guard let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == id }) else {
                appMessage = String(localized: "Ce profil n’existe plus. Choisis un autre profil dans Aevora.")
                return
            }
            focusMinutes = profile.focusMinutes
            breakMinutes = profile.breakMinutes
            timerSession.setFocusDuration(profile.focusMinutes)
        case .task(let taskID):
            let tasks = (try? modelContext.fetch(FetchDescriptor<FocusTask>())) ?? []
            guard let task = tasks.first(where: { $0.id == taskID && $0.completedAt == nil }) else {
                appMessage = String(localized: "Cette tâche n’est plus ouverte. Choisis-en une autre dans ta file.")
                return
            }
            selectedTaskID = task.id.uuidString
            taskName = task.title
        }
    }
    #endif

    private func reconcileNotifications(force: Bool = false) {
        notificationManager.reconcile(
            enabled: notificationsEnabled,
            deadline: timerSession.deadline,
            isBreak: timerSession.isBreak,
            force: force
        )
    }

    private var dialMinutes: Binding<Int> {
        Binding(
            get: {
                if isIntervalStarted && !isBreak {
                    return max(1, Int(ceil(Double(remainingSeconds) / 60)))
                }
                return focusMinutes
            },
            set: { newValue in
                guard !isRunning, !isBreak else { return }
                let minutes = min(max(newValue, 1), 180)
                if isIntervalStarted {
                    timerSession.setFocusDuration(minutes)
                    if calendarEnabled, let identifier = activeCalendarEventIdentifier {
                        let endDate = Date.now.addingTimeInterval(Double(remainingSeconds))
                        Task {
                            await calendarCoordinator.updateCalendarEvent(
                                identifier: identifier,
                                endDate: endDate
                            )
                        }
                    }
                } else {
                    focusMinutes = minutes
                    timerSession.setFocusDuration(minutes)
                }
            }
        )
    }

    private func toggleTimer() {
        if let pending = timerSession.pendingCompletion {
            Task { await finishInterval(completedFocus: pending) }
            return
        }
        guard timerSession.state == .ready else {
            calendarCoordinator.toggleTimer(taskName: taskName)
            return
        }
        let target: FocusAttributionTarget = UUID(uuidString: selectedTaskID).map(FocusAttributionTarget.task) ?? .none
        do {
            _ = try calendarCoordinator.startFocus(
                attribution: target,
                fallbackTitle: taskName,
                in: modelContext
            )
            taskName = timerSession.sessionTitle
        } catch let error as FocusStartPreparationError {
            if case .taskMissing = error {
                selectedTaskID = ""
                taskName = ""
            }
            appMessage = error.localizedDescription
        } catch {
            appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : ") + error.localizedDescription
        }
    }

    private func requestInterruption() {
        guard timerSession.pendingCompletion == nil else { return }
        resumeAfterInterruption = isRunning
        if isRunning { calendarCoordinator.toggleTimer(taskName: timerSession.sessionTitle) }
        guard timerSession.pendingCompletion == nil else {
            resumeAfterInterruption = false
            return
        }
        showInterruptionChoices = true
    }

    private func addFiveMinutes() {
        guard timerSession.addFiveMinutes(updateCalendar: calendarEnabled) else { return }
        if calendarEnabled { Task { await calendarCoordinator.processPendingCalendarUpdates() } }
    }

    private func resetTimer() {
        calendarCoordinator.cancelPendingCalendarCreations()
        timerSession.reset(focusMinutes: focusMinutes, breakMinutes: breakMinutes)
        Task { await calendarCoordinator.processPendingCalendarDeletions() }
    }

    private func finishInterval(completedFocus: CompletedFocusInterval) async {
        guard timerSession.pendingCompletion?.id == completedFocus.id else { return }
        if let runtime = calendarCoordinator.runtime {
            runtime.finishPending()
            if timerSession.shouldRecommendBreak() { showBreakRecommendation = true }
            return
        }
        do {
            try SessionHistoryStore.saveIfNeeded(completedFocus, in: modelContext)
        } catch {
            appMessage = String(localized: "La session est terminée, mais son enregistrement a échoué. Touchez Réessayer pour conserver cette session. Détail : \(error.localizedDescription)")
            return
        }

        if timerSession.acknowledgeCompletion(id: completedFocus.id) {
            showBreakRecommendation = true
        }
        CloudSyncService.shared.scheduleSync()
        if timerSession.shouldAutomaticallyStartCurrentInterval {
            toggleTimer()
        }
        // Calendar is optional: a delayed retry must not postpone the next interval.
        await calendarCoordinator.processPendingCalendarFinalizations()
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
    let remainingSeconds: Int
    var progress: Double = 1
    let isRunning: Bool
    var isBreak: Bool = false
    let needsSaving: Bool
    let isBreakReady: Bool
    var isTabAccessory: Bool = false
    let onOpen: () -> Void
    let onToggle: () -> Void

    private var stateTint: Color {
        if needsSaving { return .orange }
        if !isRunning && !isBreakReady { return .orange }
        if isBreak { return .green }
        return .accentColor
    }

    private var stateSymbol: String {
        if needsSaving { return "exclamationmark.triangle.fill" }
        if !isRunning && !isBreakReady { return "pause.fill" }
        if isBreak { return "leaf.fill" }
        return "timer"
    }

    private var statusDescription: String {
        if needsSaving { return String(localized: "Enregistrement à réessayer") }
        if isRunning { return String(localized: "En cours") }
        return isBreakReady ? String(localized: "Pause prête") : String(localized: "En pause")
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
                            Text(needsSaving ? "Enregistrement à réessayer" : isRunning ? "En cours" : isBreakReady ? "Pause prête" : "En pause")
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
                    Image(systemName: needsSaving ? "arrow.clockwise" : isRunning ? "pause.fill" : "play.fill")
                        .font((isTabAccessory ? Font.caption : Font.subheadline).weight(.semibold))
                        .foregroundStyle(stateTint)
                        .frame(width: isTabAccessory ? 32 : 36, height: isTabAccessory ? 32 : 36)
                        .background(stateTint.opacity(0.14), in: Circle())
                        .frame(minWidth: isTabAccessory ? 34 : 44, minHeight: isTabAccessory ? 34 : 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(needsSaving ? "Réessayer l’enregistrement" : isRunning ? "Suspendre" : isBreakReady ? "Commencer la pause" : "Reprendre")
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
                            .frame(width: proxy.size.width * min(max(progress, 0), 1))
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
            .accessibilityLabel(Text(verbatim: title + ", " + statusDescription))
            .accessibilityValue("\(remainingSeconds / 60) minutes et \(remainingSeconds % 60) secondes")
            .accessibilityHint("Revenir au minuteur")

            Button(action: onToggle) {
                Image(systemName: needsSaving ? "arrow.clockwise" : isRunning ? "pause.fill" : "play.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(stateTint)
                    .frame(width: 32, height: 32)
                    .background(stateTint.opacity(0.14), in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(needsSaving ? "Réessayer l’enregistrement" : isRunning ? "Suspendre" : isBreakReady ? "Commencer la pause" : "Reprendre")
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .frame(height: 48)
    }
}

#Preview("Commandes de session") {
    ActiveSessionBar(title: "Préparer la présentation", remainingSeconds: 1125, progress: 0.75,
                     isRunning: true, isBreak: false, needsSaving: false, isBreakReady: false,
                     onOpen: {}, onToggle: {})
        .padding(20)
        .frame(width: 420, height: 130)
}
