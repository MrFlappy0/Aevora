import SwiftUI
import SwiftData

struct TaskQueueScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @AppStorage("selectedFocusTaskID") private var selectedTaskID = ""
    @State private var editingTask: FocusTask?
    @State private var addingTask = false
    @State private var showProjects = false
    @State private var showFinished = false
    @State private var selectedProjectFilter: UUID?
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var desktopSelection: UUID?
    @State private var showInspector = false
    @State private var statusFilter = 0
    @State private var withoutProject = false
    var canPrepare: Bool
    var activeFocusProjectID: UUID? = nil
    var onSelect: (FocusTask) -> Void

    private var pending: [FocusTask] { tasks.filter { $0.completedAt == nil } }
    private var finished: [FocusTask] { tasks.filter { $0.completedAt != nil } }
    private var activeProjectFilter: UUID? {
        guard let id = selectedProjectFilter, projects.contains(where: { $0.id == id }) else { return nil }
        return id
    }
    private var displayedPending: [FocusTask] {
        guard let filter = activeProjectFilter else { return pending }
        return pending.filter { $0.projectID == filter }
    }
    private var displayedFinished: [FocusTask] {
        guard let filter = activeProjectFilter else { return finished }
        return finished.filter { $0.projectID == filter }
    }

    private var completedCounts: [UUID: Int] {
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        let saved = Set(sessions.compactMap(\.sessionID)).subtracting(deleted)
        return organization.reduce(into: [:]) { counts, entry in
            if let taskID = entry.taskID, saved.contains(entry.sessionID) {
                counts[taskID, default: 0] += 1
            }
        }
    }

    var body: some View {
        let counts = completedCounts
        return NavigationStack {
            Group {
                #if os(macOS)
                desktopTasks(counts: counts)
                #else
                if pending.isEmpty && finished.isEmpty {
                    emptyQueueView
                } else {
                    List {
                        if pending.isEmpty {
                            emptyQueueView
                                .listRowBackground(Color.clear)
                        } else if displayedPending.isEmpty {
                            ContentUnavailableView {
                                Label("Aucune tâche dans ce projet", systemImage: "folder")
                            } description: {
                                Text("Ajoute une tâche ou affiche toute ta file pour continuer.")
                            } actions: {
                                Button("Voir toutes les tâches") { selectedProjectFilter = nil }
                                    .buttonStyle(.bordered)
                            }
                            .frame(maxWidth: .infinity)
                            .listRowBackground(Color.clear)
                        } else {
                            Section {
                                ForEach(displayedPending) { task in
                                    taskRow(task, completed: counts[task.id, default: 0])
                                        .moveDisabled(activeProjectFilter != nil)
                                }
                                .onMove { source, destination in
                                    guard activeProjectFilter == nil else { return }
                                    move(source: source, destination: destination)
                                }
                            } header: {
                                Text("À faire")
                            } footer: {
                                Text("Choisir prépare la tâche sans démarrer le minuteur.")
                            }
                        }
                        if !displayedFinished.isEmpty {
                            Section {
                                DisclosureGroup("Terminées", isExpanded: $showFinished) {
                                    ForEach(displayedFinished) { task in
                                        taskRow(task, completed: counts[task.id, default: 0])
                                    }
                                }
                            }
                        }
                    }
                    #if os(iOS)
                    .listStyle(.insetGrouped)
                    #else
                    .listStyle(.inset)
                    #endif
                }
                #endif
            }
            .searchable(text: $searchText, prompt: "Rechercher une tâche")
            .safeAreaInset(edge: .top, spacing: 0) {
                if !projects.isEmpty {
                    projectFilterBar
                }
            }
            .onChange(of: activeFocusProjectID, initial: true) { _, newProjectID in
                if let newProjectID, projects.contains(where: { $0.id == newProjectID }) {
                    selectedProjectFilter = newProjectID
                } else if newProjectID == nil {
                    selectedProjectFilter = nil
                }
            }
            .navigationTitle("Tâches")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Ajouter une tâche", systemImage: "plus") { addingTask = true }
                        .keyboardShortcut("n", modifiers: .command)
                }
                ToolbarItem(placement: .automatic) {
                    Menu {
                        Button("Gérer les projets", systemImage: "folder") { showProjects = true }
                        #if os(iOS)
                        EditButton()
                        #endif
                    } label: {
                        Label("Ordre", systemImage: "ellipsis")
                    }
                }
            }
            .sheet(isPresented: $addingTask) {
                TaskEditor(task: nil, position: (tasks.map(\.position).max() ?? -1) + 1)
            }
            .sheet(item: $editingTask) { task in TaskEditor(task: task, position: task.position) }
            .sheet(isPresented: $showProjects) { ProjectEditorScreen() }
            .alert("Modification impossible", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
    }

    #if os(macOS)
    private func recordedMinutes(for taskID: UUID) -> Int {
        let sessionIDs = Set(organization.filter { $0.taskID == taskID && $0.deletedAt == nil }.map(\.sessionID))
        return sessions.reduce(0) { total, session in
            total + (session.sessionID.map { sessionIDs.contains($0) } == true ? session.durationMinutes : 0)
        }
    }

    private var desktopFilteredTasks: [FocusTask] {
        let filter = TaskWorkspaceFilter(query: searchText, projectID: activeProjectFilter,
                                         onlyUnassigned: withoutProject, status: statusFilter)
        return tasks.filter { task in
            filter.matches(title: task.title,
                           projectName: projects.first(where: { $0.id == task.projectID })?.name,
                           taskProjectID: task.projectID, completed: task.completedAt != nil)
        }
    }

    private func desktopTasks(counts: [UUID: Int]) -> some View {
        VStack(spacing: 0) {
            if tasks.isEmpty {
                emptyQueueView
            } else if dynamicTypeSize.isAccessibilitySize {
                List(desktopFilteredTasks) { task in
                    taskRow(task, completed: counts[task.id, default: 0])
                }
            } else {
                Table(desktopFilteredTasks, selection: $desktopSelection) {
                    TableColumn("Tâche") { task in
                        Label(task.title, systemImage: task.completedAt == nil ? "circle" : "checkmark.circle")
                            .lineLimit(2)
                            .help(task.title)
                    }
                    .width(min: 180, ideal: 320)
                    TableColumn("Projet") { task in
                        Text(projects.first(where: { $0.id == task.projectID })?.name ?? String(localized: "Sans projet"))
                    }
                    .width(min: 100, ideal: 150)
                    TableColumn("Sessions") { task in
                        Text("\(counts[task.id, default: 0]) réalisée(s) / \(task.estimatedSessions) prévue(s)")
                            .monospacedDigit()
                    }
                    .width(min: 150, ideal: 180)
                }
                .contextMenu(forSelectionType: UUID.self) { ids in
                    if let id = ids.first, let task = tasks.first(where: { $0.id == id }) {
                        Button("Modifier") { editingTask = task }
                        Button("Préparer") { onSelect(task) }
                            .disabled(!canPrepare || task.completedAt != nil)
                        Button(task.completedAt == nil ? "Terminer" : "Rouvrir") { toggleCompleted(task) }
                        if let index = pending.firstIndex(where: { $0.id == id }) {
                            Button("Monter") { move(source: IndexSet(integer: index), destination: index - 1) }
                                .disabled(index == 0)
                            Button("Descendre") { move(source: IndexSet(integer: index), destination: index + 2) }
                                .disabled(index == pending.count - 1)
                        }
                    }
                } primaryAction: { ids in
                    if let id = ids.first, let task = tasks.first(where: { $0.id == id }) {
                        editingTask = task
                    }
                }
                .overlay {
                    if desktopFilteredTasks.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                    }
                }
            }
        }
        .inspector(isPresented: $showInspector) {
            if let task = tasks.first(where: { $0.id == desktopSelection }) {
                TaskWorkspaceInspector(
                    task: task,
                    projectName: projects.first(where: { $0.id == task.projectID })?.name,
                    completedSessions: counts[task.id, default: 0],
                    recordedMinutes: recordedMinutes(for: task.id),
                    canPrepare: canPrepare,
                    onPrepare: { onSelect(task) },
                    onEdit: { editingTask = task },
                    onToggleCompleted: { toggleCompleted(task) }
                )
                .inspectorColumnWidth(min: 240, ideal: 280, max: 360)
            } else {
                ContentUnavailableView("Tâches", systemImage: "checklist")
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Tâches", selection: $statusFilter) {
                    Text("À faire").tag(0)
                    Text("Terminées").tag(1)
                    Text("Tous").tag(2)
                }
                .pickerStyle(.menu)
            }
            ToolbarItem {
                Menu {
                    Toggle("Sans projet", isOn: $withoutProject)
                } label: {
                    Label("Projet", systemImage: "line.3.horizontal.decrease")
                }
            }
            ToolbarItem {
                Button("Détails", systemImage: "sidebar.right") { showInspector.toggle() }
            }
        }
    }
    #endif

    private var emptyQueueView: some View {
        ContentUnavailableView {
            Label("Ta file est prête", systemImage: "checklist")
        } description: {
            Text("Ajoute une tâche pour organiser ta prochaine concentration.")
        } actions: {
            Button {
                addingTask = true
            } label: {
                Label("Ajouter une tâche", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .fixedSize()
        }
        .frame(maxWidth: .infinity)
    }

    private var projectFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: String(localized: "Tous"), selected: activeProjectFilter == nil) {
                    selectedProjectFilter = nil
                }
                ForEach(projects) { project in
                    filterChip(title: project.name, selected: activeProjectFilter == project.id) {
                        selectedProjectFilter = activeProjectFilter == project.id ? nil : project.id
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(.bar)
    }

    private func filterChip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(selected ? .semibold : .regular))
                .foregroundStyle(selected ? .white : .primary)
                .padding(.horizontal, 13)
                .padding(.vertical, 7)
                .background(selected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary.opacity(0.65)),
                            in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func taskRow(_ task: FocusTask, completed: Int) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: task.completedAt != nil ? "checkmark.circle.fill"
                  : selectedTaskID == task.id.uuidString ? "record.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(task.completedAt != nil ? Color.secondary : Color.accentColor)
                .padding(.top, 3)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 9) {
                Text(task.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let project = projects.first(where: { $0.id == task.projectID }) {
                    Label(project.name, systemImage: "folder")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.quaternary.opacity(0.65), in: Capsule())
                }
                Text("\(completed) réalisée(s) / \(task.estimatedSessions) prévue(s)")
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                if task.estimatedSessions > 0 {
                    ProgressView(value: Double(min(completed, task.estimatedSessions)), total: Double(task.estimatedSessions))
                        .tint(task.completedAt != nil ? .secondary : .accentColor)
                        .accessibilityHidden(true)
                }
                if task.completedAt == nil {
                    Button(selectedTaskID == task.id.uuidString ? "Préparer à nouveau" : "Préparer") { onSelect(task) }
                        .font(.subheadline.weight(.semibold))
                        .buttonStyle(.bordered)
                        .buttonBorderShape(.capsule)
                        .disabled(!canPrepare)
                        .accessibilityLabel("Préparer \(task.title)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Menu {
                Button("Modifier") { editingTask = task }
                Button(task.completedAt == nil ? "Terminer" : "Rouvrir") { toggleCompleted(task) }
                if activeProjectFilter == nil, let index = pending.firstIndex(where: { $0.id == task.id }) {
                    Divider()
                    Button("Monter", systemImage: "arrow.up") {
                        move(source: IndexSet(integer: index), destination: index - 1)
                    }
                    .disabled(index == 0)
                    Button("Descendre", systemImage: "arrow.down") {
                        move(source: IndexSet(integer: index), destination: index + 2)
                    }
                    .disabled(index == pending.count - 1)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Modifier \(task.title)")
        }
        .padding(.vertical, 12)
        #if os(iOS)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if task.completedAt == nil && canPrepare {
                Button("Préparer", systemImage: "scope") { onSelect(task) }
                    .tint(.blue)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(task.completedAt == nil ? "Terminer" : "Rouvrir",
                   systemImage: task.completedAt == nil ? "checkmark.circle" : "arrow.uturn.backward") {
                toggleCompleted(task)
            }
            .tint(task.completedAt == nil ? .green : .orange)
        }
        #endif
    }

    private func toggleCompleted(_ task: FocusTask) {
        let previous = task.completedAt
        let previousPosition = task.position
        task.completedAt = previous == nil ? .now : nil
        if previous != nil { task.position = (pending.map(\.position).max() ?? -1) + 1 }
        do {
            try context.save()
            if task.completedAt != nil && selectedTaskID == task.id.uuidString { selectedTaskID = "" }
            CloudSyncService.shared.scheduleSync()
        } catch {
            task.completedAt = previous
            task.position = previousPosition
            errorMessage = error.localizedDescription
        }
    }

    private func move(source: IndexSet, destination: Int) {
        var ordered = pending
        let old = ordered.map { ($0, $0.position) }
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, task) in ordered.enumerated() { task.position = index }
        do {
            try context.save()
            CloudSyncService.shared.scheduleSync()
        } catch {
            for (task, position) in old { task.position = position }
            errorMessage = error.localizedDescription
        }
    }
}

