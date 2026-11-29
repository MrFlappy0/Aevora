import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct HistorySummaryTests {
    @Test func comparesEqualPrefixesAcrossShortMonthAndDST() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let formatter = ISO8601DateFormatter()
        let now = try #require(formatter.date(from: "2026-03-31T12:00:00Z"))
        let marchStart = try #require(formatter.date(from: "2026-02-28T23:00:00Z"))
        let februaryStart = try #require(formatter.date(from: "2026-01-31T23:00:00Z"))
        let excluded = try #require(calendar.date(byAdding: .day, value: 28, to: marchStart))
        let sessions = [
            PomodoroSession(title: "Mars", startedAt: marchStart, durationMinutes: 25),
            PomodoroSession(title: "Février", startedAt: februaryStart, durationMinutes: 15),
            PomodoroSession(title: "Hors comparaison", startedAt: excluded, durationMinutes: 100)
        ]
        let comparison = try #require(HistoryComparison(sessions: sessions, period: .month, now: now, calendar: calendar))
        #expect(comparison.dayCount == 28)
        #expect(comparison.current.minutes == 25)
        #expect(comparison.previous.minutes == 15)
        #expect(comparison.current.count == 1)
        #expect(HistoryComparison(sessions: sessions, period: .all, now: now, calendar: calendar) == nil)
    }

    @Test func weeklyComparisonUsesLocalDaysAcrossDST() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let now = try #require(ISO8601DateFormatter().date(from: "2026-10-25T12:00:00Z"))
        let interval = try #require(HistoryPeriod.week.dateInterval(now: now, calendar: calendar))
        let previousStart = try #require(calendar.date(byAdding: .weekOfYear, value: -1, to: interval.start))
        let sessions = [
            PomodoroSession(title: "Actuelle", startedAt: interval.start, durationMinutes: 40),
            PomodoroSession(title: "Précédente", startedAt: previousStart, durationMinutes: 20),
            PomodoroSession(title: "Suivante", startedAt: interval.end, durationMinutes: 100)
        ]
        let comparison = try #require(HistoryComparison(sessions: sessions, period: .week, now: now, calendar: calendar))
        #expect(comparison.dayCount == 7)
        #expect(comparison.current.minutes == 40)
        #expect(comparison.previous.minutes == 20)
    }

    @Test func includesEverySessionTodayEvenBeyondRecentList() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let sessions = (0..<40).map { _ in
            PomodoroSession(title: "Focus", startedAt: now, durationMinutes: 5)
        } + [PomodoroSession(title: "Hier", startedAt: now.addingTimeInterval(-86_400), durationMinutes: 50)]
        let summary = HistorySummary(sessions: sessions, date: now, calendar: calendar)
        #expect(summary.count == 40)
        #expect(summary.minutes == 200)
        let empty = HistorySummary(sessions: [], date: now, calendar: calendar)
        #expect(empty.count == 0)
        #expect(empty.minutes == 0)
    }

    @Test func filtersUseCalendarPeriodsAndExcludeNextDay() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let tomorrow = try #require(calendar.dateInterval(of: .day, for: now)).end
        #expect(HistoryPeriod.today.includes(now, now: now, calendar: calendar))
        #expect(!HistoryPeriod.today.includes(tomorrow, now: now, calendar: calendar))
        #expect(HistoryPeriod.all.includes(tomorrow, now: now, calendar: calendar))
    }

    @Test func exportEscapesTitlesAndIncludesAllRows() {
        let sessions = (0..<40).map { index in
            PomodoroSession(title: index == 0 ? "=SUM(1,2)\n\"Lecture\"" : "Tâche", startedAt: Date(timeIntervalSince1970: 0), durationMinutes: 5)
        }
        let csv = HistoryExport.csv(sessions: sessions)
        #expect(csv.contains("\"'=SUM(1,2)\n\"\"Lecture\"\"\""))
        #expect(csv.components(separatedBy: "\r\n").count == 41)
        #expect(csv.contains("1970-01-01T00:00:00Z"))
    }

    @Test func exportSnapshotIsIndependentOfLaterModelChanges() async {
        let session = PomodoroSession(title: "Lecture", startedAt: Date(timeIntervalSince1970: 0), durationMinutes: 25)
        let records = HistoryExport.records(sessions: [session])
        session.title = "Modification après préparation"
        let csv = await Task.detached { HistoryExport.csv(records: records) }.value
        #expect(csv.contains("Lecture"))
        #expect(!csv.contains("Modification après préparation"))
        #expect(csv.contains("25"))
    }

    @Test func followsCalendarTimeZoneAcrossMidnight() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 7200))
        let date = Date(timeIntervalSince1970: 0)
        let session = PomodoroSession(title: "Focus", startedAt: date.addingTimeInterval(-3600), durationMinutes: 10)
        #expect(HistorySummary(sessions: [session], date: date, calendar: calendar).count == 1)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        #expect(HistorySummary(sessions: [session], date: date, calendar: calendar).count == 0)
    }

    @Test func weeklySummaryIncludesEmptyDaysAndCalendarBoundaries() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let now = try #require(ISO8601DateFormatter().date(from: "2026-10-26T12:00:00Z"))
        let today = calendar.startOfDay(for: now)
        let first = try #require(calendar.date(byAdding: .day, value: -6, to: today))
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        let sessions = [
            PomodoroSession(title: "Avant", startedAt: first.addingTimeInterval(-1), durationMinutes: 100),
            PomodoroSession(title: "Premier jour", startedAt: first, durationMinutes: 25),
            PomodoroSession(title: "Aujourd’hui", startedAt: today, durationMinutes: 45),
            PomodoroSession(title: "Même jour", startedAt: now, durationMinutes: 15),
            PomodoroSession(title: "Demain", startedAt: tomorrow, durationMinutes: 100)
        ]
        let week = HistoryDaySummary.lastSevenDays(sessions: sessions, now: now, calendar: calendar)
        #expect(week.count == 7)
        #expect(week.first?.date == first)
        #expect(week.last?.date == today)
        #expect(week.map(\.minutes) == [25, 0, 0, 0, 0, 0, 60])
        #expect(Set(week.map(\.id)).count == 7)
        #expect(week.allSatisfy { calendar.startOfDay(for: $0.date) == $0.date })
        #expect(HistoryDaySummary.lastSevenDays(sessions: [], now: now, calendar: calendar).allSatisfy { $0.minutes == 0 })
    }
    private func referenceDate(_ value: String) throws -> Date {
        try #require(ISO8601DateFormatter().date(from: value))
    }

    @Test func leapYearAndYearBoundariesKeepStartDateAttribution() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let now = try referenceDate("2024-12-31T12:00:00Z")
        let year = try #require(HistoryPeriod.year.dateInterval(now: now, calendar: calendar))
        #expect(calendar.dateComponents([.day], from: year.start, to: year.end).day == 366)
        let crossing = PomodoroSession(title: "Après minuit", startedAt: try referenceDate("2024-12-31T22:50:00Z"), durationMinutes: 30)
        let leap = PomodoroSession(title: "29 février", startedAt: try referenceDate("2024-02-29T22:50:00Z"), durationMinutes: 25)
        let sessions = [crossing, leap,
            PomodoroSession(title: "Avant", startedAt: year.start.addingTimeInterval(-1), durationMinutes: 100),
            PomodoroSession(title: "Après", startedAt: year.end, durationMinutes: 200)]
        #expect(HistorySummary(sessions: sessions, interval: year).minutes == 55)
        #expect(HistorySummary(sessions: [crossing], date: now, calendar: calendar).minutes == 30)
        #expect(HistorySummary(sessions: [crossing], date: year.end, calendar: calendar).minutes == 0)
        #expect(HistorySummary(sessions: [leap], date: try referenceDate("2024-02-29T12:00:00Z"), calendar: calendar).minutes == 25)
        #expect(HistorySummary(sessions: [leap], date: try referenceDate("2024-03-01T12:00:00Z"), calendar: calendar).minutes == 0)
        let months = HistoryDaySummary.days(sessions: sessions, interval: year, calendar: calendar, component: .month)
        #expect(months.count == 12)
        #expect(months[1].minutes == 25)
        #expect(months[11].minutes == 30)
        #expect(months.reduce(0) { $0 + $1.minutes } == 55)
        #expect(HistoryDaySummary.days(sessions: sessions, interval: year, calendar: calendar).count == 366)
    }

    @Test(arguments: [2024, 2025]) func annualComparisonClampsToShorterYear(year: Int) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let now = try referenceDate("\(year)-12-31T12:00:00Z")
        let interval = try #require(HistoryPeriod.year.dateInterval(now: now, calendar: calendar))
        let previousStart = try #require(calendar.date(byAdding: .year, value: -1, to: interval.start))
        let cutoff = try #require(calendar.date(byAdding: .day, value: 365, to: interval.start))
        let previousCutoff = try #require(calendar.date(byAdding: .day, value: 365, to: previousStart))
        let sessions = [
            PomodoroSession(title: "Début", startedAt: interval.start, durationMinutes: 10),
            PomodoroSession(title: "Référence", startedAt: previousStart, durationMinutes: 20),
            PomodoroSession(title: "Hors préfixe", startedAt: cutoff, durationMinutes: 100)]
        let comparison = try #require(HistoryComparison(sessions: sessions, period: .year, now: now, calendar: calendar))
        #expect(comparison.dayCount == 365)
        #expect(comparison.currentInterval.end == cutoff)
        #expect(comparison.previousInterval.end == previousCutoff)
        #expect(comparison.previous.minutes == 20)
        #expect(comparison.current.minutes == 10)
        let boundary = PomodoroSession(title: "Borne exclusive", startedAt: previousCutoff, durationMinutes: 200)
        #expect(HistorySummary(sessions: [boundary], interval: comparison.previousInterval).minutes == 0)
    }

    @Test func customRangeIncludesLastDayAndComparesCalendarDaysAcrossDST() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let start = try referenceDate("2024-03-30T12:00:00Z")
        let end = try referenceDate("2024-04-01T12:00:00Z")
        let interval = try #require(HistoryPeriod.custom.dateInterval(now: end, calendar: calendar, customStart: start, customEnd: end))
        #expect(interval.duration == 71 * 3600)
        let previousStart = try #require(calendar.date(byAdding: .day, value: -3, to: interval.start))
        let sessions = [
            PomodoroSession(title: "Référence", startedAt: previousStart, durationMinutes: 15),
            PomodoroSession(title: "Premier", startedAt: interval.start, durationMinutes: 25),
            PomodoroSession(title: "Dernier", startedAt: interval.end.addingTimeInterval(-1), durationMinutes: 35),
            PomodoroSession(title: "Exclu", startedAt: interval.end, durationMinutes: 100)]
        let comparison = try #require(HistoryComparison(sessions: sessions, period: .custom, now: end, calendar: calendar, customInterval: interval))
        #expect(comparison.dayCount == 3)
        #expect(comparison.current.minutes == 60)
        #expect(comparison.previous.minutes == 15)
        #expect(comparison.previousInterval.end == interval.start)
        #expect(comparison.previousInterval.duration == 72 * 3600)
        #expect(HistoryDaySummary.days(sessions: sessions, interval: interval, calendar: calendar).map(\.minutes) == [25, 0, 35])
        let months = HistoryDaySummary.days(sessions: sessions, interval: interval, calendar: calendar, component: .month)
        #expect(months.map(\.minutes) == [25, 35])
        #expect(HistoryPeriod.custom.dateInterval(now: end, calendar: calendar, customStart: end, customEnd: start) == nil)
        let single = try #require(HistoryPeriod.custom.dateInterval(now: end, calendar: calendar, customStart: start, customEnd: start))
        #expect(calendar.dateComponents([.day], from: single.start, to: single.end).day == 1)
    }

    @Test func annualPrefixIncludesLeapDayAndCustomCrossesNewYear() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let leapDay = try referenceDate("2024-02-29T12:00:00Z")
        let comparison = try #require(HistoryComparison(sessions: [], period: .year, now: leapDay, calendar: calendar))
        #expect(comparison.dayCount == 60)
        #expect(comparison.currentInterval.end == (try referenceDate("2024-03-01T00:00:00Z")))
        #expect(comparison.previousInterval.end == (try referenceDate("2023-03-02T00:00:00Z")))
        let interval = try #require(HistoryPeriod.custom.dateInterval(now: leapDay, calendar: calendar,
            customStart: try referenceDate("2023-12-31T12:00:00Z"), customEnd: try referenceDate("2024-01-01T12:00:00Z")))
        #expect(HistoryDaySummary.days(sessions: [], interval: interval, calendar: calendar).count == 2)
        #expect(HistoryDaySummary.days(sessions: [], interval: interval, calendar: calendar, component: .month).count == 2)
    }

    @Test func longRangesKeepAllFiftyThousandSessions() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let start = try referenceDate("2024-01-01T00:00:00Z")
        let end = try referenceDate("2024-12-31T12:00:00Z")
        let sessions = (0..<50_000).map { index in
            PomodoroSession(title: "Référence", startedAt: start.addingTimeInterval(Double(index) * 600), durationMinutes: 1)
        }
        let interval = try #require(HistoryPeriod.custom.dateInterval(now: end, calendar: calendar,
            customStart: start, customEnd: end))
        let included = sessions.filter { $0.startedAt < interval.end }
        let total = HistorySummary(sessions: sessions, interval: interval)
        #expect(total.count == included.count)
        #expect(total.minutes == included.count)
        let months = HistoryDaySummary.days(sessions: sessions, interval: interval, calendar: calendar, component: .month)
        #expect(months.count == 12)
        #expect(months.reduce(0) { $0 + $1.minutes } == total.minutes)
        let comparison = try #require(HistoryComparison(sessions: sessions, period: .custom, now: end,
            calendar: calendar, customInterval: interval))
        #expect(comparison.current.minutes == total.minutes)
        #expect(comparison.previous.count == 0)
        // A longer custom range must not truncate buckets or totals.
        let long = DateInterval(start: start, end: try referenceDate("2026-01-01T00:00:00Z"))
        #expect(HistoryDaySummary.days(sessions: sessions, interval: long, calendar: calendar, component: .month).count == 24)
        #expect(HistorySummary(sessions: sessions, interval: long).minutes == 50_000)
        #expect(HistoryDaySummary.days(sessions: sessions, interval: long, calendar: calendar, component: .month).reduce(0) { $0 + $1.minutes } == 50_000)
    }

    @Test func isoWeekAcrossYearBoundaryUsesLocalStartDate() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let now = try referenceDate("2021-01-01T12:00:00Z")
        let interval = try #require(HistoryPeriod.week.dateInterval(now: now, calendar: calendar))
        #expect(interval.start == (try referenceDate("2020-12-27T23:00:00Z")))
        #expect(interval.end == (try referenceDate("2021-01-03T23:00:00Z")))
        #expect(HistoryDaySummary.days(sessions: [], interval: interval, calendar: calendar).count == 7)
    }

}
