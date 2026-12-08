import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite(.serialized)
@MainActor
struct TimerSessionTests {
    private func withModel(_ body: (TimerSessionModel, UserDefaults) throws -> Void) throws {
        let name = "PomodoroTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(TimerSessionModel(defaults: defaults), defaults)
    }

    @Test func pauseResumeAndLateCompletion() throws {
        try withModel { model, _ in
            let start = Date(timeIntervalSince1970: 100_000)
            let id = model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Tâche", calendarIdentifier: "calendar", now: start)
            #expect(id != nil)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(480))
            #expect(model.state == .focusPaused)
            #expect(model.remainingSeconds == 1020)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(1200))
            let end = start.addingTimeInterval(2220)
            #expect(model.deadline == end)
            guard case .focusCompleted(let completed) = model.advance(to: end.addingTimeInterval(60), focusMinutes: 25, breakMinutes: 5) else {
                Issue.record("Completion expected"); return
            }
            #expect(completed.id == id)
            #expect(completed.durationMinutes == 25)
            #expect(completed.completedAt == end)
            #expect(model.state == .breakReady)
            #expect(model.pendingCompletion == completed)
            #expect(!model.acknowledgeCompletion(id: UUID()))
            #expect(model.pendingCompletion != nil)
            #expect(!model.acknowledgeCompletion(id: completed.id))
            #expect(model.focusMinutesSinceBreak == 25)
            #expect(!model.acknowledgeCompletion(id: completed.id))
            #expect(model.focusMinutesSinceBreak == 25)
        }
    }

