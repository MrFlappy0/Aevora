import Foundation

@MainActor
enum HistorySearch {
    /// Repeated sessions often share a title. Cache comparisons for this pass only,
    /// so edits and locale changes are reflected on the next search.
    static func filter(_ sessions: [PomodoroSession], query: String) -> [PomodoroSession] {
        guard !query.isEmpty else { return sessions }
        var matches: [String: Bool] = [:]
        return sessions.filter { session in
            if let result = matches[session.title] { return result }
            let result = session.title.localizedStandardContains(query)
            matches[session.title] = result
            return result
        }
    }
}

/// Recorded minutes belong entirely to the local day of startedAt, even across midnight.
/// Historical sessions have no active segments; never infer or redistribute them.
struct HistorySummary {
    let count: Int
    let minutes: Int

    init(sessions: [PomodoroSession], date: Date = .now, calendar: Calendar = .current) {
        guard let interval = calendar.dateInterval(of: .day, for: date) else {
            self.init(sessions: [], interval: DateInterval(start: date, duration: 0))
            return
        }
        // Compute calendar boundaries once; the interval still follows local DST rules.
        self.init(sessions: sessions, interval: interval)
    }
}

enum HistoryPeriod: String, CaseIterable, Identifiable {
    case all = "Tout"
    case today = "Aujourd’hui"
    case week = "Cette semaine"
    case month = "Ce mois"
    case year = "Cette année"
    case custom = "Personnalisée"

    var id: Self { self }

    // Raw values are historical preferences; translate only the displayed title.
    var title: String {
        switch self {
        case .all: String(localized: "Tout")
        case .today: String(localized: "Aujourd’hui")
        case .week: String(localized: "Cette semaine")
        case .month: String(localized: "Ce mois")
        case .year: String(localized: "Cette année")
        case .custom: String(localized: "Personnalisée")
        }
    }

    func dateInterval(now: Date, calendar: Calendar, customStart: Date? = nil, customEnd: Date? = nil) -> DateInterval? {
        let component: Calendar.Component
        switch self {
        case .all: return nil
        case .today: component = .day
        case .week: component = .weekOfYear
        case .month: component = .month
        case .year: component = .year
        case .custom:
            guard let customStart, let customEnd else { return nil }
            let start = calendar.startOfDay(for: customStart)
            let last = calendar.startOfDay(for: customEnd)
            guard start <= last, let end = calendar.date(byAdding: .day, value: 1, to: last) else { return nil }
            return DateInterval(start: start, end: end)
        }
        return calendar.dateInterval(of: component, for: now)
    }

    func includes(_ date: Date, now: Date, calendar: Calendar) -> Bool {
        if self == .all { return true }
        guard let interval = dateInterval(now: now, calendar: calendar) else { return false }
        return date >= interval.start && date < interval.end
    }
}

/// Compare equal calendar-day prefixes, clamped to the shorter month/year.
/// Custom ranges compare their full length with immediately preceding local days.
@MainActor
struct HistoryComparison {
    let current: HistorySummary
    let previous: HistorySummary
    let dayCount: Int
    let currentInterval: DateInterval
    let previousInterval: DateInterval

    init?(sessions: [PomodoroSession], period: HistoryPeriod, now: Date, calendar: Calendar, customInterval: DateInterval? = nil) {
        if period == .custom {
            guard let interval = customInterval else { return nil }
            let days = calendar.dateComponents([.day], from: interval.start, to: interval.end).day ?? 0
            guard days > 0, let start = calendar.date(byAdding: .day, value: -days, to: interval.start) else { return nil }
            dayCount = days
            currentInterval = interval
            previousInterval = DateInterval(start: start, end: interval.start)
            current = HistorySummary(sessions: sessions, interval: currentInterval)
            previous = HistorySummary(sessions: sessions, interval: previousInterval)
            return
        }
        guard period == .week || period == .month || period == .year,
              let interval = period.dateInterval(now: now, calendar: calendar),
              let previousStart = calendar.date(byAdding: period == .week ? .weekOfYear : period == .year ? .year : .month, value: -1, to: interval.start),
              let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) else { return nil }
        let elapsed = calendar.dateComponents([.day], from: interval.start, to: tomorrow).day ?? 1
        let available = calendar.dateComponents([.day], from: previousStart, to: interval.start).day ?? 1
        dayCount = max(1, min(elapsed, available))
        guard let currentEnd = calendar.date(byAdding: .day, value: dayCount, to: interval.start),
              let previousEnd = calendar.date(byAdding: .day, value: dayCount, to: previousStart) else { return nil }
        currentInterval = DateInterval(start: interval.start, end: currentEnd)
        previousInterval = DateInterval(start: previousStart, end: previousEnd)
        current = HistorySummary(sessions: sessions, interval: currentInterval)
        previous = HistorySummary(sessions: sessions, interval: previousInterval)
    }
}

