import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

struct SharedFocusProtocolTests {
    private let start = Date(timeIntervalSince1970: 100_000)

    private func state(minutes: Int = 20) throws -> SharedFocusState {
        try .start(originID: UUID(), device: "iPhone", title: "Work", minutes: minutes,
                   commandID: UUID(), serverNow: start)
    }
    private func command(_ action: SharedFocusCommand.Action, _ state: SharedFocusState,
                         id: UUID = UUID()) -> SharedFocusCommand {
        .init(id: id, sessionID: state.id, expectedRevision: state.revision, action: action)
    }

    @Test func pauseReplayResumeAndAdjustmentsNeverCountSuspension() throws {
        let initial = try state()
        let pause = command(.pause, initial)
        let paused = try initial.applying(pause, serverNow: start.addingTimeInterval(120))
        #expect(paused.accumulatedSeconds == 120)
        #expect(paused.remainingSeconds == 1080)
        #expect(try paused.applying(pause, serverNow: start.addingTimeInterval(3600)) == paused)
        let resumed = try paused.applying(command(.resume, paused), serverNow: start.addingTimeInterval(3600))
        let shortened = try resumed.applying(command(.removeFive, resumed), serverNow: start.addingTimeInterval(3660))
        #expect(shortened.remainingSeconds == 720)
        #expect(shortened.focusedSeconds(at: start.addingTimeInterval(3660)) == 180)
        let finished = try shortened.applying(command(.finish, shortened), serverNow: start.addingTimeInterval(3700))
        #expect(finished.completionMinutes == 4)
        #expect(finished.accumulatedSeconds == 220)
        #expect(finished.id == initial.id)
        #expect(try SharedFocusState.decode(JSONEncoder().encode(finished)) == finished)
    }

