import Foundation
import Observation
import SwiftUI

/// Blocks and budgets of this device, kept in step with iCloud through `PlanSync`.
@MainActor @Observable
final class PlanStore {
    static let shared = PlanStore(defaults: PlanStore.appDefaults)

    static var appDefaults: UserDefaults {
        let suite = ProcessInfo.processInfo.environment["AEVORA_ISOLATED_DEFAULTS_SUITE"] ?? ""
        return suite.isEmpty ? .standard : UserDefaults(suiteName: suite) ?? .standard
    }

    private static let legacyBudgetsKey = "plan.monthlyBudgetHours.v1"
    private let defaults: UserDefaults
    /// Every block, removed ones included.
    private var stored: [PlanBlock]
    private var storedBudgets: [String: PlanBudget]

    var blocks: [PlanBlock] { stored.filter { $0.deletedAt == nil } }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        links = (try? JSONDecoder().decode([String: Link].self, from: defaults.data(forKey: Self.linksKey) ?? Data())) ?? [:]
        stored = PlanSync.blocks(defaults.data(forKey: PlanSync.blocksKey))
        storedBudgets = PlanSync.budgets(defaults.data(forKey: PlanSync.budgetsKey))
        if defaults.data(forKey: PlanSync.budgetsKey) == nil,
           let legacy = defaults.dictionary(forKey: Self.legacyBudgetsKey) as? [String: Int], !legacy.isEmpty {
            storedBudgets = legacy.mapValues { PlanBudget(hours: $0, updatedAt: .distantPast) }
            defaults.set(PlanSync.encode(storedBudgets), forKey: PlanSync.budgetsKey)
        }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: defaults,
                                               queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.reload() }
        }
    }

    /// Picks up what a synchronisation or an import wrote.
    func reload() {
        let blocks = PlanSync.blocks(defaults.data(forKey: PlanSync.blocksKey))
        if blocks != stored { stored = blocks }
        let budgets = PlanSync.budgets(defaults.data(forKey: PlanSync.budgetsKey))
        if budgets != storedBudgets { storedBudgets = budgets }
    }

    func blocks(on day: Date, calendar: Calendar) -> [PlanBlock] {
        blocks.filter { calendar.isDate($0.start, inSameDayAs: day) }.sorted { $0.start < $1.start }
    }

    // EventKit owns the date, title and lifetime. Keep only device-local associations.
    struct Link: Codable {
        let taskID: UUID?
        let projectID: UUID?
    }
    private static let linksKey = "plan.eventLinks.v1"
    private(set) var links: [String: Link] = [:]

    func link(_ identifier: String, taskID: UUID? = nil, projectID: UUID? = nil) {
        links[identifier] = Link(taskID: taskID, projectID: projectID)
        if let data = try? JSONEncoder().encode(links) { defaults.set(data, forKey: Self.linksKey) }
    }

    func schedule(_ blocks: [PlanBlock], calendarID: String) throws {
        if calendarID.isEmpty {
            addPlannedBlocks(blocks)
        } else {
            try CalendarCoordinator.shared.calendarManager.addPlanBlocks(blocks, to: calendarID)
        }
    }

    func save(_ block: PlanBlock) {
        var block = block
        block.updatedAt = .now
        if let index = stored.firstIndex(where: { $0.id == block.id }) { stored[index] = block }
        else { stored.append(block) }
        persist()
    }

    /// Commit the reviewed proposal in a single preferences write and sync request.
    func addPlannedBlocks(_ blocks: [PlanBlock]) {
        guard !blocks.isEmpty else { return }
        let now = Date.now
        stored.append(contentsOf: blocks.map { original in
            var block = original
            block.updatedAt = now
            return block
        })
        persist()
    }

    func remove(_ id: UUID) {
        guard let index = stored.firstIndex(where: { $0.id == id }) else { return }
        stored[index].deletedAt = .now
        stored[index].updatedAt = .now
        persist()
    }

    func budgetHours(for projectID: UUID) -> Int { storedBudgets[projectID.uuidString]?.hours ?? 0 }

    func setBudgetHours(_ hours: Int, for projectID: UUID) {
        storedBudgets[projectID.uuidString] = PlanBudget(hours: max(0, hours), updatedAt: .now)
        defaults.set(PlanSync.encode(storedBudgets), forKey: PlanSync.budgetsKey)
        requestSync()
    }

    private func persist() {
        if let data = PlanSync.encode(stored) { defaults.set(data, forKey: PlanSync.blocksKey) }
        requestSync()
    }

    private func requestSync() {
        if self === Self.shared { CloudSyncService.shared.scheduleSync() }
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
    var taskID: UUID?
    var eventID: String?
    var isLocalBlock: Bool { kind == .planned && eventID == nil }

    var end: Date { start.addingTimeInterval(Double(minutes) * 60) }
}

