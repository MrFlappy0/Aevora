import SwiftUI
import SwiftData

struct WorkspaceScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FocusCategory.position) private var categories: [FocusCategory]
    @Query(sort: \FocusActivity.position) private var activities: [FocusActivity]
    @State private var showsArchived = false
    @State private var addingCategory = false
    @State private var addingActivity = false
    @State private var editingActivity: FocusActivity?
    @State private var editingCategory: FocusCategory?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(categories.filter { showsArchived || $0.archivedAt == nil }) { category in
                    Section {
                        ForEach(activities.filter { $0.categoryID == category.id && (showsArchived || $0.archivedAt == nil) }) { activity in
                            activityRow(activity)
                        }
                    } header: {
                        Button { editingCategory = category } label: {
                            Label(category.name, systemImage: category.archivedAt == nil ? "folder" : "archivebox")
                                .textCase(nil)
                        }
                    }
                }
                Section("Sans catégorie") {
                    ForEach(activities.filter { $0.categoryID == nil && (showsArchived || $0.archivedAt == nil) }) { activity in
                        activityRow(activity)
                    }
                }
                if activities.isEmpty {
                    ContentUnavailableView("Activités", systemImage: "square.grid.2x2",
                                           description: Text("Des activités récurrentes, sans quota ni échéance."))
                }
                Toggle("Afficher les archives", isOn: $showsArchived)
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle("Activités")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button("Nouvelle catégorie", systemImage: "folder.badge.plus") { addingCategory = true }
                        Button("Nouvelle activité", systemImage: "plus") { addingActivity = true }
                    } label: { Label("Ajouter", systemImage: "plus") }
                }
                ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } }
            }
            .sheet(isPresented: $addingCategory) { WorkspaceEditor(isCategory: true) }
            .sheet(isPresented: $addingActivity) { WorkspaceEditor(isCategory: false) }
            .sheet(item: $editingCategory) { WorkspaceEditor(isCategory: true, category: $0) }
            .sheet(item: $editingActivity) { WorkspaceEditor(isCategory: false, activity: $0) }
        }
        .frame(minWidth: 300, minHeight: 360)
    }

    private func activityRow(_ activity: FocusActivity) -> some View {
        Button { editingActivity = activity } label: {
            Label(activity.name, systemImage: activity.archivedAt != nil ? "archivebox" : activity.favorite ? "star.fill" : "circle")
                .foregroundStyle(.primary)
                .frame(minHeight: 32, alignment: .leading)
        }
    }
}

