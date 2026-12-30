import SwiftUI
import SwiftData

/// Monthly time, budget and estimates per project.
struct ProjectsScreen: View {
    init() {}

    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var tasks: [FocusTask]
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.aevoraPalette) private var palette

    @State private var currentDayReference = Date()
    @State private var selectedID: UUID?
    @State private var showsPlus = false
    @State private var showsEditor = false
    @State private var isWide = false

    private var store: PlanStore { PlanStore.shared }

    private struct ProjectData {
        var month = 0
        /// Oldest first, the current week last.
        var weeks = [0, 0, 0, 0]
        var titles: [String: Int] = [:]
    }

    private struct Snapshot {
        var monthTotal = 0
        var projects: [UUID: ProjectData] = [:]
        var taskSessions: [UUID: Int] = [:]
    }

    private func makeSnapshot() -> Snapshot {
        let lookup = HistoryLookup(sessions: sessions, organization: organization)
        var result = Snapshot()
        let month = calendar.dateInterval(of: .month, for: currentDayReference)
        let weekStarts: [Date] = calendar.dateInterval(of: .weekOfYear, for: currentDayReference).map { week in
            (-3...0).compactMap { calendar.date(byAdding: .weekOfYear, value: $0, to: week.start) }
        } ?? []
        let weekEnd = calendar.dateInterval(of: .weekOfYear, for: currentDayReference)?.end

        for session in lookup.active {
            let entry = session.sessionID.flatMap { lookup.metadata[$0] }
            if let taskID = entry?.taskID { result.taskSessions[taskID, default: 0] += 1 }
            let inMonth = month.map { session.startedAt >= $0.start && session.startedAt < $0.end } ?? false
            if inMonth { result.monthTotal += session.durationMinutes }
            guard let projectID = entry?.projectID else { continue }
            var data = result.projects[projectID] ?? ProjectData()
            if inMonth {
                data.month += session.durationMinutes
                data.titles[session.title, default: 0] += session.durationMinutes
            }
            if let weekEnd, session.startedAt < weekEnd,
               let index = weekStarts.lastIndex(where: { session.startedAt >= $0 }), index < 4 {
                data.weeks[index] += session.durationMinutes
            }
            result.projects[projectID] = data
        }
        return result
    }

    var body: some View {
        let data = makeSnapshot()
        let selected = projects.first { $0.id == selectedID } ?? projects.first
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.xl) {
                    header(data)
                    if projects.isEmpty {
                        Text("Crée un projet pour suivre son temps et son budget.")
                            .foregroundStyle(palette.textSecondary)
                    } else {
                        LazyVStack(spacing: AevoraSpacing.sm) {
                            ForEach(projects) { project in
                                let active = project.id == selected?.id
                                AevoraCardSurface(padding: AevoraSpacing.md) {
                                    row(project, data.projects[project.id] ?? ProjectData(), isSelected: active)
                                }
                                .overlay {
                                    RoundedRectangle(cornerRadius: AevoraRadius.card)
                                        .strokeBorder(active ? palette.identityAccent : .clear, lineWidth: 1.5)
                                        .allowsHitTesting(false)
                                }
                            }
                        }
                    }
                    if let selected {
                        let layout = isWide && !dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.xl))
                            : AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xl))
                        layout {
                            inside(selected, data.projects[selected.id] ?? ProjectData())
                            estimates(selected, data)
                        }
                    }
                }
                .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                .padding(.vertical, AevoraSpacing.md)
                .frame(maxWidth: 1100, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(palette.canvas)
            .onGeometryChange(for: Bool.self) { $0.size.width >= 720 } action: { isWide = $0 }
            .navigationTitle("Projets")
            .sheet(isPresented: $showsPlus) { PlusScreen() }
            .sheet(isPresented: $showsEditor) { ProjectEditorScreen() }
        }
        .historyDayRefresh($currentDayReference)
    }

    private func header(_ data: Snapshot) -> some View {
        let layout = isWide && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .top))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.sm))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                Text("Projets")
                    .font(.largeTitle.weight(.bold))
                    .foregroundStyle(palette.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("\(FocusHours.text(data.monthTotal)) ce mois-ci")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
            }
            if isWide { Spacer(minLength: AevoraSpacing.sm) }
            Button("Nouveau projet") { showsEditor = true }
                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: false))
        }
    }

    // MARK: Rows

    private func row(_ project: FocusProject, _ data: ProjectData, isSelected: Bool) -> some View {
        let wide = isWide && !dynamicTypeSize.isAccessibilitySize
        let layout = wide
            ? AnyLayout(HStackLayout(alignment: .center, spacing: AevoraSpacing.md))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xs))
        return layout {
            Button {
                selectedID = project.id
            } label: {
                HStack(spacing: AevoraSpacing.sm) {
                    Text(verbatim: project.name)
                        .font(.body.weight(isSelected ? .bold : .medium))
                        .foregroundStyle(palette.textPrimary)
                        .frame(width: wide ? 130 : nil, alignment: .leading)
                    Text(verbatim: FocusHours.text(data.month))
                        .font(.body.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: wide ? 80 : nil, alignment: .leading)
                }
                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            if PlusStore.shared.isLocked {
                Button("Budget mensuel", systemImage: "lock") { showsPlus = true }
                    .buttonStyle(.borderless)
            } else {
                budget(project, minutes: data.month)
            }
            weekBars(data.weeks, color: Color.aevoraProject(project.id))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func budget(_ project: FocusProject, minutes: Int) -> some View {
        let hours = store.budgetHours(for: project.id)
        let fraction = hours > 0 ? min(1, Double(minutes) / Double(hours * 60)) : 0
        return VStack(alignment: .leading, spacing: 4) {
            Stepper(value: Binding(get: { store.budgetHours(for: project.id) },
                                   set: { store.setBudgetHours($0, for: project.id) }),
                    in: 0...744) {
                HStack {
                    Text("Budget mensuel")
                    Spacer(minLength: AevoraSpacing.xs)
                    Group {
                        if hours > 0 { Text(verbatim: "\(hours) h") } else { Text("Aucun") }
                    }
                    .monospacedDigit()
                    .foregroundStyle(palette.textSecondary)
                }
                .font(.subheadline)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.surfaceSecondary)
                    Capsule().fill(Color.aevoraProject(project.id)).frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 5)
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
    }

    private func weekBars(_ weeks: [Int], color: Color) -> some View {
        let peak = max(1, weeks.max() ?? 1)
        return HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(weeks.enumerated()), id: \.offset) { index, minutes in
                RoundedRectangle(cornerRadius: 4)
                    .fill(color.opacity(index == weeks.count - 1 ? 1 : 0.3))
                    .frame(width: 14, height: max(3, 34 * Double(minutes) / Double(peak)))
            }
        }
        .frame(height: 34, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Quatre dernières semaines")
        .accessibilityValue(Text(verbatim: weeks.map(FocusHours.text).joined(separator: ", ")))
    }

    // MARK: Selected project

    private func inside(_ project: FocusProject, _ data: ProjectData) -> some View {
        let items = data.titles.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
        return panel(Text("Dans \(project.name)"), isEmpty: items.isEmpty, empty: "Aucune session ce mois-ci.") {
            ForEach(items, id: \.key) { item in
                LabeledContent {
                    Text(verbatim: FocusHours.text(item.value)).monospacedDigit()
                } label: {
                    Text(verbatim: item.key)
                }
                if item.key != items.last?.key { Divider() }
            }
        }
    }

    private func estimates(_ project: FocusProject, _ data: Snapshot) -> some View {
        // Only tasks with recorded sessions: nothing to compare otherwise.
        let items = tasks
            .filter { $0.projectID == project.id && data.taskSessions[$0.id] != nil }
            .sorted { $0.position < $1.position }
        return panel(Text("Estimation et réalité"), isEmpty: items.isEmpty, empty: "Aucune tâche commencée.") {
            ForEach(items) { task in
                LabeledContent {
                    Text("\(task.estimatedSessions) prévues, \(data.taskSessions[task.id] ?? 0) réalisées")
                        .monospacedDigit()
                } label: {
                    Text(verbatim: task.title)
                }
                if task.id != items.last?.id { Divider() }
            }
        }
    }

    private func panel<Content: View>(_ title: Text, isEmpty: Bool, empty: LocalizedStringKey,
                                      @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            title
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                if isEmpty {
                    Text(empty).foregroundStyle(palette.textSecondary)
                } else {
                    content()
                }
            }
            .font(.subheadline)
            .padding(AevoraSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

#Preview {
    ProjectsScreen()
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        .aevoraThemed()
}
