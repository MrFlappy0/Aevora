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
    @Test func heatmapOpensCurrentMonthOrLastPastActivityWithoutChangingTotals() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
        }
        let now = try date(2026, 12, 3)
        let active = try date(2026, 2, 1)
        let days = HistoryHeatmap.year(sessions: [
            PomodoroSession(title: "Work", startedAt: active, durationMinutes: 45)
        ], referenceDate: now, calendar: calendar)
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        let initial = try #require(HistoryHeatmap.initialColumn(in: columns, now: now, calendar: calendar))
        #expect(columns[initial].compactMap { $0 }.contains { calendar.component(.month, from: $0.date) == 12 })
        let past = try #require(HistoryHeatmap.initialColumn(in: columns, now: try date(2027, 1, 1), calendar: calendar))
        #expect(columns[past].compactMap { $0 }.contains { $0.minutes == 45 })
        #expect(days.reduce(0) { $0 + $1.minutes } == 45)
        #expect(HistoryHeatmap.initialColumn(in: [], now: now, calendar: calendar) == nil)
        let empty = HistoryHeatmap.weekColumns(from: HistoryHeatmap.year(sessions: [], referenceDate: now, calendar: calendar), calendar: calendar)
        #expect(HistoryHeatmap.initialColumn(in: empty, now: try date(2027, 1, 1), calendar: calendar) == 0)
    }

    @Test func heatmapIntensityUsesDocumentedDailyMinuteBands() {
        #expect(HistoryHeatmapDay.intensityLevel(for: 0) == 0)
        #expect(HistoryHeatmapDay.intensityLevel(for: 1) == 1)
        #expect(HistoryHeatmapDay.intensityLevel(for: 29) == 1)
        #expect(HistoryHeatmapDay.intensityLevel(for: 30) == 2)
        #expect(HistoryHeatmapDay.intensityLevel(for: 59) == 2)
        #expect(HistoryHeatmapDay.intensityLevel(for: 60) == 3)
        #expect(HistoryHeatmapDay.intensityLevel(for: 119) == 3)
        #expect(HistoryHeatmapDay.intensityLevel(for: 120) == 4)
    }

    @Test func searchKeepsOrderAccentsAndRepeatedTitlesAndRefreshesAfterEdits() {
        let date = Date(timeIntervalSince1970: 0)
        let sessions = ["Café", "Lecture", "CAFÉ", "Café"].map {
            PomodoroSession(title: $0, startedAt: date, durationMinutes: 25)
        }
        let matching = HistorySearch.filter(sessions, query: "cafe")
        #expect(matching.map(\.title) == ["Café", "CAFÉ", "Café"])
        #expect(matching.first === sessions[0])
        #expect(matching.last === sessions[3])
        #expect(HistorySearch.filter(sessions, query: "").count == 4)
        #expect(HistorySearch.filter(sessions, query: "absent").isEmpty)
        sessions[0].title = "Lecture"
        #expect(HistorySearch.filter(sessions, query: "cafe").count == 2)
    }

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

    @Test func weeklyReviewDecodesDetailsOnlyForSessionsInDisplayedInterval() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let now = try referenceDate("2026-03-04T12:00:00Z")
        let includedID = UUID()
        let previousWeekID = UUID()
        let nextDayID = UUID()
        let sessions = [
            PomodoroSession(title: "Cette semaine", startedAt: try referenceDate("2026-03-03T10:00:00Z"), durationMinutes: 25, sessionID: includedID),
            PomodoroSession(title: "Semaine précédente", startedAt: try referenceDate("2026-03-01T10:00:00Z"), durationMinutes: 25, sessionID: previousWeekID),
            PomodoroSession(title: "Demain", startedAt: try referenceDate("2026-03-05T00:00:00Z"), durationMinutes: 25, sessionID: nextDayID)
        ]
        let encoder = JSONEncoder()
        let storedDetails = [
            SessionDetail(id: includedID, payload: try encoder.encode(WorkspaceArchive.Detail(id: includedID, activityName: "Étude"))),
            SessionDetail(id: previousWeekID, payload: try encoder.encode(WorkspaceArchive.Detail(id: previousWeekID, activityName: "Ancienne activité"))),
            SessionDetail(id: nextDayID, payload: Data([0xFF]))
        ]

        let details = HistoryWeeklyReview.decodeDetails(
            storedDetails,
            for: sessions,
            reference: now,
            now: now,
            calendar: calendar
        )
        #expect(Set(details.keys) == Set([includedID]))
        #expect(details[includedID]?.activityName == "Étude")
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

    @Test func averageSummaryComputesSessionActiveDayAndPeriodDenominators() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let start = try referenceDate("2026-03-02T09:00:00Z")
        let sameDay = try referenceDate("2026-03-02T14:00:00Z")
        let nextDay = try referenceDate("2026-03-04T09:00:00Z")
        let periodEnd = try #require(calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: start)))
        let interval = DateInterval(start: calendar.startOfDay(for: start), end: periodEnd)

        let empty = HistoryAverageSummary(sessions: [], interval: interval, calendar: calendar)
        #expect(empty.sessionCount == 0)
        #expect(empty.activeDayCount == 0)
        #expect(empty.periodDayCount == 7)
        #expect(empty.averageSessionMinutes == nil)
        #expect(empty.averageActiveDayMinutes == nil)
        #expect(empty.averagePeriodDayMinutes == 0)

        let sessions = [
            PomodoroSession(title: "A", startedAt: start, durationMinutes: 30),
            PomodoroSession(title: "B", startedAt: sameDay, durationMinutes: 40),
            PomodoroSession(title: "C", startedAt: nextDay, durationMinutes: 70)
        ]
        let bounded = HistoryAverageSummary(sessions: sessions, interval: interval, calendar: calendar)
        #expect(bounded.sessionCount == 3)
        #expect(bounded.totalMinutes == 140)
        #expect(bounded.activeDayCount == 2)
        #expect(bounded.periodDayCount == 7)
        #expect(bounded.averageActiveDayMinutes == 70)
        #expect(bounded.averagePeriodDayMinutes == 20)
        #expect(abs((bounded.averageSessionMinutes ?? 0) - (140.0 / 3.0)) < 0.001)

        let unbounded = HistoryAverageSummary(sessions: sessions, interval: nil, calendar: calendar)
        #expect(unbounded.periodDayCount == nil)
        #expect(unbounded.averagePeriodDayMinutes == nil)
        #expect(unbounded.averageActiveDayMinutes == 70)
    }

    @Test func weekdayAndHourBreakdownsFollowFirstWeekdayAndStartTimeZone() throws {
        var mondayFirst = Calendar(identifier: .gregorian)
        mondayFirst.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        mondayFirst.firstWeekday = 2

        var sundayFirst = mondayFirst
        sundayFirst.firstWeekday = 1

        // 2026-03-02T22:50:00Z is Monday 23:50 in Europe/Paris (UTC+1).
        let lateMonday = try referenceDate("2026-03-02T22:50:00Z")
        // 2026-03-08T08:15:00Z is Sunday 09:15 in Europe/Paris (UTC+1).
        let sundayMorning = try referenceDate("2026-03-08T08:15:00Z")
        let sessions = [
            PomodoroSession(title: "Lundi soir", startedAt: lateMonday, durationMinutes: 45),
            PomodoroSession(title: "Dimanche matin", startedAt: sundayMorning, durationMinutes: 25)
        ]

        let mondayOrdered = HistoryWeekdaySummary.breakdown(sessions: sessions, calendar: mondayFirst)
        #expect(mondayOrdered.map(\.weekday) == [2, 3, 4, 5, 6, 7, 1])
        #expect(mondayOrdered.first?.minutes == 45)
        #expect(mondayOrdered.first?.count == 1)
        #expect(mondayOrdered.last?.minutes == 25)
        #expect(mondayOrdered.reduce(0) { $0 + $1.minutes } == 70)

        let sundayOrdered = HistoryWeekdaySummary.breakdown(sessions: sessions, calendar: sundayFirst)
        #expect(sundayOrdered.map(\.weekday) == [1, 2, 3, 4, 5, 6, 7])
        #expect(sundayOrdered.first?.minutes == 25)

        let hours = HistoryHourSummary.breakdown(sessions: sessions, calendar: mondayFirst)
        #expect(hours.count == 24)
        #expect(hours[23].minutes == 45)
        #expect(hours[23].count == 1)
        #expect(hours[0].minutes == 0)
        #expect(hours[9].minutes == 25)
        #expect(hours.reduce(0) { $0 + $1.minutes } == 70)
    }

    @Test func annualHeatmapBuildsAllCalendarDaysAndIntensityLevels() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        calendar.firstWeekday = 2

        let reference = try referenceDate("2026-06-15T10:00:00Z")
        let dayA = try referenceDate("2026-01-10T09:00:00Z")
        let dayB = try referenceDate("2026-03-20T14:00:00Z")
        let dayC = try referenceDate("2026-07-04T10:00:00Z")
        let previousYear = try referenceDate("2025-12-30T10:00:00Z")
        let sessions = [
            PomodoroSession(title: "A1", startedAt: dayA, durationMinutes: 20),
            PomodoroSession(title: "B1", startedAt: dayB, durationMinutes: 45),
            PomodoroSession(title: "B2", startedAt: dayB, durationMinutes: 35),
            PomodoroSession(title: "C1", startedAt: dayC, durationMinutes: 130),
            PomodoroSession(title: "Old", startedAt: previousYear, durationMinutes: 60)
        ]

        let days = HistoryHeatmap.year(sessions: sessions, referenceDate: reference, calendar: calendar)
        #expect(days.count == 365)
        #expect(days.first(where: { calendar.isDate($0.date, inSameDayAs: dayA) })?.level == 1)
        let summaryB = try #require(days.first(where: { calendar.isDate($0.date, inSameDayAs: dayB) }))
        #expect(summaryB.count == 2)
        #expect(summaryB.minutes == 80)
        #expect(summaryB.level == 3)
        #expect(days.first(where: { calendar.isDate($0.date, inSameDayAs: dayC) })?.level == 4)
        #expect(days.reduce(0) { $0 + $1.minutes } == 230)

        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        #expect(columns.allSatisfy { $0.count == 7 })
        #expect(columns.flatMap { $0 }.compactMap { $0 }.count == 365)
    }

    @Test func weeklyGoalSummarySupportsRestWeekdaysWithoutPenalties() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        calendar.firstWeekday = 2

        // 2026-03-08 is Sunday (weekday 1), end of ISO week starting Monday 2026-03-02.
        let sunday = try referenceDate("2026-03-08T10:00:00Z")
        let monday = try referenceDate("2026-03-02T09:00:00Z")
        let wednesday = try referenceDate("2026-03-04T15:00:00Z")
        let lastWeek = try referenceDate("2026-02-27T10:00:00Z")

        let rest = RestWeekdays.parse("1, 7, 99, 0")
        #expect(rest == [1, 7])
        #expect(RestWeekdays.encode(rest) == "1,7")

        let sessions = [
            PomodoroSession(title: "Lundi", startedAt: monday, durationMinutes: 90),
            PomodoroSession(title: "Mercredi", startedAt: wednesday, durationMinutes: 60),
            PomodoroSession(title: "Semaine passée", startedAt: lastWeek, durationMinutes: 120)
        ]

        #expect(HistoryWeeklyGoalSummary(sessions: sessions, weeklyGoalMinutes: 0, restWeekdays: rest, now: sunday, calendar: calendar) == nil)
        let goal = try #require(HistoryWeeklyGoalSummary(sessions: sessions, weeklyGoalMinutes: 300, restWeekdays: rest, now: sunday, calendar: calendar))
        #expect(goal.recordedMinutes == 150)
        #expect(goal.remainingMinutes == 150)
        #expect(abs(goal.progress - 0.5) < 0.001)
        #expect(goal.activeDays == 2)
        #expect(goal.plannedWorkDays == 5)
        #expect(goal.isTodayRestDay == true)
    }

    @Test func summaryReportUsesAggregatedTotalsAndFilters() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        let start = try referenceDate("2026-03-02T09:00:00Z")
        let end = try #require(calendar.date(byAdding: .day, value: 7, to: calendar.startOfDay(for: start)))
        let interval = DateInterval(start: calendar.startOfDay(for: start), end: end)
        let sessions = [
            PomodoroSession(title: "Rapport", startedAt: start, durationMinutes: 50)
        ]
        let averages = HistoryAverageSummary(sessions: sessions, interval: interval, calendar: calendar)
        let projects = [HistoryProjectSummary(id: "p1", name: "Produit", count: 1, minutes: 50)]
        let estimates = [HistoryTaskEstimateSummary(id: UUID(), title: "Rapport", projectName: "Produit", completedSessions: 1, recordedMinutes: 50, estimatedSessions: 3, isTaskCompleted: false)]

        let report = HistoryExport.reportText(
            periodTitle: "Cette semaine",
            interval: interval,
            calendar: calendar,
            projectFilterName: "Produit",
            searchQuery: "Rapport",
            averages: averages,
            projects: projects,
            taskEstimates: estimates
        )
        #expect(report.contains("Cette semaine"))
        #expect(report.contains("Europe/Paris"))
        #expect(report.contains("Produit"))
        #expect(report.contains("Rapport"))
        #expect(report.contains("50 min"))
    }

    @Test func csvNeutralizesLeadingLineBreaksInTitlesAndProjects() {
        for lineBreak in ["\r\n", "\n", "\r"] {
            let record = HistoryExport.Record(
                id: nil,
                title: lineBreak + "Préparation",
                startedAt: Date(timeIntervalSince1970: 0),
                minutes: 25,
                project: lineBreak + "Projet"
            )

            let csv = HistoryExport.csv(records: [record])
            #expect(csv.hasSuffix("\"\",\"'\(lineBreak)Préparation\",\"1970-01-01T00:00:00Z\",\"25\",\"'\(lineBreak)Projet\""))
        }
    }

    @Test func csvEncodingMatchesFoundationISO8601ByteForByteAcrossEdgeCases() {
        let dates: [Date] = [
            Date(timeIntervalSince1970: 0),
            Date(timeIntervalSince1970: -0.25),
            Date(timeIntervalSince1970: -1.5),
            Date(timeIntervalSince1970: -86_400),
            Date(timeIntervalSince1970: 1_709_251_199.999), // 2024-02-29T23:59:59Z
            Date(timeIntervalSince1970: 1_795_950_000.45),
            Date(timeIntervalSince1970: 4_102_444_800) // 2100-01-01T00:00:00Z
        ]
        let sampleIDs: [UUID?] = [
            UUID(uuidString: "01234567-89AB-CDEF-0123-456789ABCDEF"),
            nil,
            UUID(uuidString: "FFFFFFFF-FFFF-4FFF-8FFF-FFFFFFFFFFFF")
        ]
        let sampleTitles = [
            "=SUM(A1:A2)",
            "+cmd",
            "-neg",
            "@mention",
            "\ttab",
            "\rcr",
            "Quote \"and\"\nnewline",
            "Focus café 🚀"
        ]
        var records: [HistoryExport.Record] = []
        for idx in dates.indices {
            records.append(
                HistoryExport.Record(
                    id: sampleIDs[idx % sampleIDs.count],
                    title: sampleTitles[idx],
                    startedAt: dates[idx],
                    minutes: idx == 0 ? 0 : idx * 25,
                    project: idx % 2 == 0 ? "=Proj\"X\"" : "Aevora"
                )
            )
        }

        func referenceField(_ value: String) -> String {
            let prefix = value.first.map { "=+-@\t\r".contains($0) } == true ? "'" : ""
            return "\"" + (prefix + value).replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let expectedRows = records.map { record in
            [
                record.id?.uuidString ?? "",
                record.title,
                record.startedAt.ISO8601Format(),
                String(record.minutes),
                record.project
            ]
            .map(referenceField)
            .joined(separator: ",")
        }
        let expected = (["identifiant,titre,debut,duree_minutes,projet"] + expectedRows).joined(separator: "\r\n")
        let actual = HistoryExport.csv(records: records)
        #expect(Array(actual.utf8) == Array(expected.utf8))
    }

    @Test func aggregationsHandleSaoPauloMidnightDSTAndLeapDayBucketsAccurately() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Sao_Paulo"))
        calendar.firstWeekday = 2

        // 2018-11-04 in America/Sao_Paulo started at 01:00 local (midnight skipped forward for DST).
        let formatter = ISO8601DateFormatter()
        let dstSpringMidnightUTC = try #require(formatter.date(from: "2018-11-04T03:00:00Z")) // 01:00 -02:00 local
        let beforeTransitionUTC = try #require(formatter.date(from: "2018-11-04T02:59:59Z")) // 23:59:59 -03:00 local (Nov 3)
        let febEndRef = try #require(formatter.date(from: "2024-02-29T15:00:00Z"))

        let dstInterval = try #require(HistoryPeriod.week.dateInterval(now: dstSpringMidnightUTC, calendar: calendar))
        let sessions = [
            PomodoroSession(title: "Avant minuit", startedAt: beforeTransitionUTC, durationMinutes: 25),
            PomodoroSession(title: "Après transition", startedAt: dstSpringMidnightUTC, durationMinutes: 35)
        ]

        let daySummaries = HistoryDaySummary.days(sessions: sessions, interval: dstInterval, calendar: calendar)
        #expect(daySummaries.count == 7)
        let nov3 = try #require(daySummaries.first { calendar.isDate($0.date, inSameDayAs: beforeTransitionUTC) })
        let nov4 = try #require(daySummaries.first { calendar.isDate($0.date, inSameDayAs: dstSpringMidnightUTC) })
        #expect(nov3.minutes == 25)
        #expect(nov4.minutes == 35)

        let avg = HistoryAverageSummary(sessions: sessions, interval: dstInterval, calendar: calendar)
        #expect(avg.activeDayCount == 2)
        #expect(avg.totalMinutes == 60)
        #expect(avg.periodDayCount == 7)

        let weekdays = HistoryWeekdaySummary.breakdown(sessions: sessions, calendar: calendar)
        let saturday = try #require(weekdays.first { $0.weekday == 7 })
        let sunday = try #require(weekdays.first { $0.weekday == 1 })
        #expect(saturday.minutes == 25)
        #expect(sunday.minutes == 35)

        let leapHeatmap = HistoryHeatmap.year(sessions: [
            PomodoroSession(title: "Bissextile", startedAt: febEndRef, durationMinutes: 40)
        ], referenceDate: febEndRef, calendar: calendar)
        #expect(leapHeatmap.count == 366)
        #expect(leapHeatmap.first { calendar.isDate($0.date, inSameDayAs: febEndRef) }?.minutes == 40)
    }

}
