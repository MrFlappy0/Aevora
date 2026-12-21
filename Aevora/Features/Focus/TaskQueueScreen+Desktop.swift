import SwiftUI
import SwiftData

extension TaskQueueScreen {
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

    func desktopTasks(metrics: TaskQueueMetrics) -> some View {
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
}
