import SwiftUI
import SwiftData

struct TaskEditor: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    let task: FocusTask?
    let position: Int
    @State private var title: String
    @State private var projectID: UUID?
    @State private var estimate: Int
    @State private var errorMessage: String?

    init(task: FocusTask?, position: Int) {
        self.task = task
        self.position = position
        _title = State(initialValue: task?.title ?? "")
        _projectID = State(initialValue: task?.projectID)
        _estimate = State(initialValue: task?.estimatedSessions ?? 0)
    }

    private var validationIssue: TitleValidation.Issue? {
        if case .failure(let issue) = TitleValidation.validateRequired(title) {
            return issue
        }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Titre de la tâche", text: $title, axis: .vertical)
                        .accessibilityIdentifier("focus.task.editor.title")
                    if !TitleValidation.normalize(title).isEmpty,
                       case .tooLongUTF8 = validationIssue,
                       let message = validationIssue?.localizedDescription {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(palette.statusText(for: .destructive))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Picker("Projet", selection: $projectID) {
                        Text("Sans projet").tag(nil as UUID?)
                        ForEach(projects) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                Section {
                    Toggle("Objectif de sessions", isOn: Binding(get: { estimate > 0 }, set: { estimate = $0 ? max(1, estimate) : 0 }))
                    if estimate > 0 {
                        Stepper("Estimation : \(estimate) sessions", value: $estimate, in: 1...999)
                    }
                } footer: {
                    Text("Une estimation aide à préparer la journée. Le temps réellement concentré reste mesuré par le minuteur.")
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(palette.statusText(for: .destructive)) }
            }
            .formStyle(.grouped)
            .navigationTitle(task == nil ? "Nouvelle tâche" : "Modifier la tâche")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }.disabled(validationIssue != nil)
                }
            }
        }
        .frame(minWidth: 300, minHeight: 320)
    }

    private func save() {
        do {
            try OrganizationStore.saveTask(
                task,
                title: title,
                projectID: projectID,
                estimatedSessions: estimate,
                position: position,
                in: context
            )
            errorMessage = nil
            CloudSyncService.shared.scheduleSync()
            let enabled = spotlightIndexingEnabled
            let profiles = storedProfiles
            let modelContext = context
            Task {
                await SpotlightIndexer.sync(
                    enabled: enabled,
                    profilesData: profiles,
                    modelContext: modelContext,
                    skipIfAlreadyDisabled: true
                )
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
