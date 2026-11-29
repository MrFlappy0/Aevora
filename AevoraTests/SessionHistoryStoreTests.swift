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
struct SessionHistoryStoreTests {
    enum SaveError: Error { case failed }

    @Test func failedSaveCanBeRetriedWithoutDuplicates() throws {
        let container = try ModelContainer(for: PomodoroSession.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let context = ModelContext(container)
        let now = Date(timeIntervalSince1970: 100_000)
        let completed = CompletedFocusInterval(
            id: UUID(), startedAt: now, completedAt: now.addingTimeInterval(60),
            durationMinutes: 1, calendarEventIdentifier: nil, title: "Focus"
        )
        #expect(throws: SaveError.self) {
            try SessionHistoryStore.saveIfNeeded(completed, in: context) { _ in throw SaveError.failed }
        }
        #expect(try context.fetch(FetchDescriptor<PomodoroSession>()).isEmpty)
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        #expect(try context.fetch(FetchDescriptor<PomodoroSession>()).count == 1)
    }

    @Test func savesOnlyOneSessionForRepeatedCompletion() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: PomodoroSession.self, configurations: configuration)
        let context = ModelContext(container)
        let start = Date(timeIntervalSince1970: 100_000)
        let completed = CompletedFocusInterval(
            id: UUID(), startedAt: start, completedAt: start.addingTimeInterval(1500),
            durationMinutes: 25, calendarEventIdentifier: nil, title: "Focus"
        )
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        try SessionHistoryStore.saveIfNeeded(completed, in: context)
        let sessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        #expect(sessions.count == 1)
        #expect(sessions.first?.sessionID == completed.id)
        #expect(sessions.first?.durationMinutes == 25)
        #expect(sessions.first?.title == "Focus")
    }
}
