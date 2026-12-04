import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct FocusCommandTests {
    #if !SWIFT_PACKAGE
    @Test func archiveMutationWaitsForSharedAuthorityToLoad() throws {
        let suite = "SharedArchiveGuard.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        #expect(coordinator.sharedDataIsIdle)
        defaults.set(true, forKey: SharedFocusController.authorityKey)
        #expect(!coordinator.sharedDataIsIdle)
    }

    @Test func shortenCommandRejectsReplayAndStaleGeneration() throws {
        let suite = "ShortenCommand.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let start = Date.now
        timer.startOrPause(focusMinutes: 20, breakMinutes: 5, taskTitle: "Work", calendarIdentifier: "", now: start)
        let context = FocusCommandContext(commandID: "shorten-once", expectedSessionID: timer.sessionID,
                                          expectedGeneration: timer.transitionGeneration, now: start)
        #expect(try coordinator.execute(.shortenByFiveMinutes(updateCalendar: false), context: context).didExecute)
        #expect(timer.deadline == start.addingTimeInterval(900))
        #expect(!(try coordinator.execute(.shortenByFiveMinutes(updateCalendar: false), context: context).didExecute))
        let stale = FocusCommandContext(commandID: "stale", expectedSessionID: timer.sessionID,
                                        expectedGeneration: context.expectedGeneration, now: start)
        #expect(!(try coordinator.execute(.shortenByFiveMinutes(updateCalendar: false), context: stale).didExecute))
        #expect(timer.deadline == start.addingTimeInterval(900))
    }
    #endif

    @Test func commandLedgerDeduplicatesAndBoundsHistory() throws {
        let suiteName = "FocusCommandLedgerTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let ledger = FocusCommandLedger(defaults: defaults, maxEntries: 3)
        #expect(!ledger.contains("cmd-1"))
        ledger.record("   ")
        #expect(ledger.entries.isEmpty)

        ledger.record("cmd-1")
        ledger.record("cmd-2")
        ledger.record("cmd-3")
        #expect(ledger.contains("cmd-1"))
        #expect(ledger.entries == ["cmd-1", "cmd-2", "cmd-3"])

        ledger.record("cmd-4")
        #expect(!ledger.contains("cmd-1"))
        #expect(ledger.contains("cmd-4"))
        #expect(ledger.entries == ["cmd-2", "cmd-3", "cmd-4"])

        let reloaded = FocusCommandLedger(defaults: defaults, maxEntries: 3)
        #expect(reloaded.contains("cmd-2"))
        #expect(reloaded.contains("cmd-4"))
    }

    @Test func surfaceSnapshotCommandTokenDistinguishesTransitionsAndCatchesReplay() {
        let id = UUID().uuidString
        let t0 = Date(timeIntervalSince1970: 1_750_000_000)
        let deadline = t0.addingTimeInterval(1_500)
        let snapshot = TimerSurfaceSnapshot(
            intervalID: id,
            state: "focusing",
            deadline: deadline,
            remainingSeconds: 1_500,
            title: "Architecture",
            updatedAt: t0
        )
        let token1 = snapshot.commandToken(for: "addFive")
        let replay = snapshot.commandToken(for: "addFive")
        #expect(token1 == replay)

        let extended = TimerSurfaceSnapshot(
            intervalID: id,
            state: "focusing",
            deadline: deadline.addingTimeInterval(300),
            remainingSeconds: 1_800,
            title: "Architecture",
            updatedAt: t0.addingTimeInterval(2)
        )
        #expect(extended.commandToken(for: "addFive") != token1)
        #expect(snapshot.commandToken(for: "pause") != token1)
    }

    @Test func focusSurfaceCommandParsesOptionalCommandIDAndPreservesLegacyURLs() throws {
        let sessionID = UUID()
        let legacyURL = try #require(URL(
            string: "aevora://focus?action=pause&interval=\(sessionID.uuidString)&deadline=1750001500"
        ))
        let legacy = try #require(FocusSurfaceCommand(url: legacyURL))
        #expect(legacy.action == .pause)
        #expect(legacy.sessionID == sessionID)
        #expect(legacy.commandID == nil)

        let trackedURL = try #require(URL(
            string: "aevora://focus?action=resume&interval=\(sessionID.uuidString)&remaining=1200&command=widget-resume-42"
        ))
        let tracked = try #require(FocusSurfaceCommand(url: trackedURL))
        #expect(tracked.action == .resume)
        #expect(tracked.remainingSeconds == 1200)
        #expect(tracked.commandID == "widget-resume-42")
    }

    @Test func transitionGenerationIncrementsOnlyOnRealTransitions() throws {
        let suiteName = "FocusGenerationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        #expect(timer.transitionGeneration == 0)

        timer.setFocusDuration(30)
        let afterDuration = timer.transitionGeneration
        #expect(afterDuration == 1)

        timer.setFocusDuration(30)
        #expect(timer.transitionGeneration == afterDuration)

        timer.startOrPause(focusMinutes: 30, breakMinutes: 5, taskTitle: "Focus", calendarIdentifier: "", now: start)
        let afterStart = timer.transitionGeneration
        #expect(afterStart == afterDuration + 1)

        // Display ticks and calendar metadata updates must not invalidate active command generations.
        guard case .tick = timer.advance(to: start.addingTimeInterval(10), focusMinutes: 30, breakMinutes: 5) else {
            Issue.record("Expected .tick during active interval")
            return
        }
        timer.setCalendarEventIdentifier("cal-123")
        timer.recordCalendarUpdate(identifier: "cal-123", endDate: start.addingTimeInterval(1_800))
        timer.acknowledgeCalendarUpdate(identifier: "cal-123")
        #expect(timer.transitionGeneration == afterStart)

        #expect(timer.addFiveMinutes(at: start.addingTimeInterval(10), updateCalendar: false))
        let afterExtend = timer.transitionGeneration
        #expect(afterExtend == afterStart + 1)

        timer.startOrPause(focusMinutes: 30, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(20))
        #expect(timer.transitionGeneration == afterExtend + 1)
    }

    @Test func timerRuntimeDoesNotDoubleSaveOnFailedTransitionOrRetry() async throws {
        let suiteName = "TimerRuntimeSingleSaveTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let start = Date.now
        let timer = TimerSessionModel(defaults: defaults, now: start)
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Persist", calendarIdentifier: "", now: start)

        var shouldFail = true
        var saveAttempts = 0
        var errorReports = 0
        var savedIDs: [UUID] = []
        let runtime = TimerRuntime(
            timer: timer,
            defaults: defaults,
            save: { completion in
                saveAttempts += 1
                if shouldFail { throw CocoaError(.fileWriteOutOfSpace) }
                savedIDs.append(completion.id)
            },
            startInterval: { _ in },
            reportError: { if $0 != nil { errorReports += 1 } }
        )
        runtime.start()
        defer { runtime.stop() }

        runtime.process(now: start.addingTimeInterval(60))
        // Allow any Task scheduled by onTransition to drain and verify it does not double-attempt.
        await Task.yield()
        await Task.yield()

        #expect(saveAttempts == 1)
        #expect(errorReports == 1)
        let pendingID = try #require(timer.pendingCompletion?.id)

        shouldFail = false
        runtime.finishPending()
        await Task.yield()

        #expect(saveAttempts == 2)
        #expect(savedIDs == [pendingID])
        #expect(timer.pendingCompletion == nil)
    }
}