extension HistorySummary {
    init(sessions: [PomodoroSession], interval: DateInterval) {
        var totalCount = 0
        var totalMinutes = 0
        for session in sessions where session.startedAt >= interval.start && session.startedAt < interval.end {
            totalCount += 1
            totalMinutes += session.durationMinutes
        }
        count = totalCount
        minutes = totalMinutes
    }
}

@MainActor
enum HistoryExport {
    nonisolated struct Record: Sendable {
        let id: UUID?
        let title: String
        let startedAt: Date
        let minutes: Int
        var project = ""
    }

    static func records(sessions: [PomodoroSession], organization: [SessionOrganization] = []) -> [Record] {
        let entries = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        return sessions.compactMap { session in
            let entry = session.sessionID.flatMap { entries[$0] }
            guard entry?.deletedAt == nil else { return nil }
            return Record(id: session.sessionID, title: session.title, startedAt: session.startedAt,
                          minutes: session.durationMinutes, project: entry?.projectName ?? "")
        }
    }

    static func csv(sessions: [PomodoroSession]) -> String {
        csv(records: records(sessions: sessions))
    }

    /// Quote every field, including newlines and quotes in user-entered task names.
    nonisolated static func csv(records: [Record]) -> String {
        func field(_ value: String) -> String {
            // Prevent spreadsheet applications from interpreting a task title as a formula.
            let prefix = value.first.map { "=+-@\t\r".contains($0) } == true ? "'" : ""
            return "\"" + (prefix + value).replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        let rows = records.map { record in
            [record.id?.uuidString ?? "", record.title,
             record.startedAt.ISO8601Format(), String(record.minutes), record.project]
                .map(field).joined(separator: ",")
        }
        return (["identifiant,titre,debut,duree_minutes,projet"] + rows).joined(separator: "\r\n")
    }
}

/// Calendar-based days keep weekly totals correct across time zones and DST changes.
struct HistoryDaySummary: Identifiable {
    let date: Date
    let minutes: Int
    var id: Date { date }

    @MainActor
    static func days(sessions: [PomodoroSession], interval: DateInterval?, calendar: Calendar, component: Calendar.Component = .day) -> [Self] {
        guard let interval else { return [] }
        var dates: [Date] = []
        var date = calendar.dateInterval(of: component, for: interval.start)?.start ?? interval.start
        while date < interval.end {
            dates.append(date)
            guard let next = calendar.date(byAdding: component, value: 1, to: date) else { break }
            date = next
        }
        var totals: [Date: Int] = [:]
        for session in sessions where session.startedAt >= interval.start && session.startedAt < interval.end {
            let bucket = calendar.dateInterval(of: component, for: session.startedAt)?.start ?? calendar.startOfDay(for: session.startedAt)
            totals[bucket, default: 0] += session.durationMinutes
        }
        return dates.map { Self(date: $0, minutes: totals[$0, default: 0]) }
    }

    @MainActor
    static func lastSevenDays(sessions: [PomodoroSession], now: Date, calendar: Calendar) -> [Self] {
        let today = calendar.startOfDay(for: now)
        let days = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        guard let first = days.first, let end = calendar.date(byAdding: .day, value: 1, to: today) else { return [] }
        var totals: [Date: Int] = [:]
        for session in sessions where session.startedAt >= first && session.startedAt < end {
            let day = calendar.startOfDay(for: session.startedAt)
            totals[day, default: 0] += session.durationMinutes
        }
        return days.map { Self(date: $0, minutes: totals[$0, default: 0]) }
    }
}

/// Transparent averages with explicit denominators for sessions, active days and bounded calendar periods.
struct HistoryAverageSummary: Equatable {
    let sessionCount: Int
    let totalMinutes: Int
    let activeDayCount: Int
    /// Total local calendar days covered by the period interval, or nil when unbounded (.all).
    let periodDayCount: Int?

