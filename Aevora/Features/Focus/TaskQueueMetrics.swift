import SwiftUI
import SwiftData

struct TaskQueueMetrics {
    let projectsByID: [UUID: FocusProject]
    let counts: [UUID: Int]
    let recordedMinutes: [UUID: Int]
    let lastSessionDate: [UUID: Date]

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

        var counts: [UUID: Int] = [:]
        var recordedMinutes: [UUID: Int] = [:]
        var lastSessionDate: [UUID: Date] = [:]
        for session in sessions {
            guard let sessionID = session.sessionID,
                  let taskID = taskBySessionID[sessionID] else { continue }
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
            lastSessionDate: lastSessionDate
        )
    }
}