@MainActor enum DayCapacity {
    /// Average focused minutes over the worked days of the two weeks before `day`; nil below three days.
    static func typicalMinutes(before day: Date, sessions: [PomodoroSession], calendar: Calendar) -> Int? {
        let end = calendar.startOfDay(for: day)
        guard let start = calendar.date(byAdding: .day, value: -14, to: end) else { return nil }
        var days: [Date: Int] = [:]
        for session in sessions where session.startedAt >= start && session.startedAt < end {
            days[calendar.startOfDay(for: session.startedAt), default: 0] += session.durationMinutes
        }
        return days.count >= 3 ? days.values.reduce(0, +) / days.count : nil
    }

    static func isHeavy(planned: Int, typical: Int) -> Bool { planned * 4 > typical * 5 }
}

nonisolated enum DayPlanner {
    static func estimate(sessions: Int, focusMinutes: Int) -> Int {
        min(180, max(1, min(180, sessions)) * AevoraDialScale.clampedMinutes(focusMinutes))
    }

    /// Places waiting work in the free gaps of `window`, five minutes apart, in the given order.
    static func fill(
        _ waiting: [(taskID: UUID?, projectID: UUID?, title: String, minutes: Int)],
        busy: [DateInterval],
        window: DateInterval
    ) -> [PlanBlock] {
        var taken = busy.sorted { $0.start < $1.start }
        var result: [PlanBlock] = []
        for item in waiting {
            guard item.minutes > 0 else { continue }
            var start = window.start
            let length = Double(item.minutes) * 60
            for interval in taken where interval.end.addingTimeInterval(300) > start {
                if interval.start.timeIntervalSince(start) >= length + 300 { break }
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
        let dayStart = calendar.startOfDay(for: day)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart
        for (index, event) in meetings.enumerated() where event.startDate < dayEnd && event.endDate > dayStart {
            if result.contains(where: { $0.kind == .done && $0.title == event.title && abs($0.start.timeIntervalSince(event.startDate)) < 60 }) { continue }
            let start = max(event.startDate, dayStart)
            let end = min(event.endDate, dayEnd)
            let occurrence = "\(event.identifier ?? String(index))-\(event.startDate.timeIntervalSinceReferenceDate)"
            let link = event.identifier.flatMap { PlanStore.shared.links[$0] }
            result.append(DayEntry(id: "m\(occurrence)", kind: link == nil ? .meeting : .planned, start: start,
                                   minutes: max(1, Int(ceil(end.timeIntervalSince(start) / 60))), title: event.title,
                                   projectID: link?.projectID, taskID: link?.taskID, eventID: event.identifier))
        }
        for block in blocks where calendar.isDate(block.start, inSameDayAs: day) {
            result.append(DayEntry(id: block.id.uuidString, kind: .planned, start: block.start,
                                   minutes: block.minutes, title: block.title, projectID: block.projectID, taskID: block.taskID))
        }
        return result.sorted { $0.start < $1.start }
    }

    /// Timed events of the user's calendars, only when the calendar option is on and already allowed.
    @MainActor
    static func meetings(from start: Date, to end: Date) -> [CalendarEventRecord] {
        let manager = CalendarCoordinator.shared.calendarManager
        let defaults = PlanStore.appDefaults
        let visible = defaults.object(forKey: "plan.showCalendar.v1") as? Bool ?? defaults.bool(forKey: "calendarEnabled")
        guard visible,
              manager.storeProvider.authorizationStatus == .fullAccess else { return [] }
        return manager.storeProvider.events(matchingStart: start, end: end)
            .filter { !$0.isAllDay && $0.endDate > $0.startDate }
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