    var averageSessionMinutes: Double? {
        guard sessionCount > 0 else { return nil }
        return Double(totalMinutes) / Double(sessionCount)
    }

    var averageActiveDayMinutes: Double? {
        guard activeDayCount > 0 else { return nil }
        return Double(totalMinutes) / Double(activeDayCount)
    }

    var averagePeriodDayMinutes: Double? {
        guard let periodDayCount, periodDayCount > 0 else { return nil }
        return Double(totalMinutes) / Double(periodDayCount)
    }

    @MainActor
    init(sessions: [PomodoroSession], interval: DateInterval? = nil, calendar: Calendar = .current) {
        var total = 0
        var activeDays = Set<Date>()
        for session in sessions {
            total += session.durationMinutes
            activeDays.insert(calendar.startOfDay(for: session.startedAt))
        }
        sessionCount = sessions.count
        totalMinutes = total
        activeDayCount = activeDays.count
        if let interval {
            let days = calendar.dateComponents([.day], from: interval.start, to: interval.end).day ?? 0
            periodDayCount = days > 0 ? days : nil
        } else {
            periodDayCount = nil
        }
    }
}

/// Weekly rhythm aggregated by local weekday of startedAt, ordered from calendar.firstWeekday.
struct HistoryWeekdaySummary: Identifiable, Equatable {
    let weekday: Int
    let shortSymbol: String
    let fullName: String
    let count: Int
    let minutes: Int
    var id: Int { weekday }

    @MainActor
    static func breakdown(sessions: [PomodoroSession], calendar: Calendar = .current) -> [Self] {
        var counts: [Int: Int] = [:]
        var totals: [Int: Int] = [:]
        for session in sessions {
            let day = calendar.component(.weekday, from: session.startedAt)
            counts[day, default: 0] += 1
            totals[day, default: 0] += session.durationMinutes
        }
        let shortSymbols = calendar.shortWeekdaySymbols
        let fullSymbols = calendar.weekdaySymbols
        let first = min(max(calendar.firstWeekday, 1), 7)
        let orderedDays = (0..<7).map { ((first - 1 + $0) % 7) + 1 }
        return orderedDays.map { day in
            let index = day - 1
            let short = index < shortSymbols.count ? shortSymbols[index] : String(day)
            let full = index < fullSymbols.count ? fullSymbols[index] : short
            return Self(weekday: day, shortSymbol: short, fullName: full,
                        count: counts[day, default: 0], minutes: totals[day, default: 0])
        }
    }
}

/// Hourly rhythm aggregated by local start hour (0...23) of startedAt.
/// Historical sessions have no stored active segments and are never split across hour boundaries.
struct HistoryHourSummary: Identifiable, Equatable {
    let hour: Int
    let count: Int
    let minutes: Int
    var id: Int { hour }

    @MainActor
    static func breakdown(sessions: [PomodoroSession], calendar: Calendar = .current) -> [Self] {
        var counts: [Int: Int] = [:]
        var totals: [Int: Int] = [:]
        for session in sessions {
            let hour = calendar.component(.hour, from: session.startedAt)
            counts[hour, default: 0] += 1
            totals[hour, default: 0] += session.durationMinutes
        }
        return (0..<24).map { hour in
            Self(hour: hour, count: counts[hour, default: 0], minutes: totals[hour, default: 0])
        }
    }
}

/// Annual local-calendar heatmap cell with explicit minutes, session count and deterministic intensity level.
struct HistoryHeatmapDay: Identifiable, Equatable {
    let date: Date
    let count: Int
    let minutes: Int
    /// Intensity level 0...4: 0 (0 min), 1 (1–29), 2 (30–59), 3 (60–119), 4 (120+).
    let level: Int
    var id: Date { date }

