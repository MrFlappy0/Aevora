import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite @MainActor
struct HistoryPerformanceTests {
    @Test func measureLargeHistoryWhenRequested() throws {
        guard ProcessInfo.processInfo.environment["POMODORO_BENCHMARK"] == "1" else {
            print("HISTORY_BENCHMARK_SKIPPED variable=POMODORO_BENCHMARK expected=1")
            return
        }
        let now = Date(timeIntervalSince1970: 1_795_950_000)
        let calendar = Calendar(identifier: .gregorian)
        let sessions = (0..<50_000).map { index in
            PomodoroSession(title: "Tâche \(index % 50)", startedAt: now.addingTimeInterval(-Double(index) * 1800),
                            durationMinutes: 25, sessionID: UUID())
        }
        let metadata = sessions.compactMap { session in
            session.sessionID.map { SessionOrganization(sessionID: $0, projectName: "Sans projet") }
        }
        let clock = ContinuousClock()
        var durations: [Double] = []
        var rows = 0
        for _ in 0..<7 {
            let start = clock.now
            _ = HistorySummary(sessions: sessions, date: now, calendar: calendar)
            _ = HistoryDaySummary.days(sessions: sessions, interval: HistoryPeriod.month.dateInterval(now: now, calendar: calendar), calendar: calendar)
            _ = HistoryComparison(sessions: sessions, period: .month, now: now, calendar: calendar)
            _ = HistoryProjectSummary.summaries(sessions: sessions, organization: metadata)
            let filtered = HistorySearch.filter(sessions, query: "Tâche 2")
            rows = filtered.count
            let components = start.duration(to: clock.now).components
            durations.append(Double(components.seconds) * 1000 + Double(components.attoseconds) / 1e15)
        }
        let start = clock.now
        let csv = HistoryExport.csv(sessions: sessions)
        let csvTime = start.duration(to: clock.now).components
        print("HISTORY_BASELINE records=50000 iterations=7 median_ms=\(durations.sorted()[3]) min_ms=\(durations.min() ?? 0) max_ms=\(durations.max() ?? 0) search_matches=\(rows) csv_ms=\(Double(csvTime.seconds) * 1000 + Double(csvTime.attoseconds) / 1e15) csv_bytes=\(csv.utf8.count)")
        #expect(rows == 11_000)
        #expect(csv.components(separatedBy: "\r\n").count == 50_001)
    }