#if !SWIFT_PACKAGE
@Suite
@MainActor
struct FocusCommandCoordinatorTests {
    private enum SaveFailure: Error { case diskFull }

    private func makeDefaults() throws -> (UserDefaults, String) {
        let name = "FocusCommandCoordinatorTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        return (defaults, name)
    }

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: PomodoroSchemaV2.models[0],
            PomodoroSchemaV2.models[1],
            PomodoroSchemaV2.models[2],
            PomodoroSchemaV2.models[3],
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    @Test func commandParityAcrossCoordinatorIntentsAndSurfaceActions() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try makeContainer()
        let coordinator = CalendarCoordinator(defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)

        let task = FocusTask(title: "Unifier les commandes")
        container.mainContext.insert(task)
        try container.mainContext.save()

        try FocusSelectionCommands.start(
            profileID: nil,
            taskID: task.id,
            container: container,
            coordinator: coordinator,
            defaults: defaults
        )
        let sessionID = try #require(coordinator.timerSession.sessionID)
        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.timerSession.sessionTitle == "Unifier les commandes")

        let pauseOutcome = try AevoraCommands.execute(.pause, container: container, coordinator: coordinator)
        #expect(pauseOutcome.didExecute)
        #expect(coordinator.timerSession.state == .focusPaused)

        let surfaceResume = coordinator.executeSurfaceAction(
            action: "resume",
            intervalID: sessionID.uuidString,
            expectedStateRaw: TimerState.focusPaused.rawValue
        )
        #expect(surfaceResume.didExecute)
        #expect(coordinator.timerSession.state == .focusing)

        let url = try #require(URL(
            string: "aevora://focus?action=pause&interval=\(sessionID.uuidString)&deadline=\(coordinator.timerSession.deadline!.timeIntervalSince1970)&command=url-pause-1"
        ))
        let surfaceCommand = try #require(FocusSurfaceCommand(url: url))
        let urlOutcome = coordinator.handleSurfaceCommand(surfaceCommand)
        #expect(urlOutcome.didExecute)
        #expect(coordinator.timerSession.state == .focusPaused)
    }

    @Test func duplicateStaleGenerationAndOutOfOrderCommandsAreRejected() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try makeContainer()
        let coordinator = CalendarCoordinator(defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)

        let t0 = Date(timeIntervalSince1970: 1_750_000_000)
        // Out-of-order pause/resume/reset/break while ready are cleanly rejected.
        #expect(try coordinator.execute(.pause, context: .init(now: t0)) == .rejected(.notApplicable))
        #expect(try coordinator.execute(.resume, context: .init(now: t0)) == .rejected(.notApplicable))
        #expect(try coordinator.execute(.abandonAndReset(), context: .init(now: t0)) == .rejected(.notApplicable))

        let startOutcome = try coordinator.execute(
            .startFocus(attribution: .none, fallbackTitle: "Bloc", focusDuration: 25, breakDuration: 5),
            context: .init(commandID: "start-1", now: t0),
            in: container.mainContext
        )
        guard case .executed(let sessionID, let gen1) = startOutcome else {
            Issue.record("Expected startFocus to execute")
            return
        }
        let activeID = try #require(sessionID)

        // Duplicate start command must not restart or mutate.
        #expect(try coordinator.execute(
            .startFocus(attribution: .none, fallbackTitle: "Autre", focusDuration: 10),
            context: .init(commandID: "start-1", now: t0),
            in: container.mainContext
        ) == .rejected(.duplicateCommand))

        // Extend once succeeds; replay with same commandID rejects without adding another 5 minutes.
        let beforeExtend = coordinator.timerSession.remainingSeconds
        let extend1 = try coordinator.execute(
            .extendByFiveMinutes(updateCalendar: false),
            context: .init(
                commandID: "extend-cmd-1",
                expectedState: .focusing,
                expectedSessionID: activeID,
                expectedGeneration: gen1,
                now: t0.addingTimeInterval(5)
            )
        )
        #expect(extend1.didExecute)
        #expect(coordinator.timerSession.remainingSeconds == beforeExtend + 295)

        let extendReplay = try coordinator.execute(
            .extendByFiveMinutes(updateCalendar: false),
            context: .init(commandID: "extend-cmd-1", now: t0.addingTimeInterval(6))
        )
        #expect(extendReplay == .rejected(.duplicateCommand))
        #expect(coordinator.timerSession.remainingSeconds == beforeExtend + 295)

        // Stale generation, wrong session, wrong state, and expired deadline are rejected.
        #expect(try coordinator.execute(
            .pause,
            context: .init(expectedGeneration: gen1, now: t0.addingTimeInterval(6))
        ) == .rejected(.staleGeneration(expected: gen1, actual: coordinator.timerSession.transitionGeneration)))

        let wrongSessionID = UUID()
        #expect(try coordinator.execute(
            .pause,
            context: .init(expectedSessionID: wrongSessionID, now: t0.addingTimeInterval(6))
        ) == .rejected(.staleSession(expected: wrongSessionID, actual: activeID)))

        #expect(try coordinator.execute(
            .resume,
            context: .init(expectedState: .focusPaused, now: t0.addingTimeInterval(6))
        ) == .rejected(.staleState(expected: .focusPaused, actual: .focusing)))

        // Control Center toggle with stale snapshot state is rejected; valid toggle executes once and rejects replay.
        #expect(coordinator.executeSurfaceAction(
            action: "toggleControl",
            intervalID: activeID.uuidString,
            commandID: "cc-stale",
            expectedStateRaw: TimerState.focusPaused.rawValue,
            now: t0.addingTimeInterval(6)
        ) == .rejected(.staleState(expected: .focusPaused, actual: .focusing)))

        #expect(coordinator.executeSurfaceAction(
            action: "toggleControl",
            intervalID: activeID.uuidString,
            commandID: "cc-pause-1",
            expectedStateRaw: TimerState.focusing.rawValue,
            now: t0.addingTimeInterval(6)
        ).didExecute)
        #expect(coordinator.timerSession.state == .focusPaused)

        #expect(coordinator.executeSurfaceAction(
            action: "toggleControl",
            intervalID: activeID.uuidString,
            commandID: "cc-pause-1",
            expectedStateRaw: TimerState.focusing.rawValue,
            now: t0.addingTimeInterval(7)
        ) == .rejected(.duplicateCommand))
        #expect(coordinator.timerSession.state == .focusPaused)
    }

    @Test func pendingCompletionBlocksTransitionsAndTwoContextsShareSingleRuntimeSave() async throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try makeContainer()

        var failSave = false
        var saveCalls = 0
        let coordinator = CalendarCoordinator(
            defaults: defaults,
            publishesSurfaces: false,
            saveContext: { context in
                saveCalls += 1
                if failSave { throw SaveFailure.diskFull }
                try context.save()
            }
        )
        coordinator.configureRuntime(container: container)
        let secondWindowContext = ModelContext(container)

        let t0 = Date(timeIntervalSince1970: 1_750_000_000)
        #expect(try coordinator.execute(
            .startFocus(attribution: .none, fallbackTitle: "Rédaction", focusDuration: 25, breakDuration: 5),
            context: .init(now: t0),
            in: container.mainContext
        ).didExecute)

        // Inject save failure for completion.
        let savesBeforeCompletion = saveCalls
        failSave = true
        let finishOutcome = try coordinator.execute(
            .finishEarlyAndKeep(breakDuration: 5),
            context: .init(commandID: "finish-early-1", now: t0.addingTimeInterval(120)),
            in: container.mainContext
        )
        #expect(finishOutcome.didExecute)
        await Task.yield()
        await Task.yield()

        // Single save attempt via TimerRuntime only; pendingCompletion stays intact.
        #expect(saveCalls == savesBeforeCompletion + 1)
        let pending = try #require(coordinator.timerSession.pendingCompletion)

        // Every mutating command is blocked while completion is pending.
        #expect(try coordinator.execute(.startFocus(attribution: .none), context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.toggle(), context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.pause, context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.resume, context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.extendByFiveMinutes(), context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.abandonAndReset(), context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.prepareFocusAfterBreak(), context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))
        #expect(try coordinator.execute(.startRecommendedBreak(minutes: 10), context: .init(now: t0.addingTimeInterval(130))) == .rejected(.pendingCompletion))

        // Failed retry must NOT consume commandID.
        let failedRetry = try coordinator.execute(
            .retryPendingSave,
            context: .init(commandID: "retry-1", now: t0.addingTimeInterval(135)),
            in: container.mainContext
        )
        #expect({
            if case .failed = failedRetry { return true }
            return false
        }())
        #expect(saveCalls == savesBeforeCompletion + 2)
        #expect(coordinator.timerSession.pendingCompletion == pending)

        // Now disk recovers: retry from second window context succeeds once; second retry rejects as notApplicable.
        failSave = false
        let retrySuccess = try coordinator.execute(
            .retryPendingSave,
            context: .init(commandID: "retry-1", now: t0.addingTimeInterval(140)),
            in: secondWindowContext
        )
        #expect(retrySuccess.didExecute)
        #expect(coordinator.timerSession.pendingCompletion == nil)
        #expect(coordinator.timerSession.lastCompletion?.id == pending.id)
        #expect(saveCalls == savesBeforeCompletion + 3)

        let secondRetry = try coordinator.execute(
            .retryPendingSave,
            context: .init(now: t0.addingTimeInterval(141)),
            in: container.mainContext
        )
        #expect(secondRetry == .rejected(.notApplicable))

        let savedSessions = try secondWindowContext.fetch(FetchDescriptor<PomodoroSession>())
        #expect(savedSessions.count == 1)
        #expect(savedSessions.first?.sessionID == pending.id)

        // Break preparation, recommended break, and expired running interval cannot be revived by late pause/extend.
        #expect(try coordinator.execute(.prepareFocusAfterBreak(focusMinutes: 25), context: .init(now: t0.addingTimeInterval(142))).didExecute)
        #expect(coordinator.timerSession.state == .ready)

        #expect(try coordinator.execute(
            .startRecommendedBreak(minutes: 10, addToCalendar: false),
            context: .init(now: t0.addingTimeInterval(143))
        ).didExecute)
        #expect(coordinator.timerSession.state == .takingBreak)

        // Late pause at break expiry advances cleanly and rejects pause instead of reviving break.
        let expiredPause = try coordinator.execute(
            .pause,
            context: .init(expectedState: .takingBreak, now: t0.addingTimeInterval(143 + 600))
        )
        #expect(expiredPause == .rejected(.staleState(expected: .takingBreak, actual: .ready)))
        #expect(coordinator.timerSession.state == .ready)
    }

    @Test func breakSurfaceActionsHonorIdentityReplayAndRejectExtension() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try makeContainer()
        let coordinator = CalendarCoordinator(defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)

        let t0 = Date(timeIntervalSince1970: 1_750_000_000)
        #expect(try coordinator.execute(
            .startFocus(attribution: .none, fallbackTitle: "Deep Work", focusDuration: 25, breakDuration: 5),
            context: .init(now: t0),
            in: container.mainContext
        ).didExecute)
        #expect(try coordinator.execute(
            .finishEarlyAndKeep(breakDuration: 5),
            context: .init(now: t0.addingTimeInterval(180)),
            in: container.mainContext
        ).didExecute)
        #expect(try coordinator.execute(
            .startRecommendedBreak(minutes: 5, addToCalendar: false),
            context: .init(now: t0.addingTimeInterval(181))
        ).didExecute)
        #expect(coordinator.timerSession.state == .takingBreak)

        let runningSnapshot = TimerSurfaces.snapshot(for: coordinator.timerSession, defaults: defaults, now: t0.addingTimeInterval(182))
        let breakUUID = try #require(UUID(uuidString: runningSnapshot.intervalID))

        // Extension (+5 min) is never allowed during a break, even with a valid break UUID.
        #expect(coordinator.executeSurfaceAction(
            action: "addFive",
            intervalID: breakUUID.uuidString,
            commandID: "break-add5",
            expectedStateRaw: TimerState.takingBreak.rawValue,
            now: t0.addingTimeInterval(182)
        ) == .rejected(.notApplicable))

        // Stale break UUID is rejected cleanly.
        #expect(coordinator.executeSurfaceAction(
            action: "pause",
            intervalID: UUID().uuidString,
            commandID: "break-wrong-id",
            expectedStateRaw: TimerState.takingBreak.rawValue,
            now: t0.addingTimeInterval(182)
        ).didExecute == false)

        // Valid break pause executes and rejects replay.
        let pauseOutcome = coordinator.executeSurfaceAction(
            action: "pause",
            intervalID: breakUUID.uuidString,
            commandID: "break-pause-1",
            expectedStateRaw: TimerState.takingBreak.rawValue,
            now: t0.addingTimeInterval(185)
        )
        #expect(pauseOutcome.didExecute)
        #expect(coordinator.timerSession.state == .breakPaused)

        #expect(coordinator.executeSurfaceAction(
            action: "pause",
            intervalID: breakUUID.uuidString,
            commandID: "break-pause-1",
            expectedStateRaw: TimerState.takingBreak.rawValue,
            now: t0.addingTimeInterval(186)
        ) == .rejected(.duplicateCommand))

        // Control Center toggle resumes break when expected state matches breakPaused.
        #expect(coordinator.executeSurfaceAction(
            action: "toggleControl",
            intervalID: breakUUID.uuidString,
            commandID: "break-resume-1",
            expectedStateRaw: TimerState.breakPaused.rawValue,
            now: t0.addingTimeInterval(190)
        ).didExecute)
        #expect(coordinator.timerSession.state == .takingBreak)
    }

    @Test func pendingSaveSurfaceActionAndIncomingLaunchURLPreserveActiveSession() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try makeContainer()
        let coordinator = CalendarCoordinator(
            defaults: defaults,
            publishesSurfaces: false,
            saveContext: { _ in throw SaveFailure.diskFull }
        )
        coordinator.configureRuntime(container: container)
        let sceneCoordinator = AppSceneCoordinator(
            notificationManager: .shared,
            calendarCoordinator: coordinator,
            defaults: defaults,
            effects: AppSceneEffects(
                configureRuntime: { _, _ in },
                processRuntime: { _ in },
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

        let t0 = Date(timeIntervalSince1970: 1_750_000_000)
        #expect(try coordinator.execute(
            .startFocus(attribution: .none, fallbackTitle: "Session active", focusDuration: 25, breakDuration: 5),
            context: .init(now: t0),
            in: container.mainContext
        ).didExecute)

        // Launch link arriving during active focus must preserve the active timer and inform the user.
        let launchURL = try #require(URL(string: "aevora://start?minutes=45"))
        #expect(!sceneCoordinator.handleOpenURL(launchURL, modelContext: container.mainContext))
        #expect(coordinator.timerSession.state == .focusing)
        #expect(coordinator.timerSession.remainingSeconds == 1_500)
        #expect(coordinator.appMessage == String(localized: "Un intervalle est déjà en cours. Le minuteur actif est conservé."))

        // Trigger pending save.
        coordinator.appMessage = nil
        #expect(try coordinator.execute(
            .finishEarlyAndKeep(breakDuration: 5),
            context: .init(now: t0.addingTimeInterval(60)),
            in: container.mainContext
        ).didExecute)
        let pending = try #require(coordinator.timerSession.pendingCompletion)

        #expect(coordinator.executeSurfaceAction(
            action: "toggleControl",
            intervalID: pending.id.uuidString,
            commandID: "pending-toggle",
            expectedStateRaw: "pendingSave",
            now: t0.addingTimeInterval(65)
        ) == .rejected(.pendingCompletion))

        #expect(!sceneCoordinator.handleOpenURL(launchURL, modelContext: container.mainContext))
        #expect(coordinator.timerSession.pendingCompletion == pending)
        #expect(coordinator.appMessage == String(localized: "Enregistre la session terminée avant d’en démarrer une autre."))
    }
}
#endif