private struct TaskQueuePreview: View {
    @State private var container: ModelContainer?

    init() {
        let value = try? ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        if let value {
            let project = FocusProject(name: "Préparer la prochaine semaine")
            value.mainContext.insert(project)
            value.mainContext.insert(FocusTask(title: "Relire le chapitre et préparer les questions pour demain",
                                               projectID: project.id, estimatedSessions: 3))
        }
        _container = State(initialValue: value)
    }

    var body: some View {
        if let container {
            TaskQueueScreen(canPrepare: true, onSelect: { _ in }).modelContainer(container)
        } else {
            Text("Aperçu indisponible")
        }
    }
}

#Preview("File — petite fenêtre") {
    TaskQueuePreview().frame(width: 360, height: 480)
}

#Preview("File — grands textes") {
    TaskQueuePreview().environment(\.dynamicTypeSize, .accessibility5).frame(width: 360, height: 600)
}

#if os(macOS)
/// Read-only inspection has no draft or persistence owner; editing stays in TaskEditor.
struct TaskWorkspaceInspector: View {
    let task: FocusTask
    let projectName: String?
    let completedSessions: Int
    let recordedMinutes: Int
    let canPrepare: Bool
    var onPrepare: () -> Void
    var onEdit: () -> Void
    var onToggleCompleted: () -> Void