private struct WorkspaceEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FocusCategory.name) private var categories: [FocusCategory]
    let isCategory: Bool
    var category: FocusCategory?
    var activity: FocusActivity?
    @State private var name: String
    @State private var categoryID: UUID?
    @State private var favorite: Bool
    @State private var archived: Bool
    @State private var aliases: String
    @State private var position: Int
    @State private var error: String?

    init(isCategory: Bool, category: FocusCategory? = nil, activity: FocusActivity? = nil) {
        self.isCategory = isCategory; self.category = category; self.activity = activity
        _name = State(initialValue: category?.name ?? activity?.name ?? "")
        _categoryID = State(initialValue: activity?.categoryID)
        _favorite = State(initialValue: activity?.favorite ?? false)
        _archived = State(initialValue: (category?.archivedAt ?? activity?.archivedAt) != nil)
        _aliases = State(initialValue: activity?.aliases.joined(separator: ", ") ?? "")
        _position = State(initialValue: category?.position ?? activity?.position ?? 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nom", text: $name)
                if !isCategory {
                    Picker("Catégorie", selection: $categoryID) {
                        Text("Sans catégorie").tag(nil as UUID?)
                        ForEach(categories) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Toggle("Favori", isOn: $favorite)
                    TextField("Associations (séparées par des virgules)", text: $aliases, axis: .vertical)
                    Text("Ces associations sont utilisées uniquement après ton choix explicite.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Stepper("Ordre : \(position)", value: $position, in: 0...100_000)
                Toggle("Archiver", isOn: $archived)
                if let error { Text(error).foregroundStyle(.red) }
            }
            .formStyle(.grouped)
            .navigationTitle(isCategory ? "Catégorie" : "Activité")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }.disabled(TitleValidation.normalize(name).isEmpty)
                }
            }
        }
        .frame(minWidth: 300, minHeight: 360)
    }

    private func save() {
        do {
            let name = try TitleValidation.validateRequired(name).get()
            let isolated = ModelContext(context.container)
            isolated.autosaveEnabled = false
            if isCategory {
                let id = category?.id ?? UUID()
                let item = try isolated.fetch(FetchDescriptor<FocusCategory>()).first { $0.id == id } ?? FocusCategory(id: id, name: name)
                if item.modelContext == nil { isolated.insert(item) }
                item.name = name; item.position = position; item.archivedAt = archived ? (item.archivedAt ?? .now) : nil
            } else {
                let values = aliases.split(separator: ",").map { TitleValidation.normalize(String($0)) }.filter { !$0.isEmpty }
                guard values.count <= 100 else { throw LocalBackup.BackupError.invalid(String(localized: "Trop d’associations.")) }
                for value in values { _ = try TitleValidation.validateRequired(value).get() }
                let id = activity?.id ?? UUID()
                let item = try isolated.fetch(FetchDescriptor<FocusActivity>()).first { $0.id == id } ?? FocusActivity(id: id, name: name)
                if item.modelContext == nil { isolated.insert(item) }
                item.name = name; item.categoryID = categoryID; item.favorite = favorite
                item.position = position; item.aliases = TaskSuggestions.uniqueTitles(values, limit: 100)
                item.archivedAt = archived ? (item.archivedAt ?? .now) : nil
            }
            try isolated.save()
            CloudSyncService.shared.scheduleSync()
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

/// A private context editor. Merely viewing it never writes a note or changes attribution.
struct SessionContextEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("focusPreparationNote.v1") private var preparationNote = ""
    @AppStorage("selectedFocusActivityID.v1") private var selectedActivity = ""
    @Query(sort: \FocusActivity.position) private var activities: [FocusActivity]
    @Query private var categories: [FocusCategory]
    let sessionID: UUID?
    let titleQuery: String
    var onChooseTitle: ((String) -> Void)?
    var inlineNotesOnly = false
    @State private var notes = ""
    @State private var activityID: UUID?
    @State private var capturedID: UUID?
    @State private var loaded = false
    @State private var loadFailed = false
    @State private var originalSharedRevision: Int64?
    @State private var originalDetail: WorkspaceArchive.Detail?
    @State private var queuedDetail: WorkspaceArchive.Detail?
    @State private var error: String?

    var body: some View {
        Group {
            if inlineNotesOnly {
                inlineNotesEditor
            } else {
                sheetEditor
            }
        }
        .onAppear(perform: load)
        .onChange(of: CalendarCoordinator.shared.sharedFocus?.pending) { _, pending in
            sharedCommandChanged(pending: pending)
        }
        .frame(minWidth: inlineNotesOnly ? 0 : 300, minHeight: inlineNotesOnly ? 0 : 360)
    }

    private var inlineNotesEditor: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            HStack {
                Text("Notes").font(.headline)
                Spacer()
                Button("Enregistrer", systemImage: "checkmark") { save() }
                    .disabled(loadFailed || queuedDetail != nil || notes.utf8.count > 32_768)
            }
            TextEditor(text: $notes)
                .frame(minHeight: 112)
                .padding(6)
                .background(.background, in: RoundedRectangle(cornerRadius: AevoraRadius.compact))
                .overlay(RoundedRectangle(cornerRadius: AevoraRadius.compact).stroke(.quaternary, lineWidth: 0.75))
                .disabled(!loaded || loadFailed || queuedDetail != nil)
                .accessibilityIdentifier("focus.sessionNotes.editor")
            if queuedDetail != nil, let shared = CalendarCoordinator.shared.sharedFocus {
                SharedFocusStatusView(controller: shared)
            }
            if let error { Text(error).foregroundStyle(.red) }
        }
    }

    private var sheetEditor: some View {
        NavigationStack {
            Form {
                Section("Notes") {
                    TextEditor(text: $notes).frame(minHeight: 140).disabled(queuedDetail != nil)
                    Text("Privées. Jamais affichées sur les widgets ou l’écran verrouillé.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Activité") {
                    Picker("Activité", selection: $activityID) {
                        Text("Session libre").tag(nil as UUID?)
                        ForEach(WorkspaceStore.suggestions(titleQuery, activities: activities)) { activity in
                            let category = categories.first { $0.id == activity.categoryID }?.name ?? ""
                            Text(category.isEmpty ? activity.name : category + " › " + activity.name).tag(Optional(activity.id))
                        }
                        if let activityID, let selected = activities.first(where: { $0.id == activityID }),
                           !WorkspaceStore.suggestions(titleQuery, activities: activities).contains(where: { $0.id == activityID }) {
                            Text(selected.name).tag(Optional(selected.id))
                        }
                    }
                    .disabled(queuedDetail != nil)
                }
                if queuedDetail != nil, let shared = CalendarCoordinator.shared.sharedFocus {
                    SharedFocusStatusView(controller: shared)
                }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .formStyle(.grouped)
            .navigationTitle("Notes et activité")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }.disabled(loadFailed || queuedDetail != nil || notes.utf8.count > 32_768)
                }
            }
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true; capturedID = sessionID
        do {
            if let sessionID {
                let shared = CalendarCoordinator.shared.sharedFocus
                let state = shared?.enabled == true && shared?.state?.id == sessionID ? shared?.state : nil
                let detail = try state?.detail ?? WorkspaceStore.detail(sessionID, in: context)
                originalSharedRevision = state?.revision
                notes = detail.notes; activityID = detail.activityID; originalDetail = detail
            } else { notes = preparationNote; activityID = UUID(uuidString: selectedActivity) }
        } catch { self.error = error.localizedDescription; loadFailed = true }
    }

    private func sharedCommandChanged(pending: Bool?) {
        guard pending == false, let queuedDetail,
              let state = CalendarCoordinator.shared.sharedFocus?.state else { return }
        if state.id == queuedDetail.id, state.detail?.notes == queuedDetail.notes,
           state.detail?.activityID == queuedDetail.activityID,
           state.detail?.categoryID == queuedDetail.categoryID {
            if inlineNotesOnly {
                originalSharedRevision = state.revision
                originalDetail = state.detail
                self.queuedDetail = nil
            } else {
                dismiss()
            }
        } else {
            self.queuedDetail = nil
            if state.id == queuedDetail.id {
                originalSharedRevision = state.revision
                originalDetail = state.detail
            } else {
                loadFailed = true
            }
            error = String(localized: "La session a changé sur un autre appareil. Actualisez avant de renouveler votre commande.")
        }
    }

    private func save() {
        do {
            if let capturedID {
                if let revision = originalSharedRevision {
                    guard let shared = CalendarCoordinator.shared.sharedFocus, shared.enabled else {
                        throw SharedFocusError.conflict
                    }
                    var detail = originalDetail ?? .init(id: capturedID)
                    detail.notes = notes
                    if activityID != detail.activityID {
                        let selected = activities.first { $0.id == activityID }
                        detail.activityID = activityID; detail.activityName = selected?.name ?? ""
                        detail.categoryID = selected?.categoryID
                        detail.categoryName = categories.first { $0.id == selected?.categoryID }?.name ?? ""
                    }
                    try shared.updateDetail(detail, expectedRevision: revision)
                    queuedDetail = detail
                    return
                }
                let isolated = ModelContext(context.container)
                isolated.autosaveEnabled = false
                var detail = try WorkspaceStore.detail(capturedID, in: isolated)
                guard originalDetail == detail else {
                    throw LocalBackup.BackupError.invalid(String(localized: "La session a changé. Ferme l’éditeur et réessaie."))
                }
                detail.notes = notes
                if detail.activityID != activityID {
                    detail.activityID = activityID
                    detail.activityName = activities.first { $0.id == activityID }?.name ?? ""
                    let categoryID = activities.first { $0.id == activityID }?.categoryID
                    detail.categoryID = categoryID; detail.categoryName = categories.first { $0.id == categoryID }?.name ?? ""
                }
                try WorkspaceStore.stage(detail, in: isolated); try isolated.save()
                originalDetail = detail
                CloudSyncService.shared.scheduleSync()
                CalendarCoordinator.shared.historyCalendar?.updateLinkedEventNotes(for: capturedID, note: detail.notes)
            } else {
                preparationNote = notes
                selectedActivity = activityID?.uuidString ?? ""
                if let activity = activities.first(where: { $0.id == activityID }) { onChooseTitle?(activity.name) }
            }
            if !inlineNotesOnly { dismiss() }
        } catch { self.error = error.localizedDescription }
    }
}
