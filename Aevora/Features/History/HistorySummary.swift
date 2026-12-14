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
        var entries: [UUID: SessionOrganization] = [:]
        entries.reserveCapacity(organization.count)
        for entry in organization {
            let sessionID = entry.sessionID
            if entries[sessionID] == nil {
                entries[sessionID] = entry
            }
        }
        return records(sessions: sessions, metadata: entries)
    }

    static func records(sessions: [PomodoroSession], metadata: [UUID: SessionOrganization]) -> [Record] {
        var result: [Record] = []
        result.reserveCapacity(sessions.count)
        for session in sessions {
            let entry = session.sessionID.flatMap { metadata[$0] }
            guard entry?.deletedAt == nil else { continue }
            result.append(
                Record(
                    id: session.sessionID,
                    title: session.title,
                    startedAt: session.startedAt,
                    minutes: session.durationMinutes,
                    project: entry?.projectName ?? ""
                )
            )
        }
        return result
    }

    static func csv(sessions: [PomodoroSession]) -> String {
        csv(records: records(sessions: sessions))
    }

    /// Quote every field, including newlines and quotes in user-entered task names.
    nonisolated static func csv(records: [Record]) -> String {
        var bytes: [UInt8] = []
        bytes.reserveCapacity(40 + records.count * 84)
        bytes.append(contentsOf: "identifiant,titre,debut,duree_minutes,projet".utf8)

        let quote: UInt8 = 0x22 // "
        let comma: UInt8 = 0x2C // ,
        let apostrophe: UInt8 = 0x27 // '
        let cr: UInt8 = 0x0D
        let lf: UInt8 = 0x0A
        let hexDigits: StaticString = "0123456789ABCDEF"

        @inline(__always)
        func appendQuotedString(_ value: String) {
            bytes.append(quote)
            if let first = value.unicodeScalars.first, "=+-@\t\r\n".unicodeScalars.contains(first) {
                bytes.append(apostrophe)
            }
            if value.utf8.contains(quote) {
                for b in value.utf8 {
                    if b == quote {
                        bytes.append(quote)
                    }
                    bytes.append(b)
                }
            } else {
                bytes.append(contentsOf: value.utf8)
            }
            bytes.append(quote)
        }

        @inline(__always)
        func appendTwoDigits(_ value: Int) {
            bytes.append(UInt8(48 + (value / 10)))
            bytes.append(UInt8(48 + (value % 10)))
        }

        @inline(__always)
        func appendFourDigits(_ value: Int) {
            bytes.append(UInt8(48 + (value / 1000)))
            bytes.append(UInt8(48 + ((value / 100) % 10)))
            bytes.append(UInt8(48 + ((value / 10) % 10)))
            bytes.append(UInt8(48 + (value % 10)))
        }

        @inline(__always)
        func appendHexByte(_ byte: UInt8) {
            hexDigits.withUTF8Buffer { hex in
                bytes.append(hex[Int(byte >> 4)])
                bytes.append(hex[Int(byte & 0x0F)])
            }
        }

        @inline(__always)
        func appendQuotedUUID(_ uuid: UUID?) {
            bytes.append(quote)
            if let uuid {
                let b = uuid.uuid
                appendHexByte(b.0); appendHexByte(b.1); appendHexByte(b.2); appendHexByte(b.3)
                bytes.append(0x2D)
                appendHexByte(b.4); appendHexByte(b.5)
                bytes.append(0x2D)
                appendHexByte(b.6); appendHexByte(b.7)
                bytes.append(0x2D)
                appendHexByte(b.8); appendHexByte(b.9)
                bytes.append(0x2D)
                appendHexByte(b.10); appendHexByte(b.11); appendHexByte(b.12); appendHexByte(b.13); appendHexByte(b.14); appendHexByte(b.15)
            }
            bytes.append(quote)
        }

        @inline(__always)
        func appendQuotedISO8601(_ date: Date) {
            let interval = date.timeIntervalSince1970
            guard interval.isFinite, interval >= -62_167_219_200, interval < 253_402_300_800 else {
                appendQuotedString(date.ISO8601Format())
                return
            }
            let epochSeconds = Int64(floor(interval))
            var days = epochSeconds / 86_400
            var secOfDay = epochSeconds - days * 86_400
            if secOfDay < 0 {
                days -= 1
                secOfDay += 86_400
            }
            let z = days + 719_468
            let era = (z >= 0 ? z : z - 146_096) / 146_097
            let doe = z - era * 146_097
            let yoe = (doe - doe / 1_460 + doe / 36_524 - doe / 146_096) / 365
            let rawYear = yoe + era * 400
            let daysInPriorYears = 365 * yoe + yoe / 4 - yoe / 100
            let doy = doe - daysInPriorYears
            let mp = (5 * doy + 2) / 153
            let day = Int(doy - (153 * mp + 2) / 5 + 1)
            let month = Int(mp + (mp < 10 ? 3 : -9))
            let year = Int(rawYear + (month <= 2 ? 1 : 0))
            let hour = Int(secOfDay / 3_600)
            let minute = Int((secOfDay % 3_600) / 60)
            let second = Int(secOfDay % 60)

            bytes.append(quote)
            appendFourDigits(year)
            bytes.append(0x2D)
            appendTwoDigits(month)
            bytes.append(0x2D)
            appendTwoDigits(day)
            bytes.append(0x54) // T
            appendTwoDigits(hour)
            bytes.append(0x3A) // :
            appendTwoDigits(minute)
            bytes.append(0x3A)
            appendTwoDigits(second)
            bytes.append(0x5A) // Z
            bytes.append(quote)
        }

        @inline(__always)
        func appendQuotedInt(_ value: Int) {
            bytes.append(quote)
            if value < 0 {
                bytes.append(apostrophe)
                bytes.append(contentsOf: String(value).utf8)
            } else if value == 0 {
                bytes.append(0x30)
            } else {
                var v = value
                var digits: [UInt8] = []
                digits.reserveCapacity(12)
                while v > 0 {
                    digits.append(UInt8(48 + (v % 10)))
                    v /= 10
                }
                for digit in digits.reversed() {
                    bytes.append(digit)
                }
            }
            bytes.append(quote)
        }

        for record in records {
            bytes.append(cr)
            bytes.append(lf)
            appendQuotedUUID(record.id)
            bytes.append(comma)
            appendQuotedString(record.title)
            bytes.append(comma)
            appendQuotedISO8601(record.startedAt)
            bytes.append(comma)
            appendQuotedInt(record.minutes)
            bytes.append(comma)
            appendQuotedString(record.project)
        }
        return String(decoding: bytes, as: UTF8.self)
    }
}

