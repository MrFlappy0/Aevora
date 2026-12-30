import SwiftData
import SwiftUI

/// "Projects, this week" at the foot of the sidebar list.
struct SidebarProjects: View {
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Environment(\.calendar) private var calendar

    var body: some View {
        let minutes = weekMinutes
        if !projects.isEmpty {
            Section("Projets, cette semaine") {
                ForEach(projects) { project in
                    HStack(spacing: 8) {
                        Circle().fill(Color.aevoraProject(project.id)).frame(width: 8, height: 8)
                        Text(project.name).lineLimit(1)
                        Spacer(minLength: 8)
                        Text(FocusHours.text(minutes[project.id] ?? 0))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .font(.callout)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var weekMinutes: [UUID: Int] {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: .now) else { return [:] }
        var projectBySession: [UUID: UUID] = [:]
        var deleted: Set<UUID> = []
        for entry in organization {
            projectBySession[entry.sessionID] = entry.projectID
            if entry.deletedAt != nil { deleted.insert(entry.sessionID) }
        }
        return sessions.reduce(into: [:]) { result, session in
            guard session.startedAt >= week.start, session.startedAt < week.end, let id = session.sessionID, !deleted.contains(id),
                  let project = projectBySession[id] else { return }
            result[project, default: 0] += session.durationMinutes
        }
    }
}

struct SidebarSyncFooter: View {
    var body: some View {
        let service = CloudSyncService.shared
        if service.isEnabled, !service.conflicts.isEmpty {
            Label("À vérifier : \(service.conflicts.count)", systemImage: "exclamationmark.triangle")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        } else if service.isEnabled, case .synced(let date) = service.syncState {
            Label {
                Text("Synchronisé \(date, format: .relative(presentation: .named))")
            } icon: {
                Image(systemName: "arrow.triangle.2.circlepath")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        } else if service.isEnabled {
            Label(service.syncState.shortStatus(locale: .current), systemImage: "icloud")
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        }
    }
}

/// The plan, with task and project management one tap away.
struct PlanContainer: View {
    var onStartTask: (FocusTask) -> Void
    let canPrepare: Bool
    var navigate: (AppRoute) -> Void

    var body: some View {
        NavigationStack {
            PlanScreen(onStartTask: onStartTask, canPrepare: canPrepare)
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button("Tâches", systemImage: "checklist") { navigate(.tasks) }
                        Button("Projets", systemImage: "folder") { navigate(.projects) }
                    }
                }
        }
    }
}