    @Test func concurrentStaleAndForeignCommandsCannotModifyWinningRevision() throws {
        let initial = try state()
        let pause = command(.pause, initial), add = command(.addFive, initial)
        let winner = try initial.applying(pause, serverNow: start.addingTimeInterval(10))
        #expect(throws: SharedFocusError.conflict) {
            try winner.applying(add, serverNow: start.addingTimeInterval(11))
        }
        let other = try state()
        #expect(throws: SharedFocusError.staleSession) {
            try other.applying(pause, serverNow: start.addingTimeInterval(11))
        }
        #expect(winner.revision == initial.revision + 1)
        #expect(winner.phase == .paused)
    }

    @Test func detailUpdatesAreRevisionCheckedAndIdempotent() throws {
        let initial = try state()
        var detail = WorkspaceArchive.Detail(id: initial.id)
        detail.notes = "Private note"
        detail.activityName = "Reading"
        let update = SharedFocusCommand(id: UUID(), sessionID: initial.id,
                                        expectedRevision: initial.revision, action: .updateDetail, detail: detail)
        let updated = try initial.applying(update, serverNow: start.addingTimeInterval(10))
        #expect(updated.detail?.notes == "Private note")
        #expect(updated.detail?.activityName == "Reading")
        #expect(updated.deadline == initial.deadline)
        #expect(try updated.applying(update, serverNow: start.addingTimeInterval(11)) == updated)
        #expect(throws: SharedFocusError.conflict) {
            try updated.applying(command(.pause, initial), serverNow: start.addingTimeInterval(11))
        }
        detail.notes = String(repeating: "a", count: 32_769)
        let invalid = SharedFocusCommand(id: UUID(), sessionID: updated.id,
                                         expectedRevision: updated.revision, action: .updateDetail, detail: detail)
        #expect(throws: SharedFocusError.invalid) {
            try updated.applying(invalid, serverNow: start.addingTimeInterval(12))
        }
    }

    @Test func boundsCannotCompleteAccidentallyOrReviveExpiredSession() throws {
        let initial = try state(minutes: 10)
        #expect(throws: SharedFocusError.notApplicable) {
            try initial.applying(command(.removeFive, initial), serverNow: start.addingTimeInterval(300))
        }
        let expired = try initial.applying(command(.addFive, initial), serverNow: start.addingTimeInterval(601))
        #expect(expired.phase == .completed)
        #expect(expired.completionMinutes == 10)
        #expect(expired.completedAt == initial.deadline)
        #expect(throws: SharedFocusError.staleCommand) {
            try expired.applying(command(.resume, expired), serverNow: start.addingTimeInterval(602))
        }
        let full = try state(minutes: 180)
        #expect(throws: SharedFocusError.notApplicable) {
            try full.applying(command(.addFive, full), serverNow: start)
        }
    }

    @Test func abandonHasNoHistoryAndMalformedOrOldClockStateIsRejected() throws {
        let initial = try state()
        let abandoned = try initial.applying(command(.abandon, initial), serverNow: start.addingTimeInterval(61))
        #expect(abandoned.completionMinutes == nil)
        #expect(throws: SharedFocusError.staleCommand) {
            try initial.applying(command(.pause, initial), serverNow: start.addingTimeInterval(-1))
        }
        var invalid = initial
        invalid.deadline = Date(timeIntervalSince1970: 1e30)
        #expect(throws: SharedFocusError.invalid) { try SharedFocusState.decode(JSONEncoder().encode(invalid)) }
    }
    @Test func capturedPlanCountsKeptFocusAndNeverRecordsBreaks() throws {
        var plan = SharedFocusPlan(focusMinutes: 25, breakMinutes: 5, longBreakMinutes: 15,
                                  sessionsBeforeLongBreak: 2, cyclesEnabled: true,
                                  autoStartBreak: false, autoStartFocus: true)
        plan.progress = 1
        let focus = try SharedFocusState.start(originID: UUID(), device: "Mac", title: "Work", minutes: 25,
            commandID: UUID(), serverNow: start, plan: plan)
        let completed = try focus.applying(command(.finish, focus), serverNow: start.addingTimeInterval(61))
        let next = try #require(completed.plan?.successor())
        #expect(next.isBreak && next.progress == 0 && next.duration == 15)
        let rest = try SharedFocusState.start(originID: UUID(), device: "Mac", title: "Work", minutes: next.duration,
            commandID: UUID(), serverNow: start.addingTimeInterval(61), plan: next, prepared: true)
        #expect(rest.phase == .prepared && rest.deadline == nil)
        let running = try rest.applying(command(.resume, rest), serverNow: start.addingTimeInterval(600))
        #expect(running.startedAt == start.addingTimeInterval(600))
        let ended = try running.applying(command(.reconcile, running), serverNow: start.addingTimeInterval(1500))
        #expect(ended.completionMinutes == nil)
        #expect(ended.plan?.successor()?.isBreak == false)
        let skipped = try rest.applying(command(.prepareFocus, rest), serverNow: start.addingTimeInterval(600))
        #expect(skipped.plan?.successor() == nil)
        #expect(skipped.plan?.progress == 0)
    }

    @Test func recommendationCountsCompletionOnceAndDefersAcrossDevices() throws {
        let plan = SharedFocusPlan(focusMinutes: 45, breakMinutes: 5, longBreakMinutes: 15,
                                   sessionsBeforeLongBreak: 4, cyclesEnabled: false,
                                   autoStartBreak: false, autoStartFocus: false)
        let first = try SharedFocusState.start(originID: UUID(), device: "iPhone", title: "Work", minutes: 45,
                                               commandID: UUID(), serverNow: start, plan: plan)
        let firstEnd = start.addingTimeInterval(45 * 60)
        let finish = command(.reconcile, first)
        let saved = try first.applying(finish, serverNow: firstEnd)
        #expect(saved.recommendationMinutes == 45)
        #expect(try saved.applying(finish, serverNow: firstEnd) == saved)
        let second = try SharedFocusState.start(originID: UUID(), device: "Mac", title: "Work", minutes: 45,
                                                commandID: UUID(), serverNow: firstEnd, plan: plan, previous: saved)
        let due = firstEnd.addingTimeInterval(45 * 60)
        let completed = try second.applying(command(.reconcile, second), serverNow: due)
        let restPlan = try #require(completed.plan?.successor())
        let rest = try SharedFocusState.start(originID: UUID(), device: "iPad", title: "Work", minutes: 5,
                                              commandID: UUID(), serverNow: due, plan: restPlan,
                                              prepared: true, previous: completed)
        #expect(rest.recommendsBreak(at: due))
        let deferCommand = command(.deferRecommendation, rest)
        let deferred = try rest.applying(deferCommand, serverNow: due)
        let restored = try SharedFocusState.decode(JSONEncoder().encode(deferred))
        #expect(!restored.recommendsBreak(at: due.addingTimeInterval(899)))
        #expect(try restored.applying(deferCommand, serverNow: due.addingTimeInterval(30)) == restored)
        let later = due.addingTimeInterval(900)
        #expect(restored.recommendsBreak(at: later))
        #expect(throws: SharedFocusError.conflict) {
            try restored.applying(command(.recommendedBreak10, rest), serverNow: later)
        }
        let chosen = try restored.applying(command(.recommendedBreak15, restored), serverNow: later)
        #expect(chosen.phase == .focusing && chosen.isBreak)
        #expect(chosen.remainingSeconds == 900 && chosen.recommendationMinutes == 0)
        #expect(chosen.recommendationDeferredUntil == nil && chosen.completionMinutes == nil)
        let skipped = try restored.applying(command(.prepareFocus, restored), serverNow: due.addingTimeInterval(60))
        let readyChoice = command(.recommendedBreak10, skipped)
        let readyBreak = try skipped.applying(readyChoice, serverNow: later)
        #expect(readyBreak.id == readyChoice.id && readyBreak.id != skipped.id)
        #expect(readyBreak.remainingSeconds == 600 && readyBreak.completionMinutes == nil)
    }
}
