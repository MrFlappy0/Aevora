#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

struct PlanSyncTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func blocksFromBothDevicesAreKeptAndARemovalWins() {
        var shared = PlanBlock(start: start, minutes: 25, title: "Brief", updatedAt: start)
        let other = PlanBlock(start: start.addingTimeInterval(3600), minutes: 50, title: "Relecture", updatedAt: start)
        let original = shared
        shared.deletedAt = start.addingTimeInterval(60)
        shared.updatedAt = shared.deletedAt
        let merged = PlanSync.merge([shared], [original, other])
        #expect(merged.count == 2)
        #expect(merged.first?.deletedAt != nil)
        #expect(merged == PlanSync.merge([original, other], [shared]))
    }

    @Test func theLatestBudgetWinsPerProject() {
        let a = ["one": PlanBudget(hours: 10, updatedAt: start)]
        let b = ["one": PlanBudget(hours: 0, updatedAt: start.addingTimeInterval(1)),
                 "two": PlanBudget(hours: 4, updatedAt: start)]
        let merged = PlanSync.merge(a, b)
        #expect(merged["one"]?.hours == 0)
        #expect(merged["two"]?.hours == 4)
    }

    @Test func planDataNeverRaisesAConflict() throws {
        func archive(_ block: PlanBlock) throws -> LocalBackup {
            let data = try #require(PlanSync.encode([block]))
            return LocalBackup(sessions: [], tasks: [], projects: [], organization: [],
                               preferences: .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                                  dailyGoalMinutes: 0, autoStartBreak: false,
                                                  autoStartFocus: false, immersionAutomatically: false),
                               workspace: WorkspaceArchive(categories: [], activities: [], details: [], portablePreferences: [
                                PlanSync.blocksKey: try PortablePreferences.encoded(data, key: PlanSync.blocksKey)]))
        }
        let result = try CloudMerge.merge(local: archive(PlanBlock(start: start, minutes: 25, title: "A")),
                                          remote: archive(PlanBlock(start: start, minutes: 25, title: "B")), baseline: nil)
        #expect(result.conflicts.isEmpty)
        let stored = try #require(result.archive.workspace?.portablePreferences?[PlanSync.blocksKey])
        let data = try PortablePreferences.decoded(stored, key: PlanSync.blocksKey) as? Data
        #expect(PlanSync.blocks(data).count == 2)
    }
}
#endif
