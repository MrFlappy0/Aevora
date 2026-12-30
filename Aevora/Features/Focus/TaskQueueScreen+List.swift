import SwiftUI
import SwiftData

extension TaskQueueScreen {
    var emptyQueueView: some View {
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

    func projectHeader(_ project: FocusProject?, metrics: TaskQueueMetrics) -> some View {
        let minutes = project.map { metrics.projectMinutes[$0.id, default: 0] } ?? 0
        return HStack(spacing: 8) {
            Circle()
                .fill(project.map { TaskQueueMetrics.projectColor(for: $0.id) } ?? palette.textTertiary)
                .frame(width: 8, height: 8)
                .accessibilityHidden(true)
            Group {
                if let project {
                    Text(verbatim: project.name)
                } else {
                    Text("Sans projet")
                }
            }
            .font(.headline)
            .foregroundStyle(palette.textPrimary)
            Spacer(minLength: 8)
            if minutes > 0 {
                Text(formattedDurationKey(minutes))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
            }
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder var projectFilterBar: some View {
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
            .background(palette.canvas)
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
        #if os(macOS)
        .background(palette.macWindowCanvas)
        #else
        .background(palette.canvas)
        #endif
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
                .foregroundStyle(selected ? palette.identityAccent : palette.textSecondary)
                .padding(.horizontal, 13)
                .frame(minHeight: AevoraPlatformMetrics.minimumHitTarget)
                .background(
                    selected ? palette.selectionFill : palette.surfacePrimary,
                    in: Capsule()
                )
                .overlay {
                    if !selected && palette.increasedContrast {
                        Capsule().strokeBorder(palette.border, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        #if os(iOS)
        .hoverEffect(.highlight)
        #endif
    }

    func taskRow(_ task: FocusTask, metrics: TaskQueueMetrics) -> some View {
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
                                    .fill(project.map { TaskQueueMetrics.projectColor(for: $0.id) } ?? palette.textTertiary.opacity(0.45))
                                    .frame(width: 6, height: 6)
                                if let project {
                                    Text(verbatim: project.name)
                                        .foregroundStyle(palette.textSecondary)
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

                    if task.estimatedSessions > 0 && isAX {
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
                    if activeProjectFilter == nil && !withoutProject, let index = groupPeers(of: task).firstIndex(where: { $0.id == task.id }) {
                        Divider()
                        Button("Monter", systemImage: "arrow.up") {
                            move(in: groupPeers(of: task), source: IndexSet(integer: index), destination: index - 1)
                        }
                        .disabled(index == 0)
                        Button("Descendre", systemImage: "arrow.down") {
                            move(in: groupPeers(of: task), source: IndexSet(integer: index), destination: index + 2)
                        }
                        .disabled(index == groupPeers(of: task).count - 1)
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
            .tint(isCompleted ? palette.textSecondary : palette.progressColor(for: .recovery))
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

    func toggleCompleted(_ task: FocusTask) {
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

    /// Pending tasks shown in the same project group as `task`.
    func groupPeers(of task: FocusTask) -> [FocusTask] {
        let known = Set(projects.map(\.id))
        func key(_ item: FocusTask) -> UUID? { item.projectID.flatMap { known.contains($0) ? $0 : nil } }
        return pending.filter { key($0) == key(task) }
    }

    /// Reorders inside one project group without moving the other tasks' slots.
    func move(in group: [FocusTask], source: IndexSet, destination: Int) {
        var reordered = group
        reordered.move(fromOffsets: source, toOffset: destination)
        var ordered = pending
        let ids = Set(group.map(\.id))
        var next = reordered.makeIterator()
        for index in ordered.indices where ids.contains(ordered[index].id) {
            if let task = next.next() { ordered[index] = task }
        }
        let old = ordered.map { ($0, $0.position) }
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
