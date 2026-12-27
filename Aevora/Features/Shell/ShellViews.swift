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
            guard week.contains(session.startedAt), let id = session.sessionID, !deleted.contains(id),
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
        } else if service.isEnabled, let date = service.lastSyncedAt {
            Label {
                Text("Synchronisé \(date, format: .relative(presentation: .named))")
            } icon: {
                Image(systemName: "arrow.triangle.2.circlepath")
            }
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
    var tasks: () -> AnyView
    @State private var sheet: Sheet?

    private enum Sheet: String, Identifiable {
        case tasks, projects
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            PlanScreen(onStartTask: onStartTask)
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button("Tâches", systemImage: "checklist") { sheet = .tasks }
                        #if os(iOS)
                        Button("Projets", systemImage: "folder") { sheet = .projects }
                        #endif
                    }
                }
        }
        .sheet(item: $sheet) { item in
            NavigationStack {
                Group {
                    switch item {
                    case .tasks: tasks()
                    case .projects: ProjectsScreen()
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Fermer") { sheet = nil } }
                }
            }
            #if os(macOS)
            .frame(minWidth: 640, minHeight: 520)
            #endif
        }
    }
}
