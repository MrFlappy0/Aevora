import SwiftUI
import SwiftData

struct ProjectEditorScreen: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var tasks: [FocusTask]
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @State private var searchText = ""
    @State private var name = ""
    @State private var editing: FocusProject?
    @State private var errorMessage: String?

    private var validationIssue: TitleValidation.Issue? {
        if case .failure(let issue) = TitleValidation.validateRequired(name) {
            return issue
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(editing == nil ? "Nouveau projet" : "Renommer le projet") {
                    TextField("Nom du projet", text: $name, axis: .vertical)
                    if !TitleValidation.normalize(name).isEmpty,
                       case .tooLongUTF8 = validationIssue,
                       let message = validationIssue?.localizedDescription {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(palette.statusText(for: .destructive))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button("Enregistrer") { save() }.disabled(validationIssue != nil)
                    if editing != nil {
                        Button("Annuler le renommage") { editing = nil; name = "" }
                    }
                    Text("Renommer un projet ne modifie pas son nom dans les sessions déjà commencées.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Projets") {
                    ForEach(projects.filter { searchText.isEmpty || $0.name.localizedStandardContains(searchText) }) { project in
                        projectRow(project)
                    }
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(palette.statusText(for: .destructive)) }
            }
            .formStyle(.grouped)
            .searchable(text: $searchText, prompt: "Rechercher une tâche ou un projet")
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Projets")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } }
            }
        }
        .frame(minWidth: 300, minHeight: 340)
    }

    private func save() {
        do {
            try OrganizationStore.saveProject(editing, name: name, in: context)
            CloudSyncService.shared.scheduleSync()
            editing = nil
            name = ""
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func projectRow(_ project: FocusProject) -> some View {
        Button {
            editing = project
            name = project.name
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Circle()
                    .fill(TaskQueueMetrics.projectColor(for: project.id))
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(project.name)
                        .font(.body)
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    LabeledContent("Tâches", value: activeTaskCount(project.id).formatted())
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("\(recordedProjectMinutes(project.id)) min")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Renommer le projet")
    }

    private func recordedProjectMinutes(_ projectID: UUID) -> Int {
        let ids = Set(organization.filter { $0.projectID == projectID && $0.deletedAt == nil }.map(\.sessionID))
        return sessions.reduce(0) { total, session in
            guard let id = session.sessionID, ids.contains(id) else { return total }
            return total + session.durationMinutes
        }
    }

    private func activeTaskCount(_ projectID: UUID) -> Int {
        tasks.filter { $0.projectID == projectID && $0.completedAt == nil }.count
    }
}
