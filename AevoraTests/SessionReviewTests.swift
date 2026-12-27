import Foundation
import Testing
@testable import Aevora

@MainActor struct SessionReviewTests {
    @Test func olderDetailsStillDecodeAndNewAnswersRoundTrip() throws {
        var detail = WorkspaceArchive.Detail(id: UUID())
        let old = try JSONEncoder().encode(detail)
        #expect(try JSONDecoder().decode(WorkspaceArchive.Detail.self, from: old).interruptions == nil)
        detail.interruptions = 2
        detail.focusRating = 3
        detail.finished = false
        detail.resumeNote = "Reprendre au chapitre 2"
        let decoded = try JSONDecoder().decode(WorkspaceArchive.Detail.self, from: JSONEncoder().encode(detail))
        #expect(decoded == detail)
    }

    @Test func outOfRangeAnswersAreRejected() {
        var detail = WorkspaceArchive.Detail(id: UUID())
        detail.focusRating = 9
        let archive = WorkspaceArchive(details: [detail])
        #expect(throws: (any Error).self) { try archive.validate(sessionIDs: [detail.id]) }
    }

    @Test func plusNeverLocksWhatCannotBeBought() {
        #expect(!PlusStore.isLocked(purchased: false, grandfathered: false, sellable: false))
        #expect(!PlusStore.isLocked(purchased: false, grandfathered: true, sellable: true))
        #expect(!PlusStore.isLocked(purchased: true, grandfathered: false, sellable: true))
        #expect(PlusStore.isLocked(purchased: false, grandfathered: false, sellable: true))
    }

    @Test func typicalDayNeedsThreeWorkedDays() throws {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: .now)
        let sessions = try (1...3).map { offset in
            PomodoroSession(title: "A", startedAt: try #require(calendar.date(byAdding: .day, value: -offset, to: today)),
                            durationMinutes: offset * 30)
        }
        #expect(DayCapacity.typicalMinutes(before: today, sessions: Array(sessions.prefix(2)), calendar: calendar) == nil)
        #expect(DayCapacity.typicalMinutes(before: today, sessions: sessions, calendar: calendar) == 60)
        #expect(DayCapacity.isHeavy(planned: 80, typical: 60))
        #expect(!DayCapacity.isHeavy(planned: 70, typical: 60))
    }
}
