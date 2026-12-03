import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
import SwiftData
@testable import Aevora
#endif

@MainActor
struct FocusPresentationTests {
    @Test func appRouteAdaptsLegacyHandoffTabsAndEligibility() throws {
        #expect(AppRoute(handoffTab: 0) == .focus)
        #expect(AppRoute(handoffTab: 3) == .tasks)
        #expect(AppRoute(handoffTab: 1) == .focus)
        #expect(AppRoute(handoffTab: 99) == .focus)

        #expect(AppRoute.focus.isHandoffEligible)
        #expect(AppRoute.tasks.isHandoffEligible)
        #expect(!AppRoute.history.isHandoffEligible)
        #expect(!AppRoute.settings.isHandoffEligible)

        let now = Date(timeIntervalSince1970: 1_750_000_000)
        let typed = FocusHandoffPayload(route: .tasks, focusMinutes: 40, updatedAt: now)
        #expect(typed.tab == 3)
        #expect(typed.route == .tasks)

        let legacySettings = FocusHandoffPayload(route: .settings, updatedAt: now)
        #expect(legacySettings.route == .focus)
        #expect(legacySettings.tab == 0)

        let legacyUserInfo: [AnyHashable: Any] = [
            "v": 1,
            "tab": 3,
            "focusMinutes": 30,
            "updatedAt": now.timeIntervalSince1970
        ]
        let restored = try #require(FocusHandoffPayload(userInfo: legacyUserInfo, now: now.addingTimeInterval(60)))
        #expect(restored.route == .tasks)
        #expect(restored.focusMinutes == 30)
    }

    @Test func incomingURLParsesValidLegacyAndNewLinksAndRejectsInvalidOnes() throws {
        let sessionID = UUID()
        let legacyStart = try #require(URL(string: "pomodoro://start?minutes=45&profile=deep"))
        if case .launch(let request) = AppIncomingURL(url: legacyStart) {
            #expect(request.minutes == 45)
            #expect(request.profileID == "deep")
        } else {
            Issue.record("Expected legacy pomodoro launch request to parse.")
        }

        let commandURL = try #require(URL(string: "aevora://focus?action=pause&interval=\(sessionID.uuidString)&command=tok-1"))
        if case .surfaceCommand(let command) = AppIncomingURL(url: commandURL) {
            #expect(command.action == .pause)
            #expect(command.sessionID == sessionID)
            #expect(command.commandID == "tok-1")
        } else {
            Issue.record("Expected focus surface command to parse.")
        }

        for invalid in [
            "https://example.com/start?minutes=25",
            "aevora://unknown",
            "pomodoro://unknown?minutes=25",
            "aevora://start?minutes=0",
            "aevora://start?minutes=200",
            "aevora://focus?action=invalid&interval=\(sessionID.uuidString)",
            "pomodoro://focus?action=pause&interval=\(sessionID.uuidString)"
        ] {
            let url = try #require(URL(string: invalid))
            #expect(AppIncomingURL(url: url) == nil)
        }
    }

