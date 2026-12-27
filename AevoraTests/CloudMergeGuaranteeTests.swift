#if !SWIFT_PACKAGE
import Foundation
import Testing
@testable import Aevora

struct CloudMergeGuaranteeTests {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let id = UUID()

    private func archive(_ sessions: [LocalBackup.Session] = [],
                         organization: [LocalBackup.Organization] = []) -> LocalBackup {
        LocalBackup(sessions: sessions, tasks: [], projects: [], organization: organization,
                    preferences: .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                       dailyGoalMinutes: 0, autoStartBreak: false,
                                       autoStartFocus: false, immersionAutomatically: false))
    }
    private func session(_ title: String) -> LocalBackup.Session {
        .init(id: id, title: title, startedAt: start, minutes: 25)
    }

    @Test func absenceOnOneSideNeverDeletes() throws {
        let both = archive([session("Brief")])
        let merged = try CloudMerge.merge(local: both, remote: archive(), baseline: both)
        #expect(merged.archive.sessions.map(\.id) == [id])
    }

    @Test func oneSidedEditWinsWithoutConflict() throws {
        let base = archive([session("Brief")])
        let merged = try CloudMerge.merge(local: base, remote: archive([session("Brief v2")]), baseline: base)
        #expect(merged.archive.sessions.first?.title == "Brief v2")
        #expect(merged.conflicts.isEmpty)
    }

    @Test func sameFieldEditedTwiceReportsBothValues() throws {
        let merged = try CloudMerge.merge(local: archive([session("Mac")]), remote: archive([session("iPhone")]),
                                          baseline: archive([session("Brief")]))
        #expect(merged.conflicts.count == 1)
        #expect(merged.conflictDetails.first?.localSummary.contains("Mac") == true)
        #expect(merged.conflictDetails.first?.remoteSummary.contains("iPhone") == true)
    }

    @Test func trashOnOneDeviceAndRenameOnTheOtherBothSurvive() throws {
        let trashed = LocalBackup.Organization(sessionID: id, taskID: nil, projectID: nil,
                                               projectName: "", deletedAt: start)
        let base = archive([session("Brief")])
        let merged = try CloudMerge.merge(local: archive([session("Brief")], organization: [trashed]),
                                          remote: archive([session("Brief v2")]), baseline: base)
        #expect(merged.archive.sessions.first?.title == "Brief v2")
        #expect(merged.archive.organization.first?.deletedAt == start)
        #expect(merged.conflicts.isEmpty)
    }

    private func twoConflicts() -> (local: LocalBackup, remote: LocalBackup, base: LocalBackup, ids: [UUID]) {
        let ids = [UUID(), UUID()].sorted(by: UUID.isOrderedBefore)
        func make(_ title: String) -> LocalBackup {
            archive(ids.map { .init(id: $0, title: title, startedAt: start, minutes: 25) })
        }
        return (make("local"), make("cloud"), make("base"), ids)
    }

    @Test func eachConflictTakesItsOwnChoice() throws {
        let data = twoConflicts()
        let pending = try CloudMerge.merge(local: data.local, remote: data.remote, baseline: data.base)
        let keys = pending.conflictDetails.map(\.id)
        let merged = try CloudMerge.merge(local: data.local, remote: data.remote, baseline: data.base,
                                          choices: [keys[0]: false, keys[1]: true])
        #expect(merged.archive.sessions.map(\.title) == ["local", "cloud"])
        #expect(merged.conflicts.isEmpty)
    }

    @Test func unchosenConflictStaysListed() throws {
        let data = twoConflicts()
        let pending = try CloudMerge.merge(local: data.local, remote: data.remote, baseline: data.base)
        let merged = try CloudMerge.merge(local: data.local, remote: data.remote, baseline: data.base,
                                          choices: [pending.conflictDetails[0].id: true])
        #expect(merged.conflicts.count == 1)
        #expect(merged.conflictDetails.map(\.id) == [pending.conflictDetails[1].id])
    }

    @Test func mergingTwiceAddsNothing() throws {
        let base = archive([session("Brief")])
        let once = try CloudMerge.merge(local: base, remote: base, baseline: nil).archive
        let twice = try CloudMerge.merge(local: once, remote: base, baseline: once).archive
        #expect(twice.sessions.count == 1)
    }
}
#endif