    @Test func measurePhase09ScalabilityAndBackupWhenRequested() throws {
        guard ProcessInfo.processInfo.environment["AEVORA_PHASE09_BENCHMARK"] == "1" else {
            print("HISTORY_BENCHMARK_SKIPPED variable=AEVORA_PHASE09_BENCHMARK expected=1")
            return
        }
        let now = Date(timeIntervalSince1970: 1_795_950_000)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let clock = ContinuousClock()
        func ms(_ start: ContinuousClock.Instant) -> Double {
            let d = start.duration(to: clock.now).components
            return Double(d.seconds) * 1000 + Double(d.attoseconds) / 1e15
        }

        for count in [0, 1_000, 10_000, 50_000, 100_000] {
            let projectIDs = (0..<5).map { _ in UUID() }
            let taskIDs = (0..<20).map { _ in UUID() }
            let sessions = (0..<count).map { index in
                PomodoroSession(
                    title: "Tâche \(index % 50)",
                    startedAt: now.addingTimeInterval(-Double(index) * 1800),
                    durationMinutes: 25,
                    sessionID: UUID()
                )
            }
            let tasks = taskIDs.enumerated().map { idx, id in
                FocusTask(id: id, title: "Tâche \(idx)", projectID: projectIDs[idx % projectIDs.count], estimatedSessions: 4, position: idx)
            }
            let organization: [SessionOrganization] = sessions.enumerated().compactMap { idx, session in
                guard let sid = session.sessionID else { return nil }
                return SessionOrganization(
                    sessionID: sid,
                    taskID: taskIDs[idx % taskIDs.count],
                    projectID: projectIDs[idx % projectIDs.count],
                    projectName: "Projet \(idx % 5)"
                )
            }

            var aggSamples: [Double] = []
            var csvSamples: [Double] = []
            var csvBytes = 0
            let iterations = count == 100_000 ? 3 : (count == 50_000 ? 7 : 5)
            for _ in 0..<iterations {
                let s0 = clock.now
                let interval = HistoryPeriod.month.dateInterval(now: now, calendar: calendar)
                _ = HistorySummary(sessions: sessions, date: now, calendar: calendar)
                let matching = HistorySearch.filter(sessions, query: "Tâche 2")
                _ = HistoryDaySummary.days(sessions: matching, interval: interval, calendar: calendar)
                _ = HistoryComparison(sessions: matching, period: .month, now: now, calendar: calendar, customInterval: interval)
                _ = HistoryProjectSummary.summaries(sessions: matching, organization: organization)
                _ = HistoryAverageSummary(sessions: matching, interval: interval, calendar: calendar)
                _ = HistoryWeekdaySummary.breakdown(sessions: matching, calendar: calendar)
                _ = HistoryHourSummary.breakdown(sessions: matching, calendar: calendar)
                _ = HistoryTaskEstimateSummary.summaries(sessions: matching, organization: organization, tasks: tasks)
                _ = HistoryWeeklyGoalSummary(sessions: sessions, weeklyGoalMinutes: 600, restWeekdays: [1, 7], now: now, calendar: calendar)
                _ = HistoryHeatmap.year(sessions: matching, referenceDate: now, calendar: calendar)
                aggSamples.append(ms(s0))

                let c0 = clock.now
                let csv = HistoryExport.csv(records: HistoryExport.records(sessions: sessions, organization: organization))
                csvBytes = csv.utf8.count
                csvSamples.append(ms(c0))
            }
            let aggMed = aggSamples.sorted()[aggSamples.count / 2]
            let csvMed = csvSamples.sorted()[csvSamples.count / 2]
            print("PHASE09_HISTORY count=\(count) agg_median_ms=\(aggMed) csv_median_ms=\(csvMed) csv_bytes=\(csvBytes)")
        }

        // Backup + CloudMerge benchmark at 100k sessions to inspect archive headroom.
        let backupCount = 100_000
        let projIDs = (0..<5).map { _ in UUID() }
        let projects = projIDs.enumerated().map { LocalBackup.Project(id: $0.element, name: "Projet \($0.offset)") }
        let taskIDs = (0..<20).map { _ in UUID() }
        let tasks = taskIDs.enumerated().map {
            LocalBackup.TaskRecord(id: $0.element, title: "Tâche \($0.offset)", projectID: projIDs[$0.offset % 5], estimatedSessions: 4, position: $0.offset, completedAt: nil)
        }
        let bSessions = (0..<backupCount).map { i in
            LocalBackup.Session(id: UUID(), title: "Focus \(i % 50)", startedAt: now.addingTimeInterval(-Double(i) * 1800), minutes: 25)
        }
        let bOrgs = bSessions.enumerated().map { idx, s in
            LocalBackup.Organization(sessionID: s.id, taskID: taskIDs[idx % 20], projectID: projIDs[idx % 5], projectName: "Projet \(idx % 5)", deletedAt: nil)
        }
        let prefs = LocalBackup.Preferences(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0, dailyGoalMinutes: 0, autoStartBreak: false, autoStartFocus: false, immersionAutomatically: false)
        let halfBackup = LocalBackup(sessions: Array(bSessions.prefix(50_000)), tasks: tasks, projects: projects,
            organization: Array(bOrgs.prefix(50_000)), preferences: prefs)
        let halfPrettyBytes = try halfBackup.encoded().count
        let halfCompactBytes = try halfBackup.encodedCloudArchive().count
        print("PHASE09_BACKUP count=50000 pretty_bytes=\(halfPrettyBytes) compact_bytes=\(halfCompactBytes)")
        let backup = LocalBackup(sessions: bSessions, tasks: tasks, projects: projects, organization: bOrgs, preferences: prefs)
        var remote = backup
        remote.sessions[0].title = "Modified remote"

        var encSamples: [Double] = []
        var compactEncSamples: [Double] = []
        var decSamples: [Double] = []
        var mergeSamples: [Double] = []
        var payloadBytes = 0
        var compactPayloadBytes = 0
        for _ in 0..<3 {
            let tEnc = clock.now
            try backup.validate()
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(backup)
            payloadBytes = data.count
            encSamples.append(ms(tEnc))

            let tCompact = clock.now
            try backup.validate()
            let compactEncoder = JSONEncoder()
            compactEncoder.outputFormatting = [.sortedKeys]
            compactPayloadBytes = try compactEncoder.encode(backup).count
            compactEncSamples.append(ms(tCompact))

            let tDec = clock.now
            if data.count <= 20_000_000 {
                _ = try LocalBackup.decode(data)
                decSamples.append(ms(tDec))
            }

            let tMerge = clock.now
            _ = try CloudMerge.merge(local: backup, remote: remote, baseline: backup, preferRemote: true)
            mergeSamples.append(ms(tMerge))
        }
        let decodeMedian = decSamples.isEmpty ? "skipped-over-limit" : String(decSamples.sorted()[decSamples.count / 2])
        print("PHASE09_BACKUP count=\(backupCount) pretty_bytes=\(payloadBytes) compact_bytes=\(compactPayloadBytes) max_archive_bytes=20000000 compact_exceeds_limit=\(compactPayloadBytes > 20_000_000) enc_median_ms=\(encSamples.sorted()[1]) compact_enc_median_ms=\(compactEncSamples.sorted()[1]) dec_median_ms=\(decodeMedian) merge_median_ms=\(mergeSamples.sorted()[1])")
    }
}
