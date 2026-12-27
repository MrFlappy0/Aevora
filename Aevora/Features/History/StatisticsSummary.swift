import Foundation

/// Figures of the statistics page, computed only from recorded sessions.
/// A session belongs entirely to its local start day and start hour.
nonisolated struct StatisticsSummary: Equatable, Sendable {
    struct Entry: Equatable, Sendable {
        var startedAt: Date
        var minutes: Int
        var projectID: UUID?
    }

    struct Bar: Identifiable, Equatable, Sendable {
        var date: Date
        var projectID: UUID?
        var minutes: Int
        var id: String { "\(date.timeIntervalSinceReferenceDate)|\(projectID?.uuidString ?? "none")" }
    }

    struct Cell: Hashable, Sendable {
        var weekday: Int
        var hour: Int
    }

    var total = 0
    var count = 0
    var averageMinutes: Int?
    var usualMinutes: Int?
    var longestStreak = 0
    var bars: [Bar] = []
    var cells: [Cell: Int] = [:]
    /// First hour of the two-hour window holding the most recorded minutes.
    var bestWindowStart: Int?
    /// Calendar weekday (1 = Sunday) holding the most recorded minutes.
    var strongestWeekday: Int?

    init(entries: [Entry], bucket: Calendar.Component, calendar: Calendar) {
        guard !entries.isEmpty else { return }
        count = entries.count
        var bars: [String: Bar] = [:]
        var hours = [Int](repeating: 0, count: 24)
        var weekdays = [Int](repeating: 0, count: 8)
        var activeDays: Set<Date> = []
        for entry in entries {
            total += entry.minutes
            let weekday = calendar.component(.weekday, from: entry.startedAt)
            let hour = calendar.component(.hour, from: entry.startedAt)
            hours[hour] += entry.minutes
            weekdays[weekday] += entry.minutes
            cells[Cell(weekday: weekday, hour: hour), default: 0] += entry.minutes
            activeDays.insert(calendar.startOfDay(for: entry.startedAt))
            let start = calendar.dateInterval(of: bucket, for: entry.startedAt)?.start ?? entry.startedAt
            let bar = Bar(date: start, projectID: entry.projectID, minutes: 0)
            bars[bar.id, default: bar].minutes += entry.minutes
        }
        self.bars = bars.values.sorted { $0.id < $1.id }
        averageMinutes = Int((Double(total) / Double(count)).rounded())
        let lengths = entries.map(\.minutes).sorted()
        usualMinutes = lengths[(lengths.count - 1) / 2]
        bestWindowStart = (0..<23).max { hours[$0] + hours[$0 + 1] < hours[$1] + hours[$1 + 1] }
        strongestWeekday = (1...7).max { weekdays[$0] < weekdays[$1] }

        var run = 0
        var previous: Date?
        for day in activeDays.sorted() {
            let follows = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) }
                .map { calendar.isDate($0, inSameDayAs: day) } ?? false
            run = follows ? run + 1 : 1
            longestStreak = max(longestStreak, run)
            previous = day
        }
    }
}