    @Test func focusPresentationDerivesConsistentPhaseActionsAndCapabilities() {
        let now = Date(timeIntervalSince1970: 1_750_000_000)

        let ready = FocusPresentation(
            state: .ready,
            hasPendingCompletion: false,
            remainingSeconds: 1500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1,
            now: now
        )
        #expect(ready.phase == .ready)
        #expect(ready.semanticTone == .focus)
        #expect(ready.primaryAction == .startFocus)
        #expect(ready.isFocusDurationAdjustable)
        #expect(ready.canPrepareTaskOrProfile)
        #expect(ready.canRestoreBackup)
        #expect(!ready.canExtendByFiveMinutes)
        #expect(!ready.hasActiveLocalWork)

        let focusing = FocusPresentation(
            state: .focusing,
            hasPendingCompletion: false,
            remainingSeconds: 900,
            deadline: now.addingTimeInterval(600),
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0.4,
            sessionTitle: "Deep Work",
            now: now
        )
        #expect(focusing.phase == .focusing)
        #expect(focusing.semanticTone == .focus)
        #expect(focusing.primaryAction == .pause)
        #expect(focusing.displayedSeconds == 600)
        #expect(!focusing.isFocusDurationAdjustable)
        #expect(focusing.canExtendByFiveMinutes)
        #expect(focusing.canAbandonOrFinish)
        #expect(focusing.hasActiveLocalWork)

        let paused = FocusPresentation(
            state: .focusPaused,
            hasPendingCompletion: false,
            remainingSeconds: 500,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0.33,
            now: now
        )
        #expect(paused.phase == .focusPaused)
        #expect(paused.semanticTone == .attention)
        #expect(paused.primaryAction == .resume)
        #expect(paused.isFocusDurationAdjustable)
        #expect(paused.canExtendByFiveMinutes)
        #expect(paused.hasActiveLocalWork)

        let expired = FocusPresentation(
            state: .focusing,
            hasPendingCompletion: false,
            remainingSeconds: 10,
            deadline: now.addingTimeInterval(-1),
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 0,
            now: now
        )
        #expect(expired.phase == .awaitingFinalization(isBreak: false))
        #expect(expired.primaryAction == nil)
        #expect(expired.displayedSeconds == 0)
        #expect(!expired.canExtendByFiveMinutes)
        #expect(expired.hasActiveLocalWork)

        let breakReady = FocusPresentation(
            state: .breakReady,
            hasPendingCompletion: false,
            remainingSeconds: 300,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1,
            now: now
        )
        #expect(breakReady.phase == .breakReady)
        #expect(breakReady.semanticTone == .recovery)
        #expect(breakReady.primaryAction == .startBreak)
        #expect(breakReady.canPrepareTaskOrProfile)
        #expect(!breakReady.hasActiveLocalWork)

        let pendingSave = FocusPresentation(
            state: .breakReady,
            hasPendingCompletion: true,
            remainingSeconds: 300,
            deadline: nil,
            focusMinutes: 25,
            breakMinutes: 5,
            progress: 1,
            now: now
        )
        #expect(pendingSave.phase == .pendingCompletionSave)
        #expect(pendingSave.semanticTone == .attention)
        #expect(pendingSave.primaryAction == .retrySave)
        #expect(!pendingSave.canPrepareTaskOrProfile)
        #expect(!pendingSave.canAbandonOrFinish)
        #expect(!pendingSave.canRestoreBackup)
        #expect(pendingSave.hasActiveLocalWork)
    }

    @Test func coarsePresentationTracksShorteningBoundaryWithoutTickReads() throws {
        let suite = "ShortenPresentation.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        timer.startOrPause(focusMinutes: 10, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
        #expect(FocusPresentation.coarse(session: timer, focusMinutes: 10, breakMinutes: 5, now: start).canShortenByFiveMinutes)
        _ = timer.advance(to: start.addingTimeInterval(300), focusMinutes: 10, breakMinutes: 5)
        #expect(!FocusPresentation.coarse(session: timer, focusMinutes: 10, breakMinutes: 5, now: start.addingTimeInterval(300)).canShortenByFiveMinutes)
        #expect(timer.pendingCompletion == nil)
    }

