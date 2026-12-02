import Foundation

@MainActor
struct HistoryProjectSummary: Identifiable {
    let id: String
    let name: String
    let count: Int
    let minutes: Int

    static func summaries(sessions: [PomodoroSession], organization: [SessionOrganization]) -> [Self] {
        var metadata: [UUID: SessionOrganization] = [:]
        metadata.reserveCapacity(organization.count)
        for entry in organization {
            let sessionID = entry.sessionID
            if metadata[sessionID] == nil {
                metadata[sessionID] = entry
            }
        }
        return summaries(sessions: sessions, metadata: metadata)
    }

    static func summaries(sessions: [PomodoroSession], metadata: [UUID: SessionOrganization]) -> [Self] {
        var totals: [UUID?: (name: String, count: Int, minutes: Int)] = [:]
        var fallbackProjectName: String?
        for session in sessions {
            let entry = session.sessionID.flatMap { metadata[$0] }
            guard entry?.deletedAt == nil else { continue }
            let projectID = entry?.projectID
            if let index = totals.index(forKey: projectID) {
                totals.values[index].count += 1
                totals.values[index].minutes += session.durationMinutes
            } else {
                let name: String
                if let entryName = entry?.projectName, !entryName.isEmpty {
                    name = entryName
                } else {
                    let resolved = fallbackProjectName ?? String(localized: "Sans projet")
                    fallbackProjectName = resolved
                    name = resolved
                }
                totals[projectID] = (name, 1, session.durationMinutes)
            }
        }
        return totals.map { key, value in
            Self(id: key?.uuidString ?? "none", name: value.name, count: value.count, minutes: value.minutes)
        }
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
        var metadata: [UUID: SessionOrganization] = [:]
        metadata.reserveCapacity(organization.count)
        for entry in organization {
            let sessionID = entry.sessionID
            if metadata[sessionID] == nil {
                metadata[sessionID] = entry
            }
        }
        return summaries(sessions: sessions, metadata: metadata, tasks: tasks)
    }

    @MainActor
    static func summaries(
        sessions: [PomodoroSession],
        metadata: [UUID: SessionOrganization],
        tasks: [FocusTask]
    ) -> [Self] {
        var taskLookup: [UUID: FocusTask] = [:]
        taskLookup.reserveCapacity(tasks.count)
        for task in tasks {
            let id = task.id
            if taskLookup[id] == nil {
                taskLookup[id] = task
            }
        }
        var totals: [UUID: (title: String, projectName: String, count: Int, minutes: Int)] = [:]
        for session in sessions {
            guard let entry = session.sessionID.flatMap({ metadata[$0] }),
                  entry.deletedAt == nil,
                  let taskID = entry.taskID else { continue }
            if let index = totals.index(forKey: taskID) {
                totals.values[index].count += 1
                totals.values[index].minutes += session.durationMinutes
            } else {
                totals[taskID] = (session.title, entry.projectName, 1, session.durationMinutes)
            }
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
