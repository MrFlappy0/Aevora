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
}
