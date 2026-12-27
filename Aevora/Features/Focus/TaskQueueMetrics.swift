import SwiftUI
import SwiftData

struct TaskQueueMetrics {
    let projectsByID: [UUID: FocusProject]
    let counts: [UUID: Int]
    let recordedMinutes: [UUID: Int]
    let lastSessionDate: [UUID: Date]
    let projectMinutes: [UUID: Int]

    /// Stable system color derived from the project identity, identical on every device.
    static func projectColor(for id: UUID) -> Color {
        let colors: [Color] = [.blue, .purple, .teal, .pink, .green, .indigo]
        let seed = withUnsafeBytes(of: id.uuid) { $0.reduce(0) { $0 + Int($1) } }
        return colors[seed % colors.count]
    }

    /// Pending or finished tasks grouped by existing project, then unassigned; input order is kept.
    func grouped(_ tasks: [FocusTask]) -> [TaskProjectGroup] {
        let byProject = Dictionary(grouping: tasks) { task in
            task.projectID.flatMap { projectsByID[$0]?.id }
        }
        var groups = projectsByID.values
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .compactMap { project in
                byProject[project.id].map { TaskProjectGroup(project: project, tasks: $0) }
            }
        if let unassigned = byProject[nil] {
            groups.append(TaskProjectGroup(project: nil, tasks: unassigned))
        }
        return groups
    }

    static func compute(
        projects: [FocusProject],
        sessions: [PomodoroSession],
        organization: [SessionOrganization]
    ) -> TaskQueueMetrics {
        var projectsByID: [UUID: FocusProject] = [:]
        projectsByID.reserveCapacity(projects.count)
        for project in projects where projectsByID[project.id] == nil {
            projectsByID[project.id] = project
        }

        var deletedSessionIDs: Set<UUID> = []
        var projectBySessionID: [UUID: UUID] = [:]
        var taskBySessionID: [UUID: UUID] = [:]
        taskBySessionID.reserveCapacity(organization.count)
        for entry in organization {
            if entry.deletedAt != nil {
                deletedSessionIDs.insert(entry.sessionID)
                taskBySessionID.removeValue(forKey: entry.sessionID)
            } else if !deletedSessionIDs.contains(entry.sessionID),
                      let taskID = entry.taskID,
                      taskBySessionID[entry.sessionID] == nil {
                taskBySessionID[entry.sessionID] = taskID
            }
        }

        for entry in organization where !deletedSessionIDs.contains(entry.sessionID) {
            if let projectID = entry.projectID { projectBySessionID[entry.sessionID] = projectID }
        }

        var projectMinutes: [UUID: Int] = [:]
        var counts: [UUID: Int] = [:]
        var recordedMinutes: [UUID: Int] = [:]
        var lastSessionDate: [UUID: Date] = [:]
        for session in sessions {
            guard let sessionID = session.sessionID else { continue }
            if let projectID = projectBySessionID[sessionID] {
                projectMinutes[projectID, default: 0] += session.durationMinutes
            }
            guard let taskID = taskBySessionID[sessionID] else { continue }
            counts[taskID, default: 0] += 1
            recordedMinutes[taskID, default: 0] += session.durationMinutes
            let startedAt = session.startedAt
            if let existing = lastSessionDate[taskID] {
                if startedAt > existing {
                    lastSessionDate[taskID] = startedAt
                }
            } else {
                lastSessionDate[taskID] = startedAt
            }
        }

        return TaskQueueMetrics(
            projectsByID: projectsByID,
            counts: counts,
            recordedMinutes: recordedMinutes,
            lastSessionDate: lastSessionDate,
            projectMinutes: projectMinutes
        )
    }
}

struct TaskProjectGroup: Identifiable {
    let project: FocusProject?
    let tasks: [FocusTask]
    var id: String { project?.id.uuidString ?? "none" }
}
