import Foundation
import EventKit
import Observation
import SwiftData
#if canImport(CoreSpotlight)
import CoreSpotlight
#endif
#if canImport(AppIntents)
import AppIntents
#endif

/// Isolates system side effects triggered by navigation, continuity, and scene lifecycle
/// so foreground/link flows can be tested without touching live system frameworks.
@MainActor
struct AppSceneEffects {
    var configureRuntime: (CalendarCoordinator, ModelContainer) -> Void
    var processRuntime: (CalendarCoordinator) -> Void
    var reconcileSurfaces: (TimerSessionModel, Bool) -> Void
    var publishProfiles: () -> Void
    var syncSpotlight: (Bool, Data, ModelContext) async -> Void
    var currentFocusFilter: () async -> FocusFilterState?
    var synchronizeCloud: @MainActor @Sendable () async -> Void
    var synchronizeRemoteSession: @MainActor @Sendable () async -> Void
    var loadCalendarIfAuthorized: (CalendarManager) -> Void
    var processPendingCalendarWork: @MainActor @Sendable (CalendarCoordinator) async -> Void

    static let live = AppSceneEffects(
        configureRuntime: { coordinator, container in
            coordinator.configureRuntime(container: container)
        },
        processRuntime: { coordinator in
            coordinator.runtime?.process()
        },
        reconcileSurfaces: { timer, force in
            TimerSurfaces.shared.reconcile(timer, force: force)
        },
        publishProfiles: {
            TimerSurfaces.shared.publishProfiles()
        },
        syncSpotlight: { enabled, profilesData, modelContext in
            await SpotlightIndexer.sync(enabled: enabled, profilesData: profilesData, modelContext: modelContext)
        },
        currentFocusFilter: {
            #if canImport(AppIntents)
            if let current = try? await AevoraFocusFilterIntent.current {
                return FocusFilterState(profileID: current.profile?.id, projectID: current.project?.id)
            }
            #endif
            return nil
        },
        synchronizeCloud: {
            await CloudSyncService.shared.synchronize(source: .event)
        },
        synchronizeRemoteSession: {
            await CalendarCoordinator.shared.sharedFocus?.synchronize(forceClock: true)
        },
        loadCalendarIfAuthorized: { manager in
            manager.loadIfAuthorized()
        },
        processPendingCalendarWork: { coordinator in
            await coordinator.processPendingCalendarDeletions()
            await coordinator.processPendingCalendarUpdates()
            await coordinator.processPendingCalendarFinalizations()
        }
    )
}

/// Coordinates typed app routes, preparation drafts, interruption confirmation,
/// and incoming link/continuity/foreground effects without duplicating timer ownership.
@Observable
@MainActor
final class AppSceneCoordinator {
    var selectedRoute: AppRoute = .focus
    var taskName = ""
    var showBreakRecommendation = false
    var showInterruptionChoices = false
    private(set) var resumeAfterInterruption = false
    private(set) var activeFocusFilter: FocusFilterState
    private(set) var lastAppliedFocusFilterProfileID: String?

    let notificationManager: NotificationManager
    let calendarCoordinator: CalendarCoordinator
    private let defaults: UserDefaults
    private let effects: AppSceneEffects

    var calendarManager: CalendarManager { calendarCoordinator.calendarManager }
    var timerSession: TimerSessionModel { calendarCoordinator.timerSession }

    init(
        notificationManager: NotificationManager,
        calendarCoordinator: CalendarCoordinator,
        defaults: UserDefaults = .standard,
        effects: AppSceneEffects? = nil
    ) {
        self.notificationManager = notificationManager
        self.calendarCoordinator = calendarCoordinator
        self.defaults = defaults
        self.effects = effects ?? .live
        self.activeFocusFilter = FocusFilterState.load(from: defaults)
    }