    var body: some View {
        Form {
            Section("Tâche") {
                Text(task.title).font(.title3).textSelection(.enabled)
                LabeledContent("Projet", value: projectName ?? String(localized: "Sans projet"))
                Text("\(completedSessions) réalisée(s) / \(task.estimatedSessions) prévue(s)")
                LabeledContent("Concentration", value: String(localized: "\(recordedMinutes) min"))
                ProgressView(value: Double(min(completedSessions, task.estimatedSessions)), total: Double(max(1, task.estimatedSessions)))
            }
            Section {
                Button("Préparer", action: onPrepare).disabled(!canPrepare || task.completedAt != nil)
                Button("Modifier", action: onEdit)
                Button(task.completedAt == nil ? "Terminer" : "Rouvrir", action: onToggleCompleted)
            }
        }
        .formStyle(.grouped)
    }
}
#endif

private struct TaskEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    let task: FocusTask?
    let position: Int
    @State private var title: String
    @State private var projectID: UUID?
    @State private var estimate: Int
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var desktopSelection: UUID?
    @State private var showInspector = false
    @State private var statusFilter = 0
    @State private var withoutProject = false

    init(task: FocusTask?, position: Int) {
        self.task = task
        self.position = position
        _title = State(initialValue: task?.title ?? "")
        _projectID = State(initialValue: task?.projectID)
        _estimate = State(initialValue: task?.estimatedSessions ?? 1)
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
                TextField("Titre de la tâche", text: $title)
                if !TitleValidation.normalize(title).isEmpty,
                   case .tooLongUTF8 = validationIssue,
                   let message = validationIssue?.localizedDescription {
                    Text(message)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Picker("Projet", selection: $projectID) {
                    Text("Sans projet").tag(nil as UUID?)
                    ForEach(projects) { Text($0.name).tag(Optional($0.id)) }
                }
                Stepper("Estimation : \(estimate) session(s)", value: $estimate, in: 1...999)
                Text("Une estimation aide à préparer la journée. Le temps réellement concentré reste mesuré par le minuteur.")
                    .font(.footnote).foregroundStyle(.secondary)
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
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
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct ProjectEditorScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @State private var name = ""
    @State private var editing: FocusProject?
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var desktopSelection: UUID?
    @State private var showInspector = false
    @State private var statusFilter = 0
    @State private var withoutProject = false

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
                    TextField("Nom du projet", text: $name)
                    if !TitleValidation.normalize(name).isEmpty,
                       case .tooLongUTF8 = validationIssue,
                       let message = validationIssue?.localizedDescription {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(.red)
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
                    ForEach(projects) { project in
                        Button(project.name) { editing = project; name = project.name }
                            .accessibilityHint("Renommer le projet")
                    }
                }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            }
            .formStyle(.grouped)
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
}