/// Calendar-based days keep weekly totals correct across time zones and DST changes.
struct HistoryDaySummary: Identifiable {
    let date: Date
    let minutes: Int
    var id: Date { date }

    @inline(__always)
    private static func bucketIndex(for timestamp: TimeInterval, in starts: [TimeInterval]) -> Int {
        var low = 0
        var high = starts.count
        while low + 1 < high {
            let mid = low + ((high - low) >> 1)
            if starts[mid] <= timestamp {
                low = mid
            } else {
                high = mid
            }
        }
        return low
    }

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
        guard !dates.isEmpty else { return [] }
        let starts = dates.map(\.timeIntervalSinceReferenceDate)
        let intervalStart = interval.start.timeIntervalSinceReferenceDate
        let intervalEnd = interval.end.timeIntervalSinceReferenceDate
        var totals = [Int](repeating: 0, count: dates.count)
        for session in sessions {
            let ts = session.startedAt.timeIntervalSinceReferenceDate
            guard ts >= intervalStart && ts < intervalEnd else { continue }
            let idx = bucketIndex(for: ts, in: starts)
            totals[idx] += session.durationMinutes
        }
        return dates.indices.map { Self(date: dates[$0], minutes: totals[$0]) }
    }

    @MainActor
    static func lastSevenDays(sessions: [PomodoroSession], now: Date, calendar: Calendar) -> [Self] {
        let today = calendar.startOfDay(for: now)
        let days = (-6...0).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        guard let first = days.first, let end = calendar.date(byAdding: .day, value: 1, to: today) else { return [] }
        let starts = days.map(\.timeIntervalSinceReferenceDate)
        let firstTs = first.timeIntervalSinceReferenceDate
        let endTs = end.timeIntervalSinceReferenceDate
        var totals = [Int](repeating: 0, count: days.count)
        for session in sessions {
            let ts = session.startedAt.timeIntervalSinceReferenceDate
            guard ts >= firstTs && ts < endTs else { continue }
            let idx = bucketIndex(for: ts, in: starts)
            totals[idx] += session.durationMinutes
        }
        return days.indices.map { Self(date: days[$0], minutes: totals[$0]) }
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
        var activeDays = Set<TimeInterval>()
        var cachedDayStart = Double.nan
        var cachedDayEnd = Double.nan
        for session in sessions {
            total += session.durationMinutes
            let startedAt = session.startedAt
            let ts = startedAt.timeIntervalSinceReferenceDate
            if ts >= cachedDayStart && ts < cachedDayEnd {
                continue
            }
            if let dayInterval = calendar.dateInterval(of: .day, for: startedAt) {
                cachedDayStart = dayInterval.start.timeIntervalSinceReferenceDate
                cachedDayEnd = dayInterval.end.timeIntervalSinceReferenceDate
                activeDays.insert(cachedDayStart)
            } else {
                activeDays.insert(calendar.startOfDay(for: startedAt).timeIntervalSinceReferenceDate)
            }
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
        var counts = [Int](repeating: 0, count: 8)
        var totals = [Int](repeating: 0, count: 8)
        var cachedDayStart = Double.nan
        var cachedDayEnd = Double.nan
        var cachedWeekday = 1
        for session in sessions {
            let startedAt = session.startedAt
            let ts = startedAt.timeIntervalSinceReferenceDate
            let day: Int
            if ts >= cachedDayStart && ts < cachedDayEnd {
                day = cachedWeekday
            } else if let dayInterval = calendar.dateInterval(of: .day, for: startedAt) {
                cachedDayStart = dayInterval.start.timeIntervalSinceReferenceDate
                cachedDayEnd = dayInterval.end.timeIntervalSinceReferenceDate
                let resolved = calendar.component(.weekday, from: startedAt)
                cachedWeekday = resolved
                day = resolved
            } else {
                day = calendar.component(.weekday, from: startedAt)
            }
            if day >= 1 && day <= 7 {
                counts[day] += 1
                totals[day] += session.durationMinutes
            }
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
                        count: counts[day], minutes: totals[day])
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
        var counts = [Int](repeating: 0, count: 24)
        var totals = [Int](repeating: 0, count: 24)
        for session in sessions {
            let hour = calendar.component(.hour, from: session.startedAt)
            if hour >= 0 && hour < 24 {
                counts[hour] += 1
                totals[hour] += session.durationMinutes
            }
        }
        return (0..<24).map { hour in
            Self(hour: hour, count: counts[hour], minutes: totals[hour])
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
        var dayDates: [Date] = []
        dayDates.reserveCapacity(366)
        var cursor = yearInterval.start
        while cursor < yearInterval.end {
            dayDates.append(cursor)
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        guard !dayDates.isEmpty else { return [] }
        let dayStarts = dayDates.map(\.timeIntervalSinceReferenceDate)
        let yearStart = yearInterval.start.timeIntervalSinceReferenceDate
        let yearEnd = yearInterval.end.timeIntervalSinceReferenceDate
        var counts = [Int](repeating: 0, count: dayDates.count)
        var totals = [Int](repeating: 0, count: dayDates.count)
        for session in sessions {
            let ts = session.startedAt.timeIntervalSinceReferenceDate
            guard ts >= yearStart && ts < yearEnd else { continue }
            var low = 0
            var high = dayStarts.count
            while low + 1 < high {
                let mid = low + ((high - low) >> 1)
                if dayStarts[mid] <= ts {
                    low = mid
                } else {
                    high = mid
                }
            }
            counts[low] += 1
            totals[low] += session.durationMinutes
        }
        return dayDates.indices.map { idx in
            let minutes = totals[idx]
            return HistoryHeatmapDay(
                date: dayDates[idx],
                count: counts[idx],
                minutes: minutes,
                level: HistoryHeatmapDay.intensityLevel(for: minutes)
            )
        }
    }

    /// Open the current year near this month, and past years near their last activity.
    /// This changes only the viewport, never the annual aggregate or selected day.
    static func initialColumn(in columns: [[HistoryHeatmapDay?]], now: Date = .now,
                              calendar: Calendar = .current) -> Int? {
        guard !columns.isEmpty else { return nil }
        if let current = columns.firstIndex(where: { column in
            column.contains { day in
                day.map { calendar.isDate($0.date, equalTo: now, toGranularity: .month) } ?? false
            }
        }) { return current }
        return columns.lastIndex(where: { column in column.contains { ($0?.minutes ?? 0) > 0 } }) ?? 0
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
        var days = Set<TimeInterval>()
        let weekStart = weekInterval.start.timeIntervalSinceReferenceDate
        let weekEnd = weekInterval.end.timeIntervalSinceReferenceDate
        var cachedDayStart = Double.nan
        var cachedDayEnd = Double.nan
        for session in sessions {
            let startedAt = session.startedAt
            let ts = startedAt.timeIntervalSinceReferenceDate
            guard ts >= weekStart && ts < weekEnd else { continue }
            total += session.durationMinutes
            if ts >= cachedDayStart && ts < cachedDayEnd {
                continue
            }
            if let dayInterval = calendar.dateInterval(of: .day, for: startedAt) {
                cachedDayStart = dayInterval.start.timeIntervalSinceReferenceDate
                cachedDayEnd = dayInterval.end.timeIntervalSinceReferenceDate
                days.insert(cachedDayStart)
            } else {
                days.insert(calendar.startOfDay(for: startedAt).timeIntervalSinceReferenceDate)
            }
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

/// Local calendar week; current week compares the same calendar-day prefix, including today.
@MainActor
struct HistoryWeeklyReview {
    let interval: DateInterval
    let comparisonInterval: DateInterval
    let sessions: [PomodoroSession]
    let days: [HistoryDaySummary]
    let minutes: Int
    let previousMinutes: Int
    let activeDays: Int
    let leadingActivity: String?
    let leadingStartHour: Int?

    static func decodeDetails(
        _ storedDetails: [SessionDetail],
        for sessions: [PomodoroSession],
        reference: Date,
        now: Date,
        calendar: Calendar
    ) -> [UUID: WorkspaceArchive.Detail] {
        let weekInterval = displayedInterval(reference: reference, now: now, calendar: calendar)
        let sessionIDs = Set(sessions.lazy
            .filter { $0.startedAt >= weekInterval.start && $0.startedAt < weekInterval.end }
            .compactMap(\.sessionID))
        guard !sessionIDs.isEmpty else { return [:] }

        let decoder = JSONDecoder()
        var details: [UUID: WorkspaceArchive.Detail] = [:]
        details.reserveCapacity(min(sessionIDs.count, storedDetails.count))
        for stored in storedDetails where sessionIDs.contains(stored.id) {
            guard let detail = try? decoder.decode(WorkspaceArchive.Detail.self, from: stored.payload) else { continue }
            if details[detail.id] == nil {
                details[detail.id] = detail
            }
        }
        return details
    }

    init(sessions source: [PomodoroSession], details: [UUID: WorkspaceArchive.Detail],
         reference: Date, now: Date, calendar: Calendar) {
        let displayedInterval = Self.displayedInterval(reference: reference, now: now, calendar: calendar)
        interval = displayedInterval
        let previousStart = calendar.date(byAdding: .weekOfYear, value: -1, to: displayedInterval.start) ?? displayedInterval.start
        let dayCount = calendar.dateComponents([.day], from: displayedInterval.start, to: displayedInterval.end).day ?? 0
        let previousInterval = DateInterval(start: previousStart,
            end: calendar.date(byAdding: .day, value: dayCount, to: previousStart) ?? previousStart)
        comparisonInterval = previousInterval
        let weekSessions = source.filter { $0.startedAt >= displayedInterval.start && $0.startedAt < displayedInterval.end }
        sessions = weekSessions
        days = HistoryDaySummary.days(sessions: weekSessions, interval: displayedInterval, calendar: calendar, component: .day)
        minutes = weekSessions.reduce(0) { $0 + $1.durationMinutes }
        previousMinutes = source.filter { $0.startedAt >= previousInterval.start && $0.startedAt < previousInterval.end }
            .reduce(0) { $0 + $1.durationMinutes }
        activeDays = Set(weekSessions.map { calendar.startOfDay(for: $0.startedAt) }).count
        var activities: [String: Int] = [:], hours: [Int: Int] = [:]
        for session in weekSessions {
            let detail = session.sessionID.flatMap { details[$0] }
            let name = detail?.activityName.isEmpty == false ? detail?.activityName : detail?.categoryName
            if let name, !name.isEmpty { activities[name, default: 0] += session.durationMinutes }
            hours[calendar.component(.hour, from: session.startedAt) / 2 * 2, default: 0] += session.durationMinutes
        }
        leadingActivity = activities.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.first?.key
        leadingStartHour = hours.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.first?.key
    }

    private static func displayedInterval(reference: Date, now: Date, calendar: Calendar) -> DateInterval {
        let week = calendar.dateInterval(of: .weekOfYear, for: reference)
            ?? DateInterval(start: calendar.startOfDay(for: reference), duration: 0)
        let isCurrentWeek = calendar.isDate(reference, equalTo: now, toGranularity: .weekOfYear)
        let end = isCurrentWeek
            ? min(week.end, calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? week.end)
            : week.end
        return DateInterval(start: week.start, end: end)
    }

    var percentageChange: Double? {
        previousMinutes > 0 ? Double(minutes - previousMinutes) / Double(previousMinutes) : nil
    }
}
