import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite @MainActor
struct MacFocusSurfaceTests {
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
    #endif
}
