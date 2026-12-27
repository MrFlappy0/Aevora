import Foundation
import Observation
import SwiftUI

/// One intention placed on a day. Local to this device: no SwiftData migration, no sync.
nonisolated struct PlanBlock: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var start: Date
    var minutes: Int
    var title: String
    var taskID: UUID?
    var projectID: UUID?

    var end: Date { start.addingTimeInterval(Double(minutes) * 60) }
}

@MainActor @Observable
final class PlanStore {
    static let shared = PlanStore(defaults: PlanStore.appDefaults)

    static var appDefaults: UserDefaults {
        let suite = ProcessInfo.processInfo.environment["AEVORA_ISOLATED_DEFAULTS_SUITE"] ?? ""
        return suite.isEmpty ? .standard : UserDefaults(suiteName: suite) ?? .standard
    }

    private static let blocksKey = "plan.blocks.v1"
    private static let budgetsKey = "plan.monthlyBudgetHours.v1"
    private let defaults: UserDefaults
    private(set) var blocks: [PlanBlock]
    /// Monthly budget in hours, keyed by project identifier.
    private(set) var budgets: [String: Int]

    init(defaults: UserDefaults) {
        self.defaults = defaults
        blocks = defaults.data(forKey: Self.blocksKey)
            .flatMap { try? JSONDecoder().decode([PlanBlock].self, from: $0) } ?? []
        budgets = defaults.dictionary(forKey: Self.budgetsKey) as? [String: Int] ?? [:]
    }

    func blocks(on day: Date, calendar: Calendar) -> [PlanBlock] {
        blocks.filter { calendar.isDate($0.start, inSameDayAs: day) }.sorted { $0.start < $1.start }
    }

    func save(_ block: PlanBlock) {
        if let index = blocks.firstIndex(where: { $0.id == block.id }) { blocks[index] = block }
        else { blocks.append(block) }
        persist()
    }

    func remove(_ id: UUID) {
        blocks.removeAll { $0.id == id }
        persist()
    }

    func budgetHours(for projectID: UUID) -> Int { budgets[projectID.uuidString] ?? 0 }

    func setBudgetHours(_ hours: Int, for projectID: UUID) {
        budgets[projectID.uuidString] = hours > 0 ? hours : nil
        defaults.set(budgets, forKey: Self.budgetsKey)
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(blocks) { defaults.set(data, forKey: Self.blocksKey) }
    }
}

/// What a day timeline shows: saved focus, calendar meetings and planned blocks.
nonisolated struct DayEntry: Identifiable, Equatable, Sendable {
    enum Kind: Sendable { case done, meeting, planned }
    var id: String
    var kind: Kind
    var start: Date
    var minutes: Int
    var title: String
    var projectID: UUID?

    var end: Date { start.addingTimeInterval(Double(minutes) * 60) }
}

nonisolated enum DayPlanner {
    /// Places waiting work in the free gaps of `window`, five minutes apart, in the given order.
    static func fill(
        _ waiting: [(taskID: UUID?, projectID: UUID?, title: String, minutes: Int)],
        busy: [DateInterval],
        window: DateInterval
    ) -> [PlanBlock] {
        var taken = busy.sorted { $0.start < $1.start }
        var result: [PlanBlock] = []
        for item in waiting {
            var start = window.start
            let length = Double(item.minutes) * 60
            for interval in taken where interval.end > start {
                if interval.start.timeIntervalSince(start) >= length { break }
                start = interval.end.addingTimeInterval(300)
            }
            guard start.addingTimeInterval(length) <= window.end else { continue }
            result.append(PlanBlock(start: start, minutes: item.minutes, title: item.title,
                                    taskID: item.taskID, projectID: item.projectID))
            taken.append(DateInterval(start: start, duration: length))
            taken.sort { $0.start < $1.start }
        }
        return result
    }
}

extension DayEntry {
    /// Merges the three sources for one day. Sessions in the bin are excluded by the caller's ids.
    @MainActor
    static func entries(
        on day: Date,
        calendar: Calendar,
        sessions: [PomodoroSession],
        organization: [SessionOrganization],
        blocks: [PlanBlock],
        meetings: [CalendarEventRecord]
    ) -> [DayEntry] {
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        let projects = Dictionary(organization.map { ($0.sessionID, $0.projectID) }, uniquingKeysWith: { first, _ in first })
        var result: [DayEntry] = []
        for (index, session) in sessions.enumerated() where calendar.isDate(session.startedAt, inSameDayAs: day) {
            if let id = session.sessionID, deleted.contains(id) { continue }
            result.append(DayEntry(id: "s\(session.sessionID?.uuidString ?? "\(index)")", kind: .done,
                                   start: session.startedAt, minutes: session.durationMinutes, title: session.title,
                                   projectID: session.sessionID.flatMap { projects[$0] ?? nil }))
        }
        for (index, event) in meetings.enumerated() where calendar.isDate(event.startDate, inSameDayAs: day) {
            // Aevora writes its own sessions to Calendar: never count them twice.
            if result.contains(where: { $0.title == event.title && abs($0.start.timeIntervalSince(event.startDate)) < 60 }) { continue }
            result.append(DayEntry(id: "m\(event.identifier ?? "\(index)")", kind: .meeting, start: event.startDate,
                                   minutes: max(1, Int(event.endDate.timeIntervalSince(event.startDate) / 60)), title: event.title))
        }
        for block in blocks where calendar.isDate(block.start, inSameDayAs: day) {
            result.append(DayEntry(id: block.id.uuidString, kind: .planned, start: block.start,
                                   minutes: block.minutes, title: block.title, projectID: block.projectID))
        }
        return result.sorted { $0.start < $1.start }
    }

    /// Timed events of the user's calendars, only when the calendar option is on and already allowed.
    @MainActor
    static func meetings(from start: Date, to end: Date) -> [CalendarEventRecord] {
        let manager = CalendarCoordinator.shared.calendarManager
        guard PlanStore.appDefaults.bool(forKey: "calendarEnabled"),
              manager.storeProvider.authorizationStatus == .fullAccess else { return [] }
        return manager.storeProvider.events(matchingStart: start, end: end)
            .filter { $0.endDate.timeIntervalSince($0.startDate) < 20 * 3600 }
    }
}

extension Color {
    /// Project colour used everywhere; grey without a project.
    static func aevoraProject(_ id: UUID?) -> Color {
        id.map { TaskQueueMetrics.projectColor(for: $0) } ?? .gray
    }
}

nonisolated enum FocusHours {
    /// "1 h 15", "45 min".
    static func text(_ minutes: Int) -> String {
        minutes < 60 ? "\(minutes) min" : minutes % 60 == 0 ? "\(minutes / 60) h" : String(format: "%d h %02d", minutes / 60, minutes % 60)
    }
}