    var focusMinutes: Int {
        get {
            guard let stored = defaults.object(forKey: "focusMinutes") as? Int else { return 25 }
            return min(max(stored, 1), 180)
        }
        set { defaults.set(min(max(newValue, 1), 180), forKey: "focusMinutes") }
    }

    var breakMinutes: Int {
        get {
            guard let stored = defaults.object(forKey: "breakMinutes") as? Int else { return 5 }
            return min(max(stored, 1), 60)
        }
        set { defaults.set(min(max(newValue, 1), 60), forKey: "breakMinutes") }
    }

    var selectedTaskID: String {
        get { defaults.string(forKey: "selectedFocusTaskID") ?? "" }
        set { defaults.set(newValue, forKey: "selectedFocusTaskID") }
    }

    private var storedProfiles: Data {
        defaults.data(forKey: "focusProfiles.v1") ?? Data()
    }

    private var spotlightIndexingEnabled: Bool {
        defaults.bool(forKey: "spotlightIndexingEnabled")
    }

    private var surfaceTaskTitleEnabled: Bool {
        defaults.bool(forKey: "surfaceTaskTitleEnabled")
    }

    private var notificationsEnabled: Bool {
        defaults.bool(forKey: "notificationsEnabled")
    }

    private var calendarEnabled: Bool {
        defaults.bool(forKey: "calendarEnabled")
    }

    private var calendarBreaksEnabled: Bool {
        (defaults.object(forKey: "calendarBreaksEnabled") as? Bool) ?? true
    }

    private var selectedCalendarIdentifier: String {
        get { defaults.string(forKey: "selectedCalendarIdentifier") ?? "" }
        set { defaults.set(newValue, forKey: "selectedCalendarIdentifier") }
    }

    func presentation(now: Date = .now) -> FocusPresentation {
        FocusPresentation(
            session: timerSession,
            focusMinutes: focusMinutes,
            breakMinutes: breakMinutes,
            now: now
        )
    }

    func dialMinutesValue(presentation: FocusPresentation? = nil) -> Int {
        let current = presentation ?? self.presentation()
        if current.isActiveInterval && !current.isBreak {
            if let deadline = timerSession.deadline, timerSession.isRunning {
                return max(1, Int(ceil(deadline.timeIntervalSinceNow / 60)))
            }
            return max(1, Int(ceil(Double(timerSession.remainingSeconds) / 60)))
        }
        return focusMinutes
    }

    func updateDraftTaskTitle(_ title: String) {
        selectedTaskID = ""
        taskName = title
    }

    func resetCompletedFreePreparationIfReady(previousCompletion: CompletedFocusInterval? = nil) {
        guard timerSession.state == .ready, timerSession.pendingCompletion == nil,
              let completed = timerSession.lastCompletion ?? previousCompletion, selectedTaskID.isEmpty,
              taskName == completed.title else { return }
        taskName = ""
    }

    func syncTaskDraftFromActiveSession() {
        if timerSession.sessionID != nil {
            taskName = timerSession.sessionTitle
            if case .task(let taskID) = timerSession.activeAttributionTarget {
                selectedTaskID = taskID.uuidString
            } else {
                selectedTaskID = ""
            }
        }
        // A saved completion remains available in history/recent suggestions.
        // It must never silently become a new free preparation.
    }