    @Test func coarseAndLivePresentationMatchSemanticsAndExtendWindowBoundary() throws {
        let defaults = try #require(UserDefaults(suiteName: "FocusPresentationLiveCoarse.\(UUID().uuidString)"))
        let now = Date(timeIntervalSince1970: 1_750_000_000)
        let timer = TimerSessionModel(defaults: defaults, now: now)

        timer.startOrPause(focusMinutes: 180, breakMinutes: 5, taskTitle: "Deep", calendarIdentifier: "", now: now)
        #expect(!timer.isWithinExtendWindow)
        let coarse180 = FocusPresentation.coarse(session: timer, focusMinutes: 180, breakMinutes: 5, now: now)
        #expect(coarse180.phase == .focusing)
        #expect(!coarse180.canExtendByFiveMinutes)
        #expect(coarse180.canAbandonOrFinish)

        // Crossing the 175-minute threshold updates `isWithinExtendWindow` cleanly.
        _ = timer.advance(to: now.addingTimeInterval(5 * 60 + 1), focusMinutes: 180, breakMinutes: 5)
        #expect(timer.isWithinExtendWindow)
        let afterFiveMin = now.addingTimeInterval(5 * 60 + 1)
        let coarseAfter = FocusPresentation.coarse(session: timer, focusMinutes: 180, breakMinutes: 5, now: afterFiveMin)
        #expect(coarseAfter.canExtendByFiveMinutes)

        let liveAfter = FocusPresentation.live(session: timer, focusMinutes: 180, breakMinutes: 5, now: afterFiveMin.addingTimeInterval(10))
        #expect(liveAfter.displayedSeconds == timer.liveDisplayedSeconds(focusMinutes: 180, at: afterFiveMin.addingTimeInterval(10)))
        #expect(liveAfter.displayedSeconds == 175 * 60 - 11)
        #expect(liveAfter.phase == .focusing)

        #if !SWIFT_PACKAGE
        let receiptNow = Date(timeIntervalSince1970: 1_750_000_000)
        let projection = ActiveSessionProjection(
            version: 1,
            ownerID: UUID(),
            device: "iPhone",
            sessionID: UUID(),
            revision: 1,
            phase: .focus,
            issuedAt: receiptNow,
            deadline: receiptNow.addingTimeInterval(40),
            remaining: 40
        )
        let receipt = RemoteSessionReceipt(projection: projection, receivedAt: receiptNow)
        let nextTransition = receipt.nextDisplayTransitionDate(after: receiptNow)
        #expect(nextTransition == receiptNow.addingTimeInterval(40.05))
        #expect(receipt.nextDisplayTransitionDate(after: receiptNow.addingTimeInterval(95)) == nil)
        #endif
    }
}

