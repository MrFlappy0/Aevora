import SwiftUI
import SwiftData

struct TaskQueueScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @AppStorage("selectedFocusTaskID") private var selectedTaskID = ""
    @AppStorage("spotlightIndexingEnabled") private var spotlightIndexingEnabled = false
    @AppStorage("focusProfiles.v1") private var storedProfiles = Data()
    @State private var editingTask: FocusTask?
    @State private var inspectingTask: FocusTask?
    #if os(iOS)
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @State private var inspectorFits = true
    #endif
    @State private var addingTask = false
    @State private var showProjects = false
    @State private var showWorkspace = false
    @State private var showFinished = false
    @State private var selectedProjectFilter: UUID?
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var desktopSelection: UUID?
    @State private var showInspector = true
    @State private var statusFilter = 0
    @State private var withoutProject = false
    var canPrepare: Bool
    var activeFocusProjectID: UUID? = nil
    var onSelect: (FocusTask) -> Void

    private var pending: [FocusTask] { tasks.filter { $0.completedAt == nil } }
    private var finished: [FocusTask] { tasks.filter { $0.completedAt != nil } }
    private var activeProjectFilter: UUID? {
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
                            Section {
                                ForEach(filteredPending) { task in
                                    taskRow(task, metrics: metrics)
                                        .moveDisabled(activeProjectFilter != nil || withoutProject || !searchText.isEmpty)
                                }
                                .onMove { source, destination in
                                    guard activeProjectFilter == nil, !withoutProject, searchText.isEmpty else { return }
                                    move(source: source, destination: destination)
                                }
                            } header: {
                                Text("À faire")
                            } footer: {
                                Text("Choisir prépare la tâche sans démarrer le minuteur.")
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
                .background(palette.canvas)
                #endif
            }
            .searchable(text: $searchText, prompt: "Rechercher une tâche ou un projet")
            .safeAreaInset(edge: .top, spacing: 0) {
                if !projects.isEmpty || !tasks.isEmpty {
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
            .toolbar {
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

    private func formattedDurationKey(_ minutes: Int) -> LocalizedStringKey {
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

    #if os(macOS)
    private func desktopFilteredTasks(projectsByID: [UUID: FocusProject]) -> [FocusTask] {
        let filter = TaskWorkspaceFilter(query: searchText, projectID: activeProjectFilter,
                                         onlyUnassigned: withoutProject, status: statusFilter)
        return tasks.filter { task in
            filter.matches(title: task.title,
                           projectName: task.projectID.flatMap { projectsByID[$0]?.name },
                           taskProjectID: task.projectID, completed: task.completedAt != nil)
        }
    }

    private func desktopTasks(metrics: TaskQueueMetrics) -> some View {
        let filtered = desktopFilteredTasks(projectsByID: metrics.projectsByID)
        let filteredCounts = filtered.reduce(into: (pending: 0, finished: 0)) { counts, task in
            if task.completedAt == nil { counts.pending += 1 }
            else { counts.finished += 1 }
        }
        let contentState = TaskWorkspaceContentState.resolve(
            totalTaskCount: tasks.count,
            visiblePendingCount: filteredCounts.pending,
            visibleFinishedCount: filteredCounts.finished
        )
        let selectedTask = tasks.first(where: { $0.id == desktopSelection })
        return VStack(spacing: 0) {
            if contentState == .emptyQueue {
                emptyQueueView
                    .padding(AevoraSpacing.xl)
                    .frame(maxWidth: 460)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if dynamicTypeSize.isAccessibilitySize {
                List {
                    if contentState == .filteredEmpty {
                        desktopFilteredEmptyState
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    } else {
                        ForEach(filtered) { task in
                            taskRow(task, metrics: metrics)
                        }
                    }
                }
            } else {
                Table(filtered, selection: $desktopSelection) {
                    TableColumn("Tâche") { task in
                        let isCompleted = task.completedAt != nil
                        let isPrepared = selectedTaskID == task.id.uuidString && !isCompleted
                        HStack(spacing: 10) {
                            Image(systemName: isCompleted ? "checkmark.circle.fill" : (isPrepared ? "record.circle.fill" : "circle"))
                                .font(.body)
                                .foregroundStyle(isCompleted ? palette.symbolColor(for: .recovery) : (isPrepared ? palette.symbolColor(for: .focus) : palette.textTertiary))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title)
                                    .font(.body.weight(isPrepared ? .semibold : .regular))
                                    .foregroundStyle(isCompleted ? palette.textSecondary : palette.textPrimary)
                                    .strikethrough(isCompleted)
                                    .lineLimit(2)
                                if isPrepared {
                                    Text("Préparée")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(palette.statusText(for: .focus))
                                }
                            }
                        }
                        .padding(.vertical, 4)
                        .help(task.title)
                    }
                    .width(min: 132, ideal: 260)
                    TableColumn("Projet") { task in
                        let project = task.projectID.flatMap { metrics.projectsByID[$0] }
                        HStack(spacing: 6) {
                            Circle()
                                .fill(project == nil ? palette.textTertiary.opacity(0.4) : palette.identityAccent)
                                .frame(width: 6, height: 6)
                            Group {
                                if let project {
                                    Text(verbatim: project.name)
                                } else {
                                    Text("Sans projet")
                                }
                            }
                            .foregroundStyle(project == nil ? palette.textTertiary : palette.textPrimary)
                            .lineLimit(1)
                        }
                    }
                    .width(min: 82, ideal: 120)
                    TableColumn("Progression") { task in
                        let completed = metrics.counts[task.id, default: 0]
                        let recorded = metrics.recordedMinutes[task.id, default: 0]
                        let progress = task.estimatedSessions > 0
                            ? Double(min(completed, task.estimatedSessions)) / Double(task.estimatedSessions)
                            : 0
                        VStack(alignment: .leading, spacing: 4) {
                            if task.estimatedSessions > 0 {
                                HStack(spacing: 5) {
                                    Text(verbatim: "\(completed) / \(task.estimatedSessions)")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                    if recorded > 0 {
                                        HStack(spacing: 4) {
                                            Text(verbatim: "·")
                                            Text(formattedDurationKey(recorded))
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                    }
                                }
                                AevoraProgressTrack(
                                    progress: progress,
                                    role: task.completedAt != nil ? .recovery : .focus,
                                    height: 4
                                )
                            } else {
                                HStack(spacing: 5) {
                                    Text("\(completed) sessions · Sans estimation")
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                        .lineLimit(2)
                                    if recorded > 0 {
                                        HStack(spacing: 4) {
                                            Text(verbatim: "·")
                                            Text(formattedDurationKey(recorded))
                                        }
                                        .font(.caption.monospacedDigit())
                                        .foregroundStyle(palette.textTertiary)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .width(min: 132, ideal: 190)
                }
                .alternatingRowBackgrounds(.disabled)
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
                    if contentState == .filteredEmpty { desktopFilteredEmptyState }
                }
                .padding(.top, 4)
            }
        }
        .background(palette.macWindowCanvas)
        .onChange(of: filtered.map(\.id), initial: true) { _, ids in
            guard !ids.isEmpty else {
                desktopSelection = nil
                return
            }
            if let current = desktopSelection, ids.contains(current) {
                return
            }
            if let preparedID = UUID(uuidString: selectedTaskID), ids.contains(preparedID) {
                desktopSelection = preparedID
            } else {
                desktopSelection = ids.first
            }
        }
        .inspector(isPresented: $showInspector) {
            if let task = selectedTask {
                let pendingIndex = (activeProjectFilter == nil && !withoutProject)
                    ? pending.firstIndex(where: { $0.id == task.id })
                    : nil
                TaskWorkspaceInspector(
                    task: task,
                    projectName: task.projectID.flatMap { metrics.projectsByID[$0]?.name },
                    completedSessions: metrics.counts[task.id, default: 0],
                    recordedMinutes: metrics.recordedMinutes[task.id, default: 0],
                    canPrepare: canPrepare,
                    isPrepared: selectedTaskID == task.id.uuidString && task.completedAt == nil,
                    lastSessionDate: metrics.lastSessionDate[task.id],
                    onPrepare: { onSelect(task) },
                    onEdit: { editingTask = task },
                    onToggleCompleted: { toggleCompleted(task) },
                    onMoveUp: pendingIndex.flatMap { idx in
                        idx > 0 ? { move(source: IndexSet(integer: idx), destination: idx - 1) } : nil
                    },
                    onMoveDown: pendingIndex.flatMap { idx in
                        idx < pending.count - 1 ? { move(source: IndexSet(integer: idx), destination: idx + 2) } : nil
                    }
                )
                .inspectorColumnWidth(min: 260, ideal: 300, max: 360)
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
                .pickerStyle(.segmented)
                .frame(width: 240)
            }
            ToolbarItem {
                Button("Détails", systemImage: "sidebar.right") { showInspector.toggle() }
            }
        }
    }

    private var desktopFilteredEmptyState: some View {
        AevoraEmptyState(
            symbol: "line.3.horizontal.decrease.circle",
            title: "Aucun résultat",
            message: "Essaie une autre recherche ou réinitialise les filtres de projet et d’état.",
            role: .focus,
            actionTitle: "Effacer les filtres"
        ) {
            searchText = ""
            selectedProjectFilter = nil
            withoutProject = false
            statusFilter = 2
        }
        .frame(maxWidth: 420)
        .padding(AevoraSpacing.xl)
    }

    #endif

    private var emptyQueueView: some View {
        #if os(iOS)
        AevoraEmptyState(
            symbol: "checklist",
            title: "Ta file est prête",
            message: "Ajoute une tâche pour organiser ta prochaine concentration.",
            role: .focus,
            actionTitle: "Ajouter une tâche"
        ) {
            addingTask = true
        }
        .frame(maxWidth: .infinity)
        #else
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
        #endif
    }

    @ViewBuilder private var projectFilterBar: some View {
        #if os(iOS)
        if dynamicTypeSize.isAccessibilitySize {
            Picker("Projet", selection: Binding<String>(
                get: {
                    if withoutProject { return "none" }
                    return activeProjectFilter?.uuidString ?? ""
                },
                set: { value in
                    if value == "none" {
                        withoutProject = true
                        selectedProjectFilter = nil
                    } else if let uuid = UUID(uuidString: value) {
                        withoutProject = false
                        selectedProjectFilter = uuid
                    } else {
                        withoutProject = false
                        selectedProjectFilter = nil
                    }
                }
            )) {
                Text("Tous les projets").tag("")
                Text("Sans projet").tag("none")
                ForEach(projects) { project in
                    Text(project.name).tag(project.id.uuidString)
                }
            }
            .pickerStyle(.menu)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background(palette.surfacePrimary)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(palette.borderSubtle)
                    .frame(height: 0.75)
                    .allowsHitTesting(false)
            }
        } else {
            projectFilterChips
        }
        #else
        projectFilterChips
        #endif
    }

    private var projectFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(titleKey: "Tous", selected: activeProjectFilter == nil && !withoutProject) {
                    selectedProjectFilter = nil
                    withoutProject = false
                }
                filterChip(titleKey: "Sans projet", selected: withoutProject) {
                    withoutProject.toggle()
                    if withoutProject { selectedProjectFilter = nil }
                }
                ForEach(projects) { project in
                    filterChip(verbatimTitle: project.name, selected: activeProjectFilter == project.id && !withoutProject) {
                        withoutProject = false
                        selectedProjectFilter = activeProjectFilter == project.id ? nil : project.id
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(palette.surfacePrimary)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(palette.borderSubtle)
                .frame(height: 0.75)
                .allowsHitTesting(false)
        }
    }

    private func filterChip(titleKey: LocalizedStringKey? = nil, verbatimTitle: String? = nil, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let titleKey {
                    Text(titleKey)
                } else if let verbatimTitle {
                    Text(verbatim: verbatimTitle)
                }
            }
                .font(.subheadline.weight(selected ? .semibold : .medium))
                .foregroundStyle(selected ? palette.interactivePrimaryLabel : palette.textSecondary)
                .padding(.horizontal, 13)
                .padding(.vertical, 6)
                .background(
                    selected ? palette.interactivePrimaryFill(for: .focus) : palette.surfaceSecondary,
                    in: Capsule()
                )
                .overlay {
                    if !selected {
                        Capsule().strokeBorder(palette.borderSubtle, lineWidth: 0.6)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        #if os(iOS)
        .hoverEffect(.highlight)
        #endif
    }

    private func taskRow(_ task: FocusTask, metrics: TaskQueueMetrics) -> some View {
        let completed = metrics.counts[task.id, default: 0]
        let isCompleted = task.completedAt != nil
        let isPrepared = selectedTaskID == task.id.uuidString && !isCompleted
        #if os(iOS)
        let isInspected = supportsMultipleWindows && inspectorFits && inspectingTask?.id == task.id
        #else
        let isInspected = false
        #endif
        let project = task.projectID.flatMap { metrics.projectsByID[$0] }
        let recorded = metrics.recordedMinutes[task.id, default: 0]
        let progress = task.estimatedSessions > 0
            ? Double(min(completed, task.estimatedSessions)) / Double(task.estimatedSessions)
            : 0
        let isAX = dynamicTypeSize.isAccessibilitySize
        let layout = isAX
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 12))

        return layout {
            if !isAX {
                taskIndicatorButton(task: task, isCompleted: isCompleted, isPrepared: isPrepared)
            }

            Button {
                inspectingTask = task
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    if isAX && isPrepared {
                        AevoraStatusPill(title: "Préparée", systemImage: "record.circle.fill", role: .focus)
                    }

                    Text(task.title)
                        .font(.body.weight(isPrepared ? .semibold : .medium))
                        .foregroundStyle(isCompleted ? palette.textSecondary : palette.textPrimary)
                        .strikethrough(isCompleted)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)

                    if isAX {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(project == nil ? palette.textTertiary.opacity(0.45) : palette.identityAccent)
                                    .frame(width: 6, height: 6)
                                if let project {
                                    Text(verbatim: project.name)
                                        .foregroundStyle(palette.statusText(for: .focus))
                                } else {
                                    Text("Sans projet")
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            if task.estimatedSessions > 0 {
                                Text("\(completed) / \(task.estimatedSessions) sessions")
                                    .foregroundStyle(palette.textSecondary)
                            } else {
                                Text("\(completed) sessions · Sans estimation")
                                    .foregroundStyle(palette.textSecondary)
                            }
                            if recorded > 0 {
                                Text(formattedDurationKey(recorded))
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                        .font(.caption.monospacedDigit())
                        .fixedSize(horizontal: false, vertical: true)
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(project == nil ? palette.textTertiary.opacity(0.45) : palette.identityAccent)
                                    .frame(width: 6, height: 6)
                                if let project {
                                    Text(verbatim: project.name)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.statusText(for: .focus))
                                        .lineLimit(1)
                                } else {
                                    Text("Sans projet")
                                        .font(.caption)
                                        .foregroundStyle(palette.textTertiary)
                                        .lineLimit(1)
                                }
                            }
                            HStack(spacing: 5) {
                                if task.estimatedSessions > 0 {
                                    Text("\(completed) / \(task.estimatedSessions) sessions")
                                        .foregroundStyle(palette.textSecondary)
                                } else {
                                    Text("\(completed) sessions · Sans estimation")
                                        .foregroundStyle(palette.textSecondary)
                                }
                                if recorded > 0 {
                                    Text(verbatim: "·")
                                        .foregroundStyle(palette.textTertiary)
                                    Text(formattedDurationKey(recorded))
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            .font(.caption.monospacedDigit())
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if task.estimatedSessions > 0 {
                        AevoraProgressTrack(
                            progress: progress,
                            role: isCompleted ? .recovery : .focus,
                            height: 4
                        )
                        .padding(.top, 1)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            #if os(iOS)
            .hoverEffect(.highlight)
            #endif

            if !isAX && isPrepared {
                AevoraStatusPill(title: "Préparée", role: .focus)
            }

            HStack(spacing: AevoraSpacing.xs) {
                if isAX && !isCompleted && canPrepare {
                    Button(isPrepared ? "Préparer à nouveau" : "Préparer") {
                        onSelect(task)
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: 44))
                    .accessibilityLabel("Préparer \(task.title)")
                }

                Menu {
                    if !isCompleted && canPrepare {
                        Button(isPrepared ? "Préparer à nouveau" : "Préparer", systemImage: "scope") {
                            onSelect(task)
                        }
                    }
                    Button("Détails", systemImage: "info.circle") { inspectingTask = task }
                    Button("Modifier", systemImage: "pencil") { editingTask = task }
                    Button(isCompleted ? "Rouvrir" : "Terminer",
                           systemImage: isCompleted ? "arrow.uturn.backward" : "checkmark.circle") {
                        toggleCompleted(task)
                    }
                    if activeProjectFilter == nil && !withoutProject, let index = pending.firstIndex(where: { $0.id == task.id }) {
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
                    Group {
                        if isAX {
                            Label("Modifier", systemImage: "ellipsis.circle")
                        } else {
                            Image(systemName: "ellipsis.circle")
                                .font(.body)
                                .foregroundStyle(palette.textTertiary)
                        }
                    }
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Modifier \(task.title)")
            }
        }
        .padding(.vertical, 6)
        #if os(iOS)
        .listRowBackground(isPrepared ? palette.selectionFill : (isInspected ? palette.selectionFill.opacity(0.55) : palette.surfacePrimary))
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            if !isCompleted && canPrepare {
                Button("Préparer", systemImage: "scope") { onSelect(task) }
                    .tint(palette.identityAccent)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(isCompleted ? "Rouvrir" : "Terminer",
                   systemImage: isCompleted ? "arrow.uturn.backward" : "checkmark.circle") {
                toggleCompleted(task)
            }
            .tint(isCompleted ? palette.progressColor(for: .attention) : palette.progressColor(for: .recovery))
        }
        #endif
    }

    @ViewBuilder
    private func taskIndicatorButton(task: FocusTask, isCompleted: Bool, isPrepared: Bool) -> some View {
        let symbol = isCompleted ? "checkmark.circle.fill" : (isPrepared ? "record.circle.fill" : "circle")
        let color = isCompleted ? palette.symbolColor(for: .recovery) : (isPrepared ? palette.symbolColor(for: .focus) : palette.textTertiary)
        if !isCompleted && canPrepare {
            Button {
                onSelect(task)
            } label: {
                Image(systemName: symbol)
                    .font(.title3)
                    .foregroundStyle(color)
                    .frame(minWidth: AevoraPlatformMetrics.minimumHitTarget, minHeight: AevoraPlatformMetrics.minimumHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Préparer \(task.title)")
        } else {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(color)
                .frame(minWidth: 36, minHeight: 44)
                .accessibilityHidden(true)
        }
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
            syncSpotlightIfNeeded()
        } catch {
            task.completedAt = previous
            task.position = previousPosition
            errorMessage = error.localizedDescription
        }
    }

    private func syncSpotlightIfNeeded() {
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
    TaskQueuePreview().frame(width: 480, height: 480)
}

#Preview("File — grands textes") {
    TaskQueuePreview().environment(\.dynamicTypeSize, .accessibility5).frame(width: 480, height: 600)
}

/// Read-only inspection has no draft or persistence owner; editing stays in TaskEditor.
struct TaskWorkspaceInspector: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.locale) private var locale
    let task: FocusTask
    let projectName: String?
    let completedSessions: Int
    let recordedMinutes: Int
    let canPrepare: Bool
    var isPrepared: Bool = false
    var lastSessionDate: Date? = nil
    var onPrepare: () -> Void
    var onEdit: () -> Void
    var onToggleCompleted: () -> Void
    var onMoveUp: (() -> Void)? = nil
    var onMoveDown: (() -> Void)? = nil

    private var isCompleted: Bool { task.completedAt != nil }
    private var statusRole: AevoraSemanticRole {
        if isCompleted { return .recovery }
        return isPrepared ? .focus : .neutral
    }
    private var statusTitle: LocalizedStringKey {
        if isCompleted { return "Terminée" }
        return isPrepared ? "Préparée" : "Active"
    }
    private var statusSymbol: String {
        if isCompleted { return "checkmark.circle.fill" }
        return isPrepared ? "record.circle.fill" : "circle"
    }
    private var progress: Double {
        guard task.estimatedSessions > 0 else { return 0 }
        return Double(min(completedSessions, task.estimatedSessions)) / Double(task.estimatedSessions)
    }
    private var formattedDurationKey: LocalizedStringKey {
        if recordedMinutes < 60 { return "\(recordedMinutes) min" }
        return recordedMinutes % 60 == 0
            ? "\(recordedMinutes / 60) h"
            : "\(recordedMinutes / 60) h \(recordedMinutes % 60) min"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ViewThatFits(in: .horizontal) {
                    HStack {
                        AevoraSectionHeader(title: "Détails de la tâche")
                        Spacer(minLength: AevoraSpacing.xs)
                        AevoraStatusPill(title: statusTitle, systemImage: statusSymbol, role: statusRole)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        AevoraSectionHeader(title: "Détails de la tâche")
                        AevoraStatusPill(title: statusTitle, systemImage: statusSymbol, role: statusRole)
                    }
                }

                Text(task.title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)

                AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: 12, secondary: true) {
                    VStack(alignment: .leading, spacing: 10) {
                        inspectorRow("Projet") {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(projectName == nil ? palette.textTertiary.opacity(0.45) : palette.identityAccent)
                                    .frame(width: 6, height: 6)
                                Group {
                                    if let projectName, !projectName.isEmpty {
                                        Text(verbatim: projectName)
                                    } else {
                                        Text("Sans projet")
                                    }
                                }
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(projectName == nil ? palette.textSecondary : palette.textPrimary)
                            }
                        }

                        Rectangle()
                            .fill(palette.borderSubtle)
                            .frame(height: 0.6)

                        inspectorRow("Sessions") {
                            VStack(alignment: .leading, spacing: 5) {
                                if task.estimatedSessions > 0 {
                                    Text("\(completedSessions) réalisées · \(task.estimatedSessions) prévues")
                                        .font(.subheadline.weight(.medium).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                    AevoraProgressTrack(progress: progress, role: isCompleted ? .recovery : .focus, height: 5)
                                } else {
                                    Text("\(completedSessions) sessions · Sans estimation")
                                        .font(.subheadline.weight(.medium).monospacedDigit())
                                        .foregroundStyle(palette.textPrimary)
                                }
                            }
                        }

                        Rectangle()
                            .fill(palette.borderSubtle)
                            .frame(height: 0.6)

                        inspectorRow("Concentration") {
                            Text(formattedDurationKey)
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                        }

                        if let lastSessionDate {
                            Rectangle()
                                .fill(palette.borderSubtle)
                                .frame(height: 0.6)
                            inspectorRow("Dernière session") {
                                Text(lastSessionDate.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                                    .font(.caption.weight(.medium).monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    AevoraSectionHeader(title: "Préparation")
                    Button(action: onPrepare) {
                        Label(isPrepared ? "Préparer à nouveau" : "Préparer", systemImage: "timer")
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true, minHeight: max(38, AevoraPlatformMetrics.minimumHitTarget)))
                    .disabled(!canPrepare || isCompleted)

                    Text("Choisir prépare la tâche sans démarrer le minuteur.")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Rectangle()
                    .fill(palette.border)
                    .frame(height: 0.75)

                VStack(alignment: .leading, spacing: 8) {
                    AevoraSectionHeader(title: "Actions")
                    let actionsLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 8))
                    actionsLayout {
                        Button(action: onEdit) {
                            Label("Modifier", systemImage: "pencil")
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))

                        Button(action: onToggleCompleted) {
                            Label(
                                isCompleted ? "Rouvrir" : "Terminer",
                                systemImage: isCompleted ? "arrow.uturn.backward" : "checkmark"
                            )
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                    }

                    if onMoveUp != nil || onMoveDown != nil {
                        let moveLayout = dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(VStackLayout(spacing: 8))
                            : AnyLayout(HStackLayout(spacing: 8))
                        moveLayout {
                            if let onMoveUp {
                                Button(action: onMoveUp) {
                                    Label("Monter", systemImage: "arrow.up")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                            }
                            if let onMoveDown {
                                Button(action: onMoveDown) {
                                    Label("Descendre", systemImage: "arrow.down")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(palette.surfacePrimary)
    }

    private func inspectorRow<Value: View>(_ label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
            value()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
private struct TaskEditor: View {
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
                Toggle("Objectif de sessions", isOn: Binding(get: { estimate > 0 }, set: { estimate = $0 ? max(1, estimate) : 0 }))
                if estimate > 0 {
                    Stepper("Estimation : \(estimate) sessions", value: $estimate, in: 1...999)
                }
                Text("Une estimation aide à préparer la journée. Le temps réellement concentré reste mesuré par le minuteur.")
                    .font(.footnote).foregroundStyle(.secondary)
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

private struct ProjectEditorScreen: View {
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
            VStack(alignment: .leading, spacing: 6) {
                Text(project.name)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                LabeledContent("Tâches", value: activeTaskCount(project.id).formatted())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(recordedProjectMinutes(project.id)) min")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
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
private struct TaskQueueMetrics {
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
