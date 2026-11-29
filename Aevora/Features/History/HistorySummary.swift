import Foundation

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
