import Foundation

@MainActor
struct HistoryProjectSummary: Identifiable {
    let id: String
    let name: String
    let count: Int
    let minutes: Int

    static func summaries(sessions: [PomodoroSession], organization: [SessionOrganization]) -> [Self] {
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        var totals: [String: (name: String, count: Int, minutes: Int)] = [:]
        for session in sessions {
            let entry = session.sessionID.flatMap { metadata[$0] }
            guard entry?.deletedAt == nil else { continue }
            let key = entry?.projectID?.uuidString ?? "none"
            let name = entry.flatMap { $0.projectName.isEmpty ? nil : $0.projectName } ?? String(localized: "Sans projet")
            let previous = totals[key] ?? (name, 0, 0)
            totals[key] = (previous.name, previous.count + 1, previous.minutes + session.durationMinutes)
        }
        return totals.map { Self(id: $0.key, name: $0.value.name, count: $0.value.count, minutes: $0.value.minutes) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

/// Compares recorded focus sessions linked to a task against its optional session estimate.
/// Estimates remain strictly in sessions and are never converted to measured duration.
struct HistoryTaskEstimateSummary: Identifiable, Equatable {
    let id: UUID
    let title: String
    let projectName: String
    let completedSessions: Int
    let recordedMinutes: Int
    let estimatedSessions: Int?
    let isTaskCompleted: Bool

    @MainActor
    static func summaries(
        sessions: [PomodoroSession],
        organization: [SessionOrganization],
        tasks: [FocusTask]
    ) -> [Self] {
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        let taskLookup = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var totals: [UUID: (title: String, projectName: String, count: Int, minutes: Int)] = [:]
        for session in sessions {
            guard let entry = session.sessionID.flatMap({ metadata[$0] }),
                  entry.deletedAt == nil,
                  let taskID = entry.taskID else { continue }
            let previous = totals[taskID]
            let title = previous?.title ?? session.title
            let project = previous?.projectName ?? entry.projectName
            totals[taskID] = (title, project, (previous?.count ?? 0) + 1, (previous?.minutes ?? 0) + session.durationMinutes)
        }
        return totals.map { taskID, value in
            let task = taskLookup[taskID]
            let estimate = task.flatMap { $0.estimatedSessions > 0 ? $0.estimatedSessions : nil }
            return Self(
                id: taskID,
                title: value.title,
                projectName: value.projectName,
                completedSessions: value.count,
                recordedMinutes: value.minutes,
                estimatedSessions: estimate,
                isTaskCompleted: task?.completedAt != nil
            )
        }
        .sorted { lhs, rhs in
            if lhs.completedSessions != rhs.completedSessions {
                return lhs.completedSessions > rhs.completedSessions
            }
            return lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
        }
    }
}