    /// Resolve a persisted selection before showing an idle draft after relaunch.
    /// Active attribution and a free title remain owned by their existing paths.
    func reconcilePreparedTaskTitle(in modelContext: ModelContext) {
        guard timerSession.state == .ready, timerSession.pendingCompletion == nil,
              let id = UUID(uuidString: selectedTaskID) else { return }
        do {
            let descriptor = FetchDescriptor<FocusTask>(predicate: #Predicate { $0.id == id })
            if let task = try modelContext.fetch(descriptor).first, task.completedAt == nil {
                taskName = task.title
            } else {
                calendarCoordinator.appMessage = String(localized: "Cette tâche n’existe plus ou est terminée. Choisis une autre tâche.")
            }
        } catch {
            calendarCoordinator.appMessage = error.localizedDescription
        }
    }

    func handleFocusWindowRequest() {
        selectedRoute = .focus
        syncTaskDraftFromActiveSession()
    }

    func handleProfilesChanged(modelContext: ModelContext) {
        effects.publishProfiles()
        Task {
            await syncSpotlight(modelContext: modelContext)
        }
    }

    func handleRouteChange(from previous: AppRoute, to current: AppRoute, modelContext: ModelContext) {
        if previous == .tasks && current != .tasks {
            Task {
                await syncSpotlight(modelContext: modelContext)
            }
        }
    }

    // MARK: - Links, Handoff, Spotlight

    @discardableResult
    func handleOpenURL(_ url: URL, modelContext: ModelContext) -> Bool {
        guard let incoming = AppIncomingURL(url: url) else {
            return false
        }
        selectedRoute = .focus
        switch incoming {
        case .surfaceCommand(let command):
            return calendarCoordinator.handleSurfaceCommand(command).didExecute
        case .launch(let request):
            guard timerSession.state == .ready, timerSession.pendingCompletion == nil else {
                calendarCoordinator.appMessage = timerSession.pendingCompletion != nil
                    ? String(localized: "Enregistre la session terminée avant d’en démarrer une autre.")
                    : String(localized: "Un intervalle est déjà en cours. Le minuteur actif est conservé.")
                return false
            }
            if let id = request.profileID {
                guard let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == id }) else {
                    calendarCoordinator.appMessage = String(localized: "Ce profil n’existe plus. Choisis un autre profil dans Aevora.")
                    return false
                }
                focusMinutes = profile.focusMinutes
                breakMinutes = profile.breakMinutes
                return executeLaunchStart(minutes: profile.focusMinutes, modelContext: modelContext)
            } else {
                return executeLaunchStart(minutes: request.minutes, modelContext: modelContext)
            }
        }
    }

    private func executeLaunchStart(minutes: Int, modelContext: ModelContext) -> Bool {
        do {
            let outcome = try AevoraCommands.execute(
                .start,
                minutes: minutes,
                container: modelContext.container,
                coordinator: calendarCoordinator
            )
            if outcome.didExecute {
                syncTaskDraftFromActiveSession()
            }
            return outcome.didExecute
        } catch {
            calendarCoordinator.appMessage = error.localizedDescription
            return false
        }
    }

    func configureHandoffActivity(_ activity: NSUserActivity, now: Date = .now) {
        activity.isEligibleForHandoff = true
        activity.isEligibleForSearch = false
        activity.isEligibleForPublicIndexing = false
        let trimmedTask = taskName.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayTask = surfaceTaskTitleEnabled && !trimmedTask.isEmpty ? trimmedTask : nil
        activity.title = displayTask ?? (selectedRoute == .tasks ? String(localized: "Tâches") : String(localized: "Concentration"))
        let payload = FocusHandoffPayload(
            route: selectedRoute,
            focusMinutes: timerSession.state == .ready ? focusMinutes : nil,
            profileID: activeFocusFilter.profileID,
            taskID: UUID(uuidString: selectedTaskID),
            projectID: activeFocusFilter.projectID,
            updatedAt: now
        )
        activity.userInfo = payload.userInfo()
        activity.needsSave = true
    }

    @discardableResult
    func handleHandoffActivity(
        _ activity: NSUserActivity,
        modelContext: ModelContext,
        now: Date = .now
    ) -> Bool {
        guard let payload = FocusHandoffPayload(userInfo: activity.userInfo, now: now) else {
            return false
        }
        selectedRoute = payload.route
        guard presentation(now: now).canPrepareTaskOrProfile else {
            return true
        }
        if timerSession.state == .breakReady {
            let prepared = (try? calendarCoordinator.execute(
                .prepareFocusAfterBreak(focusMinutes: focusMinutes),
                in: modelContext
            ).didExecute) ?? false
            guard prepared else { return false }
        }
        if let profileID = payload.profileID,
           let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == profileID }) {
            focusMinutes = profile.focusMinutes
            breakMinutes = profile.breakMinutes
            _ = try? calendarCoordinator.execute(
                .setFocusDuration(minutes: profile.focusMinutes, updateCalendar: false),
                in: modelContext
            )
        } else if let minutes = payload.focusMinutes {
            focusMinutes = minutes
            _ = try? calendarCoordinator.execute(
                .setFocusDuration(minutes: minutes, updateCalendar: false),
                in: modelContext
            )
        }
        if let taskID = payload.taskID {
            do {
                var descriptor = FetchDescriptor<FocusTask>(predicate: #Predicate { $0.id == taskID })
                descriptor.fetchLimit = 1
                if let task = try modelContext.fetch(descriptor).first, task.completedAt == nil {
                    selectedTaskID = task.id.uuidString
                    taskName = task.title
                }
            } catch {
                calendarCoordinator.appMessage = error.localizedDescription
                return false
            }
        }
        return true
    }

    #if canImport(CoreSpotlight)
    @discardableResult
    func handleSpotlightActivity(_ activity: NSUserActivity, modelContext: ModelContext) -> Bool {
        guard let target = SpotlightTarget(userActivity: activity) else { return false }
        return handleSpotlightTarget(target, modelContext: modelContext)
    }
    #endif

    @discardableResult
    func handleSpotlightTarget(_ target: SpotlightTarget, modelContext: ModelContext) -> Bool {
        selectedRoute = .focus
        guard presentation().canPrepareTaskOrProfile else {
            calendarCoordinator.appMessage = timerSession.pendingCompletion != nil
                ? String(localized: "Enregistre la session terminée avant de préparer un autre élément.")
                : String(localized: "Un intervalle est déjà en cours. Le minuteur actif est conservé.")
            return false
        }
        if timerSession.state == .breakReady {
            let prepared = (try? calendarCoordinator.execute(
                .prepareFocusAfterBreak(focusMinutes: focusMinutes),
                in: modelContext
            ).didExecute) ?? false
            guard prepared else { return false }
        }
        switch target {
        case .profile(let id):
            guard let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == id }) else {
                calendarCoordinator.appMessage = String(localized: "Ce profil n’existe plus. Choisis un autre profil dans Aevora.")
                Task { await syncSpotlight(modelContext: modelContext) }
                return false
            }
            focusMinutes = profile.focusMinutes
            breakMinutes = profile.breakMinutes
            _ = try? calendarCoordinator.execute(
                .setFocusDuration(minutes: profile.focusMinutes, updateCalendar: false),
                in: modelContext
            )
            return true
        case .task(let taskID):
            do {
                var descriptor = FetchDescriptor<FocusTask>(predicate: #Predicate { $0.id == taskID })
                descriptor.fetchLimit = 1
                guard let task = try modelContext.fetch(descriptor).first, task.completedAt == nil else {
                    calendarCoordinator.appMessage = String(localized: "Cette tâche n’est plus ouverte. Choisis-en une autre dans ta file.")
                    Task { await syncSpotlight(modelContext: modelContext) }
                    return false
                }
                selectedTaskID = task.id.uuidString
                taskName = task.title
                return true
            } catch {
                calendarCoordinator.appMessage = error.localizedDescription
                return false
            }
        }
    }

    // MARK: - Lifecycle & System Effects

    func handleInitialAppearance(modelContext: ModelContext) async {
        effects.configureRuntime(calendarCoordinator, modelContext.container)
        effects.reconcileSurfaces(timerSession, true)
        if timerSession.state == .ready {
            _ = try? calendarCoordinator.execute(
                .setFocusDuration(minutes: focusMinutes, updateCalendar: false),
                in: modelContext
            )
        }
        syncTaskDraftFromActiveSession()
        reconcilePreparedTaskTitle(in: modelContext)
        reconcileNotifications()
        if let recoveryMessage = timerSession.recoveryMessage {
            calendarCoordinator.appMessage = recoveryMessage
        }
        effects.loadCalendarIfAuthorized(calendarManager)
        if calendarManager.hasFullAccess, selectedCalendarIdentifier.isEmpty,
           let defaultCalendarID = calendarManager.defaultCalendarIdentifier {
            selectedCalendarIdentifier = defaultCalendarID
        }

        await withTaskGroup(of: Void.self) { group in
            let coordinator = calendarCoordinator
            let processCalendarWork = effects.processPendingCalendarWork
            group.addTask { await processCalendarWork(coordinator) }

            // Both operations use the scene's live ModelContext. Keep them on the
            // main actor and sequential instead of transferring that context to
            // concurrent child tasks.
            await syncSpotlight(modelContext: modelContext)
            await refreshFocusFilter(modelContext: modelContext)
        }
        if timerSession.shouldRecommendBreak() {
            showBreakRecommendation = true
        }
        scheduleMissingCalendarEventIfNeeded()
    }

    func handleSceneDidBecomeActive(modelContext: ModelContext) async {
        effects.processRuntime(calendarCoordinator)
        if timerSession.shouldRecommendBreak() {
            showBreakRecommendation = true
        }
        effects.reconcileSurfaces(timerSession, true)
        effects.loadCalendarIfAuthorized(calendarManager)
        reconcileNotifications(force: true)
        scheduleMissingCalendarEventIfNeeded()

        await withTaskGroup(of: Void.self) { group in
            let coordinator = calendarCoordinator
            let synchronizeCloud = effects.synchronizeCloud
            let synchronizeRemoteSession = effects.synchronizeRemoteSession
            let processCalendarWork = effects.processPendingCalendarWork
            group.addTask { await synchronizeCloud() }
            group.addTask { await synchronizeRemoteSession() }
            group.addTask { await processCalendarWork(coordinator) }

            // A ModelContext remains confined to its owning actor. Cloud, shared
            // session, and Calendar work can still progress in structured tasks.
            await syncSpotlight(modelContext: modelContext)
            await refreshFocusFilter(modelContext: modelContext)
        }
    }

    func handleCalendarAccessGranted() {
        Task {
            await effects.processPendingCalendarWork(calendarCoordinator)
        }
        scheduleMissingCalendarEventIfNeeded()
    }

    func handleCalendarBreaksPreferenceChanged(isEnabled: Bool) {
        if !isEnabled {
            calendarCoordinator.cancelPendingBreakCreations()
        }
    }

    func handleCalendarPreferenceChanged(isEnabled: Bool) {
        if !isEnabled {
            calendarCoordinator.cancelPendingCalendarCreations()
            return
        }
        guard calendarManager.hasFullAccess else { return }
        scheduleMissingCalendarEventIfNeeded()
    }

    func scheduleMissingCalendarEventIfNeeded() {
        guard calendarEnabled,
              timerSession.hasStarted,
              !timerSession.isBreak,
              timerSession.calendarEventIdentifier == nil,
              let sessionID = timerSession.sessionID else {
            return
        }
        calendarCoordinator.scheduleCalendarEventCreation(
            sessionID: sessionID,
            selectedCalendarIdentifier: selectedCalendarIdentifier
        )
    }

    func syncSpotlight(modelContext: ModelContext) async {
        await effects.syncSpotlight(spotlightIndexingEnabled, storedProfiles, modelContext)
    }

    func refreshFocusFilter(modelContext: ModelContext) async {
        var resolved = FocusFilterState.load(from: defaults)
        if let systemFilter = await effects.currentFocusFilter() {
            resolved = systemFilter
            FocusFilterState.store(resolved, in: defaults)
        }
        activeFocusFilter = resolved
        applyFocusFilterProfileIfReady(in: modelContext)
    }

    func applyFocusFilterProfileIfReady(in modelContext: ModelContext) {
        guard let profileID = activeFocusFilter.profileID else {
            lastAppliedFocusFilterProfileID = nil
            return
        }
        guard profileID != lastAppliedFocusFilterProfileID,
              timerSession.state == .ready,
              timerSession.pendingCompletion == nil else {
            return
        }
        if let profile = FocusProfile.read(storedProfiles).first(where: { $0.id == profileID }) {
            focusMinutes = profile.focusMinutes
            breakMinutes = profile.breakMinutes
            _ = try? calendarCoordinator.execute(
                .setFocusDuration(minutes: profile.focusMinutes, updateCalendar: false),
                in: modelContext
            )
            lastAppliedFocusFilterProfileID = profileID
        }
    }

    func reconcileNotifications(force: Bool = false) {
        notificationManager.reconcile(
            enabled: notificationsEnabled,
            deadline: timerSession.deadline,
            isBreak: timerSession.isBreak,
            force: force
        )
    }

    // MARK: - Commands & Interruption Flow

    func toggleTimer(in modelContext: ModelContext) {
        if timerSession.pendingCompletion != nil {
            _ = try? calendarCoordinator.execute(.retryPendingSave, in: modelContext)
            return
        }
        guard timerSession.state == .ready else {
            _ = try? calendarCoordinator.execute(.toggle(fallbackTitle: taskName), in: modelContext)
            return
        }
        let target: FocusAttributionTarget = UUID(uuidString: selectedTaskID).map(FocusAttributionTarget.task) ?? .none
        do {
            let outcome = try calendarCoordinator.execute(
                .startFocus(attribution: target, fallbackTitle: taskName),
                in: modelContext
            )
            if outcome.didExecute {
                taskName = timerSession.sessionTitle
            }
        } catch let error as FocusStartPreparationError {
            if case .taskMissing = error {
                selectedTaskID = ""
                taskName = ""
            }
            calendarCoordinator.appMessage = error.localizedDescription
        } catch let error as SharedFocusError {
            calendarCoordinator.appMessage = error.localizedDescription
        } catch {
            calendarCoordinator.appMessage = String(localized: "L’attribution de la concentration n’a pas pu être enregistrée : \(error.localizedDescription)")
        }
    }

    func requestInterruption(in modelContext: ModelContext) {
        guard timerSession.pendingCompletion == nil else { return }
        let wasRunning = timerSession.isRunning
        let shared = calendarCoordinator.sharedFocus?.enabled == true
        resumeAfterInterruption = wasRunning && !shared
        if wasRunning && !shared {
            _ = try? calendarCoordinator.execute(.pause, in: modelContext)
        }
        guard timerSession.pendingCompletion == nil else {
            resumeAfterInterruption = false
            return
        }
        showInterruptionChoices = true
    }

    func handleInterruptionDialogVisibilityChange(_ isVisible: Bool, in modelContext: ModelContext) {
        guard !isVisible, resumeAfterInterruption else { return }
        resumeAfterInterruption = false
        if timerSession.state == .focusPaused || timerSession.state == .breakPaused {
            _ = try? calendarCoordinator.execute(.resume, in: modelContext)
        }
    }

    func confirmFinishEarlyAndKeep(in modelContext: ModelContext) {
        resumeAfterInterruption = false
        _ = try? calendarCoordinator.execute(
            .finishEarlyAndKeep(breakDuration: breakMinutes),
            in: modelContext
        )
    }

    func confirmAbandonAndReset(in modelContext: ModelContext) {
        resumeAfterInterruption = false
        let savedCompletion = timerSession.isBreak ? timerSession.lastCompletion : nil
        let outcome = try? calendarCoordinator.execute(
            .abandonAndReset(focusDuration: focusMinutes, breakDuration: breakMinutes),
            in: modelContext
        )
        if outcome?.didExecute == true {
            resetCompletedFreePreparationIfReady(previousCompletion: savedCompletion)
        }
    }

    func addFiveMinutes(in modelContext: ModelContext) {
        _ = try? calendarCoordinator.execute(
            .extendByFiveMinutes(updateCalendar: calendarEnabled),
            in: modelContext
        )
    }

    func removeFiveMinutes(in modelContext: ModelContext) {
        _ = try? calendarCoordinator.execute(
            .shortenByFiveMinutes(updateCalendar: calendarEnabled),
            in: modelContext
        )
    }

    func retryPendingSave(in modelContext: ModelContext) {
        calendarCoordinator.appMessage = nil
        _ = try? calendarCoordinator.execute(.retryPendingSave, in: modelContext)
    }

    func startRecommendedBreak(minutes: Int, in modelContext: ModelContext) {
        showBreakRecommendation = false
        let outcome = (try? calendarCoordinator.execute(
            .startRecommendedBreak(
                minutes: minutes,
                addToCalendar: calendarEnabled && calendarBreaksEnabled,
                calendarIdentifier: selectedCalendarIdentifier
            ),
            in: modelContext
        )) ?? .rejected(.notApplicable)
        guard outcome.didExecute || outcome == .queued else {
            calendarCoordinator.appMessage = String(localized: "Une session est déjà en cours. Termine-la avant de démarrer cette pause.")
            return
        }
    }

    func deferBreakRecommendation(in modelContext: ModelContext) {
        _ = try? calendarCoordinator.execute(.deferBreakRecommendation, in: modelContext)
        showBreakRecommendation = false
    }

    func prepareNewFocusAfterBreak(in modelContext: ModelContext) {
        let prepared = (try? calendarCoordinator.execute(
            .prepareFocusAfterBreak(focusMinutes: focusMinutes),
            in: modelContext
        ).didExecute) ?? false
        guard prepared else { return }
        if let id = UUID(uuidString: selectedTaskID),
           let task = try? modelContext.fetch(FetchDescriptor<FocusTask>(predicate: #Predicate { $0.id == id })).first,
           task.completedAt == nil {
            taskName = task.title
        } else {
            if !selectedTaskID.isEmpty { selectedTaskID = "" }
            resetCompletedFreePreparationIfReady()
        }
    }

    func selectProfile(_ profile: FocusProfile, in modelContext: ModelContext) {
        guard timerSession.state == .ready, timerSession.pendingCompletion == nil else { return }
        focusMinutes = profile.focusMinutes
        breakMinutes = profile.breakMinutes
        _ = try? calendarCoordinator.execute(
            .setFocusDuration(minutes: profile.focusMinutes, updateCalendar: calendarEnabled),
            in: modelContext
        )
    }

    func prepareTask(_ task: FocusTask, in modelContext: ModelContext) {
        guard presentation().canPrepareTaskOrProfile else { return }
        if timerSession.state == .breakReady {
            let prepared = (try? calendarCoordinator.execute(
                .prepareFocusAfterBreak(focusMinutes: focusMinutes),
                in: modelContext
            ).didExecute) ?? false
            guard prepared else { return }
        }
        selectedTaskID = task.id.uuidString
        taskName = task.title
        selectedRoute = .focus
    }

    func applyFocusDurationChange(_ newValue: Int, in modelContext: ModelContext) {
        guard !timerSession.isRunning, !timerSession.isBreak else { return }
        _ = try? calendarCoordinator.execute(
            .setFocusDuration(minutes: newValue, updateCalendar: calendarEnabled),
            in: modelContext
        )
    }

    func applyDialMinutes(_ newValue: Int, in modelContext: ModelContext) {
        guard !timerSession.isRunning, !timerSession.isBreak else { return }
        let minutes = min(max(newValue, 1), 180)
        if !timerSession.hasStarted {
            focusMinutes = minutes
        }
        _ = try? calendarCoordinator.execute(
            .setFocusDuration(minutes: minutes, updateCalendar: calendarEnabled),
            in: modelContext
        )
    }
}