    static func intensityLevel(for minutes: Int) -> Int {
        switch minutes {
        case ...0: 0
        case 1..<30: 1
        case 30..<60: 2
        case 60..<120: 3
        default: 4
        }
    }
}

enum HistoryHeatmap {
    /// Builds every local calendar day of the year containing `referenceDate` (365 or 366 days).
    @MainActor
    static func year(sessions: [PomodoroSession], referenceDate: Date = .now, calendar: Calendar = .current) -> [HistoryHeatmapDay] {
        guard let yearInterval = calendar.dateInterval(of: .year, for: referenceDate) else { return [] }
        var counts: [Date: Int] = [:]
        var totals: [Date: Int] = [:]
        for session in sessions where session.startedAt >= yearInterval.start && session.startedAt < yearInterval.end {
            let day = calendar.startOfDay(for: session.startedAt)
            counts[day, default: 0] += 1
            totals[day, default: 0] += session.durationMinutes
        }
        var result: [HistoryHeatmapDay] = []
        var cursor = yearInterval.start
        while cursor < yearInterval.end {
            let minutes = totals[cursor, default: 0]
            result.append(HistoryHeatmapDay(
                date: cursor,
                count: counts[cursor, default: 0],
                minutes: minutes,
                level: HistoryHeatmapDay.intensityLevel(for: minutes)
            ))
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        return result
    }

    /// Arranges calendar days into 7-row week columns ordered from `calendar.firstWeekday`.
    static func weekColumns(from days: [HistoryHeatmapDay], calendar: Calendar = .current) -> [[HistoryHeatmapDay?]] {
        guard let firstDay = days.first else { return [] }
        let firstWeekday = min(max(calendar.firstWeekday, 1), 7)
        let leadingOffset = (calendar.component(.weekday, from: firstDay.date) - firstWeekday + 7) % 7
        var padded: [HistoryHeatmapDay?] = Array(repeating: nil, count: leadingOffset) + days.map { Optional($0) }
        let remainder = padded.count % 7
        if remainder != 0 {
            padded.append(contentsOf: Array(repeating: nil, count: 7 - remainder))
        }
        var columns: [[HistoryHeatmapDay?]] = []
        var index = 0
        while index < padded.count {
            columns.append(Array(padded[index..<min(index + 7, padded.count)]))
            index += 7
        }
        return columns
    }
}

/// Optional rest weekdays encoded as comma-separated Calendar weekday integers (1 = Sunday ... 7 = Saturday).
enum RestWeekdays {
    static func parse(_ raw: String) -> Set<Int> {
        Set(raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }.filter { (1...7).contains($0) })
    }

    static func encode(_ weekdays: Set<Int>) -> String {
        weekdays.filter { (1...7).contains($0) }.sorted().map(String.init).joined(separator: ",")
    }
}

/// Calm weekly goal progress supporting optional rest days without streaks or penalties.
struct HistoryWeeklyGoalSummary: Equatable {
    let weeklyGoalMinutes: Int
    let recordedMinutes: Int
    let activeDays: Int
    let plannedWorkDays: Int
    let isTodayRestDay: Bool

    var remainingMinutes: Int { max(0, weeklyGoalMinutes - recordedMinutes) }
    var progress: Double {
        guard weeklyGoalMinutes > 0 else { return 0 }
        return min(1, Double(recordedMinutes) / Double(weeklyGoalMinutes))
    }

    @MainActor
    init?(sessions: [PomodoroSession], weeklyGoalMinutes: Int, restWeekdays: Set<Int>, now: Date = .now, calendar: Calendar = .current) {
        guard weeklyGoalMinutes > 0,
              let weekInterval = calendar.dateInterval(of: .weekOfYear, for: now) else { return nil }
        var total = 0
        var days = Set<Date>()
        for session in sessions where session.startedAt >= weekInterval.start && session.startedAt < weekInterval.end {
            total += session.durationMinutes
            days.insert(calendar.startOfDay(for: session.startedAt))
        }
        let validRest = restWeekdays.filter { (1...7).contains($0) }
        self.weeklyGoalMinutes = weeklyGoalMinutes
        self.recordedMinutes = total
        self.activeDays = days.count
        self.plannedWorkDays = max(0, 7 - validRest.count)
        self.isTodayRestDay = validRest.contains(calendar.component(.weekday, from: now))
    }
}

extension Bundle {
    nonisolated static func aevoraLocalized(for locale: Locale) -> Bundle {
        let candidates = [
            locale.identifier.replacingOccurrences(of: "_", with: "-"),
            locale.language.languageCode?.identifier
        ].compactMap { $0 }
        for code in candidates {
            if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return bundle
            }
        }
        return .main
    }
}

