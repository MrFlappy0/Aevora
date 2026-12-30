import SwiftUI
import SwiftData

struct TaskQueueScreen: View {
    @Environment(\.modelContext) var context
    @Environment(\.aevoraPalette) var palette
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Query(sort: \FocusTask.position) var tasks: [FocusTask]
    @Query(sort: \FocusProject.name) var projects: [FocusProject]
    @Query var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @AppStorage("selectedFocusTaskID") var selectedTaskID = ""
    @AppStorage("spotlightIndexingEnabled") var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") var storedProfiles = Data()
    @State var editingTask: FocusTask?
    @State var inspectingTask: FocusTask?
    #if os(iOS)
    @Environment(\.supportsMultipleWindows) var supportsMultipleWindows
    @State var inspectorFits = true
    #endif
    @State private var showsReminders = false
    @State var addingTask = false
    @State private var showProjects = false
    @State private var showWorkspace = false
    @State private var showFinished = false
    @State var selectedProjectFilter: UUID?
    @State var errorMessage: String?
    @State var searchText = ""
    @State var desktopSelection: UUID?
    @State var showInspector = true
    @State var statusFilter = 0
    @State var withoutProject = false
    var canPrepare: Bool
    var activeFocusProjectID: UUID? = nil
    var onSelect: (FocusTask) -> Void

    var pending: [FocusTask] { tasks.filter { $0.completedAt == nil } }
    var finished: [FocusTask] { tasks.filter { $0.completedAt != nil } }
    var activeProjectFilter: UUID? {
        TaskWorkspaceFilter.validProjectID(selectedProjectFilter, availableProjectIDs: projects.map(\.id))
    }

    private func matchesMobileSearch(_ task: FocusTask, projectsByID: [UUID: FocusProject]) -> Bool {
        TaskWorkspaceFilter(query: searchText, projectID: activeProjectFilter,
                            onlyUnassigned: withoutProject, status: 2)
            .matches(title: task.title,
                     projectName: task.projectID.flatMap { projectsByID[$0]?.name },
                     taskProjectID: task.projectID, completed: task.completedAt != nil)
    }

