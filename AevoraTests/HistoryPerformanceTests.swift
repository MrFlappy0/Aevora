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
        guard ProcessInfo.processInfo.environment["POMODORO_BENCHMARK"] == "1" else { return }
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
            let filtered = sessions.filter { $0.title.localizedStandardContains("Tâche 2") }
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
}
