import Foundation
import SwiftData
import Testing
#if os(macOS) && !SWIFT_PACKAGE
import CoreGraphics
#endif
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite @MainActor
struct MacFocusSurfaceTests {
    #if !SWIFT_PACKAGE
    @Test func durationDialMilestonesFollowTheSignatureScale() {
        #expect(DurationDialMilestones.minutes == [15, 30, 45, 60, 90, 120, 150, 180])
        let fractions = DurationDialMilestones.minutes.map(AevoraDialScale.fraction(forMinutes:))
        #expect(fractions == fractions.sorted())
        #expect(abs(fractions[3] - AevoraDialScale.pivotFraction) < 0.0001)
        #expect(abs(AevoraDialScale.angleDegrees(forFraction: fractions[0]) - 165) < 0.0001)
        #expect(abs(AevoraDialScale.angleDegrees(forFraction: fractions[7]) - 420) < 0.0001)
    }

    #endif

    @Test func preparationIsLocalAndResolvesEditedProfileAtStart() throws {
        let first = FocusProfile(id: "work", name: "Work", focusMinutes: 25, breakMinutes: 5)
        var draft = FocusPreparationDraft(title: "Plan", profileID: first.id, minutes: 25)
        let untouched = draft
        var edited = first
        edited.focusMinutes = 90
        edited.breakMinutes = 15
        #expect(try draft.startCommand(profiles: [edited], breakMinutes: 5) ==
                .startFocus(fallbackTitle: "Plan", focusDuration: 90, breakDuration: 15))
        #expect(draft == untouched)
        draft.profileID = nil
        draft.minutes = try #require(AevoraDurationInput.validatedMinutes(from: " 180 "))
        #expect(try draft.startCommand(profiles: [], breakMinutes: 5) ==
                .startFocus(fallbackTitle: "Plan", focusDuration: 180, breakDuration: 5))
    }

    @Test func deletedProfileAndInvalidTitlePreserveDraft() throws {
        let draft = FocusPreparationDraft(title: "Keep my draft", profileID: "deleted")
        #expect(throws: FocusPreparationDraft.PreparationIssue.self) {
            try draft.startCommand(profiles: [], breakMinutes: 5)
        }
        #expect(draft.title == "Keep my draft")
        let long = FocusPreparationDraft(title: String(repeating: "界", count: 11_000))
        #expect(throws: TitleValidation.Issue.self) {
            try long.startCommand(profiles: [], breakMinutes: 5)
        }
        #expect(long.title.count == 11_000)
    }

    @Test func confirmationDoesNotMutateTimerAndCapturesTransition() throws {
        let suite = "MacConfirmation.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let timer = TimerSessionModel(defaults: defaults)
        timer.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Work", calendarIdentifier: "")
        let confirmation = FocusSurfaceConfirmation(timer: timer)
        #expect(timer.state == .focusing)
        #expect(confirmation.context().expectedGeneration == timer.transitionGeneration)
        #expect(confirmation.context().expectedSessionID == timer.sessionID)
        #expect(confirmation.context().commandID == confirmation.context().commandID)
        // Cancelling is dropping this presentation value; elapsed work and state remain intact.
        #expect(timer.pendingCompletion == nil)
        #expect(timer.state == .focusing)
    }

    #if !SWIFT_PACKAGE
    @Test func attributedMenuStartAndStaleConfirmationUseRealCoordinator() throws {
        let suite = "MacSurfaceCoordinator.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let context = container.mainContext
        let task = FocusTask(title: "Original")
        context.insert(task)
        try context.save()
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let draft = FocusPreparationDraft(title: "Original", taskID: task.id, minutes: 45)
        task.title = "Renamed"
        try context.save()
        let command = try draft.startCommand(profiles: [], breakMinutes: 5)
        let expected = FocusSurfaceConfirmation(timer: timer)
        #expect(try coordinator.execute(command, context: expected.context(), in: context).didExecute)
        #expect(timer.sessionTitle == "Renamed")
        #expect(timer.activeAttributionTarget == .task(task.id))
        #expect(try context.fetch(FetchDescriptor<SessionOrganization>()).count == 1)
        #expect(!(try coordinator.execute(command, context: expected.context(), in: context).didExecute))
        let confirmation = FocusSurfaceConfirmation(timer: timer)
        #expect(try coordinator.execute(.pause, in: context).didExecute)
        #expect(!(try coordinator.execute(.abandonAndReset(), context: confirmation.context(), in: context).didExecute))
        #expect(timer.state == .focusPaused)
        #expect(timer.sessionTitle == "Renamed")
        #expect(try coordinator.execute(.resume, in: context).didExecute)
        #expect(try coordinator.execute(.extendByFiveMinutes(), in: context).didExecute)
        #expect(timer.pendingCompletion == nil)
    }

    @Test func deletedTaskDoesNotStartOrLoseDraft() throws {
        let suite = "MacDeletedTask.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let draft = FocusPreparationDraft(title: "Draft", taskID: UUID(), minutes: 30)
        let command = try draft.startCommand(profiles: [], breakMinutes: 5)
        #expect(throws: FocusStartPreparationError.self) {
            try coordinator.execute(command, in: container.mainContext)
        }
        #expect(timer.state == .ready)
        #expect(draft.title == "Draft")
        #expect(try container.mainContext.fetch(FetchDescriptor<SessionOrganization>()).isEmpty)
    }

    @Test func projectAttributionAndMissingProjectPreserveDraft() throws {
        let suite = "MacProjectAttribution.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let context = container.mainContext
        let project = FocusProject(name: "Aevora")
        context.insert(project)
        try context.save()

        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)

        let draft = FocusPreparationDraft(title: "Revue architecture", projectID: project.id, minutes: 35)
        let command = try draft.startCommand(profiles: [], breakMinutes: 5)
        #expect(try coordinator.execute(command, in: context).didExecute)
        #expect(timer.activeAttributionTarget == .project(project.id))
        #expect(timer.sessionTitle == "Revue architecture")
        let orgs = try context.fetch(FetchDescriptor<SessionOrganization>())
        #expect(orgs.count == 1)
        #expect(orgs[0].projectID == project.id)
        #expect(orgs[0].taskID == nil)

        // Deleted project must fail cleanly without leaving ready or dropping the draft.
        _ = try coordinator.execute(.abandonAndReset(), in: context)
        let missingProjectDraft = FocusPreparationDraft(title: "Garder mon titre", projectID: UUID(), minutes: 25)
        let missingCommand = try missingProjectDraft.startCommand(profiles: [], breakMinutes: 5)
        #expect(throws: FocusStartPreparationError.self) {
            try coordinator.execute(missingCommand, in: context)
        }
        #expect(timer.state == .ready)
        #expect(missingProjectDraft.title == "Garder mon titre")
    }
    #endif

    #if os(macOS) && !SWIFT_PACKAGE
    @Test func miniWindowFrameRecoveryClampsOffscreenAndDisconnectedDisplays() {
        let primary = CGRect(x: 0, y: 25, width: 1440, height: 875)
        let secondary = CGRect(x: 1440, y: 0, width: 1920, height: 1080)

        let inside = CGRect(x: 100, y: 120, width: 284, height: 76)
        #expect(MiniWindowFrameRecovery.clampedFrame(inside, availableScreens: [primary], preferredScreen: primary) == nil)

        let offscreen = CGRect(x: 1320, y: -40, width: 284, height: 76)
        let clamped = MiniWindowFrameRecovery.clampedFrame(offscreen, availableScreens: [primary], preferredScreen: primary)
        #expect(clamped == CGRect(x: 1156, y: 25, width: 284, height: 76))

        let disconnectedDisplayFrame = CGRect(x: 1900, y: 300, width: 284, height: 76)
        let recovered = MiniWindowFrameRecovery.clampedFrame(
            disconnectedDisplayFrame,
            availableScreens: [primary],
            preferredScreen: primary
        )
        #expect(recovered == CGRect(x: 1156, y: 300, width: 284, height: 76))

        let stillOnSecondary = MiniWindowFrameRecovery.clampedFrame(
            disconnectedDisplayFrame,
            availableScreens: [primary, secondary],
            preferredScreen: secondary
        )
        #expect(stillOnSecondary == nil)
    }
    #endif

    @Test func preparationResetAndDayBoundarySummaryBehavior() throws {
        var draft = FocusPreparationDraft(
            title: "Plan détaillé",
            taskID: UUID(),
            projectID: UUID(),
            profileID: "deep-work",
            minutes: 50
        )
        #expect(draft.hasPreparationOverride)
        draft.reset(minutes: 25)
        #expect(draft == FocusPreparationDraft(minutes: 25))
        #expect(!draft.hasPreparationOverride)

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let day1Late = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1, hour: 23, minute: 59)))
        let day2Early = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 0, minute: 1)))

        let sessions = [
            PomodoroSession(title: "Tardive", startedAt: day1Late, durationMinutes: 25),
        ]
        let day1Summary = HistorySummary(sessions: sessions, date: day1Late, calendar: calendar)
        let day2Summary = HistorySummary(sessions: sessions, date: day2Early, calendar: calendar)
        #expect(day1Summary.count == 1 && day1Summary.minutes == 25)
        #expect(day2Summary.count == 0 && day2Summary.minutes == 0)
    }

    #if !SWIFT_PACKAGE
    @Test func sceneCoordinatorSwitchesCleanlyBetweenLinkedTaskAndFreeTitleDraft() throws {
        let suite = "SceneDraftAttribution.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV2.self),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let context = container.mainContext
        let task = FocusTask(title: "Tâche existante")
        context.insert(task)
        try context.save()

        let timer = TimerSessionModel(defaults: defaults)
        let calendarCoordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: calendarCoordinator,
            defaults: defaults
        )

        scene.prepareTask(task, in: context)
        #expect(scene.selectedTaskID == task.id.uuidString)
        #expect(scene.taskName == "Tâche existante")

        scene.updateDraftTaskTitle("Titre libre sans tâche")
        #expect(scene.selectedTaskID.isEmpty)
        #expect(scene.taskName == "Titre libre sans tâche")

        scene.toggleTimer(in: context)
        #expect(timer.state == .focusing)
        #expect(timer.sessionTitle == "Titre libre sans tâche")
        #expect(timer.activeAttributionTarget == FocusAttributionTarget.none)

        _ = try calendarCoordinator.execute(.abandonAndReset(), in: context)
        scene.prepareTask(task, in: context)
        scene.toggleTimer(in: context)
        #expect(timer.state == .focusing)
        #expect(timer.sessionTitle == "Tâche existante")
        #expect(timer.activeAttributionTarget == .task(task.id))
    }
    #endif
}
