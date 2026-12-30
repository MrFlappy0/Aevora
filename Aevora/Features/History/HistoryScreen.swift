import SwiftUI
import SwiftData

/// The sessions list: grouped by day, searchable and filterable. Statistics live in `StatisticsScreen`.
struct HistoryScreen: View {
    var onStartFocus: (() -> Void)? = nil
    var embedsInNavigationStack: Bool = true

    init(
        onStartFocus: (() -> Void)? = nil,
        initiallyShowsSessions: Bool = false,
        initiallyShowsTrash: Bool = false,
        embedsInNavigationStack: Bool = true
    ) {
        self.onStartFocus = onStartFocus
        self.embedsInNavigationStack = embedsInNavigationStack
        // `initiallyShowsSessions` is kept for callers: this screen always lists sessions.
        _showTrash = State(initialValue: initiallyShowsTrash)
    }

    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var storedSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query private var tasks: [FocusTask]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var environmentCalendar
    @Environment(\.aevoraPalette) private var palette
    @AppStorage("historyDisplayLimit") private var historyDisplayLimit = 30
    @AppStorage("historyDefaultPeriod") private var historyDefaultPeriod = "Tout"

    @State private var currentDayReference = Date()
    @State private var showTrash = false
    @State private var showsManualSession = false
    @State private var additionalVisibleSessions = 0
    @State private var deletingSession: PomodoroSession?
    @State private var editingSession: PomodoroSession?
    @State private var operationError: String?
    @State private var projectFilter = ""
    @State private var searchText = ""
    @State private var hasLoadedPreferences = false
    @State private var period = HistoryPeriod.all
    @State private var customStart = Calendar.current.startOfDay(for: .now)
    @State private var customEnd = Calendar.current.startOfDay(for: .now)
    @State private var reportPreviewText: String?
    #if os(macOS)
    @State private var selectedSessionID: PersistentIdentifier?
    @AppStorage("historyShowsTable.v1") private var showsTable = false
    @State private var isWide = false
    #endif

    private var localCalendar: Calendar {
        var calendar = environmentCalendar
        calendar.locale = locale
        return calendar
    }

    private var bundle: Bundle { Bundle.aevoraLocalized(for: locale) }

    private struct Snapshot {
        let calendar: Calendar
        let lookup: HistoryLookup
        let interval: DateInterval?
        let visible: [PomodoroSession]
        let filtered: [PomodoroSession]
        let projectChoices: [HistoryProjectSummary]
    }