#if !SWIFT_PACKAGE
@MainActor
struct AppSceneCoordinatorTests {
    @Test func restoredTaskSelectionResolvesRenameWithoutStartingOrDiscardingMissingDraft() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeContainer()
        let task = FocusTask(title: "Titre renommé ✨")
        container.mainContext.insert(task)
        try container.mainContext.save()
        defaults.set(task.id.uuidString, forKey: "selectedFocusTaskID")
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let scene = AppSceneCoordinator(notificationManager: NotificationManager(), calendarCoordinator: coordinator, defaults: defaults)
        scene.taskName = "Ancienne concentration"
        scene.reconcilePreparedTaskTitle(in: container.mainContext)
        #expect(scene.taskName == task.title)
        #expect(timer.state == .ready)
        container.mainContext.delete(task)
        try container.mainContext.save()
        scene.reconcilePreparedTaskTitle(in: container.mainContext)
        #expect(scene.taskName == "Titre renommé ✨")
        #expect(!scene.selectedTaskID.isEmpty)
        #expect(coordinator.appMessage != nil)
        #expect(timer.state == .ready)
    }
    @Test func tabChangesPreserveFreeTitleAndActiveIntervalIdentity() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeContainer()
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let scene = AppSceneCoordinator(notificationManager: NotificationManager(), calendarCoordinator: coordinator, defaults: defaults)
        let title = "Préparer l’été — 深度工作 ✨"
        scene.updateDraftTaskTitle(title)
        for route in [AppRoute.history, .settings, .tasks, .focus] {
            scene.selectedRoute = route
            #expect(scene.taskName == title)
            #expect(timer.state == .ready)
            #expect(timer.sessionID == nil)
        }
        scene.toggleTimer(in: container.mainContext)
        let intervalID = try #require(timer.sessionID)
        let deadline = timer.deadline
        for route in [AppRoute.tasks, .history, .settings, .focus] {
            scene.selectedRoute = route
            #expect(timer.sessionID == intervalID)
            #expect(timer.deadline == deadline)
            #expect(timer.sessionTitle == title)
            #expect(timer.activeAttributionTarget == FocusAttributionTarget.none)
        }
        #expect(try container.mainContext.fetch(FetchDescriptor<FocusTask>()).isEmpty)
    }
    @Test func independentWindowsShareOneRuntimeAndSaveCompletionOnce() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeContainer()
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let first = AppSceneCoordinator(notificationManager: NotificationManager(), calendarCoordinator: coordinator, defaults: defaults)
        let second = AppSceneCoordinator(notificationManager: NotificationManager(), calendarCoordinator: coordinator, defaults: defaults)
        first.updateDraftTaskTitle("Fenêtre A — 深度工作")
        second.updateDraftTaskTitle("Fenêtre B — brouillon conservé")
        first.selectedRoute = .history
        second.selectedRoute = .tasks
        coordinator.configureRuntime(container: container)
        let runtime = try #require(coordinator.runtime)
        coordinator.configureRuntime(container: container)
        #expect(coordinator.runtime === runtime)
        #expect(first.timerSession === second.timerSession)
        #expect(first.taskName != second.taskName)
        first.toggleTimer(in: container.mainContext)
        let identity = try #require(timer.sessionID)
        let deadline = timer.deadline
        #expect(second.timerSession.sessionID == identity)
        #expect(second.timerSession.deadline == deadline)
        #expect(second.taskName == "Fenêtre B — brouillon conservé")
        #expect(first.selectedRoute == .history)
        #expect(second.selectedRoute == .tasks)
        let command = FocusCommandContext(commandID: "shared-window-finish", expectedSessionID: identity)
        #expect(try first.calendarCoordinator.execute(.finishEarlyAndKeep(), context: command, in: container.mainContext).didExecute)
        #expect(try second.calendarCoordinator.execute(.finishEarlyAndKeep(), context: command, in: container.mainContext) == .rejected(.duplicateCommand))
        runtime.process()
        runtime.process()
        let saved = try container.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(saved.count == 1)
        #expect(saved.first?.sessionID == identity)
        #expect(second.timerSession.pendingCompletion == nil)
    }

    private func makeDefaults() throws -> (UserDefaults, String) {
        let suiteName = "AppSceneCoordinatorTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        return (defaults, suiteName)
    }

    @Test func completedFreeTitleClearsOnlyWhenPreparingAfterBreak() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeContainer()
        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let scene = AppSceneCoordinator(notificationManager: NotificationManager(), calendarCoordinator: coordinator, defaults: defaults)
        scene.updateDraftTaskTitle("Compta")
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Compta", calendarIdentifier: "", now: start)
        _ = timer.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        scene.resetCompletedFreePreparationIfReady()
        #expect(scene.taskName == "Compta")
        #expect(timer.pendingCompletion?.title == "Compta")
        let completed = try #require(timer.pendingCompletion)
        _ = timer.acknowledgeCompletion(id: completed.id)
        scene.syncTaskDraftFromActiveSession()
        #expect(scene.taskName == "Compta")
        scene.prepareNewFocusAfterBreak(in: container.mainContext)
        #expect(timer.state == .ready)
        #expect(scene.taskName.isEmpty)
        #expect(timer.lastCompletion?.title == "Compta")
        scene.syncTaskDraftFromActiveSession()
        #expect(scene.taskName.isEmpty)
        scene.updateDraftTaskTitle("Autre activité")
        scene.resetCompletedFreePreparationIfReady()
        scene.syncTaskDraftFromActiveSession()
        #expect(scene.taskName == "Autre activité")
    }

    @Test func abandoningSavedBreakClearsFreeTitleWithoutDiscardingHistory() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try makeContainer()
        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let scene = AppSceneCoordinator(notificationManager: NotificationManager(), calendarCoordinator: coordinator, defaults: defaults)
        scene.updateDraftTaskTitle("Compta")
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Compta", calendarIdentifier: "", now: start)
        _ = timer.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        let completed = try #require(timer.pendingCompletion)
        try SessionHistoryStore.saveIfNeeded(completed, in: container.mainContext)
        _ = timer.acknowledgeCompletion(id: completed.id)
        #expect(scene.taskName == "Compta")
        scene.confirmAbandonAndReset(in: container.mainContext)
        #expect(timer.state == .ready)
        #expect(scene.taskName.isEmpty)
        let saved = try container.mainContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(saved.count == 1)
        #expect(saved.first?.title == "Compta")
        #expect(saved.first?.sessionID == completed.id)
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema(PomodoroSchemaV2.models)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @Test func invalidAndLegacyLinksRespectRoutesAndValidation() throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let container = try makeContainer()
        let context = container.mainContext
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            defaults: defaults,
            publishesSurfaces: false
        )
        coordinator.configureRuntime(container: container)

        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { $0.configureRuntime(container: $1) },
                processRuntime: { $0.runtime?.process() },
                reconcileSurfaces: { _, _ in },
                publishProfiles: {},
                syncSpotlight: { _, _, _ in },
                currentFocusFilter: { nil },
                synchronizeCloud: {},
                synchronizeRemoteSession: {},
                loadCalendarIfAuthorized: { _ in },
                processPendingCalendarWork: { _ in }
            )
        )

        scene.selectedRoute = .history
        let bogusURL = try #require(URL(string: "aevora://unknown"))
        #expect(!scene.handleOpenURL(bogusURL, modelContext: context))
        #expect(scene.selectedRoute == .history)
        #expect(timer.state == .ready)

        let badMinutes = try #require(URL(string: "pomodoro://start?minutes=999"))
        #expect(!scene.handleOpenURL(badMinutes, modelContext: context))
        #expect(scene.selectedRoute == .history)
        #expect(timer.state == .ready)

        let missingProfile = try #require(URL(string: "aevora://start?minutes=25&profile=missing-id"))
        #expect(!scene.handleOpenURL(missingProfile, modelContext: context))
        #expect(scene.selectedRoute == .focus)
        #expect(coordinator.appMessage != nil)
        #expect(timer.state == .ready)

        coordinator.appMessage = nil
        scene.selectedRoute = .settings
        let validLegacy = try #require(URL(string: "pomodoro://start?minutes=35"))
        #expect(scene.handleOpenURL(validLegacy, modelContext: context))
        #expect(scene.selectedRoute == .focus)
        #expect(timer.state == .focusing)
        #expect(timer.remainingSeconds == 35 * 60)

        let sessionID = try #require(timer.sessionID)
        let deadline = try #require(timer.deadline)
        let missingDeadlinePauseURL = try #require(URL(string: "aevora://focus?action=pause&interval=\(sessionID.uuidString)&command=url-pause-missing-deadline"))
        #expect(!scene.handleOpenURL(missingDeadlinePauseURL, modelContext: context))
        #expect(timer.state == .focusing)

        let pauseURL = try #require(URL(string: "aevora://focus?action=pause&interval=\(sessionID.uuidString)&deadline=\(deadline.timeIntervalSince1970)&command=url-pause-1"))
        #expect(scene.handleOpenURL(pauseURL, modelContext: context))
        #expect(timer.state == .focusPaused)

        // Replaying the exact same command token must be rejected without toggling back.
        #expect(!scene.handleOpenURL(pauseURL, modelContext: context))
        #expect(timer.state == .focusPaused)
    }

    @Test func handoffAndRouteChangesPreserveActiveWorkAndPrepareIdleDrafts() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let container = try makeContainer()
        let context = container.mainContext
        let task = FocusTask(title: "Write release notes")
        context.insert(task)
        try context.save()

        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            defaults: defaults,
            publishesSurfaces: false
        )
        coordinator.configureRuntime(container: container)

        var spotlightSyncCount = 0
        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { $0.configureRuntime(container: $1) },
                processRuntime: { $0.runtime?.process() },
                reconcileSurfaces: { _, _ in },
                publishProfiles: {},
                syncSpotlight: { _, _, _ in spotlightSyncCount += 1 },
                currentFocusFilter: { nil },
                synchronizeCloud: {},
                synchronizeRemoteSession: {},
                loadCalendarIfAuthorized: { _ in },
                processPendingCalendarWork: { _ in }
            )
        )

        // Leaving `.tasks` triggers Spotlight refresh.
        scene.selectedRoute = .tasks
        scene.handleRouteChange(from: .tasks, to: .focus, modelContext: context)
        for _ in 0..<200 {
            if spotlightSyncCount >= 1 { break }
            await Task.yield()
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(spotlightSyncCount == 1)

        // Invalid/stale handoff payload is ignored without changing route.
        let now = Date(timeIntervalSince1970: 1_750_000_000)
        let staleActivity = NSUserActivity(activityType: FocusHandoffPayload.activityType)
        staleActivity.userInfo = FocusHandoffPayload(
            route: .tasks,
            focusMinutes: 40,
            taskID: task.id,
            updatedAt: now.addingTimeInterval(-4000)
        ).userInfo()
        scene.selectedRoute = .history
        #expect(!scene.handleHandoffActivity(staleActivity, modelContext: context, now: now))
        #expect(scene.selectedRoute == .history)
        #expect(scene.taskName.isEmpty)

        // Valid handoff prepares task & duration when idle.
        let validActivity = NSUserActivity(activityType: FocusHandoffPayload.activityType)
        validActivity.userInfo = FocusHandoffPayload(
            route: .tasks,
            focusMinutes: 40,
            taskID: task.id,
            updatedAt: now
        ).userInfo()
        #expect(scene.handleHandoffActivity(validActivity, modelContext: context, now: now))
        #expect(scene.selectedRoute == .tasks)
        #expect(scene.taskName == "Write release notes")
        #expect(scene.selectedTaskID == task.id.uuidString)
        #expect(scene.focusMinutes == 40)

        // Outgoing handoff omits private title unless `surfaceTaskTitleEnabled` is true.
        let exportedHidden = NSUserActivity(activityType: FocusHandoffPayload.activityType)
        scene.configureHandoffActivity(exportedHidden, now: now)
        #expect(exportedHidden.title == String(localized: "Tâches"))

        defaults.set(true, forKey: "surfaceTaskTitleEnabled")
        let exportedVisible = NSUserActivity(activityType: FocusHandoffPayload.activityType)
        scene.configureHandoffActivity(exportedVisible, now: now)
        #expect(exportedVisible.title == "Write release notes")

        // When a focus session is already active, incoming Handoff switches route without replacing timer.
        scene.selectedRoute = .focus
        scene.toggleTimer(in: context)
        #expect(timer.state == .focusing)
        let otherHandoff = NSUserActivity(activityType: FocusHandoffPayload.activityType)
        otherHandoff.userInfo = FocusHandoffPayload(route: .tasks, focusMinutes: 15, updatedAt: now).userInfo()
        #expect(scene.handleHandoffActivity(otherHandoff, modelContext: context, now: now))
        #expect(scene.selectedRoute == .tasks)
        #expect(timer.state == .focusing)
        #expect(timer.remainingSeconds > 35 * 60)
    }

    @Test func foregroundResumptionAndCancelledInterruptionPreserveState() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let container = try makeContainer()
        let context = container.mainContext
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(
            timerSession: timer,
            defaults: defaults,
            publishesSurfaces: false
        )
        coordinator.configureRuntime(container: container)

        var surfaceReconcileCount = 0
        var cloudSyncCount = 0
        var remoteSyncCount = 0
        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { $0.configureRuntime(container: $1) },
                processRuntime: { $0.runtime?.process() },
                reconcileSurfaces: { _, _ in surfaceReconcileCount += 1 },
                publishProfiles: {},
                syncSpotlight: { _, _, _ in },
                currentFocusFilter: { nil },
                synchronizeCloud: { cloudSyncCount += 1 },
                synchronizeRemoteSession: { remoteSyncCount += 1 },
                loadCalendarIfAuthorized: { _ in },
                processPendingCalendarWork: { _ in }
            )
        )

        // Start a session, cancel interruption -> must resume cleanly.
        scene.taskName = "Review diffs"
        scene.toggleTimer(in: context)
        #expect(timer.state == .focusing)

        scene.requestInterruption(in: context)
        #expect(scene.showInterruptionChoices)
        #expect(scene.resumeAfterInterruption)
        #expect(timer.state == .focusPaused)

        scene.showInterruptionChoices = false
        scene.handleInterruptionDialogVisibilityChange(false, in: context)
        #expect(!scene.resumeAfterInterruption)
        #expect(timer.state == .focusing)

        // Requesting interruption when ALREADY paused must keep it paused on cancel.
        _ = try coordinator.execute(.pause, in: context)
        #expect(timer.state == .focusPaused)
        scene.requestInterruption(in: context)
        #expect(scene.showInterruptionChoices)
        #expect(!scene.resumeAfterInterruption)
        scene.showInterruptionChoices = false
        scene.handleInterruptionDialogVisibilityChange(false, in: context)
        #expect(timer.state == .focusPaused)

        // Returning to foreground when deadline elapsed advances runtime & opens break recommendation.
        let pastStart = Date.now.addingTimeInterval(-5401)
        _ = try coordinator.execute(.abandonAndReset(focusDuration: 90, breakDuration: 5), in: context)
        timer.setFocusDuration(90)
        _ = timer.startOrPause(
            focusMinutes: 90,
            breakMinutes: 5,
            taskTitle: "Elapsed task",
            calendarIdentifier: "cal",
            now: pastStart
        )
        #expect(timer.state == .focusing)

        await scene.handleSceneDidBecomeActive(modelContext: context)
        #expect(timer.state == .breakReady)
        #expect(scene.showBreakRecommendation)
        #expect(surfaceReconcileCount >= 1)
        #expect(cloudSyncCount == 1)
        #expect(remoteSyncCount == 1)
    }

    @Test func spotlightTargetNavigationPreparesDraftAndProtectsActiveOrPendingSessions() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let container = try makeContainer()
        let context = container.mainContext
        let openTask = FocusTask(title: "Synthèse SYS-004")
        let completedTask = FocusTask(title: "Tâche terminée", completedAt: .now)
        context.insert(openTask)
        context.insert(completedTask)
        try context.save()

        let profilesData = try JSONEncoder().encode([
            FocusProfile(id: "lecture", name: "Lecture", focusMinutes: 40, breakMinutes: 10)
        ])
        defaults.set(profilesData, forKey: "focusProfiles.v1")

        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)

        var spotlightSyncCount = 0
        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { $0.configureRuntime(container: $1) },
                processRuntime: { $0.runtime?.process() },
                reconcileSurfaces: { _, _ in },
                publishProfiles: {},
                syncSpotlight: { _, _, _ in spotlightSyncCount += 1 },
                currentFocusFilter: { nil },
                synchronizeCloud: {},
                synchronizeRemoteSession: {},
                loadCalendarIfAuthorized: { _ in },
                processPendingCalendarWork: { _ in }
            )
        )

        // Handoff activity explicitly opts out of Spotlight search/public indexing.
        let outgoingActivity = NSUserActivity(activityType: FocusHandoffPayload.activityType)
        scene.configureHandoffActivity(outgoingActivity)
        #expect(outgoingActivity.isEligibleForHandoff)
        #expect(!outgoingActivity.isEligibleForSearch)
        #expect(!outgoingActivity.isEligibleForPublicIndexing)

        // Selecting profile from Spotlight prepares durations without starting timer.
        scene.selectedRoute = .history
        #expect(scene.handleSpotlightTarget(.profile("lecture"), modelContext: context))
        #expect(scene.selectedRoute == .focus)
        #expect(scene.focusMinutes == 40)
        #expect(scene.breakMinutes == 10)
        #expect(timer.state == .ready)

        // Selecting open task from Spotlight prepares draft without starting timer.
        #expect(scene.handleSpotlightTarget(.task(openTask.id), modelContext: context))
        #expect(scene.selectedTaskID == openTask.id.uuidString)
        #expect(scene.taskName == openTask.title)
        #expect(timer.state == .ready)

        // Completed/missing task reports a clear message and schedules Spotlight refresh.
        #expect(!scene.handleSpotlightTarget(.task(completedTask.id), modelContext: context))
        #expect(coordinator.appMessage != nil)
        for _ in 0..<200 {
            if spotlightSyncCount >= 1 { break }
            await Task.yield()
            try await Task.sleep(for: .milliseconds(1))
        }
        #expect(spotlightSyncCount >= 1)

        // Active interval is never interrupted by Spotlight selection, and explains why.
        coordinator.appMessage = nil
        scene.toggleTimer(in: context)
        let activeID = try #require(timer.sessionID)
        let activeDeadline = try #require(timer.deadline)
        scene.selectedRoute = .tasks
        #expect(!scene.handleSpotlightTarget(.profile("lecture"), modelContext: context))
        #expect(scene.selectedRoute == .focus)
        #expect(timer.sessionID == activeID)
        #expect(timer.deadline == activeDeadline)
        #expect(coordinator.appMessage != nil)
    }

    @Test func focusFilterAppliesProfileWhenIdleAndWaitsCleanlyUntilActiveIntervalCompletes() async throws {
        let (defaults, suiteName) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let container = try makeContainer()
        let context = container.mainContext
        let projectID = UUID()
        let profilesData = try JSONEncoder().encode([
            FocusProfile(id: "deep-work", name: "Travail profond", focusMinutes: 50, breakMinutes: 10)
        ])
        defaults.set(profilesData, forKey: "focusProfiles.v1")

        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)

        var filterState: FocusFilterState? = nil
        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { $0.configureRuntime(container: $1) },
                processRuntime: { $0.runtime?.process() },
                reconcileSurfaces: { _, _ in },
                publishProfiles: {},
                syncSpotlight: { _, _, _ in },
                currentFocusFilter: { filterState },
                synchronizeCloud: {},
                synchronizeRemoteSession: {},
                loadCalendarIfAuthorized: { _ in },
                processPendingCalendarWork: { _ in }
            )
        )

        // Start a 25-min session before Focus Filter turns on.
        scene.focusMinutes = 25
        scene.toggleTimer(in: context)
        #expect(timer.state == .focusing)

        // Activate Focus Filter while timer is running: must NOT alter active interval.
        filterState = FocusFilterState(profileID: "deep-work", projectID: projectID)
        await scene.refreshFocusFilter(modelContext: context)
        #expect(scene.activeFocusFilter == filterState)
        #expect(scene.focusMinutes == 25)
        #expect(scene.lastAppliedFocusFilterProfileID == nil)

        // Returning to `.ready` cleanly applies the pending Focus Filter profile.
        scene.confirmAbandonAndReset(in: context)
        #expect(timer.state == .ready)
        scene.applyFocusFilterProfileIfReady(in: context)
        #expect(scene.focusMinutes == 50)
        #expect(scene.breakMinutes == 10)
        #expect(scene.lastAppliedFocusFilterProfileID == "deep-work")

        // Turning Focus Filter off clears active filter state without breaking local settings.
        filterState = FocusFilterState()
        await scene.refreshFocusFilter(modelContext: context)
        #expect(!scene.activeFocusFilter.isActive)
        #expect(scene.lastAppliedFocusFilterProfileID == nil)
    }
}
#endif
