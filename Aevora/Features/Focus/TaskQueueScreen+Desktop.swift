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
            } else {
                List(selection: $desktopSelection) {
                    ForEach(metrics.grouped(filtered)) { group in
                        Section {
                            ForEach(group.tasks) { task in
                                if dynamicTypeSize.isAccessibilitySize {
                                    taskRow(task, metrics: metrics)
                                        .tag(task.id)
                                } else {
                                    desktopRow(task, metrics: metrics)
                                        .tag(task.id)
                                }
                            }
                        } header: {
                            projectHeader(group.project, metrics: metrics)
                        }
                    }
                }
                .listStyle(.inset)
                .alternatingRowBackgrounds(.disabled)
                .contextMenu(forSelectionType: UUID.self) { ids in
                    if let id = ids.first, let task = tasks.first(where: { $0.id == id }) {
                        Button("Modifier") { editingTask = task }
                        Button("Préparer") { onSelect(task) }
                            .disabled(!canPrepare || task.completedAt != nil)
                        Button(task.completedAt == nil ? "Terminer" : "Rouvrir") { toggleCompleted(task) }
                        let peers = groupPeers(of: task)
                        if let index = peers.firstIndex(where: { $0.id == id }) {
                            Button("Monter") { move(in: peers, source: IndexSet(integer: index), destination: index - 1) }
                                .disabled(index == 0)
                            Button("Descendre") { move(in: peers, source: IndexSet(integer: index), destination: index + 2) }
                                .disabled(index == peers.count - 1)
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
                let peers = groupPeers(of: task)
                let pendingIndex = (activeProjectFilter == nil && !withoutProject)
                    ? peers.firstIndex(where: { $0.id == task.id })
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
                        idx > 0 ? { move(in: peers, source: IndexSet(integer: idx), destination: idx - 1) } : nil
                    },
                    onMoveDown: pendingIndex.flatMap { idx in
                        idx < peers.count - 1 ? { move(in: peers, source: IndexSet(integer: idx), destination: idx + 2) } : nil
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

    private func desktopRow(_ task: FocusTask, metrics: TaskQueueMetrics) -> some View {
        let isCompleted = task.completedAt != nil
        let isPrepared = selectedTaskID == task.id.uuidString && !isCompleted
        let completed = metrics.counts[task.id, default: 0]
        let recorded = metrics.recordedMinutes[task.id, default: 0]
        return HStack(spacing: 10) {
            Button { toggleCompleted(task) } label: {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : (isPrepared ? "record.circle.fill" : "circle"))
                    .font(.title3)
                    .foregroundStyle(isCompleted ? palette.symbolColor(for: .recovery) : (isPrepared ? palette.symbolColor(for: .focus) : palette.textTertiary))
                    .frame(width: 32, height: 32)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(isCompleted ? "Rouvrir" : "Terminer")
            .help(isCompleted ? "Rouvrir" : "Terminer")
            Text(task.title)
                .font(.body.weight(isPrepared ? .semibold : .regular))
                .foregroundStyle(isCompleted ? palette.textSecondary : palette.textPrimary)
                .strikethrough(isCompleted)
                .lineLimit(2)
            if isPrepared {
                Text("Préparée")
                    .font(.caption)
                    .foregroundStyle(palette.statusText(for: .focus))
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 4) {
                if task.estimatedSessions > 0 {
                    Text("\(completed) / \(task.estimatedSessions) sessions")
                } else {
                    Text("\(completed) sessions · Sans estimation")
                }
                if recorded > 0 {
                    Text(formattedDurationKey(recorded)).font(.caption)
                }
            }
            .font(.callout.monospacedDigit())
            .foregroundStyle(palette.textSecondary)
            .lineLimit(1)
            if !isCompleted && canPrepare {
                Button { onSelect(task) } label: {
                    Image(systemName: "timer")
                        .foregroundStyle(palette.identityAccent)
                        .frame(width: 32, height: 32)
                        .background(palette.selectionFill, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Préparer")
                .help("Préparer une concentration")
            }
        }
        .padding(.vertical, 6)
        .help(task.title)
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
