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
struct SessionLifecycleTests {
    @Test func failedCompletionBlocksTransitionsAcrossRestartUntilSaved() throws {
        let suiteName = "PomodoroLifecycleTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let container = try ModelContainer(
            for: PomodoroSession.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let context = ModelContext(container)
        let start = Date(timeIntervalSince1970: 100_000)
        let timer = TimerSessionModel(defaults: defaults, now: start)
        timer.configureCycle(TimerCycle(sessionsBeforeLongBreak: 2, longBreakMinutes: 15, autoStart: true))
        timer.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "À conserver", calendarIdentifier: "", now: start)
        _ = timer.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
        let completed = try #require(timer.pendingCompletion)
        #expect(throws: SessionHistoryStoreTests.SaveError.self) {
            try SessionHistoryStore.saveIfNeeded(completed, in: context) { _ in
                throw SessionHistoryStoreTests.SaveError.failed
            }
        }
        let restored = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(3_600))
        restored.reset(focusMinutes: 25, breakMinutes: 5)
        restored.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Autre", calendarIdentifier: "", now: start)
        #expect(!restored.prepareFocusAfterBreak(focusMinutes: 25))
        #expect(!restored.startRecommendedBreak(minutes: 10, now: start))
        #expect(restored.pendingCompletion == completed)
        #expect(restored.state == .breakReady)
        #expect(restored.completedFocusCount == 0)
        #expect(try context.fetch(FetchDescriptor<PomodoroSession>()).isEmpty)

        // Two window contexts can observe the same completion; its identity is the deduplication key.
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        let secondWindow = ModelContext(container)
        try SessionHistoryStore.saveIfNeeded(completed, in: secondWindow)
        restored.acknowledgeCompletion(id: completed.id)
        restored.acknowledgeCompletion(id: completed.id)
        #expect(restored.pendingCompletion == nil)
        #expect(restored.completedFocusCount == 1)
        #expect(try secondWindow.fetch(FetchDescriptor<PomodoroSession>()).count == 1)
    }

    @Test func runningSessionRestoresBeforeAndAfterDeadlineWithOneIdentity() throws {
        let suiteName = "PomodoroLifecycleTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let start = Date(timeIntervalSince1970: 100_000)
        let timer = TimerSessionModel(defaults: defaults, now: start)
        let id = timer.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
        let before = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(600))
        #expect(before.state == .focusing)
        #expect(before.remainingSeconds == 900)
        #expect(before.sessionID == id)
        #expect(before.deadline == start.addingTimeInterval(1_500))
        let after = TimerSessionModel(defaults: defaults, now: start.addingTimeInterval(3_600))
        #expect(after.remainingSeconds == 0)
        _ = after.advance(to: start.addingTimeInterval(3_600), focusMinutes: 25, breakMinutes: 5)
        #expect(after.pendingCompletion?.id == id)
        #expect(after.pendingCompletion?.completedAt == start.addingTimeInterval(1_500))
        #expect(after.pendingCompletion?.durationMinutes == 25)
        #expect(after.advance(to: start.addingTimeInterval(7_200), focusMinutes: 25, breakMinutes: 5) == nil)
    }

    @Test func completedSessionSurvivesRestartAndIsStoredOnce() throws {
        let suiteName = "PomodoroLifecycleTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let container = try ModelContainer(
            for: PomodoroSession.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let context = ModelContext(container)
        let start = Date(timeIntervalSince1970: 100_000)
        let timer = TimerSessionModel(defaults: defaults)
        let id = try #require(timer.startOrPause(
            focusMinutes: 25, breakMinutes: 5, taskTitle: "Étudier",
            calendarIdentifier: "work", now: start
        ))
        timer.setCalendarEventIdentifier("calendar-event")
        timer.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(480))
        #expect(timer.remainingSeconds == 1_020)

        let restored = TimerSessionModel(defaults: defaults)
        #expect(restored.state == .focusPaused)
        #expect(restored.sessionID == id)
        #expect(restored.sessionTitle == "Étudier")
        restored.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(1_200))
        let deadline = start.addingTimeInterval(2_220)
        guard case .focusCompleted(let completed) = restored.advance(
            to: deadline.addingTimeInterval(90), focusMinutes: 25, breakMinutes: 5
        ) else {
            Issue.record("La concentration aurait dû être terminée")
            return
        }
        #expect(completed.id == id)
        #expect(completed.durationMinutes == 25)
        #expect(completed.completedAt == deadline)

        let afterRestart = TimerSessionModel(defaults: defaults)
        #expect(afterRestart.pendingCompletion == completed)
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        let sessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        #expect(sessions.count == 1)
        #expect(sessions.first?.sessionID == id)
        #expect(sessions.first?.title == "Étudier")

        afterRestart.acknowledgeCompletion(id: id)
        let afterSaving = TimerSessionModel(defaults: defaults)
        #expect(afterSaving.pendingCompletion == nil)
        #expect(afterSaving.focusMinutesSinceBreak == 25)
        #expect(afterSaving.pendingCalendarFinalizations == [completed])
        afterSaving.acknowledgeCalendarFinalization(sessionID: id)
        afterSaving.startOrPause(
            focusMinutes: 25, breakMinutes: 5, taskTitle: "",
            calendarIdentifier: "", now: deadline
        )
        guard case .breakCompleted = afterSaving.advance(
            to: deadline.addingTimeInterval(300), focusMinutes: 25, breakMinutes: 5
        ) else {
            Issue.record("La pause aurait dû être terminée")
            return
        }
        #expect(afterSaving.state == .ready)
        #expect(afterSaving.focusMinutesSinceBreak == 25)
        #expect(TimerSessionModel(defaults: defaults).pendingCalendarFinalizations.isEmpty)
    }
}
