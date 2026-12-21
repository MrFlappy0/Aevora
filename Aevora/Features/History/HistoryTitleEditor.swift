import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

struct HistoryTitleEditor: View {
    let session: PomodoroSession
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query(sort: \FocusTask.title) private var tasks: [FocusTask]
    @State private var title: String
    @State private var date: Date
    @State private var minutes: Int
    @State private var taskID: UUID?
    @State private var projectID: UUID?
    @State private var detail: WorkspaceArchive.Detail
    @State private var originalDetail: WorkspaceArchive.Detail?
    @State private var originalTaskID: UUID?
    @State private var originalProjectID: UUID?
    @State private var categories: [FocusCategory] = []
    @State private var activities: [FocusActivity] = []
    @State private var saveError: String?
    @State private var loaded = false
    @State private var loadFailed = false
    private let originalTitle: String
    private let originalDate: Date
    private let originalMinutes: Int

    init(session: PomodoroSession) {
        self.session = session
        originalTitle = session.title; originalDate = session.startedAt; originalMinutes = session.durationMinutes
        _title = State(initialValue: session.title)
        _date = State(initialValue: session.startedAt)
        _minutes = State(initialValue: session.durationMinutes)
        _detail = State(initialValue: .init(id: session.sessionID ?? UUID()))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Session") {
                    TextField("Titre", text: $title, axis: .vertical)
                    DatePicker("Date", selection: $date, in: ...Date.now)
                    Stepper("Durée : \(minutes) min", value: $minutes, in: 1...100_000)
                }
                Section("Attribution") {
                    Picker("Tâche", selection: $taskID) {
                        Text("Session libre").tag(nil as UUID?)
                        ForEach(tasks) { Text($0.title).tag(Optional($0.id)) }
                    }
                    Picker("Projet", selection: $projectID) {
                        Text("Sans projet").tag(nil as UUID?)
                        ForEach(projects) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Picker("Catégorie", selection: $detail.categoryID) {
                        Text("Sans catégorie").tag(nil as UUID?)
                        ForEach(categories) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Picker("Activité", selection: $detail.activityID) {
                        Text("Session libre").tag(nil as UUID?)
                        ForEach(activities) { Text($0.name).tag(Optional($0.id)) }
                    }
                }
                CalendarSessionPanel(session: session) {
                    guard let id = session.sessionID,
                          let current = try? WorkspaceStore.detail(id, in: modelContext) else { return }
                    detail.id = id
                    originalDetail?.id = id
                    detail.calendarState = current.calendarState
                    detail.calendarReference = current.calendarReference
                    originalDetail?.calendarState = current.calendarState
                    originalDetail?.calendarReference = current.calendarReference
                }
                Section("Notes") {
                    TextEditor(text: $detail.notes).frame(minHeight: 120)
                    Text("Privées. Jamais affichées sur les widgets ou l’écran verrouillé.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let saveError {
                    Section("Enregistrement impossible") { Text(saveError).foregroundStyle(.red) }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Modifier la session")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }
                        .disabled(loadFailed || TitleValidation.normalize(title).isEmpty || detail.notes.utf8.count > 32_768)
                }
            }
            .onAppear {
                guard !loaded else { return }; loaded = true
                do {
                    let metadata = try modelContext.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == session.sessionID }
                    taskID = metadata?.taskID; projectID = metadata?.projectID
                    originalTaskID = taskID; originalProjectID = projectID
                    if let id = session.sessionID { detail = try WorkspaceStore.detail(id, in: modelContext) }
                    originalDetail = detail
                    if WorkspaceStore.supported(in: modelContext) {
                        categories = try modelContext.fetch(FetchDescriptor<FocusCategory>())
                        activities = try modelContext.fetch(FetchDescriptor<FocusActivity>())
                    }
                } catch { saveError = error.localizedDescription; loadFailed = true }
            }
        }
        .frame(minWidth: 300, minHeight: 400)
    }

    private func save() {
        do {
            guard session.title == originalTitle, session.startedAt == originalDate, session.durationMinutes == originalMinutes else {
                throw LocalBackup.BackupError.invalid(String(localized: "La session a changé. Ferme l’éditeur et réessaie."))
            }
            let metadata = try modelContext.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == session.sessionID }
            guard metadata?.taskID == originalTaskID, metadata?.projectID == originalProjectID else {
                throw LocalBackup.BackupError.invalid(String(localized: "La session a changé. Ferme l’éditeur et réessaie."))
            }
            var updated = detail
            updated.categoryName = categories.first { $0.id == detail.categoryID }?.name ?? ""
            updated.activityName = activities.first { $0.id == detail.activityID }?.name ?? ""
            let notesChanged = updated.notes != originalDetail?.notes
            try WorkspaceStore.editHistory(session: session, title: title, date: date, minutes: minutes,
                                           taskID: taskID, projectID: projectID, detail: updated, in: modelContext, expectedDetail: originalDetail)
            CloudSyncService.shared.scheduleSync()
            if notesChanged, let id = session.sessionID {
                CalendarCoordinator.shared.historyCalendar?.updateLinkedEventNotes(for: id, note: updated.notes)
            }
            dismiss()
        } catch { saveError = error.localizedDescription }
    }
}

#Preview("Correction du titre") {
    HistoryTitleEditor(session: PomodoroSession(title: "Préparer la prochaine journée", startedAt: .now, durationMinutes: 25))
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
}