extension HistoryExport {
    /// Generates a shareable plain-text summary report using the exact same aggregates shown in the UI.
    @MainActor
    static func reportText(
        periodTitle: String,
        interval: DateInterval?,
        calendar: Calendar = .current,
        locale: Locale = .current,
        projectFilterName: String? = nil,
        searchQuery: String = "",
        averages: HistoryAverageSummary,
        projects: [HistoryProjectSummary] = [],
        taskEstimates: [HistoryTaskEstimateSummary] = []
    ) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        func formatMinutes(_ value: Int) -> String {
            if value < 60 { return String(localized: "\(value) min", bundle: bundle, locale: locale) }
            return value % 60 == 0
                ? String(localized: "\(value / 60) h", bundle: bundle, locale: locale)
                : String(localized: "\(value / 60) h \(value % 60) min", bundle: bundle, locale: locale)
        }

        var lines: [String] = []
        lines.append(String(localized: "Bilan Aevora · \(periodTitle)", bundle: bundle, locale: locale))
        if let interval {
            let startText = interval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))
            let endText = interval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))
            lines.append(String(localized: "Période : \(startText) – \(endText) (\(calendar.timeZone.identifier))", bundle: bundle, locale: locale))
        } else {
            lines.append(String(localized: "Fuseau horaire : \(calendar.timeZone.identifier)", bundle: bundle, locale: locale))
        }
        if let projectFilterName, !projectFilterName.isEmpty {
            lines.append(String(localized: "Filtre projet : \(projectFilterName)", bundle: bundle, locale: locale))
        }
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedQuery.isEmpty {
            lines.append(String(localized: "Filtre recherche : \(trimmedQuery)", bundle: bundle, locale: locale))
        }
        lines.append("")
        lines.append(String(localized: "Total : \(averages.sessionCount) sessions · \(formatMinutes(averages.totalMinutes))", bundle: bundle, locale: locale))
        if let avgSession = averages.averageSessionMinutes {
            lines.append(String(localized: "Durée moyenne : \(formatMinutes(Int(avgSession.rounded())))", bundle: bundle, locale: locale))
        }
        if let periodDays = averages.periodDayCount {
            lines.append(String(localized: "Jours actifs : \(averages.activeDayCount) sur \(periodDays)", bundle: bundle, locale: locale))
        } else {
            lines.append(String(localized: "Jours actifs : \(averages.activeDayCount)", bundle: bundle, locale: locale))
        }
        if !projects.isEmpty {
            lines.append("")
            lines.append(String(localized: "Répartition par projet :", bundle: bundle, locale: locale))
            for project in projects {
                lines.append("• \(project.name) : \(String(localized: "\(project.count) sessions · \(formatMinutes(project.minutes))", bundle: bundle, locale: locale))")
            }
        }
        if !taskEstimates.isEmpty {
            lines.append("")
            lines.append(String(localized: "Estimations et réalisé :", bundle: bundle, locale: locale))
            for item in taskEstimates {
                let sessionsText: String
                if let estimated = item.estimatedSessions {
                    sessionsText = String(localized: "\(item.completedSessions) / \(estimated) sessions", bundle: bundle, locale: locale)
                } else {
                    sessionsText = String(localized: "\(item.completedSessions) sessions · Sans estimation", bundle: bundle, locale: locale)
                }
                lines.append("• \(item.title) : \(sessionsText) (\(formatMinutes(item.recordedMinutes)))")
            }
        }
        return lines.joined(separator: "\n")
    }
}