    @Test func adjustmentResetAndBreak() throws {
        try withModel { model, _ in
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(480))
            model.setFocusDuration(40)
            #expect(model.remainingSeconds == 2400)
            model.setCalendarEventIdentifier("event")
            model.reset(focusMinutes: 25, breakMinutes: 5)
            #expect(model.state == .ready)
            #expect(model.pendingCalendarDeletionIdentifiers == ["event"])
            #expect(model.pendingCompletion == nil)
            model.acknowledgeCalendarDeletion(identifier: "event")
            #expect(model.pendingCalendarDeletionIdentifiers.isEmpty)

            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
            guard case .focusCompleted(let completed) = model.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5) else {
                Issue.record("Completion expected"); return
            }
            model.acknowledgeCompletion(id: completed.id)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(60))
            #expect(model.state == .takingBreak)
            guard case .breakCompleted = model.advance(to: start.addingTimeInterval(360), focusMinutes: 1, breakMinutes: 5) else {
                Issue.record("Break completion expected"); return
            }
            #expect(model.state == .ready)
        }
    }

    @Test func snapshotRestoresPausedSessionAndQueues() throws {
        try withModel { model, defaults in
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Focus", calendarIdentifier: "calendar", now: start)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(120))
            model.setCalendarEventIdentifier("event")
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.state == .focusPaused)
            #expect(restored.remainingSeconds == 1380)
            #expect(restored.sessionTitle == "Focus")
            #expect(restored.sessionCalendarIdentifier == "calendar")
            #expect(restored.calendarEventIdentifier == "event")
            restored.reset(focusMinutes: 25, breakMinutes: 5)
            #expect(TimerSessionModel(defaults: defaults).pendingCalendarDeletionIdentifiers == ["event"])
        }
    }

    @Test func pendingCompletionRestoresAndFinalizationPersists() throws {
        try withModel { model, defaults in
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "Focus", calendarIdentifier: "", now: start)
            model.setCalendarEventIdentifier("event")
            guard case .focusCompleted(let completed) = model.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5) else {
                Issue.record("Completion expected"); return
            }
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.pendingCompletion == completed)
            restored.reset(focusMinutes: 1, breakMinutes: 5)
            #expect(restored.pendingCompletion == completed)
            restored.acknowledgeCompletion(id: completed.id)
            let again = TimerSessionModel(defaults: defaults)
            #expect(again.focusMinutesSinceBreak == 1)
            #expect(again.pendingCalendarFinalizations == [completed])
            again.acknowledgeCalendarFinalization(sessionID: completed.id)
            #expect(TimerSessionModel(defaults: defaults).pendingCalendarFinalizations.isEmpty)
        }
    }

    @Test func invalidSnapshotReportsRecovery() throws {
        try withModel { _, defaults in
            let original = Data("invalid".utf8)
            defaults.set(original, forKey: "pomodoro.activeTimer.v1")
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.state == .ready)
            #expect(restored.recoveryMessage != nil)
            #expect(defaults.data(forKey: "pomodoro.activeTimer.v1") == nil)
            #expect(defaults.dictionaryRepresentation().contains {
                $0.key.hasPrefix("pomodoro.activeTimer.recovery.v1.") && ($0.value as? Data) == original
            })
            #expect(TimerSessionModel.recoverySnapshots(defaults: defaults).map(\.data) == [original])

            restored.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "New", calendarIdentifier: "")
            #expect(defaults.data(forKey: "pomodoro.activeTimer.v1") != nil)
            #expect(defaults.dictionaryRepresentation().contains {
                $0.key.hasPrefix("pomodoro.activeTimer.recovery.v1.") && ($0.value as? Data) == original
            })
        }
    }

    @Test func futureSnapshotFormatIsPreservedForRecovery() throws {
        try withModel { _, defaults in
            let payload: [String: Any] = [
                "formatVersion": 5,
                "state": "focusPaused",
                "remainingSeconds": 420,
                "sessionTitle": "Future session"
            ]
            let original = try JSONSerialization.data(withJSONObject: payload)
            defaults.set(original, forKey: "pomodoro.activeTimer.v1")

            let restored = TimerSessionModel(defaults: defaults)

            #expect(restored.state == .ready)
            #expect(restored.recoveryMessage != nil)
            #expect(defaults.data(forKey: "pomodoro.activeTimer.v1") == nil)
            #expect(defaults.dictionaryRepresentation().contains {
                $0.key.hasPrefix("pomodoro.activeTimer.recovery.v1.") && ($0.value as? Data) == original
            })
        }
    }

    @Test func restoresExpiredRunningSessionAtOriginalDeadline() throws {
        try withModel { model, defaults in
            let start = Date(timeIntervalSince1970: 100_000)
            let id = model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Focus", calendarIdentifier: "", now: start)
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.remainingSeconds == 0)
            let deadline = start.addingTimeInterval(1500)
            guard case .focusCompleted(let completed) = restored.advance(to: deadline.addingTimeInterval(100), focusMinutes: 25, breakMinutes: 5) else {
                Issue.record("Expired focus should complete"); return
            }
            #expect(completed.id == id)
            #expect(completed.completedAt == deadline)
            #expect(completed.durationMinutes == 25)
        }
    }

    @Test func restoresLegacySnapshotWithMissingFields() throws {
        try withModel { _, defaults in
            let snapshot: [String: Any] = ["state": "focusPaused", "remainingSeconds": 420]
            defaults.set(try JSONSerialization.data(withJSONObject: snapshot), forKey: "pomodoro.activeTimer.v1")
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.state == .focusPaused)
            #expect(restored.remainingSeconds == 420)
            #expect(restored.sessionTitle.isEmpty)
            #expect(restored.pendingCalendarFinalizations.isEmpty)
            #expect(restored.recoveryMessage == nil)
        }
    }

    @Test func resetDuringBreakReturnsToFocusDuration() throws {
        try withModel { model, _ in
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
            _ = model.advance(to: start.addingTimeInterval(60), focusMinutes: 25, breakMinutes: 5)
            let completed = try #require(model.pendingCompletion)
            model.acknowledgeCompletion(id: completed.id)
            model.reset(focusMinutes: 25, breakMinutes: 5)
            #expect(model.state == .ready)
            #expect(model.remainingSeconds == 1500)
        }
    }

    @Test func breakDurationUsesItsOwnBounds() throws {
        try withModel { model, _ in
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 1, breakMinutes: 500, taskTitle: "", calendarIdentifier: "", now: start)
            _ = model.advance(to: start.addingTimeInterval(60), focusMinutes: 25, breakMinutes: 500)
            #expect(model.remainingSeconds == 1800)
            let completed = try #require(model.pendingCompletion)
            model.acknowledgeCompletion(id: completed.id)
            model.startOrPause(focusMinutes: 25, breakMinutes: 500, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(60))
            #expect(model.deadline == start.addingTimeInterval(1860))
        }
    }

    @Test func deadlineBoundaryCompletesExactlyOnce() throws {
        try withModel { model, _ in
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
            _ = model.advance(to: start.addingTimeInterval(59.9), focusMinutes: 1, breakMinutes: 5)
            #expect(model.remainingSeconds == 1)
            #expect(model.pendingCompletion == nil)
            _ = model.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
            #expect(model.pendingCompletion?.durationMinutes == 1)
            #expect(model.advance(to: start.addingTimeInterval(61), focusMinutes: 1, breakMinutes: 5) == nil)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(61))
            #expect(model.state == .breakReady)
        }
    }

    @Test func earlyFinishExcludesPausedTimeAndKeepsIdentity() throws {
        try withModel { model, defaults in
            let start = Date(timeIntervalSince1970: 100_000)
            let id = model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(480))
            let completed = try #require(model.finishFocusEarly(at: start.addingTimeInterval(1200), breakMinutes: 5))
            #expect(completed.id == id)
            #expect(completed.durationMinutes == 8)
            #expect(completed.completedAt == start.addingTimeInterval(1200))
            #expect(TimerSessionModel(defaults: defaults).pendingCompletion == completed)
            #expect(model.finishFocusEarly(breakMinutes: 5) == nil)
        }
    }

    @Test func rejectsUnsafeSnapshotNumbers() throws {
        try withModel { _, defaults in
            let snapshot: [String: Any] = [
                "state": "focusing", "remainingSeconds": 60, "deadline": 1e100
            ]
            defaults.set(try JSONSerialization.data(withJSONObject: snapshot), forKey: "pomodoro.activeTimer.v1")
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.state == .ready)
            #expect(restored.recoveryMessage != nil)
        }
    }

    @Test func customCycleRestoresProgressAndSchedulesLongBreak() throws {
        try withModel { model, defaults in
            let configuration = TimerCycle(sessionsBeforeLongBreak: 2, longBreakMinutes: 15, autoStart: true)
            model.configureCycle(configuration)
            let start = Date(timeIntervalSince1970: 100_000)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
            _ = model.advance(to: start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
            #expect(model.remainingSeconds == 300)
            model.acknowledgeCompletion(id: try #require(model.pendingCompletion).id)
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.cycle == configuration)
            #expect(restored.completedFocusCount == 1)
            restored.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(60))
            _ = restored.advance(to: start.addingTimeInterval(360), focusMinutes: 1, breakMinutes: 5)
            restored.configureCycle(configuration)
            restored.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(360))
            _ = restored.advance(to: start.addingTimeInterval(420), focusMinutes: 1, breakMinutes: 5)
            #expect(restored.remainingSeconds == 900)
            restored.acknowledgeCompletion(id: try #require(restored.pendingCompletion).id)
            #expect(restored.completedFocusCount == 0)
            restored.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(420))
            #expect(restored.deadline == start.addingTimeInterval(1320))
            restored.reset(focusMinutes: 25, breakMinutes: 5)
            #expect(restored.completedFocusCount == 0)
        }
    }

    @Test func activeCycleConfigurationCannotBeChanged() throws {
        try withModel { model, _ in
            let configuration = TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15, autoStart: false)
            model.configureCycle(configuration)
            model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "")
            model.configureCycle(nil)
            #expect(model.cycle == configuration)
        }
    }

    @Test func calendarUpdatesRestoreAndLatestRequestWins() throws {
        try withModel { model, defaults in
            let first = Date(timeIntervalSince1970: 100_000)
            let latest = first.addingTimeInterval(60)
            model.recordCalendarUpdate(identifier: "event", endDate: first)
            model.recordCalendarUpdate(identifier: "event", endDate: latest)
            let restored = TimerSessionModel(defaults: defaults)
            #expect(restored.pendingCalendarUpdates == [PendingCalendarUpdate(identifier: "event", endDate: latest)])
            restored.acknowledgeCalendarUpdate(identifier: "event", endDate: first)
            #expect(restored.pendingCalendarUpdates.count == 1)
            restored.acknowledgeCalendarUpdate(identifier: "event", endDate: latest)
            #expect(TimerSessionModel(defaults: defaults).pendingCalendarUpdates.isEmpty)
        }
    }

    @Test func legacyIdentityIsStableAcrossRestores() throws {
        try withModel { _, defaults in
            let snapshot: [String: Any] = ["state": "focusPaused", "remainingSeconds": 420, "deadline": 100_000]
            defaults.set(try JSONSerialization.data(withJSONObject: snapshot), forKey: "pomodoro.activeTimer.v1")
            let restored = TimerSessionModel(defaults: defaults)
            let identifier = try #require(restored.sessionID)
            #expect(restored.deadline == nil)
            #expect(TimerSessionModel(defaults: defaults).sessionID == identifier)
        }
    }

    @Test func repeatedRestoreAfterClockRollbackPreservesTheSession() throws {
        try withModel { model, defaults in
            let start = Date.now.addingTimeInterval(86_400)
            let id = model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Lecture", calendarIdentifier: "", now: start)
            let first = TimerSessionModel(defaults: defaults)
            #expect(first.remainingSeconds > 10_800)
            let second = TimerSessionModel(defaults: defaults)
            #expect(second.state == .focusing)
            #expect(second.sessionID == id)
            #expect(second.deadline == start.addingTimeInterval(1500))
            #expect(second.recoveryMessage == nil)
            _ = second.advance(to: start.addingTimeInterval(1500), focusMinutes: 25, breakMinutes: 5)
            #expect(second.pendingCompletion?.durationMinutes == 25)
        }
    }

    @Test func durationsAreClamped() throws {
        try withModel { model, _ in
            model.setFocusDuration(0)
            #expect(model.remainingSeconds == 60)
            model.setFocusDuration(500)
            #expect(model.remainingSeconds == 10800)
        }
    }

    @Test func restoredCycleProgressCannotExceedItsConfiguredLength() throws {
        try withModel { _, defaults in
            var snapshot: [String: Any] = [
                "formatVersion": 4, "state": "ready", "remainingSeconds": 1500,
                "cycle": ["sessionsBeforeLongBreak": 2, "longBreakMinutes": 15, "autoStart": false],
                "completedFocusCount": 11
            ]
            defaults.set(try JSONSerialization.data(withJSONObject: snapshot), forKey: "pomodoro.activeTimer.v1")
            #expect(TimerSessionModel(defaults: defaults).completedFocusCount == 1)
            #expect(TimerSessionModel(defaults: defaults).completedFocusCount == 1)
            snapshot.removeValue(forKey: "cycle")
            defaults.set(try JSONSerialization.data(withJSONObject: snapshot), forKey: "pomodoro.activeTimer.v1")
            #expect(TimerSessionModel(defaults: defaults).completedFocusCount == 0)
        }
    }

    @Test func intervalProgressTracksFocusPauseAddTimeAndBreaks() throws {
        try withModel { model, _ in
            let start = Date(timeIntervalSince1970: 200_000)
            #expect(model.intervalProgress(breakMinutes: 5, now: start) == 1)

            model.startOrPause(focusMinutes: 20, breakMinutes: 5, taskTitle: "Travail", calendarIdentifier: "", now: start)
            let quarter = start.addingTimeInterval(300) // 5 min elapsed, 15 min remaining
            _ = model.advance(to: quarter, focusMinutes: 20, breakMinutes: 5)
            #expect(abs(model.intervalProgress(breakMinutes: 5, now: quarter) - 0.75) < 0.001)

            // Pause preserves exact progress without jumping.
            model.startOrPause(focusMinutes: 20, breakMinutes: 5, taskTitle: "Travail", calendarIdentifier: "", now: quarter)
            #expect(abs(model.intervalProgress(breakMinutes: 5, now: quarter.addingTimeInterval(600)) - 0.75) < 0.001)

            // Adding 5 min updates total from 20 to 25 min -> 20/25 = 0.80.
            #expect(model.addFiveMinutes(at: quarter.addingTimeInterval(600), updateCalendar: false))
            #expect(abs(model.intervalProgress(breakMinutes: 5, now: quarter.addingTimeInterval(600)) - 0.8) < 0.001)

            model.reset(focusMinutes: 20, breakMinutes: 5)
            #expect(model.startRecommendedBreak(minutes: 10, now: start))
            let midBreak = start.addingTimeInterval(300) // 5 min into 10 min break
            _ = model.advance(to: midBreak, focusMinutes: 20, breakMinutes: 5)
            #expect(abs(model.intervalProgress(breakMinutes: 5, now: midBreak) - 0.5) < 0.001)
        }
    }

    @Test func recommendedBreakProgressSurvivesRelaunchAndPreferenceChanges() throws {
        try withModel { model, defaults in
            let start = Date(timeIntervalSince1970: 300_000)
            #expect(model.startRecommendedBreak(minutes: 10, now: start))

            let twoMinutes = start.addingTimeInterval(120)
            _ = model.advance(to: twoMinutes, focusMinutes: 25, breakMinutes: 5)
            #expect(model.remainingSeconds == 480)
            #expect(abs(model.intervalProgress(breakMinutes: 5, now: twoMinutes) - 0.8) < 0.001)

            // Relaunch while running, even when the short-break preference differs (5 or 20 min).
            let restoredRunning = TimerSessionModel(defaults: defaults, now: twoMinutes)
            #expect(restoredRunning.state == .takingBreak)
            #expect(restoredRunning.remainingSeconds == 480)
            #expect(restoredRunning.currentBreakTotalSeconds == 600)
            #expect(abs(restoredRunning.intervalProgress(breakMinutes: 5, now: twoMinutes) - 0.8) < 0.001)
            #expect(abs(restoredRunning.intervalProgress(breakMinutes: 20, now: twoMinutes) - 0.8) < 0.001)

            // Pause and relaunch later: paused break keeps the exact 0.8 progress and 480s remaining.
            restoredRunning.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: twoMinutes)
            let later = start.addingTimeInterval(500)
            let restoredPaused = TimerSessionModel(defaults: defaults, now: later)
            #expect(restoredPaused.state == .breakPaused)
            #expect(restoredPaused.remainingSeconds == 480)
            #expect(restoredPaused.currentBreakTotalSeconds == 600)
            #expect(abs(restoredPaused.intervalProgress(breakMinutes: 5, now: later) - 0.8) < 0.001)
            #expect(abs(restoredPaused.intervalProgress(breakMinutes: 20, now: later) - 0.8) < 0.001)

            // Resume and check live progress before an advance tick, then relaunch at 6 minutes left.
            restoredPaused.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: later)
            let fourMinutesActive = later.addingTimeInterval(120)
            #expect(abs(restoredPaused.intervalProgress(breakMinutes: 5, now: fourMinutesActive) - 0.6) < 0.001)
            let restoredResumed = TimerSessionModel(defaults: defaults, now: fourMinutesActive)
            #expect(abs(restoredResumed.intervalProgress(breakMinutes: 5, now: fourMinutesActive) - 0.6) < 0.001)

            guard case .breakCompleted = restoredResumed.advance(to: later.addingTimeInterval(480), focusMinutes: 25, breakMinutes: 5) else {
                Issue.record("Break completion expected"); return
            }
            #expect(restoredResumed.currentBreakTotalSeconds == nil)
        }
    }

    @Test func cycleShortAndLongBreakProgressSurviveRelaunch() throws {
        try withModel { model, defaults in
            let cycle = TimerCycle(sessionsBeforeLongBreak: 2, longBreakMinutes: 15, autoStart: false)
            model.configureCycle(cycle)
            let t0 = Date(timeIntervalSince1970: 400_000)

            // Focus 1 -> short break ready (5 min)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: t0)
            _ = model.advance(to: t0.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
            model.acknowledgeCompletion(id: try #require(model.pendingCompletion).id)
            #expect(model.state == .breakReady)
            #expect(model.intervalProgress(breakMinutes: 20, now: t0.addingTimeInterval(60)) == 1)

            // Start 5 min short break, run 1 min (4/5 = 0.8), relaunch with modified break preference (15 min)
            let shortStart = t0.addingTimeInterval(60)
            model.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: shortStart)
            let shortCheck = shortStart.addingTimeInterval(60)
            let restoredShort = TimerSessionModel(defaults: defaults, now: shortCheck)
            #expect(restoredShort.remainingSeconds == 240)
            #expect(abs(restoredShort.intervalProgress(breakMinutes: 15, now: shortCheck) - 0.8) < 0.001)

            _ = restoredShort.advance(to: shortStart.addingTimeInterval(300), focusMinutes: 1, breakMinutes: 5)
            #expect(restoredShort.state == .ready)

            // Focus 2 -> long break ready (15 min = 900s)
            let focus2Start = shortStart.addingTimeInterval(300)
            restoredShort.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: focus2Start)
            _ = restoredShort.advance(to: focus2Start.addingTimeInterval(60), focusMinutes: 1, breakMinutes: 5)
            restoredShort.acknowledgeCompletion(id: try #require(restoredShort.pendingCompletion).id)
            #expect(restoredShort.completedFocusCount == 0)

            let longStart = focus2Start.addingTimeInterval(60)
            restoredShort.startOrPause(focusMinutes: 1, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: longStart)
            let longCheck = longStart.addingTimeInterval(180) // 3 min into 15 min break -> 12/15 = 0.8
            let restoredLong = TimerSessionModel(defaults: defaults, now: longCheck)
            #expect(restoredLong.remainingSeconds == 720)
            #expect(abs(restoredLong.intervalProgress(breakMinutes: 5, now: longCheck) - 0.8) < 0.001)
            #expect(abs(restoredLong.intervalProgress(breakMinutes: 30, now: longCheck) - 0.8) < 0.001)

            restoredLong.reset(focusMinutes: 25, breakMinutes: 5)
            #expect(restoredLong.currentBreakTotalSeconds == nil)
        }
    }

    @Test func restoresBreakSnapshotsAcrossFormatsOneThroughFour() throws {
        try withModel { _, defaults in
            let now = Date(timeIntervalSince1970: 500_000)
            let deadlineInterval = now.addingTimeInterval(180).timeIntervalSinceReferenceDate

            // Format 1 (no formatVersion key) paused break
            let v1: [String: Any] = ["state": "breakPaused", "remainingSeconds": 180]
            defaults.set(try JSONSerialization.data(withJSONObject: v1), forKey: "pomodoro.activeTimer.v1")
            let restoredV1 = TimerSessionModel(defaults: defaults, now: now)
            #expect(restoredV1.recoveryMessage == nil)
            #expect(restoredV1.state == .breakPaused)
            #expect(restoredV1.remainingSeconds == 180)
            #expect(abs(restoredV1.intervalProgress(breakMinutes: 5, now: now) - 0.6) < 0.001)

            // Formats 2, 3, and legacy 4 (without breakTotalSeconds) running break
            for version in [2, 3, 4] {
                let payload: [String: Any] = [
                    "formatVersion": version,
                    "state": "takingBreak",
                    "remainingSeconds": 180,
                    "deadline": deadlineInterval
                ]
                defaults.set(try JSONSerialization.data(withJSONObject: payload), forKey: "pomodoro.activeTimer.v1")
                let restored = TimerSessionModel(defaults: defaults, now: now)
                #expect(restored.recoveryMessage == nil)
                #expect(restored.state == .takingBreak)
                #expect(restored.remainingSeconds == 180)
                #expect(restored.currentBreakTotalSeconds == nil)
                #expect(abs(restored.intervalProgress(breakMinutes: 5, now: now) - 0.6) < 0.001)
            }
        }
    }
}