    var body: some View {
        let metrics = TaskQueueMetrics.compute(
            projects: projects,
            sessions: sessions,
            organization: organization
        )
        let filteredPending = pending.filter { matchesMobileSearch($0, projectsByID: metrics.projectsByID) }
        let filteredFinished = finished.filter { matchesMobileSearch($0, projectsByID: metrics.projectsByID) }
        #if os(iOS)
        let mobileContentState = TaskWorkspaceContentState.resolve(
            totalTaskCount: tasks.count,
            visiblePendingCount: filteredPending.count,
            visibleFinishedCount: filteredFinished.count
        )
        #endif
        return NavigationStack {
            Group {
                #if os(macOS)
                desktopTasks(metrics: metrics)
                #else
                List {
                    if mobileContentState == .emptyQueue {
                        emptyQueueView
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0))
                    } else if mobileContentState == .filteredEmpty {
                        mobileFilteredEmptyState
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets(top: 12, leading: 0, bottom: 12, trailing: 0))
                    } else {
                        if mobileContentState.showsPending {
                            let groups = metrics.grouped(filteredPending)
                            ForEach(groups) { group in
                                Section {
                                    ForEach(group.tasks) { task in
                                        taskRow(task, metrics: metrics)
                                            .moveDisabled(activeProjectFilter != nil || withoutProject || !searchText.isEmpty)
                                    }
                                    .onMove { source, destination in
                                        guard activeProjectFilter == nil, !withoutProject, searchText.isEmpty else { return }
                                        move(in: group.tasks, source: source, destination: destination)
                                    }
                                } header: {
                                    projectHeader(group.project, metrics: metrics)
                                } footer: {
                                    if group.id == groups.last?.id {
                                        Text("Choisir prépare la tâche sans démarrer le minuteur.")
                                    }
                                }
                            }
                        }
                    }
                    if mobileContentState.showsFinished {
                        Section {
                            DisclosureGroup("Terminées", isExpanded: $showFinished) {
                                ForEach(filteredFinished) { task in
                                    taskRow(task, metrics: metrics)
                                }
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
                .background(palette.canvas)
                #endif
            }
            .searchable(text: $searchText, prompt: "Rechercher une tâche ou un projet")
            .safeAreaInset(edge: .top, spacing: 0) {
                if !projects.isEmpty || withoutProject {
                    projectFilterBar
                }
            }
            .onChange(of: activeFocusProjectID, initial: true) { _, newProjectID in
                if let newProjectID, projects.contains(where: { $0.id == newProjectID }) {
                    selectedProjectFilter = newProjectID
                    withoutProject = false
                } else if newProjectID == nil {
                    selectedProjectFilter = nil
                }
            }
            .navigationTitle("Tâches")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .sheet(isPresented: $showsReminders) { ReminderExchange() }
            .toolbar {
                ToolbarItem {
                    Button("Rappels Apple", systemImage: "list.bullet.circle") { showsReminders = true }
                        .help("Rappels Apple")
                }
                ToolbarItem(placement: .automatic) {
                    Button("Activités", systemImage: "square.grid.2x2") { showWorkspace = true }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button("Ajouter une tâche", systemImage: "plus") { addingTask = true }
                        .accessibilityIdentifier("focus.task.add")
                        .keyboardShortcut("n", modifiers: .command)
                }
                #if os(macOS)
                ToolbarItem(placement: .automatic) {
                    Button("Projets", systemImage: "folder") { showProjects = true }
                }
                #else
                ToolbarItem(placement: .automatic) {
                    Menu {
                        Button("Gérer les projets", systemImage: "folder") { showProjects = true }
                        EditButton()
                    } label: {
                        Label("Ordre", systemImage: "ellipsis")
                    }
                }
                #endif
            }
            .sheet(isPresented: $showWorkspace) { WorkspaceScreen() }
            .sheet(isPresented: $addingTask) {
                TaskEditor(task: nil, position: (tasks.map(\.position).max() ?? -1) + 1)
            }
            .sheet(item: $editingTask) { task in TaskEditor(task: task, position: task.position) }
            #if os(iOS)
            .navigationDestination(item: Binding(
                get: { supportsMultipleWindows && !inspectorFits ? inspectingTask?.id : nil },
                set: { if !inspectorFits && $0 == nil { inspectingTask = nil } }
            )) { taskID in
                if let task = tasks.first(where: { $0.id == taskID }) {
                    inspectionContent(task, metrics: metrics, showsCloseButton: false)
                }
            }
            .inspector(isPresented: Binding(
                get: { supportsMultipleWindows && inspectorFits && inspectingTask != nil },
                // The selected task outlives the inspector's host during width adaptation.
                set: { _ in }
            )) {
                if let task = inspectingTask {
                    NavigationStack { inspectionContent(task, metrics: metrics, showsCloseButton: true) }
                        .inspectorColumnWidth(min: 300, ideal: 340, max: 420)
                }
            }
            .sheet(item: Binding(
                get: { supportsMultipleWindows ? nil : inspectingTask },
                set: { if !supportsMultipleWindows { inspectingTask = $0 } }
            )) { task in
                NavigationStack { inspectionContent(task, metrics: metrics, showsCloseButton: true) }
                    .presentationDragIndicator(.visible)
            }
            .onKeyPress(.escape) {
                guard inspectorFits, inspectingTask != nil else { return .ignored }
                inspectingTask = nil
                return .handled
            }
            #endif
            .sheet(isPresented: $showProjects) { ProjectEditorScreen() }
            .alert("Modification impossible", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
        }
        #if os(iOS)
        .onGeometryChange(for: Bool.self) { $0.size.width >= 760 } action: { inspectorFits = $0 }
        #endif
    }

    #if os(iOS)
    private func inspectionContent(_ task: FocusTask, metrics: TaskQueueMetrics, showsCloseButton: Bool) -> some View {
        TaskWorkspaceInspector(
            task: task,
            projectName: task.projectID.flatMap { metrics.projectsByID[$0]?.name },
            completedSessions: metrics.counts[task.id, default: 0],
            recordedMinutes: metrics.recordedMinutes[task.id, default: 0],
            canPrepare: canPrepare,
            isPrepared: selectedTaskID == task.id.uuidString,
            lastSessionDate: metrics.lastSessionDate[task.id],
            onPrepare: { inspectingTask = nil; onSelect(task) },
            onEdit: { editingTask = task },
            onToggleCompleted: { toggleCompleted(task) }
        )
        .navigationTitle("Détails de la tâche")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if showsCloseButton {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Terminé") { inspectingTask = nil }
                }
            }
        }
    }
    #endif

    func formattedDurationKey(_ minutes: Int) -> LocalizedStringKey {
        if minutes < 60 { return "\(minutes) min" }
        return minutes % 60 == 0
            ? "\(minutes / 60) h"
            : "\(minutes / 60) h \(minutes % 60) min"
    }

    private var mobileFilteredEmptyState: some View {
        AevoraEmptyState(
            symbol: searchText.isEmpty ? "folder" : "magnifyingglass",
            title: "Aucun résultat",
            message: "Aucune tâche correspondante",
            role: .focus,
            actionTitle: "Voir toutes les tâches"
        ) {
            selectedProjectFilter = nil
            withoutProject = false
            searchText = ""
        }
    }
}