    private func makeSnapshot() -> Snapshot {
        let calendar = localCalendar
        let lookup = HistoryLookup(sessions: storedSessions, organization: organization)
        let visible = showTrash ? lookup.trashed : lookup.active
        let interval = period.dateInterval(now: currentDayReference, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let filtered = HistorySearch.filter(visible, query: searchText.trimmingCharacters(in: .whitespacesAndNewlines)).filter { session in
            (projectFilter.isEmpty || projectFilter == lookup.projectKey(session))
                && (period == .all || (interval.map { session.startedAt >= $0.start && session.startedAt < $0.end } == true))
        }
        return Snapshot(
            calendar: calendar,
            lookup: lookup,
            interval: interval,
            visible: visible,
            filtered: filtered,
            projectChoices: HistoryProjectSummary.summaries(sessions: visible, metadata: lookup.metadata)
        )
    }

    var body: some View {
        if embedsInNavigationStack {
            NavigationStack { content }
        } else {
            content
        }
    }

    private var content: some View {
        screen(makeSnapshot())
            .navigationTitle(showTrash ? "Corbeille" : "Sessions")
            .searchable(text: $searchText, prompt: "Rechercher une session")
            .confirmationDialog("Supprimer cette session ?", isPresented: Binding(get: { deletingSession != nil }, set: { if !$0 { deletingSession = nil } }), titleVisibility: .visible) {
                if let session = deletingSession {
                    Button("Déplacer dans la corbeille", role: .destructive) { setDeleted(true, session: session) }
                }
                Button("Annuler", role: .cancel) { deletingSession = nil }
            } message: {
                Text("Elle sera retirée des statistiques et du CSV, et restera récupérable dans la corbeille.")
            }
            .alert("Modification impossible", isPresented: Binding(get: { operationError != nil }, set: { if !$0 { operationError = nil } })) {
                Button("OK", role: .cancel) { operationError = nil }
            } message: { Text(operationError ?? "") }
            .sheet(isPresented: $showsManualSession) { ManualSessionSheet() }
            .sheet(item: $editingSession) { session in
                HistoryTitleEditor(session: session)
            }
            .sheet(isPresented: Binding(get: { reportPreviewText != nil }, set: { if !$0 { reportPreviewText = nil } })) {
                if let reportPreviewText {
                    HistoryReportSheet(reportText: reportPreviewText)
                }
            }
            .historyDayRefresh($currentDayReference)
            .onAppear {
                guard !hasLoadedPreferences else { return }
                period = HistoryPeriod(rawValue: historyDefaultPeriod) ?? .all
                hasLoadedPreferences = true
            }
            .onChange(of: historyDefaultPeriod) { _, value in
                period = HistoryPeriod(rawValue: value) ?? .all
            }
            .onChange(of: searchText) { _, _ in additionalVisibleSessions = 0 }
            .onChange(of: projectFilter) { _, _ in additionalVisibleSessions = 0 }
            .onChange(of: customStart) { additionalVisibleSessions = 0 }
            .onChange(of: customEnd) { additionalVisibleSessions = 0 }
            .onChange(of: period) { _, _ in additionalVisibleSessions = 0 }
            .onChange(of: showTrash) { _, _ in additionalVisibleSessions = 0 }
    }

    private func screen(_ data: Snapshot) -> some View {
        #if os(macOS)
        let selected = selectedSessionID.flatMap { id in data.filtered.first { $0.persistentModelID == id } }
        return HStack(spacing: 0) {
            Group {
                if showsTable && !data.filtered.isEmpty {
                    SessionTable(sessions: data.filtered, lookup: data.lookup, selection: $selectedSessionID,
                                 onEdit: { editingSession = $0 }) { actions($0) }
                        .safeAreaInset(edge: .top) {
                            resultSummary(data).frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal).background(palette.canvas)
                        }
                } else {
                    sessionList(data)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if isWide {
                Divider()
                HistorySidePanel(
                    session: selected,
                    sessions: data.visible,
                    lookup: data.lookup,
                    calendar: data.calendar,
                    showTrash: showTrash,
                    binCount: data.lookup.trashed.count,
                    onSelectMonth: { month in
                        customStart = month.start
                        customEnd = data.calendar.startOfDay(for: month.end.addingTimeInterval(-1))
                        period = .custom
                    },
                    onToggleTrash: toggleTrash,
                    onClose: { selectedSessionID = nil },
                    onEdit: { editingSession = $0 },
                    onTrash: { deletingSession = $0 },
                    onRestore: { setDeleted(false, session: $0) },
                    export: { csvLink(data) }
                )
                .frame(width: 280)
            }
        }
        .onGeometryChange(for: Bool.self) { $0.size.width >= 760 } action: { isWide = $0 }
        .toolbar { toolbar(data) }
        #else
        return sessionList(data)
            .toolbar { toolbar(data) }
        #endif
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private func toolbar(_ data: Snapshot) -> some ToolbarContent {
        #if os(macOS)
        ToolbarItem {
            Toggle("Tableau", systemImage: "tablecells", isOn: $showsTable)
        }
        #endif
        ToolbarItem {
            Menu {
                Picker("Période", selection: $period) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                .pickerStyle(.menu)
                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(data.projectChoices) { project in
                        (project.id == "none" ? Text("Sans projet") : Text(verbatim: project.name)).tag(project.id)
                    }
                }
                .pickerStyle(.menu)
                if hasActiveFilters {
                    Button("Effacer les filtres", action: clearFilters)
                }
            } label: {
                Label("Filtrer", systemImage: "line.3.horizontal.decrease")
            }
        }
        ToolbarItem {
            Menu {
                Button("Consulter le bilan", systemImage: "doc.text") { reportPreviewText = reportText(data) }
                ShareLink(
                    item: HistoryReportDocument(makeReport: { reportText(data) }),
                    preview: SharePreview("Bilan Aevora")
                ) {
                    Label("Partager le bilan", systemImage: "square.and.arrow.up.on.square")
                }
                csvLink(data)
            } label: {
                Label("Exporter", systemImage: "square.and.arrow.up")
            }
            .disabled(showTrash || data.filtered.isEmpty)
        }
        ToolbarItem {
            Button(showTrash ? "Voir l’historique" : "Corbeille", systemImage: showTrash ? "clock" : "trash", action: toggleTrash)
        }
        ToolbarItem(placement: .primaryAction) {
            Button("Ajouter une session", systemImage: "plus") { showsManualSession = true }
                .disabled(showTrash)
        }
    }

    private func csvLink(_ data: Snapshot) -> some View {
        let filtered = data.filtered
        let metadata = data.lookup.metadata
        return ShareLink(
            item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
            preview: SharePreview("Historique Aevora")
        ) {
            Label("Exporter en CSV", systemImage: "square.and.arrow.up")
        }
        .disabled(filtered.isEmpty)
    }

    private func reportText(_ data: Snapshot) -> String {
        HistoryExport.reportText(
            periodTitle: period.localizedTitle(locale: locale),
            interval: data.interval,
            calendar: data.calendar,
            locale: locale,
            projectFilterName: data.projectChoices.first { $0.id == projectFilter }?.name,
            searchQuery: searchText.trimmingCharacters(in: .whitespacesAndNewlines),
            averages: HistoryAverageSummary(sessions: data.filtered, interval: data.interval, calendar: data.calendar),
            projects: HistoryProjectSummary.summaries(sessions: data.filtered, metadata: data.lookup.metadata),
            taskEstimates: HistoryTaskEstimateSummary.summaries(sessions: data.filtered, metadata: data.lookup.metadata, tasks: tasks)
        )
    }

    // MARK: List

    private var limit: Int {
        ([10, 30, 50, 100].contains(historyDisplayLimit) ? historyDisplayLimit : 30) + additionalVisibleSessions
    }

    private func resultSummary(_ data: Snapshot) -> some View {
        let duration = data.filtered.reduce(0) { $0 + $1.durationMinutes }
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            ViewThatFits(in: .horizontal) {
                HStack { filterActions(data) }
                VStack(alignment: .leading) { filterActions(data) }
            }
            if period == .custom {
                DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
            }
            Text("\(data.filtered.count) sessions · \(duration.formattedDuration(locale: locale))")
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
        }
        .padding(.vertical, AevoraSpacing.xs)
    }

    @ViewBuilder private func filterActions(_ data: Snapshot) -> some View {
        Picker("Période", selection: $period) {
            ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
        }
        .labelsHidden()
        .pickerStyle(.menu)
        if let project = data.projectChoices.first(where: { $0.id == projectFilter }) {
            (project.id == "none" ? Text("Sans projet") : Text(verbatim: project.name))
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
        }
        if hasActiveFilters {
            Button("Effacer les filtres", action: clearFilters).buttonStyle(.borderless)
        }
    }

    @ViewBuilder
    private func sessionList(_ data: Snapshot) -> some View {
        #if os(macOS)
        List(selection: $selectedSessionID) { listContent(data) }
            .listStyle(.inset)
            .alternatingRowBackgrounds(.disabled)
            .contextMenu(forSelectionType: PersistentIdentifier.self) { ids in
                if let session = data.filtered.first(where: { ids.contains($0.persistentModelID) }) {
                    actions(session)
                }
            } primaryAction: { ids in
                editingSession = data.filtered.first { ids.contains($0.persistentModelID) }
            }
        #else
        List { listContent(data) }
            .listStyle(.insetGrouped)
            .scrollDismissesKeyboard(.interactively)
        #endif
    }

    @ViewBuilder
    private func listContent(_ data: Snapshot) -> some View {
        let calendar = data.calendar
        let days = Dictionary(grouping: data.filtered.prefix(limit)) { calendar.startOfDay(for: $0.startedAt) }
        let totals = data.filtered.reduce(into: [Date: (count: Int, minutes: Int)]()) { result, session in
            let day = calendar.startOfDay(for: session.startedAt)
            result[day, default: (0, 0)].count += 1
            result[day, default: (0, 0)].minutes += session.durationMinutes
        }

        Section {
            resultSummary(data)
            if showTrash {
                Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
            }
        }

        if data.filtered.isEmpty {
            let isCompletelyEmpty = data.lookup.active.isEmpty && !showTrash
            AevoraEmptyState(
                symbol: showTrash ? "trash" : "clock",
                title: showTrash ? "Aucune session supprimée" : (isCompletelyEmpty ? "Pas encore de session" : "Aucun résultat"),
                message: showTrash
                    ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une."
                    : (isCompletelyEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période."),
                role: .focus,
                actionTitle: isCompletelyEmpty ? (onStartFocus != nil ? "Préparer une concentration" : nil) : "Effacer les filtres",
                action: isCompletelyEmpty ? onStartFocus : clearFilters
            )
            .listRowBackground(Color.clear)
        }

        ForEach(days.keys.sorted(by: >), id: \.self) { day in
            Section {
                ForEach(days[day] ?? []) { session in
                    row(session, lookup: data.lookup)
                        .tag(session.persistentModelID)
                }
            } header: {
                dayHeader(day, total: totals[day], calendar: calendar)
            }
        }

        if data.filtered.count > limit {
            Button("Afficher plus") { additionalVisibleSessions += max(10, historyDisplayLimit) }
        }
    }

    private func dayHeader(_ day: Date, total: (count: Int, minutes: Int)?, calendar: Calendar) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Group {
                if calendar.isDate(day, inSameDayAs: currentDayReference) {
                    Text("Aujourd’hui")
                } else if calendar.isDate(day, equalTo: currentDayReference, toGranularity: .year) {
                    Text(verbatim: day.formatted(Date.FormatStyle.dateTime.weekday(.wide).day().month(.wide).locale(locale)))
                } else {
                    Text(verbatim: day.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                }
            }
            .font(.headline)
            .foregroundStyle(palette.textPrimary)
            Spacer(minLength: AevoraSpacing.xs)
            if let total {
                Text("\(total.count) sessions · \(total.minutes.formattedDuration(locale: locale))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
            }
        }
        .textCase(nil)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func row(_ session: PomodoroSession, lookup: HistoryLookup) -> some View {
        let sessionRow = SessionRow(session: session, projectName: lookup.projectName(session), projectID: UUID(uuidString: lookup.projectKey(session)))
        #if os(macOS)
        sessionRow
        #else
        HStack(spacing: AevoraSpacing.xs) {
            Button { editingSession = session } label: {
                sessionRow.contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Corriger le titre ou le projet de cette session")
            .hoverEffect(.highlight)

            Menu {
                actions(session)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .foregroundStyle(palette.textTertiary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Actions")
            .accessibilityIdentifier("history.session.actions.\(session.sessionID?.uuidString ?? "legacy")")
        }
        .swipeActions(allowsFullSwipe: false) {
            if showTrash {
                Button("Restaurer") { setDeleted(false, session: session) }
                    .tint(palette.progressColor(for: .focus))
            } else {
                Button("Supprimer", role: .destructive) { deletingSession = session }
            }
        }
        #endif
    }

    @ViewBuilder
    private func actions(_ session: PomodoroSession) -> some View {
        Button("Modifier") { editingSession = session }
        if showTrash {
            Button("Restaurer") { setDeleted(false, session: session) }
        } else {
            Button("Déplacer dans la corbeille", role: .destructive) { deletingSession = session }
        }
    }

    // MARK: Actions

    private var hasActiveFilters: Bool {
        !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !projectFilter.isEmpty || period != .all
    }

    private func clearFilters() {
        searchText = ""
        projectFilter = ""
        period = .all
    }

    private func toggleTrash() {
        showTrash.toggle()
        clearFilters()
        #if os(macOS)
        selectedSessionID = nil
        #endif
    }

    private func setDeleted(_ deleted: Bool, session: PomodoroSession) {
        do {
            try OrganizationStore.setDeleted(deleted, session: session, in: modelContext)
            deletingSession = nil
            CloudSyncService.shared.scheduleSync()
        } catch { operationError = error.localizedDescription }
    }
}


#if DEBUG && os(macOS)
@MainActor
private func makeHistoryWorkspacePreviewContainer() -> ModelContainer? {
    guard let container = try? ModelContainer(
        for: Schema(versionedSchema: PomodoroSchemaV2.self),
        configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    ) else { return nil }
    for index in 0..<45 {
        container.mainContext.insert(PomodoroSession(
            title: index.isMultiple(of: 2) ? "Recherche et préparation" : "Conception du workspace",
            startedAt: .now.addingTimeInterval(-Double(index) * 28_800),
            durationMinutes: index.isMultiple(of: 3) ? 50 : 25,
            sessionID: UUID()
        ))
    }
    return container
}

#Preview("Historique — Sessions macOS") {
    if let container = makeHistoryWorkspacePreviewContainer() {
        HistoryScreen(initiallyShowsSessions: true)
            .modelContainer(container)
            .frame(width: 900, height: 700)
            .aevoraThemed()
    }
}

#Preview("Historique — Corbeille macOS") {
    if let container = makeHistoryWorkspacePreviewContainer() {
        HistoryScreen(initiallyShowsTrash: true)
            .modelContainer(container)
            .frame(width: 900, height: 700)
            .aevoraThemed()
    }
}
#endif

#Preview {
    HistoryScreen()
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        #if os(macOS)
        .frame(width: 580, height: 850)
        #endif
        .aevoraThemed()
}
