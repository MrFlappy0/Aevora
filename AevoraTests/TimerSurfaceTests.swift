import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct TimerSurfaceTests {
    @Test func pausedSnapshotSurvivesCodingWithoutCountingDown() throws {
        let paused = TimerSurfaceSnapshot(
            intervalID: UUID().uuidString, state: "focusPaused", deadline: nil,
            remainingSeconds: 1020, title: "", updatedAt: Date(timeIntervalSince1970: 100_000)
        )
        let restored = try JSONDecoder().decode(TimerSurfaceSnapshot.self, from: JSONEncoder().encode(paused))
        #expect(restored == paused)
        #expect(restored.isActive)
        #expect(!restored.isRunning)
        #expect(!restored.isExpired)
        #expect(restored.remainingSeconds == 1020)
    }

    @Test func expiredAndReadyBreakAreNotPresentedAsRunningFocus() {
        let expired = TimerSurfaceSnapshot(
            intervalID: "test", state: "focusing", deadline: Date(timeIntervalSince1970: 0),
            remainingSeconds: 10, title: "", updatedAt: .now
        )
        #expect(expired.isExpired)
        #expect(expired.label == String(localized: "Intervalle terminé"))
        let readyBreak = TimerSurfaceSnapshot(
            intervalID: "break", state: "breakReady", deadline: nil,
            remainingSeconds: 300, title: "", updatedAt: .now
        )
        #expect(readyBreak.isBreak)
        #expect(!readyBreak.isActive)
        #expect(readyBreak.label == String(localized: "Prêt pour une pause"))
    }

    @Test func displayTicksDoNotPublishTransitions() throws {
        let name = "PomodoroSurfaceTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let model = TimerSessionModel(defaults: defaults)
        var transitions = 0
        model.onTransition = { transitions += 1 }
        let start = Date(timeIntervalSince1970: 100_000)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start)
        let afterStart = transitions
        for second in 1...10 {
            _ = model.advance(to: start.addingTimeInterval(Double(second)), focusMinutes: 25, breakMinutes: 5)
        }
        #expect(transitions == afterStart)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(10))
        #expect(transitions > afterStart)
        #expect(model.remainingSeconds == 1490)
    }

    @Test func pendingSaveAndBreakIdentityHelpersAreConsistent() throws {
        let suiteName = "TimerSurfaceIdentityTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let pending = TimerSurfaceSnapshot(
            intervalID: UUID().uuidString,
            state: "pendingSave",
            deadline: nil,
            remainingSeconds: 0,
            title: "",
            updatedAt: .now
        )
        #expect(pending.isPendingSave)
        #expect(!pending.isActive)
        #expect(!pending.isRunning)
        #expect(pending.label == String(localized: "Enregistrement en attente"))

        let breakID1 = TimerSurfaceSnapshot.resolvedBreakIntervalID(
            isActiveBreak: true,
            hasPendingCompletion: false,
            in: defaults
        )
        let parsedBreakID = try #require(UUID(uuidString: breakID1))
        let breakID2 = TimerSurfaceSnapshot.resolvedBreakIntervalID(
            isActiveBreak: true,
            hasPendingCompletion: false,
            in: defaults
        )
        #expect(breakID2 == breakID1)
        #expect(TimerSurfaceSnapshot.currentBreakIntervalID(in: defaults) == parsedBreakID)

        let clearedWhenPending = TimerSurfaceSnapshot.resolvedBreakIntervalID(
            isActiveBreak: true,
            hasPendingCompletion: true,
            in: defaults
        )
        #expect(clearedWhenPending == "break")
        #expect(TimerSurfaceSnapshot.currentBreakIntervalID(in: defaults) == nil)
    }

    #if !SWIFT_PACKAGE
    @Test func timerSurfacesSnapshotMapsPendingSaveAndBreakTransitions() throws {
        let suiteName = "TimerSurfacesSnapshotTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let start = Date(timeIntervalSince1970: 1_750_000_000)
        let model = TimerSessionModel(defaults: defaults, now: start)
        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "Architecture", calendarIdentifier: "", now: start)
        let focusID = try #require(model.sessionID)
        defaults.set(false, forKey: "surfaceTaskTitleEnabled")

        let hiddenTitleSnapshot = TimerSurfaces.snapshot(for: model, defaults: defaults, now: start.addingTimeInterval(5))
        #expect(hiddenTitleSnapshot.intervalID == focusID.uuidString)
        #expect(hiddenTitleSnapshot.state == TimerState.focusing.rawValue)
        #expect(hiddenTitleSnapshot.title.isEmpty)

        defaults.set(true, forKey: "surfaceTaskTitleEnabled")
        let visibleTitleSnapshot = TimerSurfaces.snapshot(for: model, defaults: defaults, now: start.addingTimeInterval(5))
        #expect(visibleTitleSnapshot.title == "Architecture")

        // Pending completion must map to pendingSave with nil deadline and cleared break ID.
        _ = model.finishFocusEarly(at: start.addingTimeInterval(120), breakMinutes: 5)
        let pending = try #require(model.pendingCompletion)
        let pendingSnapshot = TimerSurfaces.snapshot(for: model, defaults: defaults, now: start.addingTimeInterval(120))
        #expect(pendingSnapshot.isPendingSave)
        #expect(pendingSnapshot.intervalID == pending.id.uuidString)
        #expect(pendingSnapshot.deadline == nil)
        #expect(!pendingSnapshot.isActive)

        // Transitioning into an active break produces a stable non-"break" UUID preserved across pause/resume.
        _ = model.acknowledgeCompletion(id: pending.id)
        _ = model.startRecommendedBreak(minutes: 5, now: start.addingTimeInterval(125))
        let breakRunning = TimerSurfaces.snapshot(for: model, defaults: defaults, now: start.addingTimeInterval(126))
        let breakUUID = try #require(UUID(uuidString: breakRunning.intervalID))
        #expect(breakRunning.state == TimerState.takingBreak.rawValue)

        model.startOrPause(focusMinutes: 25, breakMinutes: 5, taskTitle: "", calendarIdentifier: "", now: start.addingTimeInterval(130))
        let breakPaused = TimerSurfaces.snapshot(for: model, defaults: defaults, now: start.addingTimeInterval(130))
        #expect(breakPaused.state == TimerState.breakPaused.rawValue)
        #expect(breakPaused.intervalID == breakUUID.uuidString)

        _ = model.reset(focusMinutes: 25, breakMinutes: 5)
        _ = TimerSurfaces.snapshot(for: model, defaults: defaults, now: start.addingTimeInterval(135))
        #expect(TimerSurfaceSnapshot.currentBreakIntervalID(in: defaults) == nil)
    }
    #endif
}
