import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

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
        // Initial destination only; subsequent navigation belongs to this window.
        _showsSessions = State(initialValue: initiallyShowsSessions)
        _showTrash = State(initialValue: initiallyShowsTrash)
    }

    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var storedSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query private var tasks: [FocusTask]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var environmentCalendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @State private var currentDayReference = Date()
    @State private var showTrash = false
    @State private var showsManualSession = false
    @State private var showsSessions = false
    @State private var showsRhythmDetails = false
    @State private var showsHeatmapList = false
    #if os(macOS)
    @State private var sessionSortOrder = [KeyPathComparator(\PomodoroSession.startedAt, order: .reverse)]
    @State private var additionalVisibleSessions = 0
    #else
    @State private var selectedHeatmapDay: HistoryHeatmapDay?
    @State private var additionalMobileSessions = 0
    #endif
    @State private var heatmapYearOffset = 0
    @State private var hasWideMobileOverview = false
    private var showsOverview: Bool {
        !showsSessions && !showTrash
    }
    @State private var deletingSession: PomodoroSession?
    @State private var operationError: String?
    @State private var projectFilter = ""
    @State private var searchText = ""
    @State private var editingSession: PomodoroSession?
    @State private var hasLoadedPreferences = false
    @State private var selectedDay: Date?
    @State private var chartSelection: Date?
    @State private var customStart = Calendar.current.startOfDay(for: .now)
    @State private var customEnd = Calendar.current.startOfDay(for: .now)
    @State private var period = HistoryPeriod.all
    @AppStorage("historyDisplayLimit") private var historyDisplayLimit = 30
    @AppStorage("historyDefaultPeriod") private var historyDefaultPeriod = "Tout"
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoalMinutes = 0
    @AppStorage("weeklyFocusGoalMinutes") private var weeklyGoalMinutes = 0
    @AppStorage("restWeekdays.v1") private var restWeekdaysRaw = ""
    @State private var showsWeeklyReview = false
    @State private var reportPreviewText: String?
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct DayRefreshKey: Equatable {
        let dayStart: Date
        let timeZoneIdentifier: String
    }

    private func buildOrganizationLookup() -> (metadata: [UUID: SessionOrganization], deletedIDs: Set<UUID>) {
        var metadata: [UUID: SessionOrganization] = [:]
        metadata.reserveCapacity(organization.count)
        var deleted: Set<UUID> = []
        for entry in organization {
            let sessionID = entry.sessionID
            if metadata[sessionID] == nil {
                metadata[sessionID] = entry
            }
            if entry.deletedAt != nil {
                deleted.insert(sessionID)
            }
        }
        return (metadata, deleted)
    }

    private func activeSessions(excluding deleted: Set<UUID>) -> [PomodoroSession] {
        guard !deleted.isEmpty else { return storedSessions }
        return storedSessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
    }

    private func trashedSessions(including deleted: Set<UUID>) -> [PomodoroSession] {
        guard !deleted.isEmpty else { return [] }
        return storedSessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false }
    }

    var body: some View {
        if embedsInNavigationStack {
            NavigationStack {
                historySceneContent
            }
        } else {
            historySceneContent
        }
    }

    private var historySceneContent: some View {
        history(at: currentDayReference)
        .navigationTitle(showTrash ? "Corbeille" : "Historique")
        .toolbar {
            ToolbarItem(placement: .principal) {
                if dynamicTypeSize.isAccessibilitySize {
                    Picker("Historique", selection: $showsSessions) {
                        Text("Bilan").tag(false)
                        Text("Sessions").tag(true)
                    }
                    .pickerStyle(.menu)
                    .disabled(showTrash)
                } else {
                    Picker("Historique", selection: $showsSessions) {
                        Text("Bilan").tag(false)
                        Text("Sessions").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 240)
                    .disabled(showTrash)
                }
            }
            ToolbarItem {
                Button("Ajouter une session", systemImage: "plus") { showsManualSession = true }
                    .disabled(showTrash)
            }
            ToolbarItem {
                Button("Synthèse hebdomadaire", systemImage: "calendar") { showsWeeklyReview = true }
                    .disabled(showTrash)
            }
            ToolbarItem {
                Button(showTrash ? "Voir l’historique" : "Corbeille", systemImage: showTrash ? "clock" : "trash") {
                    showTrash.toggle(); selectedDay = nil; chartSelection = nil; period = .all; projectFilter = ""
                }
            }
        }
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
        .sheet(isPresented: $showsWeeklyReview) {
            WeeklyReviewScreen(searchQuery: searchText, projectFilter: projectFilter)
                #if os(iOS)
                .presentationDetents([.large])
                .presentationBackground(palette.canvas)
                #endif
        }
        .sheet(item: $editingSession) { session in
            HistoryTitleEditor(session: session)
        }
        .sheet(isPresented: Binding(get: { reportPreviewText != nil }, set: { if !$0 { reportPreviewText = nil } })) {
            if let reportText = reportPreviewText {
                HistoryReportSheet(reportText: reportText)
            }
        }
        .onAppear {
            currentDayReference = .now
            guard !hasLoadedPreferences else { return }
            period = HistoryPeriod(rawValue: historyDefaultPeriod) ?? .all
            hasLoadedPreferences = true
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                currentDayReference = .now
            }
        }
        .task(id: DayRefreshKey(
            dayStart: localCalendar.startOfDay(for: currentDayReference),
            timeZoneIdentifier: localCalendar.timeZone.identifier
        )) {
            let calendar = localCalendar
            let dayStart = calendar.startOfDay(for: currentDayReference)
            guard let nextMidnight = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return }
            let delay = max(1.0, nextMidnight.timeIntervalSinceNow + 0.5)
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            currentDayReference = .now
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSSystemTimeZoneDidChange) {
                currentDayReference = .now
            }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                currentDayReference = .now
            }
        }
        .onChange(of: historyDefaultPeriod) { _, value in
            period = HistoryPeriod(rawValue: value) ?? .all
            selectedDay = nil
            chartSelection = nil
        }
        .searchable(text: $searchText, prompt: "Rechercher une session")
    }

    @ViewBuilder
    private func history(at now: Date) -> some View {
        #if os(macOS)
        if showsSessions || showTrash {
            sessionsWorkspace(at: now)
        } else {
            historyOverview(at: now)
        }
        #else
        if showsSessions || showTrash {
            mobileSessions(at: now)
        } else {
            historyOverview(at: now)
        }
        #endif
    }

    private var localCalendar: Calendar {
        var cal = environmentCalendar
        cal.locale = locale
        return cal
    }

    #if os(macOS)
    private func sessionsWorkspace(at now: Date) -> some View {
        let calendar = localCalendar
        let (metadata, deleted) = buildOrganizationLookup()
        let active = activeSessions(excluding: deleted)
        let visible = showTrash ? trashedSessions(including: deleted) : active
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = HistorySearch.filter(visible, query: query).filter { session in
            let project = session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
            return (projectFilter.isEmpty || projectFilter == project)
                && (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: monthly ? .month : .day) } ?? true)
                && (period == .all || interval.map { session.startedAt >= $0.start && session.startedAt < $0.end } == true)
        }
        let projectChoices = HistoryProjectSummary.summaries(sessions: visible, metadata: metadata)
        let limit = [10, 30, 50, 100].contains(historyDisplayLimit) ? historyDisplayLimit : 30
        return HistorySessionsWorkspace(
            filtered: filtered,
            projectChoices: projectChoices,
            metadata: metadata,
            limit: limit,
            showTrash: showTrash,
            hasAnySessions: !active.isEmpty,
            searchText: searchText,
            period: $period,
            projectFilter: $projectFilter,
            selectedDay: $selectedDay,
            chartSelection: $chartSelection,
            customStart: $customStart,
            customEnd: $customEnd,
            sortOrder: $sessionSortOrder,
            additionalVisibleSessions: $additionalVisibleSessions,
            onEdit: { editingSession = $0 },
            onTrash: { deletingSession = $0 },
            onRestore: { setDeleted(false, session: $0) },
            onOpenReport: {
                let averages = HistoryAverageSummary(sessions: filtered, interval: selectedDay == nil ? interval : nil, calendar: calendar)
                let projects = HistoryProjectSummary.summaries(sessions: filtered, metadata: metadata)
                let taskEstimates = HistoryTaskEstimateSummary.summaries(sessions: filtered, metadata: metadata, tasks: tasks)
                reportPreviewText = HistoryExport.reportText(
                    periodTitle: period.localizedTitle(locale: locale),
                    interval: interval,
                    calendar: calendar,
                    locale: locale,
                    projectFilterName: projectChoices.first { $0.id == projectFilter }?.name,
                    searchQuery: query,
                    averages: averages,
                    projects: projects,
                    taskEstimates: taskEstimates
                )
            },
            onClearFilters: {
                searchText = ""
                projectFilter = ""
                selectedDay = nil
                chartSelection = nil
                period = .all
            },
            onStartFocus: onStartFocus
        )
    }
    #endif

    private func historyOverview(at now: Date) -> some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let calendar = localCalendar
        let (metadata, deleted) = buildOrganizationLookup()
        let active = activeSessions(excluding: deleted)
        let today = HistorySummary(sessions: active, date: now, calendar: calendar)
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let visible = showTrash ? trashedSessions(including: deleted) : active
        let matching = HistorySearch.filter(visible, query: query).filter { session in
            let project = session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
            return projectFilter.isEmpty || projectFilter == project
        }
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let chartUnit: Calendar.Component = monthly ? .month : .day
        let week = period != .all && period != .today && !showTrash
            ? HistoryDaySummary.days(sessions: matching, interval: interval, calendar: calendar, component: chartUnit)
            : HistoryDaySummary.lastSevenDays(sessions: matching, now: now, calendar: calendar)
        let filtered = matching.filter { session in
            (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: chartUnit) } ?? true)
                && (period == .all || (interval.map { interval in session.startedAt >= interval.start && session.startedAt < interval.end } == true))
        }
        let limit = [10, 30, 50, 100].contains(historyDisplayLimit) ? historyDisplayLimit : 30
        let projectTotals = HistoryProjectSummary.summaries(sessions: filtered, metadata: metadata)
        let projectChoices = HistoryProjectSummary.summaries(sessions: visible, metadata: metadata)
        let averages = HistoryAverageSummary(sessions: filtered, interval: selectedDay == nil ? interval : nil, calendar: calendar)
        let weekdayBreakdown = HistoryWeekdaySummary.breakdown(sessions: filtered, calendar: calendar)
        let hourBreakdown = HistoryHourSummary.breakdown(sessions: filtered, calendar: calendar)
        let taskEstimates = HistoryTaskEstimateSummary.summaries(sessions: filtered, metadata: metadata, tasks: tasks)
        let restWeekdays = RestWeekdays.parse(restWeekdaysRaw)
        let weeklyGoal = HistoryWeeklyGoalSummary(sessions: active, weeklyGoalMinutes: weeklyGoalMinutes, restWeekdays: restWeekdays, now: now, calendar: calendar)
        let heatmapReference = calendar.date(byAdding: .year, value: heatmapYearOffset, to: now) ?? now
        let heatmapDays = showTrash ? [] : HistoryHeatmap.year(sessions: matching, referenceDate: heatmapReference, calendar: calendar)
        let activeProjectFilterName = projectChoices.first { $0.id == projectFilter }?.name
        let comparison = (!showTrash && selectedDay == nil)
            ? HistoryComparison(sessions: matching, period: period, now: now, calendar: calendar, customInterval: interval)
            : nil
        let reportBuilder: @MainActor () -> String = {
            HistoryExport.reportText(
                periodTitle: period.localizedTitle(locale: locale),
                interval: interval,
                calendar: calendar,
                locale: locale,
                projectFilterName: activeProjectFilterName,
                searchQuery: query,
                averages: averages,
                projects: projectTotals,
                taskEstimates: taskEstimates
            )
        }
        #if os(macOS)
        return macHistoryOverview(
            today: today,
            week: week,
            monthly: monthly,
            chartUnit: chartUnit,
            calendar: calendar,
            interval: interval,
            filtered: filtered,
            metadata: metadata,
            hasAnyActiveSessions: !active.isEmpty,
            projectChoices: projectChoices,
            projectTotals: projectTotals,
            comparison: comparison,
            averages: averages,
            weekdayBreakdown: weekdayBreakdown,
            hourBreakdown: hourBreakdown,
            taskEstimates: taskEstimates,
            weeklyGoal: weeklyGoal,
            heatmapDays: heatmapDays,
            heatmapReference: heatmapReference,
            onOpenReport: { reportPreviewText = reportBuilder() }
        )
        #else
        return mobileHistoryOverview(
            today: today,
            week: week,
            monthly: monthly,
            chartUnit: chartUnit,
            calendar: calendar,
            interval: interval,
            filtered: filtered,
            metadata: metadata,
            hasAnyActiveSessions: !active.isEmpty,
            projectChoices: projectChoices,
            projectTotals: projectTotals,
            comparison: comparison,
            averages: averages,
            weekdayBreakdown: weekdayBreakdown,
            hourBreakdown: hourBreakdown,
            taskEstimates: taskEstimates,
            weeklyGoal: weeklyGoal,
            heatmapDays: heatmapDays,
            heatmapReference: heatmapReference,
            makeReportText: reportBuilder,
            limit: limit
        )
        #endif
    }

    #if !os(macOS)
    // The session browser deliberately does not build charts, heatmaps or rhythm summaries.
    private func mobileSessions(at now: Date) -> some View {
        let calendar = localCalendar
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let (metadata, deleted) = buildOrganizationLookup()
        let active = activeSessions(excluding: deleted)
        let visible = showTrash ? trashedSessions(including: deleted) : active
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let filtered = HistorySearch.filter(visible, query: searchText).filter { session in
            let project = session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
            return (projectFilter.isEmpty || projectFilter == project)
                && (period == .all || interval.map { session.startedAt >= $0.start && session.startedAt < $0.end } == true)
                && (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: monthly ? .month : .day) } ?? true)
        }
        let limit = max(10, historyDisplayLimit) + additionalMobileSessions
        let days = Dictionary(grouping: filtered.prefix(limit)) { calendar.startOfDay(for: $0.startedAt) }
        return List {
            Section {
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(HistoryProjectSummary.summaries(sessions: visible, metadata: metadata)) { project in
                        Text(project.id == "none" ? String(localized: "Sans projet", bundle: localizedBundle, locale: locale) : project.name)
                            .tag(project.id)
                    }
                }
                if period == .custom {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                }
                if selectedDay != nil {
                    Button("Effacer la sélection") { selectedDay = nil; chartSelection = nil }
                }
                LabeledContent(
                    "Total",
                    value: String(
                        localized: "\(filtered.count) sessions · \(filtered.reduce(0) { $0 + $1.durationMinutes }.formattedDuration(locale: locale))",
                        bundle: localizedBundle,
                        locale: locale
                    )
                )
            }
            if showTrash {
                Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
            }
            if filtered.isEmpty {
                AevoraEmptyState(
                    symbol: showTrash ? "trash" : "clock",
                    title: showTrash ? "Aucune session supprimée" : (active.isEmpty ? "Pas encore de session" : "Aucun résultat"),
                    message: showTrash
                        ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une."
                        : (active.isEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période."),
                    role: .focus
                )
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            ForEach(days.keys.sorted(by: >), id: \.self) { day in
                Section(day.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale))) {
                    ForEach(days[day] ?? []) { session in
                        let projectName = session.sessionID.flatMap { metadata[$0]?.projectName }
                        HStack(alignment: .center, spacing: AevoraSpacing.xs) {
                            Button { editingSession = session } label: {
                                SessionRow(session: session, projectName: projectName)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Corriger le titre ou le projet de cette session")
                            #if os(iOS)
                            .hoverEffect(.highlight)
                            #endif

                            Menu {
                                if showTrash {
                                    Button("Restaurer") { setDeleted(false, session: session) }
                                } else {
                                    Button("Modifier") { editingSession = session }
                                    Button("Déplacer dans la corbeille", role: .destructive) { deletingSession = session }
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                                    .font(.body)
                                    .foregroundStyle(palette.textTertiary)
                                    .frame(minWidth: 44, minHeight: 44)
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel("Actions")
                            .accessibilityIdentifier("history.session.actions.\(session.sessionID?.uuidString ?? "legacy")")
                        }
                        .swipeActions(allowsFullSwipe: false) {
                            if showTrash {
                                Button("Restaurer") { setDeleted(false, session: session) }.tint(palette.progressColor(for: .recovery))
                            } else {
                                Button("Supprimer", role: .destructive) { deletingSession = session }
                            }
                        }
                    }
                }
            }
            if filtered.count > limit {
                Button("Afficher plus") { additionalMobileSessions += max(10, historyDisplayLimit) }
            }
            if !showTrash && !filtered.isEmpty {
                Section {
                    ShareLink(
                        item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                        preview: SharePreview("Historique Aevora")
                    ) {
                        Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private func mobileHistoryOverview(
        today: HistorySummary,
        week: [HistoryDaySummary],
        monthly: Bool,
        chartUnit: Calendar.Component,
        calendar: Calendar,
        interval: DateInterval?,
        filtered: [PomodoroSession],
        metadata: [UUID: SessionOrganization],
        hasAnyActiveSessions: Bool,
        projectChoices: [HistoryProjectSummary],
        projectTotals: [HistoryProjectSummary],
        comparison: HistoryComparison?,
        averages: HistoryAverageSummary,
        weekdayBreakdown: [HistoryWeekdaySummary],
        hourBreakdown: [HistoryHourSummary],
        taskEstimates: [HistoryTaskEstimateSummary],
        weeklyGoal: HistoryWeeklyGoalSummary?,
        heatmapDays: [HistoryHeatmapDay],
        heatmapReference: Date,
        makeReportText: @escaping @MainActor () -> String,
        limit: Int
    ) -> some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasActiveFilters = !query.isEmpty || !projectFilter.isEmpty || selectedDay != nil || period != .all
        let totalFilteredMinutes = filtered.reduce(0) { $0 + $1.durationMinutes }

        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                if showTrash {
                    AevoraCardSurface(cornerRadius: AevoraRadius.compact, padding: AevoraSpacing.sm, secondary: true) {
                        HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                            Image(systemName: "info.circle")
                                .font(.caption)
                                .foregroundStyle(palette.statusText(for: .attention))
                                .padding(.top, 2)
                                .accessibilityHidden(true)
                            Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                                .font(.footnote)
                                .foregroundStyle(palette.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                if !showTrash {
                    mobileTodayAndGoalsCard(today: today, weeklyGoal: weeklyGoal)
                }

                mobileFilterStrip(
                    projectChoices: projectChoices,
                    interval: interval,
                    calendar: calendar,
                    filteredCount: filtered.count,
                    totalMinutes: totalFilteredMinutes,
                    hasActiveFilters: hasActiveFilters
                )

                if filtered.isEmpty {
                    let isCompletelyEmpty = !hasAnyActiveSessions && !showTrash
                    AevoraEmptyState(
                        symbol: showTrash ? "trash" : "clock",
                        title: showTrash ? "Aucune session supprimée" : (isCompletelyEmpty ? "Pas encore de session" : "Aucun résultat"),
                        message: showTrash
                            ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une."
                            : (isCompletelyEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période."),
                        role: .focus,
                        actionTitle: isCompletelyEmpty ? (onStartFocus != nil ? "Préparer une concentration" : nil) : "Effacer les filtres",
                        action: isCompletelyEmpty ? onStartFocus : {
                            searchText = ""
                            projectFilter = ""
                            selectedDay = nil
                            chartSelection = nil
                            period = .all
                        }
                    )
                } else if !showTrash {
                    if hasWideMobileOverview && !dynamicTypeSize.isAccessibilitySize {
                        HStack(alignment: .top, spacing: AevoraSpacing.md) {
                            mobilePeriodChartCard(
                                week: week,
                                monthly: monthly,
                                chartUnit: chartUnit,
                                calendar: calendar,
                                interval: interval
                            )
                            .frame(maxWidth: .infinity)

                            mobileComparisonAndAveragesCard(comparison: comparison, averages: averages)
                                .frame(maxWidth: .infinity)
                        }
                    } else {
                        mobilePeriodChartCard(
                            week: week,
                            monthly: monthly,
                            chartUnit: chartUnit,
                            calendar: calendar,
                            interval: interval
                        )
                        .frame(maxWidth: .infinity)
                    }

                    if !heatmapDays.isEmpty || averages.sessionCount > 0 {
                        mobileInsightsLinksSection(
                            averages: averages,
                            weekdayBreakdown: weekdayBreakdown,
                            hourBreakdown: hourBreakdown,
                            heatmapDays: heatmapDays,
                            heatmapReference: heatmapReference,
                            calendar: calendar
                        )
                    }

                    if hasWideMobileOverview && !dynamicTypeSize.isAccessibilitySize && !projectTotals.isEmpty && !taskEstimates.isEmpty {
                        HStack(alignment: .top, spacing: AevoraSpacing.md) {
                            mobileProjectBreakdownCard(projectTotals: projectTotals, totalSessions: filtered.count)
                                .frame(maxWidth: .infinity)
                            mobileTaskEstimatesCard(taskEstimates)
                                .frame(maxWidth: .infinity)
                        }
                    } else {
                        if !projectTotals.isEmpty {
                            mobileProjectBreakdownCard(projectTotals: projectTotals, totalSessions: filtered.count)
                        }

                        if !taskEstimates.isEmpty {
                            mobileTaskEstimatesCard(taskEstimates)
                        }
                    }

                    mobileExportsCard(filtered: filtered, metadata: metadata, makeReportText: makeReportText, limit: limit)
                }
            }
            .frame(maxWidth: 960)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
            .padding(.top, AevoraSpacing.xs)
            .padding(.bottom, AevoraSpacing.xl)
        }
        .background(palette.canvas)
        .scrollDismissesKeyboard(.interactively)
        .onGeometryChange(for: Bool.self) { $0.size.width >= 900 } action: { hasWideMobileOverview = $0 }
        .onChange(of: customStart) { _, _ in selectedDay = nil; chartSelection = nil }
        .onChange(of: customEnd) { _, _ in selectedDay = nil; chartSelection = nil }
    }

    @ViewBuilder
    private func mobileTodayAndGoalsCard(
        today: HistorySummary,
        weeklyGoal: HistoryWeeklyGoalSummary?
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let dailyProgress = dailyGoalMinutes > 0
            ? min(1.0, Double(today.minutes) / Double(dailyGoalMinutes))
            : 0
        let dailyPercent = dailyGoalMinutes > 0
            ? Int(((Double(today.minutes) / Double(dailyGoalMinutes)) * 100).rounded())
            : 0

        let cardHeaderLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: AevoraSpacing.sm))
        let countLineLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xxs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs))

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                cardHeaderLayout {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                        AevoraSectionHeader(title: "Aujourd’hui")
                        countLineLayout {
                            Text(today.minutes.formattedDurationKey)
                                .font(.title.weight(.bold).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                            Text(verbatim: "· \(String(localized: "\(today.count) sessions", bundle: localizedBundle, locale: locale))")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }
                        if dailyGoalMinutes > 0 {
                            Text("Objectif quotidien : \(today.minutes) / \(dailyGoalMinutes) min")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                        }
                    }

                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer(minLength: AevoraSpacing.xs)
                    }

                    if dailyGoalMinutes > 0 {
                        ZStack {
                            Circle()
                                .stroke(palette.progressTrack(for: .focus), lineWidth: 5)
                            Circle()
                                .trim(from: 0, to: dailyProgress)
                                .stroke(
                                    palette.progressColor(for: dailyProgress >= 1 ? .recovery : .focus),
                                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                            Text(verbatim: "\(dailyPercent)%")
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                        }
                        .frame(width: 52, height: 52)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Objectif quotidien")
                        .accessibilityValue(
                            String(localized: "\(today.minutes) minutes sur \(dailyGoalMinutes)", bundle: localizedBundle, locale: locale)
                        )
                    } else {
                        Image(systemName: "timer")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(palette.statusText(for: .focus))
                            .frame(width: 44, height: 44)
                            .background(palette.badgeFill(for: .focus), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                            .accessibilityHidden(true)
                    }
                }

                if let weeklyGoal {
                    Divider()
                        .overlay(palette.borderSubtle)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Objectif hebdomadaire")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: AevoraSpacing.xs)
                            HStack(spacing: 4) {
                                Text(weeklyGoal.recordedMinutes.formattedDurationKey)
                                Text(verbatim: "/")
                                Text(weeklyGoal.weeklyGoalMinutes.formattedDurationKey)
                            }
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                        }
                        AevoraProgressTrack(
                            progress: weeklyGoal.progress,
                            role: weeklyGoal.progress >= 1 ? .recovery : .focus,
                            height: 5
                        )
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Objectif hebdomadaire")
                        .accessibilityValue(
                            String(localized: "\(weeklyGoal.recordedMinutes) minutes sur \(weeklyGoal.weeklyGoalMinutes)", bundle: localizedBundle, locale: locale)
                        )

                        HStack(spacing: AevoraSpacing.xs) {
                            Text("Jours actifs cette semaine : \(weeklyGoal.activeDays)")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                            if weeklyGoal.isTodayRestDay {
                                Spacer(minLength: AevoraSpacing.xxs)
                                AevoraStatusPill(
                                    title: "Jour de repos",
                                    systemImage: "leaf",
                                    role: .recovery
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func mobileFilterStrip(
        projectChoices: [HistoryProjectSummary],
        interval: DateInterval?,
        calendar: Calendar,
        filteredCount: Int,
        totalMinutes: Int,
        hasActiveFilters: Bool
    ) -> some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            if isAX {
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                .pickerStyle(.menu)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(HistoryPeriod.allCases) { item in
                            let isSelected = period == item
                            Button {
                                period = item
                                selectedDay = nil
                                chartSelection = nil
                            } label: {
                                Text(item.titleKey)
                                    .font(.caption.weight(isSelected ? .semibold : .medium))
                                    .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textSecondary)
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                                    .background(
                                        isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfacePrimary,
                                        in: Capsule()
                                    )
                                    .overlay {
                                        if !isSelected {
                                            Capsule().strokeBorder(palette.borderSubtle, lineWidth: 0.75)
                                        }
                                    }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            let projectMenu = Menu {
                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(projectChoices) { project in
                        Group {
                            if project.id == "none" {
                                Text("Sans projet")
                            } else {
                                Text(verbatim: project.name)
                            }
                        }
                        .tag(project.id)
                    }
                }
            } label: {
                let selectedProject = projectChoices.first { $0.id == projectFilter }
                Label {
                    if let selectedProject {
                        if selectedProject.id == "none" {
                            Text("Sans projet")
                        } else {
                            Text(verbatim: selectedProject.name)
                        }
                    } else {
                        Text("Tous les projets")
                    }
                } icon: {
                    Image(systemName: "folder")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 11)
                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                .background(palette.surfacePrimary, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(palette.borderSubtle, lineWidth: 0.75)
                }
            }

            let totalBadge = HStack(spacing: 4) {
                Text("\(filteredCount) sessions")
                Text(verbatim: "·")
                Text(totalMinutes.formattedDurationKey)
            }
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(palette.textSecondary)

            if isAX {
                VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                    projectMenu
                    totalBadge
                    if hasActiveFilters {
                        Button("Effacer les filtres") {
                            searchText = ""
                            projectFilter = ""
                            selectedDay = nil
                            chartSelection = nil
                            period = .all
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.interactiveLinkText)
                        .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                        .contentShape(Rectangle())
                    }
                }
            } else {
                HStack(spacing: AevoraSpacing.xs) {
                    projectMenu
                    Spacer(minLength: AevoraSpacing.xs)
                    if hasActiveFilters {
                        Button("Effacer les filtres") {
                            searchText = ""
                            projectFilter = ""
                            selectedDay = nil
                            chartSelection = nil
                            period = .all
                        }
                        .font(.caption.weight(.medium))
                        .buttonStyle(.plain)
                        .foregroundStyle(palette.interactiveLinkText)
                        .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                        .contentShape(Rectangle())
                    }
                    totalBadge
                }
            }

            if period == .custom {
                AevoraCardSurface(cornerRadius: AevoraRadius.compact, padding: AevoraSpacing.sm, secondary: true) {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                        DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                    }
                    .font(.subheadline)
                }
            }

            if let interval {
                Text("Du \(interval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) au \(interval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) · \(calendar.timeZone.identifier)")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Fuseau horaire : \(calendar.timeZone.identifier)")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
            }
        }
    }

    @ViewBuilder
    private func mobilePeriodChartCard(
        week: [HistoryDaySummary],
        monthly: Bool,
        chartUnit: Calendar.Component,
        calendar: Calendar,
        interval: DateInterval?
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let totalMinutes = week.reduce(0) { $0 + $1.minutes }
        let peakMinutes = week.map(\.minutes).max() ?? 0
        let showGoalRule = !monthly && dailyGoalMinutes > 0 && week.count <= 31
        let yMax = max(30, Int(Double(max(peakMinutes, showGoalRule ? dailyGoalMinutes : 0)) * 1.22))
        let showAnnotations = week.count <= 14 && !dynamicTypeSize.isAccessibilitySize
        let accentColor = palette.progressColor(for: .focus)

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                let headerText = VStack(alignment: .leading, spacing: 2) {
                    Text(period != .all && period != .today ? period.titleKey : LocalizedStringKey("Les 7 derniers jours"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text(totalMinutes.formattedDurationKey)
                        .font(.title2.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                    if monthly {
                        Text("Minutes par mois ; les mois aux bornes sont limités aux dates choisies.")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    } else if let interval {
                        Text("\(interval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) – \(interval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)))")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                }

                let dayMenu = Menu {
                    Button("Toute la période") { selectedDay = nil; chartSelection = nil }
                    ForEach(week) { day in
                        Button {
                            selectedDay = day.date
                        } label: {
                            HStack(spacing: 4) {
                                Text(day.date.formatted((monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale)))
                                Text(verbatim: "·")
                                Text(day.minutes.formattedDurationKey)
                            }
                        }
                    }
                } label: {
                    let buttonLabel = selectedDay.map {
                        $0.formatted((monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale))
                    } ?? (monthly
                        ? String(localized: "Choisir un mois", bundle: localizedBundle, locale: locale)
                        : String(localized: "Choisir une journée", bundle: localizedBundle, locale: locale))
                    Label {
                        Text(verbatim: buttonLabel)
                    } icon: {
                        Image(systemName: "calendar")
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(selectedDay != nil ? palette.statusText(for: .focus) : palette.textSecondary)
                    .padding(.horizontal, 11)
                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                    .background(
                        selectedDay != nil ? palette.badgeFill(for: .focus) : palette.surfaceSecondary,
                        in: Capsule()
                    )
                }

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        headerText
                        dayMenu
                    }
                } else {
                    HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                        headerText
                        Spacer(minLength: AevoraSpacing.xs)
                        dayMenu
                    }
                }

                Chart {
                    ForEach(week) { day in
                        let isSelected = selectedDay.map { calendar.isDate($0, equalTo: day.date, toGranularity: chartUnit) } ?? false
                        BarMark(
                            x: .value(monthly ? "Mois" : "Jour", day.date, unit: chartUnit, calendar: calendar),
                            y: .value("Minutes", day.minutes),
                            width: week.count <= 14 ? .ratio(0.60) : .automatic
                        )
                        .foregroundStyle(selectedDay == nil || isSelected ? accentColor : accentColor.opacity(0.28))
                        .cornerRadius(4)
                        .annotation(position: .top, spacing: 4) {
                            if showAnnotations && day.minutes > 0 {
                                Text(verbatim: "\(day.minutes)")
                                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textTertiary)
                            }
                        }
                        .accessibilityLabel(monthly ? day.date.formatted(.dateTime.month(.wide).year().locale(locale)) : day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                        .accessibilityValue(String(localized: "\(day.minutes) minutes", bundle: localizedBundle, locale: locale))
                    }

                    if showGoalRule {
                        RuleMark(y: .value("Objectif quotidien", dailyGoalMinutes))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(palette.progressColor(for: .recovery).opacity(0.75))
                    }
                }
                .frame(height: 168)
                .chartPlotStyle { plot in
                    plot.background(
                        palette.surfaceSecondary.opacity(0.28),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                }
                .chartYScale(domain: 0...yMax)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
                            .foregroundStyle(palette.border)
                        AxisValueLabel {
                            if let v = value.as(Int.self) {
                                Text(verbatim: "\(v)m")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 7)) { _ in
                        AxisValueLabel(
                            format: (monthly
                                ? Date.FormatStyle.dateTime.month(.abbreviated).year()
                                : (period == .month || period == .custom
                                    ? Date.FormatStyle.dateTime.day().month()
                                    : Date.FormatStyle.dateTime.weekday(.abbreviated))
                            ).locale(locale)
                        )
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    }
                }
                .chartXSelection(value: $chartSelection)
                .accessibilityIdentifier("history.activityChart")
                #if os(macOS)
                // Hovering while scrolling must never change the selected date.
                .chartGesture { proxy in
                    SpatialTapGesture().onEnded { value in
                        proxy.selectXValue(at: value.location.x)
                    }
                }
                #endif
                .onChange(of: chartSelection) { _, date in
                    guard let date,
                          week.contains(where: { calendar.isDate($0.date, equalTo: date, toGranularity: chartUnit) }) else { return }
                    selectedDay = calendar.dateInterval(of: chartUnit, for: date)?.start
                }

                if showGoalRule || selectedDay != nil {
                    HStack(spacing: AevoraSpacing.sm) {
                        if showGoalRule {
                            HStack(spacing: 5) {
                                Capsule()
                                    .fill(palette.progressColor(for: .recovery))
                                    .frame(width: 14, height: 2)
                                Text("Objectif quotidien : \(dailyGoalMinutes) min")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                        Spacer(minLength: 4)
                        if selectedDay != nil {
                            Button("Effacer la sélection") {
                                selectedDay = nil
                                chartSelection = nil
                            }
                            .font(.caption.weight(.medium))
                            .buttonStyle(.plain)
                            .foregroundStyle(palette.interactiveLinkText)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func mobileComparisonAndAveragesCard(
        comparison: HistoryComparison?,
        averages: HistoryAverageSummary
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                if let comparison {
                    HStack(alignment: .center, spacing: AevoraSpacing.xs) {
                        AevoraSectionHeader(title: "Comparaison")
                        Spacer(minLength: AevoraSpacing.xs)
                        mobileComparisonBadge(
                            current: comparison.current.minutes,
                            previous: comparison.previous.minutes
                        )
                    }

                    let currentBlock = VStack(alignment: .leading, spacing: 2) {
                        Text("Période actuelle")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                        HStack(spacing: 4) {
                            Text("\(comparison.current.count) sessions")
                            Text(verbatim: "·")
                            Text(comparison.current.minutes.formattedDurationKey)
                        }
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                    }

                    let previousBlock = VStack(alignment: .leading, spacing: 2) {
                        Text("Période précédente")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                        HStack(spacing: 4) {
                            Text("\(comparison.previous.count) sessions")
                            Text(verbatim: "·")
                            Text(comparison.previous.minutes.formattedDurationKey)
                        }
                        .font(.subheadline.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                    }

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                            currentBlock
                            previousBlock
                        }
                    } else {
                        HStack(alignment: .top, spacing: AevoraSpacing.md) {
                            currentBlock.frame(maxWidth: .infinity, alignment: .leading)
                            previousBlock.frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }

                    Text("Référence : \(comparison.previousInterval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) – \(comparison.previousInterval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))). Mêmes filtres tâche et projet. Durée attribuée au jour de départ, même après minuit.")
                        .font(.caption2)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)

                    Divider()
                        .overlay(palette.borderSubtle)
                } else {
                    AevoraSectionHeader(title: "Rythmes et moyennes")
                }

                let columns = dynamicTypeSize.isAccessibilitySize
                    ? [GridItem(.flexible(), alignment: .leading)]
                    : [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
                LazyVGrid(columns: columns, alignment: .leading, spacing: AevoraSpacing.sm) {
                    mobileMetricTile(label: "Durée moyenne") {
                        if let avg = averages.averageSessionMinutes {
                            Text(verbatim: Int(avg.rounded()).formattedDuration(locale: locale))
                        } else {
                            Text(verbatim: "—")
                        }
                    }
                    mobileMetricTile(label: "Jours actifs") {
                        if let periodDays = averages.periodDayCount {
                            Text(verbatim: String(localized: "\(averages.activeDayCount) sur \(periodDays)", bundle: localizedBundle, locale: locale))
                        } else {
                            Text(verbatim: "\(averages.activeDayCount)")
                        }
                    }
                    mobileMetricTile(label: "Moyenne par jour actif") {
                        if let avg = averages.averageActiveDayMinutes {
                            Text(verbatim: Int(avg.rounded()).formattedDuration(locale: locale))
                        } else {
                            Text(verbatim: "—")
                        }
                    }
                    if let averagePeriodDay = averages.averagePeriodDayMinutes,
                       let periodDays = averages.periodDayCount, periodDays > 1 {
                        mobileMetricTile(label: "Moyenne par jour sur la période") {
                            Text(verbatim: Int(averagePeriodDay.rounded()).formattedDuration(locale: locale))
                        }
                    }
                }

                Text("Moyennes calculées sur les sessions affichées ; les jours sans session sont inclus dans la moyenne de période. Répartition fondée sur l’heure locale de départ, sans découpage historique.")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private func mobileComparisonBadge(current: Int, previous: Int) -> some View {
        let delta = current - previous
        let role: AevoraSemanticRole = delta > 0 ? .recovery : delta < 0 ? .attention : .neutral
        let symbol = delta > 0 ? "arrow.up.right" : delta < 0 ? "arrow.down.right" : "equal"
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        HStack(spacing: 4) {
            Image(systemName: symbol)
            if delta > 0 {
                Text(verbatim: "+\(delta.formattedDuration(locale: locale))")
            } else if delta < 0 {
                Text(verbatim: "−\(abs(delta).formattedDuration(locale: locale))")
            } else {
                Text(verbatim: String(localized: "Égal", bundle: localizedBundle, locale: locale))
            }
        }
        .font(.caption.weight(.semibold).monospacedDigit())
        .foregroundStyle(palette.badgeText(for: role))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(palette.badgeFill(for: role), in: Capsule())
        .overlay {
            Capsule().strokeBorder(palette.badgeBorder(for: role), lineWidth: 0.7)
        }
    }

    private func mobileMetricTile<Value: View>(label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(palette.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            value()
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func mobileInsightsLinksSection(
        averages: HistoryAverageSummary,
        weekdayBreakdown: [HistoryWeekdaySummary],
        hourBreakdown: [HistoryHourSummary],
        heatmapDays: [HistoryHeatmapDay],
        heatmapReference: Date,
        calendar: Calendar
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        VStack(spacing: AevoraSpacing.xs) {
            if !heatmapDays.isEmpty {
                let activeDays = heatmapDays.filter { $0.minutes > 0 }.count
                let totalMinutes = heatmapDays.reduce(0) { $0 + $1.minutes }
                let yearLabel = heatmapReference.formatted(Date.FormatStyle().year().locale(locale))

                NavigationLink {
                    ScrollViewReader { pageScrollProxy in
                        ScrollView {
                            heatmapSection(
                                days: heatmapDays,
                                calendar: calendar,
                                referenceDate: heatmapReference,
                                onQuarterSelected: {
                                    pageScrollProxy.scrollTo("history.annual.calendar", anchor: .top)
                                }
                            )
                            .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                            .padding(.vertical, AevoraSpacing.md)
                        }
                        .background(palette.canvas)
                    }
                    .navigationTitle("Historique")
                } label: {
                    mobileNavigationRow(
                        symbol: "calendar",
                        title: String(localized: "Activité annuelle · \(yearLabel)", bundle: localizedBundle, locale: locale),
                        subtitle: String(localized: "\(activeDays) jours actifs · \(totalMinutes.formattedDuration(locale: locale))", bundle: localizedBundle, locale: locale)
                    )
                }
                .buttonStyle(.plain)
            }

            if averages.sessionCount > 0 {
                NavigationLink {
                    ScrollView {
                        rhythmsSection(averages: averages, weekdays: weekdayBreakdown, hours: hourBreakdown)
                            .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                            .padding(.vertical, AevoraSpacing.md)
                    }
                    .background(palette.canvas)
                    .navigationTitle("Rythmes et moyennes")
                } label: {
                    mobileNavigationRow(
                        symbol: "chart.bar",
                        title: String(localized: "Rythmes et moyennes", bundle: localizedBundle, locale: locale),
                        subtitle: "\(String(localized: "Par jour de la semaine", bundle: localizedBundle, locale: locale)) · \(String(localized: "Par heure de départ", bundle: localizedBundle, locale: locale))"
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func mobileNavigationRow(symbol: String, title: String, subtitle: String) -> some View {
        HStack(spacing: AevoraSpacing.sm) {
            Image(systemName: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.statusText(for: .focus))
                .frame(width: 36, height: 36)
                .background(palette.badgeFill(for: .focus), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(verbatim: subtitle)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: AevoraSpacing.xs)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, AevoraSpacing.md)
        .padding(.vertical, 12)
        .frame(minHeight: 58, alignment: .leading)
        .background(
            (palette.reduceTransparency || palette.increasedContrast) ? palette.surfaceSecondary : palette.surfaceSecondary.opacity(0.72),
            in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous)
                .strokeBorder(palette.borderSubtle, lineWidth: 0.75)
        }
    }

    @ViewBuilder
    private func mobileProjectBreakdownCard(
        projectTotals: [HistoryProjectSummary],
        totalSessions: Int
    ) -> some View {
        let maxMinutes = max(1, projectTotals.map(\.minutes).max() ?? 1)
        let headerLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xxs))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                headerLayout {
                    Text("Répartition par projet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer(minLength: AevoraSpacing.xs)
                    }
                    Text("\(totalSessions) sessions")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.textTertiary)
                }

                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    ForEach(projectTotals) { project in
                        let progress = Double(project.minutes) / Double(maxMinutes)
                        VStack(alignment: .leading, spacing: 5) {
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                                    Group {
                                        if project.id == "none" {
                                            Text("Sans projet")
                                        } else {
                                            Text(verbatim: project.name)
                                        }
                                    }
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                    .lineLimit(1)

                                    Spacer(minLength: AevoraSpacing.xs)

                                    HStack(spacing: 4) {
                                        Text("\(project.count) sessions")
                                        Text(verbatim: "·")
                                        Text(project.minutes.formattedDurationKey)
                                    }
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Group {
                                        if project.id == "none" {
                                            Text("Sans projet")
                                        } else {
                                            Text(verbatim: project.name)
                                        }
                                    }
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                    HStack(spacing: 4) {
                                        Text("\(project.count) sessions")
                                        Text(verbatim: "·")
                                        Text(project.minutes.formattedDurationKey)
                                    }
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                                }
                            }
                            AevoraProgressTrack(progress: progress, role: .focus, height: 5)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func mobileTaskEstimatesCard(_ items: [HistoryTaskEstimateSummary]) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                Text("Estimations et réalisé")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)

                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            ViewThatFits(in: .horizontal) {
                                HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(verbatim: item.title)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(palette.textPrimary)
                                            .lineLimit(2)
                                        if !item.projectName.isEmpty {
                                            Text(verbatim: item.projectName)
                                                .font(.caption2)
                                                .foregroundStyle(palette.textTertiary)
                                        }
                                    }
                                    Spacer(minLength: AevoraSpacing.xs)
                                    VStack(alignment: .trailing, spacing: 2) {
                                        if let estimated = item.estimatedSessions {
                                            Text("\(item.completedSessions) / \(estimated) sessions")
                                                .font(.caption.weight(.semibold).monospacedDigit())
                                                .foregroundStyle(palette.textPrimary)
                                        } else {
                                            Text("\(item.completedSessions) sessions · Sans estimation")
                                                .font(.caption.monospacedDigit())
                                                .foregroundStyle(palette.textSecondary)
                                        }
                                        Text(item.recordedMinutes.formattedDurationKey)
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(palette.textTertiary)
                                    }
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(verbatim: item.title)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(palette.textPrimary)
                                    if !item.projectName.isEmpty {
                                        Text(verbatim: item.projectName)
                                            .font(.caption2)
                                            .foregroundStyle(palette.textTertiary)
                                    }
                                    if let estimated = item.estimatedSessions {
                                        Text("\(item.completedSessions) / \(estimated) sessions")
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textPrimary)
                                    } else {
                                        Text("\(item.completedSessions) sessions · Sans estimation")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Text(item.recordedMinutes.formattedDurationKey)
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }

                            if let estimated = item.estimatedSessions, estimated > 0 {
                                AevoraProgressTrack(
                                    progress: Double(item.completedSessions) / Double(estimated),
                                    role: item.completedSessions >= estimated ? .recovery : .focus,
                                    height: 4
                                )
                                .accessibilityLabel(item.title)
                                .accessibilityValue(
                                    String(localized: "\(item.completedSessions) / \(estimated) sessions", bundle: localizedBundle, locale: locale)
                                )
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }

                Text("Estimations exprimées en nombre de sessions, sans conversion en temps mesuré. Les durées conservées sont arrondies à la minute supérieure.")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private func mobileExportsCard(
        filtered: [PomodoroSession],
        metadata: [UUID: SessionOrganization],
        makeReportText: @escaping @MainActor () -> String,
        limit: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            VStack(spacing: AevoraSpacing.xs) {
                if dynamicTypeSize.isAccessibilitySize {
                    Button {
                        reportPreviewText = makeReportText()
                    } label: {
                        Label("Consulter le bilan", systemImage: "doc.text")
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))

                    ShareLink(
                        item: HistoryReportDocument(makeReport: makeReportText),
                        preview: SharePreview("Bilan Aevora")
                    ) {
                        Label("Partager le bilan", systemImage: "square.and.arrow.up.on.square")
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                } else {
                    HStack(spacing: AevoraSpacing.xs) {
                        Button {
                            reportPreviewText = makeReportText()
                        } label: {
                            Label("Consulter le bilan", systemImage: "doc.text")
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))

                        ShareLink(
                            item: HistoryReportDocument(makeReport: makeReportText),
                            preview: SharePreview("Bilan Aevora")
                        ) {
                            Label("Partager le bilan", systemImage: "square.and.arrow.up.on.square")
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                    }
                }

                ShareLink(
                    item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                    preview: SharePreview("Historique Aevora")
                ) {
                    Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true))
            }

            if filtered.count > limit {
                Text("Les \(limit) sessions les plus récentes sont affichées. Les totaux et l’export incluent tous les résultats.")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    #endif

    #if os(macOS)
    @ViewBuilder
    private func macHistoryOverview(
        today: HistorySummary,
        week: [HistoryDaySummary],
        monthly: Bool,
        chartUnit: Calendar.Component,
        calendar: Calendar,
        interval: DateInterval?,
        filtered: [PomodoroSession],
        metadata: [UUID: SessionOrganization],
        hasAnyActiveSessions: Bool,
        projectChoices: [HistoryProjectSummary],
        projectTotals: [HistoryProjectSummary],
        comparison: HistoryComparison?,
        averages: HistoryAverageSummary,
        weekdayBreakdown: [HistoryWeekdaySummary],
        hourBreakdown: [HistoryHourSummary],
        taskEstimates: [HistoryTaskEstimateSummary],
        weeklyGoal: HistoryWeeklyGoalSummary?,
        heatmapDays: [HistoryHeatmapDay],
        heatmapReference: Date,
        onOpenReport: @escaping () -> Void
    ) -> some View {
        let totalFilteredMinutes = filtered.reduce(0) { $0 + $1.durationMinutes }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasActiveFilters = !query.isEmpty || !projectFilter.isEmpty || selectedDay != nil || period != .all
        GeometryReader { proxy in
            let width = proxy.size.width
            let twoColumnCards = width >= 760
            let splitChartAndProjects = width >= 800
            let splitHeatmapAndEstimates = width >= 820

            VStack(spacing: 0) {
                macOverviewFilterBar(
                    projectChoices: projectChoices,
                    interval: interval,
                    calendar: calendar,
                    filteredCount: filtered.count,
                    totalMinutes: totalFilteredMinutes,
                    filtered: filtered,
                    metadata: metadata,
                    hasActiveFilters: hasActiveFilters,
                    onOpenReport: onOpenReport
                )
                Divider()
                    .overlay(palette.borderSubtle)

                ScrollView {
                    VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                        if twoColumnCards {
                            HStack(alignment: .top, spacing: AevoraSpacing.sm) {
                                macTodayAndGoalsCard(today: today, weeklyGoal: weeklyGoal)
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                                macComparisonAndAveragesCard(comparison: comparison, averages: averages)
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                        } else {
                            macTodayAndGoalsCard(today: today, weeklyGoal: weeklyGoal)
                            macComparisonAndAveragesCard(comparison: comparison, averages: averages)
                        }

                        // Keep date navigation available when the selected day has no sessions.
                        if filtered.isEmpty && selectedDay == nil {
                            macHistoryEmptyState(hasAnyActiveSessions: hasAnyActiveSessions)
                        } else {
                            if splitChartAndProjects && !projectTotals.isEmpty {
                                HStack(alignment: .top, spacing: AevoraSpacing.sm) {
                                    macPeriodChartCard(
                                        week: week,
                                        monthly: monthly,
                                        chartUnit: chartUnit,
                                        calendar: calendar,
                                        interval: interval
                                    )
                                    .frame(maxWidth: .infinity, alignment: .topLeading)

                                    macProjectBreakdownCard(
                                        projectTotals: projectTotals,
                                        totalSessions: filtered.count
                                    )
                                    .frame(width: min(312, max(250, width * 0.30)), alignment: .topLeading)
                                }
                            } else {
                                macPeriodChartCard(
                                    week: week,
                                    monthly: monthly,
                                    chartUnit: chartUnit,
                                    calendar: calendar,
                                    interval: interval
                                )
                                if !projectTotals.isEmpty {
                                    macProjectBreakdownCard(
                                        projectTotals: projectTotals,
                                        totalSessions: filtered.count
                                    )
                                }
                            }

                            macRhythmsCard(
                                weekdays: weekdayBreakdown,
                                hours: hourBreakdown,
                                sideBySide: twoColumnCards
                            )

                            if !heatmapDays.isEmpty && !taskEstimates.isEmpty && splitHeatmapAndEstimates {
                                HStack(alignment: .top, spacing: AevoraSpacing.sm) {
                                    HistoryHeatmapCard(
                                        days: heatmapDays,
                                        calendar: calendar,
                                        referenceDate: heatmapReference,
                                        yearOffset: $heatmapYearOffset
                                    )
                                    .frame(maxWidth: .infinity, alignment: .topLeading)

                                    macTaskEstimatesCard(taskEstimates)
                                        .frame(width: min(332, max(270, width * 0.32)), alignment: .topLeading)
                                }
                            } else {
                                if !heatmapDays.isEmpty {
                                    HistoryHeatmapCard(
                                        days: heatmapDays,
                                        calendar: calendar,
                                        referenceDate: heatmapReference,
                                        yearOffset: $heatmapYearOffset
                                    )
                                }
                                if !taskEstimates.isEmpty {
                                    macTaskEstimatesCard(taskEstimates)
                                }
                            }
                        }
                    }
                    .padding(AevoraPlatformMetrics.contentHorizontalMargin)
                    .frame(maxWidth: 1260, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("history.overviewScroll")
            }
            .background(palette.macWindowCanvas)
            .onChange(of: customStart) { _, _ in selectedDay = nil; chartSelection = nil }
            .onChange(of: customEnd) { _, _ in selectedDay = nil; chartSelection = nil }
        }
    }

    @ViewBuilder
    private func macOverviewFilterBar(
        projectChoices: [HistoryProjectSummary],
        interval: DateInterval?,
        calendar: Calendar,
        filteredCount: Int,
        totalMinutes: Int,
        filtered: [PomodoroSession],
        metadata: [UUID: SessionOrganization],
        hasActiveFilters: Bool,
        onOpenReport: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: AevoraSpacing.sm) {
                    macPeriodPills
                    Spacer(minLength: AevoraSpacing.xs)
                    macFilterControlsRow(
                        projectChoices: projectChoices,
                        filtered: filtered,
                        metadata: metadata,
                        onOpenReport: onOpenReport
                    )
                }
                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        macPeriodPills
                    }
                    HStack(spacing: AevoraSpacing.xs) {
                        macFilterControlsRow(
                            projectChoices: projectChoices,
                            filtered: filtered,
                            metadata: metadata,
                            onOpenReport: onOpenReport
                        )
                        Spacer(minLength: 0)
                    }
                }
            }

            if period == .custom {
                HStack(spacing: AevoraSpacing.md) {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                    Spacer(minLength: 0)
                }
                .font(.caption)
            }

            HStack(spacing: AevoraSpacing.sm) {
                if let interval {
                    Text("Du \(interval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) au \(interval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) · \(calendar.timeZone.identifier)")
                        .font(.caption)
                        .foregroundStyle(palette.textTertiary)
                        .lineLimit(1)
                } else {
                    Text("Fuseau horaire : \(calendar.timeZone.identifier)")
                        .font(.caption)
                        .foregroundStyle(palette.textTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: AevoraSpacing.xs)

                if let selectedDay {
                    Button {
                        self.selectedDay = nil
                        chartSelection = nil
                    } label: {
                        Label(selectedDay.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)), systemImage: "xmark.circle.fill")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.statusText(for: .focus))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(palette.badgeFill(for: .focus), in: Capsule())
                    .accessibilityIdentifier("history.selectedDay")
                }

                if hasActiveFilters {
                    Button("Effacer les filtres") {
                        searchText = ""
                        projectFilter = ""
                        selectedDay = nil
                        chartSelection = nil
                        period = .all
                    }
                    .font(.caption.weight(.medium))
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.interactiveLinkText)
                }

                HStack(spacing: 4) {
                    Text("\(filteredCount) sessions")
                    Text(verbatim: "·")
                    Text(totalMinutes.formattedDurationKey)
                }
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textSecondary)
            }
        }
        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
        .padding(.vertical, AevoraSpacing.sm)
        .background(palette.surfacePrimary.opacity(0.92))
    }

    private var macPeriodPills: some View {
        HStack(spacing: 4) {
            ForEach(HistoryPeriod.allCases) { item in
                let isSelected = period == item
                Button {
                    period = item
                    selectedDay = nil
                    chartSelection = nil
                } label: {
                    Text(item.titleKey)
                        .font(.caption.weight(isSelected ? .semibold : .medium))
                        .foregroundStyle(isSelected ? palette.interactivePrimaryLabel : palette.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            isSelected ? palette.interactivePrimaryFill(for: .focus) : palette.surfaceSecondary,
                            in: Capsule()
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func macFilterControlsRow(
        projectChoices: [HistoryProjectSummary],
        filtered: [PomodoroSession],
        metadata: [UUID: SessionOrganization],
        onOpenReport: @escaping () -> Void
    ) -> some View {
        HStack(spacing: AevoraSpacing.xs) {
            Menu {
                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(projectChoices) { project in
                        Group {
                            if project.id == "none" {
                                Text("Sans projet")
                            } else {
                                Text(verbatim: project.name)
                            }
                        }
                        .tag(project.id)
                    }
                }
            } label: {
                let selectedProject = projectChoices.first { $0.id == projectFilter }
                Label {
                    if let selectedProject {
                        if selectedProject.id == "none" {
                            Text("Sans projet")
                        } else {
                            Text(verbatim: selectedProject.name)
                        }
                    } else {
                        Text("Tous les projets")
                    }
                } icon: {
                    Image(systemName: "folder")
                }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.surfaceSecondary, in: Capsule())
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Button {
                onOpenReport()
            } label: {
                Label("Consulter le bilan", systemImage: "doc.text")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.surfaceSecondary, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(filtered.isEmpty)

            ShareLink(
                item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                preview: SharePreview("Historique Aevora")
            ) {
                Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .focus))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(palette.badgeFill(for: .focus), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(filtered.isEmpty)
        }
    }

    @ViewBuilder
    private func macTodayAndGoalsCard(
        today: HistorySummary,
        weeklyGoal: HistoryWeeklyGoalSummary?
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let dailyProgress = dailyGoalMinutes > 0
            ? min(1.0, Double(today.minutes) / Double(dailyGoalMinutes))
            : 0
        let dailyPercent = dailyGoalMinutes > 0
            ? Int(((Double(today.minutes) / Double(dailyGoalMinutes)) * 100).rounded())
            : 0
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(alignment: .center, spacing: AevoraSpacing.sm) {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                        AevoraSectionHeader(title: "Aujourd’hui")
                        HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                            Text(today.minutes.formattedDurationKey)
                                .font(.title.weight(.semibold).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                            Text(verbatim: "· \(String(localized: "\(today.count) sessions", bundle: localizedBundle, locale: locale))")
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }
                        if dailyGoalMinutes > 0 {
                            Text("Objectif quotidien : \(today.minutes) / \(dailyGoalMinutes) min")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                        }
                    }

                    Spacer(minLength: AevoraSpacing.xs)

                    if dailyGoalMinutes > 0 {
                        ZStack {
                            Circle()
                                .stroke(palette.progressTrack(for: .focus), lineWidth: 5)
                            Circle()
                                .trim(from: 0, to: dailyProgress)
                                .stroke(
                                    palette.progressColor(for: dailyProgress >= 1 ? .recovery : .focus),
                                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                            Text(verbatim: "\(dailyPercent)%")
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(palette.textPrimary)
                        }
                        .frame(width: 50, height: 50)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Objectif quotidien")
                        .accessibilityValue(
                            String(
                                localized: "\(today.minutes) minutes sur \(dailyGoalMinutes)",
                                bundle: Bundle.aevoraLocalized(for: locale),
                                locale: locale
                            )
                        )
                    }
                }

                if let weeklyGoal {
                    Divider()
                        .overlay(palette.borderSubtle)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Objectif hebdomadaire")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: AevoraSpacing.xs)
                            HStack(spacing: 4) {
                                Text(weeklyGoal.recordedMinutes.formattedDurationKey)
                                Text(verbatim: "/")
                                Text(weeklyGoal.weeklyGoalMinutes.formattedDurationKey)
                            }
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                        }
                        AevoraProgressTrack(
                            progress: weeklyGoal.progress,
                            role: weeklyGoal.progress >= 1 ? .recovery : .focus,
                            height: 5
                        )
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Objectif hebdomadaire")
                        .accessibilityValue(String(localized: "\(weeklyGoal.recordedMinutes) minutes sur \(weeklyGoal.weeklyGoalMinutes)", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))

                        HStack(spacing: AevoraSpacing.xs) {
                            Text("Jours actifs cette semaine : \(weeklyGoal.activeDays)")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                            if weeklyGoal.isTodayRestDay {
                                Spacer(minLength: AevoraSpacing.xxs)
                                AevoraStatusPill(
                                    title: "Jour de repos",
                                    systemImage: "leaf",
                                    role: .recovery
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func macComparisonAndAveragesCard(
        comparison: HistoryComparison?,
        averages: HistoryAverageSummary
    ) -> some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                if let comparison {
                    HStack(alignment: .center, spacing: AevoraSpacing.xs) {
                        AevoraSectionHeader(title: "Comparaison")
                        Spacer(minLength: AevoraSpacing.xs)
                        macComparisonBadge(
                            current: comparison.current.minutes,
                            previous: comparison.previous.minutes
                        )
                    }

                    HStack(alignment: .top, spacing: AevoraSpacing.md) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Période actuelle")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                            HStack(spacing: 4) {
                                Text("\(comparison.current.count) sessions")
                                Text(verbatim: "·")
                                Text(comparison.current.minutes.formattedDurationKey)
                            }
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Période précédente")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                            HStack(spacing: 4) {
                                Text("\(comparison.previous.count) sessions")
                                Text(verbatim: "·")
                                Text(comparison.previous.minutes.formattedDurationKey)
                            }
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                        }
                    }

                    Text("Référence : \(comparison.previousInterval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) – \(comparison.previousInterval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) (\(comparison.dayCount) j).")
                        .font(.caption2)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)

                    Divider()
                        .overlay(palette.borderSubtle)
                } else {
                    AevoraSectionHeader(title: "Rythmes et moyennes")
                }

                LazyVGrid(
                    columns: [GridItem(.adaptive(minimum: 112), alignment: .leading)],
                    alignment: .leading,
                    spacing: AevoraSpacing.sm
                ) {
                    macMetricTile(label: "Durée moyenne") {
                        if let avg = averages.averageSessionMinutes {
                            Text(Int(avg.rounded()).formattedDurationKey)
                        } else {
                            Text(verbatim: "—")
                        }
                    }
                    macMetricTile(label: "Jours actifs") {
                        if let periodDays = averages.periodDayCount {
                            Text("\(averages.activeDayCount) sur \(periodDays)")
                        } else {
                            Text(verbatim: "\(averages.activeDayCount)")
                        }
                    }
                    macMetricTile(label: "Moyenne par jour actif") {
                        if let avg = averages.averageActiveDayMinutes {
                            Text(Int(avg.rounded()).formattedDurationKey)
                        } else {
                            Text(verbatim: "—")
                        }
                    }
                    if let averagePeriodDay = averages.averagePeriodDayMinutes,
                       let periodDays = averages.periodDayCount, periodDays > 1 {
                        macMetricTile(label: "Moyenne par jour sur la période") {
                            Text(Int(averagePeriodDay.rounded()).formattedDurationKey)
                        }
                    }
                }

                Text("Moyennes calculées sur les sessions affichées ; les jours sans session sont inclus dans la moyenne de période. Répartition fondée sur l’heure locale de départ, sans découpage historique.")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private func macComparisonBadge(current: Int, previous: Int) -> some View {
        let delta = current - previous
        let role: AevoraSemanticRole = delta > 0 ? .recovery : delta < 0 ? .attention : .neutral
        let symbol = delta > 0 ? "arrow.up.right" : delta < 0 ? "arrow.down.right" : "equal"
        HStack(spacing: 4) {
            Image(systemName: symbol)
            if delta > 0 {
                HStack(spacing: 0) {
                    Text(verbatim: "+")
                    Text(delta.formattedDurationKey)
                }
            } else if delta < 0 {
                HStack(spacing: 0) {
                    Text(verbatim: "−")
                    Text(abs(delta).formattedDurationKey)
                }
            } else {
                Text("Égal")
            }
        }
        .font(.caption.weight(.semibold).monospacedDigit())
        .foregroundStyle(palette.badgeText(for: role))
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(palette.badgeFill(for: role), in: Capsule())
        .overlay {
            Capsule().strokeBorder(palette.badgeBorder(for: role), lineWidth: 0.7)
        }
    }

    private func macMetricTile<Value: View>(label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(palette.textTertiary)
                .lineLimit(2)
            value()
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func macPeriodChartCard(
        week: [HistoryDaySummary],
        monthly: Bool,
        chartUnit: Calendar.Component,
        calendar: Calendar,
        interval: DateInterval?
    ) -> some View {
        let totalMinutes = week.reduce(0) { $0 + $1.minutes }
        let peakMinutes = week.map(\.minutes).max() ?? 0
        let showGoalRule = !monthly && dailyGoalMinutes > 0 && week.count <= 31
        let yMax = max(30, Int(Double(max(peakMinutes, showGoalRule ? dailyGoalMinutes : 0)) * 1.22))
        let showAnnotations = week.count <= 14
        let accentColor = palette.progressColor(for: .focus)

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(period != .all && period != .today ? period.titleKey : LocalizedStringKey("Les 7 derniers jours"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text(totalMinutes.formattedDurationKey)
                            .font(.title2.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                        if monthly {
                            Text("Minutes par mois ; les mois aux bornes sont limités aux dates choisies.")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        } else if let interval {
                            Text("\(interval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) – \(interval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)))")
                                .font(.caption2)
                                .foregroundStyle(palette.textTertiary)
                        }
                    }

                    Spacer(minLength: AevoraSpacing.xs)

                    Menu {
                        Button("Toute la période") { selectedDay = nil; chartSelection = nil }
                        ForEach(week) { day in
                            Button {
                                selectedDay = day.date
                            } label: {
                                HStack(spacing: 4) {
                                    Text(day.date.formatted((monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale)))
                                    Text(verbatim: "·")
                                    Text(day.minutes.formattedDurationKey)
                                }
                            }
                        }
                    } label: {
                        Label {
                            if let selectedDay {
                                Text(selectedDay.formatted((monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale)))
                            } else {
                                Text(monthly ? "Choisir un mois" : "Choisir une journée")
                            }
                        } icon: {
                            Image(systemName: "calendar")
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(selectedDay != nil ? palette.statusText(for: .focus) : palette.textSecondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            selectedDay != nil ? palette.badgeFill(for: .focus) : palette.surfaceSecondary,
                            in: Capsule()
                        )
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                }

                Chart {
                    ForEach(week) { day in
                        let isSelected = selectedDay.map { calendar.isDate($0, equalTo: day.date, toGranularity: chartUnit) } ?? false
                        BarMark(
                            x: .value(monthly ? "Mois" : "Jour", day.date, unit: chartUnit, calendar: calendar),
                            y: .value("Minutes", day.minutes),
                            width: week.count <= 14 ? .ratio(0.62) : .automatic
                        )
                        .foregroundStyle(selectedDay == nil || isSelected ? accentColor : accentColor.opacity(0.28))
                        .cornerRadius(4)
                        .annotation(position: .top, spacing: 4) {
                            if showAnnotations && day.minutes > 0 {
                                Text(verbatim: "\(day.minutes)")
                                    .font(.system(size: 10, weight: isSelected ? .semibold : .regular).monospacedDigit())
                                    .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textTertiary)
                            }
                        }
                        .accessibilityLabel(monthly ? day.date.formatted(.dateTime.month(.wide).year().locale(locale)) : day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                        .accessibilityValue(String(localized: "\(day.minutes) minutes", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                    }

                    if showGoalRule {
                        RuleMark(y: .value("Objectif quotidien", dailyGoalMinutes))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(palette.progressColor(for: .recovery).opacity(0.75))
                    }
                }
                .frame(height: 168)
                .chartPlotStyle { plot in
                    plot.background(
                        palette.surfaceSecondary.opacity(0.28),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                    )
                }
                .chartYScale(domain: 0...yMax)
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
                            .foregroundStyle(palette.border)
                        AxisValueLabel {
                            if let v = value.as(Int.self) {
                                Text(verbatim: "\(v)m")
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 7)) { _ in
                        AxisValueLabel(
                            format: (monthly
                                ? Date.FormatStyle.dateTime.month(.abbreviated).year()
                                : (period == .month || period == .custom
                                    ? Date.FormatStyle.dateTime.day().month()
                                    : Date.FormatStyle.dateTime.weekday(.abbreviated))
                            ).locale(locale)
                        )
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    }
                }
                .chartXSelection(value: $chartSelection)
                .accessibilityIdentifier("history.activityChart")
                #if os(macOS)
                // Hovering while scrolling must never change the selected date.
                .chartGesture { proxy in
                    SpatialTapGesture().onEnded { value in
                        proxy.selectXValue(at: value.location.x)
                    }
                }
                #endif
                .onChange(of: chartSelection) { _, date in
                    guard let date,
                          week.contains(where: { calendar.isDate($0.date, equalTo: date, toGranularity: chartUnit) }) else { return }
                    selectedDay = calendar.dateInterval(of: chartUnit, for: date)?.start
                }

                if showGoalRule || selectedDay != nil {
                    HStack(spacing: AevoraSpacing.sm) {
                        if showGoalRule {
                            HStack(spacing: 5) {
                                Capsule()
                                    .fill(palette.progressColor(for: .recovery))
                                    .frame(width: 14, height: 2)
                                Text("Objectif quotidien : \(dailyGoalMinutes) min")
                                    .font(.caption2)
                                    .foregroundStyle(palette.textTertiary)
                            }
                        }
                        Spacer(minLength: 4)
                        if selectedDay != nil {
                            Button("Effacer la sélection") {
                                selectedDay = nil
                                chartSelection = nil
                            }
                            .font(.caption.weight(.medium))
                            .buttonStyle(.plain)
                            .foregroundStyle(palette.interactiveLinkText)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func macProjectBreakdownCard(
        projectTotals: [HistoryProjectSummary],
        totalSessions: Int
    ) -> some View {
        let maxMinutes = max(1, projectTotals.map(\.minutes).max() ?? 1)
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Répartition par projet")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Spacer(minLength: AevoraSpacing.xs)
                    Text("\(totalSessions) sessions")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(palette.textTertiary)
                }

                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    ForEach(projectTotals) { project in
                        let progress = Double(project.minutes) / Double(maxMinutes)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                                Group {
                                    if project.id == "none" {
                                        Text("Sans projet")
                                    } else {
                                        Text(verbatim: project.name)
                                    }
                                }
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                                Spacer(minLength: AevoraSpacing.xs)
                                HStack(spacing: 4) {
                                    Text("\(project.count) sessions")
                                    Text(verbatim: "·")
                                    Text(project.minutes.formattedDurationKey)
                                }
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                            }
                            AevoraProgressTrack(progress: progress, role: .focus, height: 5)
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func macRhythmsCard(
        weekdays: [HistoryWeekdaySummary],
        hours: [HistoryHourSummary],
        sideBySide: Bool
    ) -> some View {
        let weekdayPeak = max(30, Int(Double(weekdays.map(\.minutes).max() ?? 0) * 1.15))
        let hourPeak = max(30, Int(Double(hours.map(\.minutes).max() ?? 0) * 1.15))
        let accentColor = palette.progressColor(for: .focus)

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Rythmes de concentration")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text("Répartition fondée sur l’heure locale de départ, sans découpage historique.")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }
                    Spacer(minLength: AevoraSpacing.xs)
                    Button {
                        showsRhythmDetails.toggle()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Tableaux détaillés")
                            Image(systemName: showsRhythmDetails ? "chevron.up" : "chevron.down")
                                .font(.caption2.weight(.semibold))
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(palette.surfaceSecondary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                let weekdayChart = VStack(alignment: .leading, spacing: 6) {
                    Text("Par jour de la semaine")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    Chart(weekdays) { item in
                        BarMark(
                            x: .value("Jour", item.shortSymbol),
                            y: .value("Minutes", item.minutes),
                            width: .ratio(0.56)
                        )
                        .foregroundStyle(accentColor)
                        .cornerRadius(3)
                        .accessibilityLabel(item.fullName)
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                    }
                    .frame(height: 100)
                    .chartYScale(domain: 0...weekdayPeak)
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                                .foregroundStyle(palette.border)
                            AxisValueLabel {
                                if let m = value.as(Int.self) {
                                    Text(verbatim: "\(m)m")
                                        .font(.system(size: 10).monospacedDigit())
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                        }
                    }
                    .chartXAxis {
                        AxisMarks { _ in
                            AxisValueLabel()
                                .font(.caption2)
                                .foregroundStyle(palette.textSecondary)
                        }
                    }
                }

                let hourChart = VStack(alignment: .leading, spacing: 6) {
                    Text("Par heure de départ")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    Chart(hours) { item in
                        BarMark(
                            x: .value("Heure", item.hour),
                            y: .value("Minutes", item.minutes),
                            width: .ratio(0.68)
                        )
                        .foregroundStyle(accentColor)
                        .cornerRadius(2)
                        .accessibilityLabel(String(localized: "\(item.hour) h", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                    }
                    .frame(height: 100)
                    .chartXScale(domain: -0.6...23.6)
                    .chartYScale(domain: 0...hourPeak)
                    .chartXAxis {
                        AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                .foregroundStyle(palette.borderSubtle)
                            AxisValueLabel {
                                if let hour = value.as(Int.self) {
                                    Text("\(hour) h")
                                        .font(.system(size: 10).monospacedDigit())
                                        .foregroundStyle(palette.textSecondary)
                                }
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                            AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                                .foregroundStyle(palette.border)
                            AxisValueLabel {
                                if let m = value.as(Int.self) {
                                    Text(verbatim: "\(m)m")
                                        .font(.system(size: 10).monospacedDigit())
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                        }
                    }
                }

                if sideBySide {
                    HStack(alignment: .top, spacing: AevoraSpacing.lg) {
                        weekdayChart.frame(maxWidth: .infinity)
                        hourChart.frame(maxWidth: .infinity)
                    }
                } else {
                    VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                        weekdayChart
                        hourChart
                    }
                }

                if showsRhythmDetails {
                    Divider()
                        .overlay(palette.borderSubtle)
                    VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                        ForEach(weekdays) { item in
                            LabeledContent(
                                item.fullName,
                                value: String(
                                    localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))",
                                    bundle: Bundle.aevoraLocalized(for: locale),
                                    locale: locale
                                )
                            )
                            .font(.footnote)
                        }
                        let activeHours = hours.filter { $0.count > 0 }
                        if !activeHours.isEmpty {
                            Divider()
                                .overlay(palette.borderSubtle)
                            ForEach(activeHours) { item in
                                LabeledContent(
                                    String(localized: "\(item.hour) h", bundle: Bundle.aevoraLocalized(for: locale), locale: locale),
                                    value: String(
                                        localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))",
                                        bundle: Bundle.aevoraLocalized(for: locale),
                                        locale: locale
                                    )
                                )
                                .font(.footnote)
                            }
                        }
                    }
                    .padding(.top, AevoraSpacing.xxs)
                }
            }
        }
    }

    @ViewBuilder
    private func macTaskEstimatesCard(_ items: [HistoryTaskEstimateSummary]) -> some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                Text("Estimations et réalisé")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)

                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: item.title)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.textPrimary)
                                        .lineLimit(2)
                                    if !item.projectName.isEmpty {
                                        Text(verbatim: item.projectName)
                                            .font(.caption2)
                                            .foregroundStyle(palette.textTertiary)
                                    }
                                }
                                Spacer(minLength: AevoraSpacing.xs)
                                VStack(alignment: .trailing, spacing: 2) {
                                    if let estimated = item.estimatedSessions {
                                        Text("\(item.completedSessions) / \(estimated) sessions")
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textPrimary)
                                    } else {
                                        Text("\(item.completedSessions) sessions · Sans estimation")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Text(item.recordedMinutes.formattedDurationKey)
                                        .font(.caption2.monospacedDigit())
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            if let estimated = item.estimatedSessions, estimated > 0 {
                                AevoraProgressTrack(
                                    progress: Double(item.completedSessions) / Double(estimated),
                                    role: item.completedSessions >= estimated ? .recovery : .focus,
                                    height: 4
                                )
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }

                Text("Estimations exprimées en nombre de sessions, sans conversion en temps mesuré. Les durées conservées sont arrondies à la minute supérieure.")
                    .font(.caption2)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func macHistoryEmptyState(hasAnyActiveSessions: Bool) -> some View {
        let isCompletelyEmpty = !hasAnyActiveSessions && !showTrash
        return AevoraEmptyState(
            symbol: showTrash ? "trash" : "clock",
            title: showTrash ? "Aucune session supprimée" : (isCompletelyEmpty ? "Pas encore de session" : "Aucun résultat"),
            message: showTrash
                ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une."
                : (isCompletelyEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période."),
            role: .focus,
            actionTitle: isCompletelyEmpty ? (onStartFocus != nil ? "Préparer une concentration" : nil) : "Effacer les filtres",
            action: isCompletelyEmpty ? onStartFocus : {
                searchText = ""
                projectFilter = ""
                selectedDay = nil
                chartSelection = nil
                period = .all
            }
        )
    }
    #endif

    private func setDeleted(_ deleted: Bool, session: PomodoroSession) {
        do {
            try OrganizationStore.setDeleted(deleted, session: session, in: modelContext)
            deletingSession = nil
            CloudSyncService.shared.scheduleSync()
        } catch { operationError = error.localizedDescription }
    }

    private func heatmapColor(for level: Int) -> Color {
        let base = palette.progressColor(for: .focus)
        switch level {
        case 1: return base.opacity(palette.increasedContrast ? 0.38 : 0.25)
        case 2: return base.opacity(palette.increasedContrast ? 0.60 : 0.48)
        case 3: return base.opacity(palette.increasedContrast ? 0.82 : 0.74)
        case 4: return base
        default: return palette.surfaceSecondary
        }
    }

    #if !os(macOS)
    @ViewBuilder
    private func heatmapSection(
        days: [HistoryHeatmapDay],
        calendar: Calendar,
        referenceDate: Date,
        onQuarterSelected: @escaping () -> Void
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let intensityLabels = ["0", "1–29", "30–59", "60–119", "120+"]
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        let activeDays = days.filter { $0.minutes > 0 }.count
        let totalMinutes = days.reduce(0) { $0 + $1.minutes }
        let yearLabel = referenceDate.formatted(Date.FormatStyle().year().locale(locale))
        let quarterTargets: [(label: LocalizedStringKey, column: Int)] = [1, 4, 7, 10].compactMap { month in
            guard let index = columns.firstIndex(where: { col in
                col.compactMap { $0 }.contains { calendar.component(.month, from: $0.date) == month }
            }) else { return nil }
            let key: LocalizedStringKey = switch month {
            case 1: "T1"
            case 4: "T2"
            case 7: "T3"
            default: "T4"
            }
            return (key, index)
        }

        let headerLayout = AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.sm))
        // Keep the year controls compact; at accessibility sizes this keeps
        // the quarter shortcuts reachable in the first iPhone viewport.
        let navigationLayout = AnyLayout(HStackLayout(spacing: 6))
        let legendLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.xs))

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            ScrollViewReader { scrollProxy in
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    headerLayout {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Activité annuelle · \(yearLabel)")
                                .font(.headline)
                                .foregroundStyle(palette.textPrimary)
                            Text("\(activeDays) jours actifs · \(totalMinutes.formattedDuration(locale: locale))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }

                        navigationLayout {
                            Button {
                                showsHeatmapList.toggle()
                            } label: {
                                Label(
                                    showsHeatmapList ? "Calendrier" : "Par mois",
                                    systemImage: showsHeatmapList ? "square.grid.3x3" : "list.bullet"
                                )
                                .font(.caption.weight(.medium))
                                .fixedSize(horizontal: true, vertical: false)
                                .foregroundStyle(palette.textPrimary)
                                .padding(.horizontal, 12)
                                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                                .background(palette.surfaceSecondary, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(showsHeatmapList ? "Afficher le calendrier annuel" : "Afficher l’activité par mois")

                            Button {
                                heatmapYearOffset -= 1
                                selectedHeatmapDay = nil
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                    .frame(width: 44, height: 44)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Précédent")

                            Button {
                                heatmapYearOffset += 1
                                selectedHeatmapDay = nil
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                    .frame(width: 44, height: 44)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(heatmapYearOffset >= 0)
                            .opacity(heatmapYearOffset >= 0 ? 0.35 : 1)
                            .accessibilityLabel("Suivant")
                        }
                    }

                    if !showsHeatmapList && !quarterTargets.isEmpty {
                        if dynamicTypeSize.isAccessibilitySize {
                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), alignment: .leading),
                                    GridItem(.flexible(), alignment: .leading)
                                ],
                                alignment: .leading,
                                spacing: AevoraSpacing.xs
                            ) {
                                ForEach(0..<quarterTargets.count, id: \.self) { idx in
                                    let target = quarterTargets[idx]
                                    Button {
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                            scrollProxy.scrollTo(target.column, anchor: .leading)
                                        }
                                        onQuarterSelected()
                                    } label: {
                                        Text(target.label)
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                            .padding(.horizontal, 12)
                                            .frame(
                                                maxWidth: .infinity,
                                                minHeight: AevoraPlatformMetrics.minControlHeight,
                                                alignment: .leading
                                            )
                                            .background(palette.surfaceSecondary, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("history.annual.quarter.\(idx + 1)")
                                }
                            }
                        } else {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(0..<quarterTargets.count, id: \.self) { idx in
                                        let target = quarterTargets[idx]
                                        Button {
                                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                                scrollProxy.scrollTo(target.column, anchor: .leading)
                                            }
                                            onQuarterSelected()
                                        } label: {
                                            Text(target.label)
                                                .font(.caption.weight(.semibold).monospacedDigit())
                                                .foregroundStyle(palette.textSecondary)
                                                .padding(.horizontal, 12)
                                                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                                                .background(palette.surfaceSecondary, in: Capsule())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }

                    if showsHeatmapList {
                        HistoryHeatmapListView(
                            days: days,
                            calendar: calendar,
                            selectedDay: $selectedHeatmapDay,
                            minimumRowHeight: AevoraPlatformMetrics.minControlHeight
                        )
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(alignment: .top, spacing: 0) {
                                VStack(spacing: 0) {
                                    Color.clear.frame(width: 30, height: 22)
                                    ForEach(0..<7, id: \.self) { offset in
                                        let weekday = (calendar.firstWeekday - 1 + offset) % 7
                                        Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(palette.textTertiary)
                                            .frame(width: 30, height: 44)
                                    }
                                }
                                .accessibilityHidden(true)

                                ForEach(columns.indices, id: \.self) { columnIndex in
                                    VStack(spacing: 0) {
                                        let monthStart = columns[columnIndex].compactMap { $0 }.first {
                                            calendar.component(.day, from: $0.date) == 1
                                        }
                                        Text(monthStart?.date.formatted(.dateTime.month(.abbreviated).locale(locale)) ?? "")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(palette.textTertiary)
                                            .fixedSize()
                                            .frame(width: 44, height: 22, alignment: .leading)
                                            .accessibilityHidden(true)

                                        ForEach(0..<columns[columnIndex].count, id: \.self) { rowIndex in
                                            if let day = columns[columnIndex][rowIndex] {
                                                let isSelected = selectedHeatmapDay?.date == day.date
                                                Button {
                                                    selectedHeatmapDay = isSelected ? nil : day
                                                } label: {
                                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                        .fill(heatmapColor(for: day.level))
                                                        .overlay {
                                                            if isSelected {
                                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                                    .strokeBorder(palette.textPrimary, lineWidth: 2)
                                                            } else if palette.increasedContrast && day.level == 0 {
                                                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                                    .strokeBorder(palette.borderSubtle, lineWidth: 0.7)
                                                            }
                                                        }
                                                        .frame(width: 34, height: 34)
                                                        .frame(width: 44, height: 44)
                                                        .contentShape(Rectangle())
                                                }
                                                .buttonStyle(.plain)
                                                .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                                .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale)) · niveau \(day.level)/4", bundle: localizedBundle, locale: locale))
                                            } else {
                                                Color.clear.frame(width: 44, height: 44)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    }
                                    .id(columnIndex)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .task(id: yearLabel) {
                            await Task.yield()
                            guard !Task.isCancelled else { return }
                            if let column = HistoryHeatmap.initialColumn(in: columns, calendar: calendar) {
                                scrollProxy.scrollTo(column, anchor: .leading)
                            }
                        }
                        .id("history.annual.calendar")
                    }

                    if let picked = selectedHeatmapDay {
                        HStack(spacing: AevoraSpacing.xs) {
                            Image(systemName: "calendar")
                                .foregroundStyle(palette.statusText(for: .focus))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(picked.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text("\(picked.count) sessions · \(picked.minutes.formattedDuration(locale: locale))")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            Spacer(minLength: AevoraSpacing.xs)
                            Button("Effacer") { selectedHeatmapDay = nil }
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.interactiveLinkText)
                        }
                        .padding(.horizontal, AevoraSpacing.sm)
                        .padding(.vertical, 9)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    }

                    legendLayout {
                        ForEach(intensityLabels.indices, id: \.self) { level in
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(heatmapColor(for: level))
                                    .frame(width: 12, height: 12)
                                    .accessibilityHidden(true)
                                Text(intensityLabels[level])
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        Text("min")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }

                    Text("Niveaux : 0, 1–29, 30–59, 60–119 et 120+ min par jour, selon les filtres tâche et projet. Aucune série obligatoire.")
                        .font(.caption2)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    @ViewBuilder
    private func rhythmsSection(
        averages: HistoryAverageSummary,
        weekdays: [HistoryWeekdaySummary],
        hours: [HistoryHourSummary]
    ) -> some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let weekdayPeak = max(30, Int(Double(weekdays.map(\.minutes).max() ?? 0) * 1.15))
        let hourPeak = max(30, Int(Double(hours.map(\.minutes).max() ?? 0) * 1.15))
        let accentColor = palette.progressColor(for: .focus)

        VStack(alignment: .leading, spacing: AevoraSpacing.md) {
            AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    AevoraSectionHeader(title: "Rythmes et moyennes")

                    let columns = dynamicTypeSize.isAccessibilitySize
                        ? [GridItem(.flexible(), alignment: .leading)]
                        : [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
                    LazyVGrid(columns: columns, alignment: .leading, spacing: AevoraSpacing.sm) {
                        mobileMetricTile(label: "Durée moyenne") {
                            if let avg = averages.averageSessionMinutes {
                                Text(verbatim: Int(avg.rounded()).formattedDuration(locale: locale))
                            } else {
                                Text(verbatim: "—")
                            }
                        }
                        mobileMetricTile(label: "Jours actifs") {
                            if let periodDays = averages.periodDayCount {
                                Text(verbatim: String(localized: "\(averages.activeDayCount) sur \(periodDays)", bundle: localizedBundle, locale: locale))
                            } else {
                                Text(verbatim: "\(averages.activeDayCount)")
                            }
                        }
                        mobileMetricTile(label: "Moyenne par jour actif") {
                            if let avg = averages.averageActiveDayMinutes {
                                Text(verbatim: Int(avg.rounded()).formattedDuration(locale: locale))
                            } else {
                                Text(verbatim: "—")
                            }
                        }
                        if let averagePeriodDay = averages.averagePeriodDayMinutes,
                           let periodDays = averages.periodDayCount, periodDays > 1 {
                            mobileMetricTile(label: "Moyenne par jour sur la période") {
                                Text(verbatim: Int(averagePeriodDay.rounded()).formattedDuration(locale: locale))
                            }
                        }
                    }

                    Text("Moyennes calculées sur les sessions affichées ; les jours sans session sont inclus dans la moyenne de période. Répartition fondée sur l’heure locale de départ, sans découpage historique.")
                        .font(.caption2)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
                VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                    let rhythmsHeaderLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xs))
                        : AnyLayout(HStackLayout(alignment: .center))
                    rhythmsHeaderLayout {
                        Text("Rythmes de concentration")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.textPrimary)
                        if !dynamicTypeSize.isAccessibilitySize {
                            Spacer(minLength: AevoraSpacing.xs)
                        }
                        Button {
                            showsRhythmDetails.toggle()
                        } label: {
                            HStack(spacing: 4) {
                                Text("Tableaux détaillés")
                                Image(systemName: showsRhythmDetails ? "chevron.up" : "chevron.down")
                                    .font(.caption2.weight(.semibold))
                            }
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                            .padding(.horizontal, 12)
                            .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                            .background(palette.surfaceSecondary, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Par jour de la semaine")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Chart(weekdays) { item in
                            BarMark(
                                x: .value("Jour", item.shortSymbol),
                                y: .value("Minutes", item.minutes),
                                width: .ratio(0.56)
                            )
                            .foregroundStyle(accentColor)
                            .cornerRadius(4)
                            .accessibilityLabel(item.fullName)
                            .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: localizedBundle, locale: locale))
                        }
                        .frame(height: 124)
                        .chartYScale(domain: 0...weekdayPeak)
                        .chartYAxis {
                            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                                    .foregroundStyle(palette.border)
                                AxisValueLabel {
                                    if let m = value.as(Int.self) {
                                        Text(verbatim: "\(m)m")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(palette.textTertiary)
                                    }
                                }
                            }
                        }
                        .chartXAxis {
                            AxisMarks { _ in
                                AxisValueLabel()
                                    .font(.caption2)
                                    .foregroundStyle(palette.textSecondary)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Par heure de départ")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.textSecondary)
                        Chart(hours) { item in
                            BarMark(
                                x: .value("Heure", item.hour),
                                y: .value("Minutes", item.minutes),
                                width: .ratio(0.68)
                            )
                            .foregroundStyle(accentColor)
                            .cornerRadius(2)
                            .accessibilityLabel(String(localized: "\(item.hour) h", bundle: localizedBundle, locale: locale))
                            .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: localizedBundle, locale: locale))
                        }
                        .frame(height: 124)
                        .chartXScale(domain: -0.6...23.6)
                        .chartYScale(domain: 0...hourPeak)
                        .chartXAxis {
                            AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                                    .foregroundStyle(palette.borderSubtle)
                                AxisValueLabel {
                                    if let hour = value.as(Int.self) {
                                        Text("\(hour) h")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                }
                            }
                        }
                        .chartYAxis {
                            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
                                    .foregroundStyle(palette.border)
                                AxisValueLabel {
                                    if let m = value.as(Int.self) {
                                        Text(verbatim: "\(m)m")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(palette.textTertiary)
                                    }
                                }
                            }
                        }
                    }

                    if showsRhythmDetails {
                        Divider()
                            .overlay(palette.borderSubtle)
                        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                            ForEach(weekdays) { item in
                                LabeledContent(
                                    item.fullName,
                                    value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: localizedBundle, locale: locale)
                                )
                                .font(.footnote)
                            }
                            let activeHours = hours.filter { $0.count > 0 }
                            if !activeHours.isEmpty {
                                Divider()
                                    .overlay(palette.borderSubtle)
                                ForEach(activeHours) { item in
                                    LabeledContent(
                                        String(localized: "\(item.hour) h", bundle: localizedBundle, locale: locale),
                                        value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: localizedBundle, locale: locale)
                                    )
                                    .font(.footnote)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    #endif
}

private struct HistoryTitleEditor: View {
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

private struct HistoryCSV: Transferable {
    let makeRecords: @MainActor () -> [HistoryExport.Record]

    init(records: [HistoryExport.Record]) {
        self.makeRecords = { records }
    }

    init(makeRecords: @escaping @MainActor () -> [HistoryExport.Record]) {
        self.makeRecords = makeRecords
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { item in
            let records = await MainActor.run { item.makeRecords() }
            return await Task.detached(priority: .userInitiated) {
                Data(HistoryExport.csv(records: records).utf8)
            }.value
        }
        .suggestedFileName("Aevora.csv")
    }
}

private struct HistoryReportDocument: Transferable {
    let makeReport: @MainActor () -> String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .plainText) { item in
            let report = await MainActor.run { item.makeReport() }
            return Data(report.utf8)
        }
        .suggestedFileName("Aevora-Bilan.txt")
    }
}

private struct HistoryReportSheet: View {
    let reportText: String
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                    AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
                        Text(verbatim: reportText)
                            .font(.callout)
                            .foregroundStyle(palette.textPrimary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Text("Bilan généré localement à partir des mêmes filtres et totaux que l’écran Historique.")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                }
                .padding(AevoraSpacing.md)
            }
            .background(palette.canvas.ignoresSafeArea())
            .navigationTitle("Bilan")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Terminé") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ShareLink(item: reportText, preview: SharePreview("Bilan Aevora")) {
                        Label("Partager", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .frame(minWidth: 320, minHeight: 360)
    }
}

private struct SessionRow: View {
    let session: PomodoroSession
    let projectName: String?
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
            if isAX {
                VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                    Text(session.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.textPrimary)
                    if let projectName, !projectName.isEmpty {
                        Text(verbatim: projectName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.statusText(for: .focus))
                    }
                    Text(session.startedAt, format: Date.FormatStyle.dateTime.day().month().year().hour().minute().locale(locale))
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                    Text(session.durationMinutes.formattedDurationKey)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                }
            } else {
                HStack(alignment: .center, spacing: AevoraSpacing.sm) {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(palette.statusText(for: .focus))
                        .frame(width: 34, height: 34)
                        .background(palette.badgeFill(for: .focus), in: Circle())
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(2)
                        if let projectName, !projectName.isEmpty {
                            Text(verbatim: projectName)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.statusText(for: .focus))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(session.durationMinutes.formattedDurationKey)
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .foregroundStyle(palette.textPrimary)
                            .fixedSize(horizontal: true, vertical: false)
                        Text(session.startedAt, format: Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                    }
                }
            }
            SessionRecordedDetails(id: session.sessionID)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}

extension HistoryPeriod {
    var titleKey: LocalizedStringKey {
        switch self {
        case .all: "Tout"
        case .today: "Aujourd’hui"
        case .week: "Cette semaine"
        case .month: "Ce mois"
        case .year: "Cette année"
        case .custom: "Personnalisée"
        }
    }

    func localizedTitle(locale: Locale) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        switch self {
        case .all: return String(localized: "Tout", bundle: bundle, locale: locale)
        case .today: return String(localized: "Aujourd’hui", bundle: bundle, locale: locale)
        case .week: return String(localized: "Cette semaine", bundle: bundle, locale: locale)
        case .month: return String(localized: "Ce mois", bundle: bundle, locale: locale)
        case .year: return String(localized: "Cette année", bundle: bundle, locale: locale)
        case .custom: return String(localized: "Personnalisée", bundle: bundle, locale: locale)
        }
    }
}

private extension Int {
    var formattedDuration: String {
        formattedDuration(locale: .current)
    }

    func formattedDuration(locale: Locale) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        if self < 60 { return String(localized: "\(self) min", bundle: bundle, locale: locale) }
        return self % 60 == 0
            ? String(localized: "\(self / 60) h", bundle: bundle, locale: locale)
            : String(localized: "\(self / 60) h \(self % 60) min", bundle: bundle, locale: locale)
    }

    var formattedDurationKey: LocalizedStringKey {
        if self < 60 { return "\(self) min" }
        return self % 60 == 0 ? "\(self / 60) h" : "\(self / 60) h \(self % 60) min"
    }
}

private struct HistoryHeatmapListView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale

    let days: [HistoryHeatmapDay]
    let calendar: Calendar
    @Binding var selectedDay: HistoryHeatmapDay?
    let minimumRowHeight: CGFloat

    private var monthGroups: [(monthStart: Date, days: [HistoryHeatmapDay])] {
        let activeDays = days.filter { $0.minutes > 0 }
        let grouped = Dictionary(grouping: activeDays) { day -> Date in
            let components = calendar.dateComponents([.year, .month], from: day.date)
            return calendar.date(from: components) ?? day.date
        }
        return grouped
            .map { (monthStart: $0.key, days: $0.value.sorted { $0.date > $1.date }) }
            .sorted { $0.monthStart > $1.monthStart }
    }

    var body: some View {
        let localizedBundle = Bundle.aevoraLocalized(for: locale)
        let groups = monthGroups
        if groups.isEmpty {
            Text("Aucune session enregistrée cette année.")
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, AevoraSpacing.sm)
        } else {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                ForEach(groups, id: \.monthStart) { group in
                    let monthMinutes = group.days.reduce(0) { $0 + $1.minutes }
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                            Text(group.monthStart.formatted(.dateTime.month(.wide).year().locale(locale)))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text(verbatim: monthMinutes.formattedDuration(locale: locale))
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textTertiary)
                        }
                        ForEach(group.days, id: \.date) { day in
                            let isSelected = selectedDay?.date == day.date
                            Button {
                                selectedDay = isSelected ? nil : day
                            } label: {
                                HStack(spacing: AevoraSpacing.sm) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(day.date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)))
                                            .font(.subheadline.weight(isSelected ? .semibold : .medium))
                                            .foregroundStyle(palette.textPrimary)
                                        Text("\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale))")
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer(minLength: AevoraSpacing.xs)
                                    Text("Niveau \(day.level)/4")
                                        .font(.caption2.weight(.medium).monospacedDigit())
                                        .foregroundStyle(isSelected ? palette.statusText(for: .focus) : palette.textTertiary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(
                                            isSelected ? palette.badgeFill(for: .focus) : palette.surfaceSecondary,
                                            in: Capsule()
                                        )
                                }
                                .padding(.horizontal, AevoraSpacing.sm)
                                .padding(.vertical, 6)
                                .frame(minHeight: minimumRowHeight, alignment: .leading)
                                .background(
                                    isSelected ? palette.selectionFill : palette.surfaceSecondary.opacity(palette.reduceTransparency ? 1.0 : 0.45),
                                    in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                )
                                .overlay {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                                            .strokeBorder(palette.focusRing, lineWidth: 1.2)
                                    }
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                            .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale)) · niveau \(day.level)/4", bundle: localizedBundle, locale: locale))
                        }
                    }
                }
            }
        }
    }
}

#if os(macOS)
private struct HistoryHeatmapCard: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var selectedDay: HistoryHeatmapDay?
    @State private var showsList = false

    let days: [HistoryHeatmapDay]
    let calendar: Calendar
    let referenceDate: Date
    @Binding var yearOffset: Int

    private func cellColor(for level: Int) -> Color {
        let base = palette.progressColor(for: .focus)
        switch level {
        case 1: return base.opacity(palette.increasedContrast ? 0.36 : 0.24)
        case 2: return base.opacity(palette.increasedContrast ? 0.58 : 0.48)
        case 3: return base.opacity(palette.increasedContrast ? 0.82 : 0.74)
        case 4: return base
        default: return palette.surfaceSecondary
        }
    }

    var body: some View {
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        let intensityLabels = ["0", "1–29", "30–59", "60–119", "120+"]
        let activeDays = days.filter { $0.minutes > 0 }.count
        let totalMinutes = days.reduce(0) { $0 + $1.minutes }
        let yearLabel = referenceDate.formatted(Date.FormatStyle().year().locale(locale))
        let quarterTargets: [(label: LocalizedStringKey, column: Int)] = [1, 4, 7, 10].compactMap { month in
            guard let index = columns.firstIndex(where: { col in
                col.compactMap { $0 }.contains { calendar.component(.month, from: $0.date) == month }
            }) else { return nil }
            let key: LocalizedStringKey = switch month {
            case 1: "T1"
            case 4: "T2"
            case 7: "T3"
            default: "T4"
            }
            return (key, index)
        }

        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            ScrollViewReader { scrollProxy in
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    HStack(alignment: .center, spacing: AevoraSpacing.xs) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Activité annuelle · \(yearLabel)")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.textPrimary)
                            Text("\(activeDays) jours actifs · \(totalMinutes.formattedDuration(locale: locale))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                        }

                        Spacer(minLength: AevoraSpacing.xs)

                        if !showsList {
                            HStack(spacing: 4) {
                                ForEach(quarterTargets.indices, id: \.self) { idx in
                                    let target = quarterTargets[idx]
                                    Button {
                                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                                            scrollProxy.scrollTo(target.column, anchor: .leading)
                                        }
                                    } label: {
                                        Text(target.label)
                                            .font(.caption2.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(palette.textSecondary)
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(palette.surfaceSecondary, in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        Button {
                            showsList.toggle()
                        } label: {
                            Label(
                                showsList ? "Calendrier" : "Par mois",
                                systemImage: showsList ? "square.grid.3x3" : "list.bullet"
                            )
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(palette.surfaceSecondary, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(showsList ? "Afficher le calendrier annuel" : "Afficher l’activité par mois")

                        HStack(spacing: 4) {
                            Button {
                                yearOffset -= 1
                                selectedDay = nil
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Précédent")

                            Button {
                                yearOffset += 1
                                selectedDay = nil
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .frame(width: 26, height: 26)
                                    .background(palette.surfaceSecondary, in: Circle())
                            }
                            .buttonStyle(.plain)
                            .disabled(yearOffset >= 0)
                            .opacity(yearOffset >= 0 ? 0.4 : 1)
                            .accessibilityLabel("Suivant")
                        }
                    }

                    if showsList {
                        HistoryHeatmapListView(
                            days: days,
                            calendar: calendar,
                            selectedDay: $selectedDay,
                            minimumRowHeight: 36
                        )
                    } else {
                        ScrollView(.horizontal, showsIndicators: true) {
                            HStack(alignment: .top, spacing: 4) {
                                VStack(spacing: 4) {
                                    Color.clear.frame(width: 20, height: 16)
                                    ForEach(0..<7, id: \.self) { offset in
                                        let weekday = (calendar.firstWeekday - 1 + offset) % 7
                                        Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                                            .font(.caption2)
                                            .foregroundStyle(palette.textTertiary)
                                            .frame(width: 20, height: 20)
                                    }
                                }
                                .accessibilityHidden(true)

                                ForEach(columns.indices, id: \.self) { columnIndex in
                                    VStack(spacing: 4) {
                                        let monthStart = columns[columnIndex].compactMap { $0 }.first {
                                            calendar.component(.day, from: $0.date) == 1
                                        }
                                        Text(monthStart?.date.formatted(.dateTime.month(.abbreviated).locale(locale)) ?? "")
                                            .font(.caption2)
                                            .foregroundStyle(palette.textTertiary)
                                            .fixedSize()
                                            .frame(width: 20, height: 16, alignment: .leading)
                                            .accessibilityHidden(true)

                                        ForEach(0..<columns[columnIndex].count, id: \.self) { rowIndex in
                                            if let day = columns[columnIndex][rowIndex] {
                                                let isSelected = selectedDay?.date == day.date
                                                Button {
                                                    selectedDay = isSelected ? nil : day
                                                } label: {
                                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                        .fill(cellColor(for: day.level))
                                                        .overlay {
                                                            if isSelected {
                                                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                                    .strokeBorder(palette.textPrimary, lineWidth: 1.5)
                                                            } else if palette.increasedContrast && day.level == 0 {
                                                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                                    .strokeBorder(palette.borderSubtle, lineWidth: 0.6)
                                                            }
                                                        }
                                                        .frame(width: 20, height: 20)
                                                }
                                                .buttonStyle(.plain)
                                                .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                                .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale)) · niveau \(day.level)/4", bundle: Bundle.aevoraLocalized(for: locale), locale: locale))
                                            } else {
                                                Color.clear.frame(width: 20, height: 20)
                                                    .accessibilityHidden(true)
                                            }
                                        }
                                    }
                                    .id(columnIndex)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    if let picked = selectedDay {
                        HStack(spacing: AevoraSpacing.xs) {
                            Image(systemName: "calendar")
                                .foregroundStyle(palette.statusText(for: .focus))
                                .accessibilityHidden(true)
                            Text(picked.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.textPrimary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text("\(picked.count) sessions · \(picked.minutes.formattedDuration(locale: locale))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                            Button("Effacer") { selectedDay = nil }
                                .font(.caption.weight(.medium))
                                .buttonStyle(.plain)
                                .foregroundStyle(palette.interactiveLinkText)
                        }
                        .padding(.horizontal, AevoraSpacing.sm)
                        .padding(.vertical, 7)
                        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    }

                    HStack(spacing: 8) {
                        ForEach(intensityLabels.indices, id: \.self) { level in
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(cellColor(for: level))
                                    .frame(width: 12, height: 12)
                                    .accessibilityHidden(true)
                                Text(intensityLabels[level])
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                        Text("min")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                    }

                    Text("Niveaux : 0, 1–29, 30–59, 60–119 et 120+ min par jour, selon les filtres tâche et projet. Aucune série obligatoire.")
                        .font(.caption2)
                        .foregroundStyle(palette.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .onChange(of: yearOffset) { _, _ in selectedDay = nil }
    }
}

private struct HistorySessionsWorkspace: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @State private var selectedSessionID: PersistentIdentifier?

    private struct SelectionSyncKey: Equatable {
        let count: Int
        let firstID: PersistentIdentifier?
        let lastID: PersistentIdentifier?
        let keepsSelection: Bool
    }

    let filtered: [PomodoroSession]
    let projectChoices: [HistoryProjectSummary]
    let metadata: [UUID: SessionOrganization]
    let limit: Int
    let showTrash: Bool
    let hasAnySessions: Bool
    let searchText: String
    @Binding var period: HistoryPeriod
    @Binding var projectFilter: String
    @Binding var selectedDay: Date?
    @Binding var chartSelection: Date?
    @Binding var customStart: Date
    @Binding var customEnd: Date
    @Binding var sortOrder: [KeyPathComparator<PomodoroSession>]
    @Binding var additionalVisibleSessions: Int
    let onEdit: (PomodoroSession) -> Void
    let onTrash: (PomodoroSession) -> Void
    let onRestore: (PomodoroSession) -> Void
    let onOpenReport: () -> Void
    let onClearFilters: () -> Void
    let onStartFocus: (() -> Void)?

    var body: some View {
        let isDefaultSort = sortOrder == [KeyPathComparator(\PomodoroSession.startedAt, order: .reverse)]
        let sorted = isDefaultSort ? filtered : filtered.sorted(using: sortOrder)
        let visibleLimit = limit + additionalVisibleSessions
        let visibleRows = Array(sorted.prefix(visibleLimit))
        let totalMinutes = filtered.reduce(0) { $0 + $1.durationMinutes }
        let selectedSession = selectedSessionID.flatMap { id in
            visibleRows.first(where: { $0.persistentModelID == id }) ?? filtered.first(where: { $0.persistentModelID == id })
        }
        let selectionSyncKey = SelectionSyncKey(
            count: filtered.count,
            firstID: filtered.first?.persistentModelID,
            lastID: filtered.last?.persistentModelID,
            keepsSelection: selectedSession != nil
        )

        GeometryReader { proxy in
            let showInspector = proxy.size.width >= 760 && !filtered.isEmpty

            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    sessionsFilterBar(totalMinutes: totalMinutes)
                    Divider().overlay(palette.borderSubtle)

                    if showTrash {
                        HStack(spacing: AevoraSpacing.xs) {
                            Image(systemName: "info.circle")
                                .font(.caption)
                                .foregroundStyle(palette.statusText(for: .attention))
                                .accessibilityHidden(true)
                            Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                                .font(.caption)
                                .foregroundStyle(palette.textSecondary)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                        .padding(.vertical, AevoraSpacing.xs)
                        .background(palette.badgeFill(for: .attention))
                        Divider().overlay(palette.borderSubtle)
                    }

                    if filtered.isEmpty {
                        VStack {
                            Spacer(minLength: AevoraSpacing.lg)
                            let isCompletelyEmpty = !hasAnySessions && !showTrash
                            AevoraEmptyState(
                                symbol: showTrash ? "trash" : "clock",
                                title: showTrash ? "Aucune session supprimée" : (isCompletelyEmpty ? "Pas encore de session" : "Aucun résultat"),
                                message: showTrash
                                    ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une."
                                    : (isCompletelyEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période."),
                                role: .focus,
                                actionTitle: isCompletelyEmpty ? (onStartFocus != nil ? "Préparer une concentration" : nil) : "Effacer les filtres",
                                action: isCompletelyEmpty ? onStartFocus : onClearFilters
                            )
                            .frame(maxWidth: 460)
                            .padding(AevoraSpacing.xl)
                            Spacer(minLength: AevoraSpacing.lg)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(palette.canvas)
                    } else {
                        Table(visibleRows, selection: $selectedSessionID, sortOrder: $sortOrder) {
                            TableColumn("Date", value: \.startedAt) { session in
                                Text(session.startedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(palette.textSecondary)
                            }
                            .width(min: 140, ideal: 175)

                            TableColumn("Titre", value: \.title) { session in
                                Text(session.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.textPrimary)
                                    .lineLimit(1)
                                    .help(session.title)
                            }
                            .width(min: 160, ideal: 290)

                            TableColumn("Projet") { session in
                                if let projectName = session.sessionID.flatMap({ metadata[$0]?.projectName }), !projectName.isEmpty {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(palette.identityAccent)
                                            .frame(width: 6, height: 6)
                                        Text(verbatim: projectName)
                                            .font(.subheadline)
                                            .foregroundStyle(palette.textSecondary)
                                            .lineLimit(1)
                                    }
                                } else {
                                    Text("Sans projet")
                                        .font(.caption)
                                        .foregroundStyle(palette.textTertiary)
                                }
                            }
                            .width(min: 110, ideal: 150)

                            TableColumn("Durée", value: \.durationMinutes) { session in
                                Text(session.durationMinutes.formattedDurationKey)
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(palette.textPrimary)
                            }
                            .width(86)
                        }
                        .alternatingRowBackgrounds(.disabled)
                        .contextMenu(forSelectionType: PersistentIdentifier.self) { ids in
                            if let id = ids.first,
                               let session = visibleRows.first(where: { $0.persistentModelID == id }) ?? filtered.first(where: { $0.persistentModelID == id }) {
                                Button("Modifier") { onEdit(session) }
                                if showTrash {
                                    Button("Restaurer") { onRestore(session) }
                                } else {
                                    Button("Déplacer dans la corbeille", role: .destructive) { onTrash(session) }
                                }
                            }
                        } primaryAction: { ids in
                            if let id = ids.first,
                               let session = visibleRows.first(where: { $0.persistentModelID == id }) ?? filtered.first(where: { $0.persistentModelID == id }) {
                                onEdit(session)
                            }
                        }

                        Divider().overlay(palette.borderSubtle)

                        HStack(spacing: AevoraSpacing.sm) {
                            Text("\(filtered.count) sessions · \(totalMinutes.formattedDuration(locale: locale))")
                                .font(.caption.weight(.medium).monospacedDigit())
                                .foregroundStyle(palette.textSecondary)
                            if filtered.count > visibleRows.count {
                                Text("· \(visibleRows.count) affichées")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.textTertiary)
                            }
                            Spacer(minLength: AevoraSpacing.xs)
                            if filtered.count > visibleLimit {
                                Button("Plus") {
                                    additionalVisibleSessions += max(100, limit)
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: false, minHeight: 28))
                            }
                            if !showTrash && !showInspector {
                                ShareLink(
                                    item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                                    preview: SharePreview("Historique Aevora")
                                ) {
                                    Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(role: .focus, fullWidth: false, minHeight: 28))
                            }
                        }
                        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                        .padding(.vertical, AevoraSpacing.sm)
                        .background(palette.surfacePrimary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if showInspector {
                    Divider().overlay(palette.borderSubtle)
                    sessionInspector(
                        session: selectedSession ?? visibleRows.first,
                        totalMinutes: totalMinutes
                    )
                    .frame(width: 292)
                }
            }
        }
        .onChange(of: selectionSyncKey, initial: true) { _, key in
            guard let firstID = key.firstID else {
                selectedSessionID = nil
                return
            }
            if key.keepsSelection {
                return
            }
            selectedSessionID = firstID
        }
        .onChange(of: searchText) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: period) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: projectFilter) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: showTrash) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: limit) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: customStart) { _, _ in selectedDay = nil; chartSelection = nil; additionalVisibleSessions = 0 }
        .onChange(of: customEnd) { _, _ in selectedDay = nil; chartSelection = nil; additionalVisibleSessions = 0 }
    }

    @ViewBuilder
    private func sessionsFilterBar(totalMinutes: Int) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            HStack(spacing: AevoraSpacing.sm) {
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                .frame(maxWidth: 220)

                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(projectChoices) { project in
                        Group {
                            if project.id == "none" {
                                Text("Sans projet")
                            } else {
                                Text(verbatim: project.name)
                            }
                        }
                        .tag(project.id)
                    }
                }
                .frame(maxWidth: 220)

                Spacer(minLength: AevoraSpacing.xs)

                if let selectedDay {
                    Button {
                        self.selectedDay = nil
                        chartSelection = nil
                    } label: {
                        Label(selectedDay.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)), systemImage: "xmark.circle.fill")
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.statusText(for: .focus))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(palette.badgeFill(for: .focus), in: Capsule())
                    .accessibilityIdentifier("history.selectedDay")
                }

                HStack(spacing: 4) {
                    Text("\(filtered.count) sessions")
                    Text(verbatim: "·")
                    Text(totalMinutes.formattedDurationKey)
                }
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.textSecondary)
            }

            if period == .custom {
                HStack(spacing: AevoraSpacing.md) {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                    Spacer(minLength: 0)
                }
                .font(.caption)
            }
        }
        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
        .padding(.vertical, AevoraSpacing.sm)
        .background(palette.surfacePrimary.opacity(0.92))
    }

    @ViewBuilder
    private func sessionInspector(session: PomodoroSession?, totalMinutes: Int) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                if let session {
                    let projectName = session.sessionID.flatMap { metadata[$0]?.projectName }
                    AevoraSectionHeader(title: showTrash ? "Corbeille" : "Détails de la session")

                    SessionRecordedDetails(id: session.sessionID)
                    Text(session.title)
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    AevoraCardSurface(cornerRadius: AevoraRadius.compact, padding: AevoraSpacing.sm, secondary: true) {
                        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                            inspectorDetailRow(label: "Projet") {
                                if let projectName, !projectName.isEmpty {
                                    Text(verbatim: projectName)
                                } else {
                                    Text("Sans projet")
                                }
                            }
                            inspectorDetailRow(label: "Durée") {
                                Text(session.durationMinutes.formattedDurationKey)
                            }
                            inspectorDetailRow(label: "Date") {
                                Text(verbatim: session.startedAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened).locale(locale)))
                            }
                        }
                    }

                    VStack(spacing: AevoraSpacing.xs) {
                        if showTrash {
                            Button {
                                onRestore(session)
                            } label: {
                                Label("Restaurer", systemImage: "arrow.uturn.backward")
                            }
                            .buttonStyle(AevoraPrimaryButtonStyle(role: .recovery, fullWidth: true, minHeight: 36))
                        } else {
                            HStack(spacing: AevoraSpacing.xs) {
                                Button {
                                    onEdit(session)
                                } label: {
                                    Label("Modifier", systemImage: "pencil")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: 34))

                                Button(role: .destructive) {
                                    onTrash(session)
                                } label: {
                                    Label("Corbeille", systemImage: "trash")
                                }
                                .buttonStyle(AevoraSecondaryButtonStyle(role: .destructive, fullWidth: true, minHeight: 34))
                            }
                        }
                    }
                }

                if let session, !showTrash {
                    CalendarSessionPanel(session: session, compact: true)
                        .font(.caption)
                        .buttonStyle(.bordered)
                }

                Divider().overlay(palette.borderSubtle)

                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    AevoraSectionHeader(title: "Bilan")
                    HStack(spacing: 4) {
                        Text("\(filtered.count) sessions")
                        Text(verbatim: "·")
                        Text(totalMinutes.formattedDurationKey)
                    }
                    .font(.caption.weight(.medium).monospacedDigit())
                    .foregroundStyle(palette.textSecondary)

                    if !showTrash {
                        VStack(spacing: AevoraSpacing.xs) {
                            Button {
                                onOpenReport()
                            } label: {
                                Label("Consulter le bilan", systemImage: "doc.text")
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: 32))

                            ShareLink(
                                item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                                preview: SharePreview("Historique Aevora")
                            ) {
                                Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                            }
                            .buttonStyle(AevoraSecondaryButtonStyle(role: .focus, fullWidth: true, minHeight: 32))
                        }
                    }
                }
            }
            .padding(AevoraSpacing.md)
        }
        .background(palette.surfacePrimary)
    }

    private func inspectorDetailRow<Value: View>(label: LocalizedStringKey, @ViewBuilder value: () -> Value) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(palette.textTertiary)
            value()
                .font(.caption.weight(.medium).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
        }
    }
}
#endif

@MainActor
enum ManualSessionStore {
    static func save(id: UUID, title: String, start: Date, minutes: Int, projectID: UUID?, notes: String,
                     container: ModelContainer, now: Date = .now,
                     save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        let title = try TitleValidation.validateRequired(title).get()
        guard (1...100_000).contains(minutes), start.timeIntervalSince1970.isFinite,
              start.addingTimeInterval(Double(minutes) * 60) <= now, notes.utf8.count <= 32_768 else {
            throw LocalBackup.BackupError.invalid(String(localized: "Vérifie la date, la durée et la longueur des notes."))
        }
        let context = ModelContext(container)
        context.autosaveEnabled = false
        do {
            let existing = try context.fetch(FetchDescriptor<PomodoroSession>(predicate: #Predicate { $0.sessionID == id }))
            if !existing.isEmpty { return }
            var project: FocusProject?
            if let projectID {
                project = try context.fetch(FetchDescriptor<FocusProject>(predicate: #Predicate { $0.id == projectID })).first
                guard project != nil else { throw FocusStartPreparationError.projectMissing }
            }
            context.insert(PomodoroSession(title: title, startedAt: start, durationMinutes: minutes, sessionID: id))
            if let project {
                context.insert(SessionOrganization(sessionID: id, projectID: project.id, projectName: project.name))
            }
            var detail = WorkspaceArchive.Detail(id: id)
            detail.notes = notes
            try WorkspaceStore.stage(detail, in: context)
            try save(context)
        } catch {
            context.rollback()
            throw error
        }
    }
}

private struct ManualSessionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var sessions: [PomodoroSession]
    @State private var id = UUID()
    @State private var title = ""
    @State private var start = Date().addingTimeInterval(-1500)
    @State private var minutes = 25
    @State private var projectID: UUID?
    @State private var notes = ""
    @State private var saved = false
    @State private var error: String?
    @Environment(\.aevoraPalette) private var palette

    #if os(macOS)
    @MainActor
    private var macSheetHeight: CGFloat {
        let visibleHeight = NSScreen.main?.visibleFrame.height ?? 760
        return min(700, max(400, visibleHeight - 120))
    }
    #endif

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                    if saved {
                        AevoraCardSurface {
                            Label("Session enregistrée.", systemImage: "checkmark.circle.fill")
                                .font(.title2.weight(.semibold))
                                .foregroundStyle(palette.statusText(for: .focus))
                        }
                        if let session = sessions.first(where: { $0.sessionID == id }) {
                            CalendarSessionPanel(session: session)
                        }
                    } else {
                        sessionDetails
                        organizationDetails
                        notesDetails
                        if let error {
                            Label(error, systemImage: "exclamationmark.circle.fill")
                                .foregroundStyle(palette.statusText(for: .attention))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .frame(maxWidth: 720, alignment: .leading)
                .padding(.horizontal, AevoraSpacing.lg)
                .padding(.vertical, AevoraSpacing.xl)
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Ajouter une session")
            .safeAreaInset(edge: .bottom, spacing: 0) {
                HStack(spacing: AevoraSpacing.sm) {
                    if !saved {
                        Button("Annuler", role: .cancel) { dismiss() }
                            .keyboardShortcut(.cancelAction)
                    }
                    Spacer()
                    Button(saved ? "Terminer" : "Enregistrer") {
                        if saved { dismiss() } else { save() }
                    }
                    .disabled(!saved && (TitleValidation.normalize(title).isEmpty || start > .now || notes.utf8.count > 32_768))
                    .buttonStyle(AevoraPrimaryButtonStyle())
                    .keyboardShortcut(.defaultAction)
                }
                .padding(.horizontal, AevoraSpacing.xl)
                .padding(.vertical, AevoraSpacing.sm)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                .background(palette.surfacePrimary)
                .overlay(alignment: .top) { palette.borderSubtle.frame(height: 1) }
            }
        }
        #if os(macOS)
        .frame(width: 720, height: macSheetHeight)
        #else
        .presentationDetents([.large])
        #endif
    }

    private var sessionDetails: some View {
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                AevoraSectionHeader(title: "Session")
                TextField("Titre", text: $title)
                    .font(.title3.weight(.medium))
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("history.manualSession.title")
                Group {
                    #if os(macOS)
                    HStack(spacing: AevoraSpacing.md) {
                        DatePicker("Date", selection: $start, in: ...Date.now, displayedComponents: .date)
                        DatePicker("Heure", selection: $start, in: ...Date.now, displayedComponents: .hourAndMinute)
                    }
                    #else
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        DatePicker("Date", selection: $start, in: ...Date.now, displayedComponents: .date)
                        DatePicker("Heure", selection: $start, in: ...Date.now, displayedComponents: .hourAndMinute)
                    }
                    #endif
                }
                .datePickerStyle(.compact)
            }
        }
    }

    private var organizationDetails: some View {
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                AevoraSectionHeader(title: "Détails de la session")
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                        Text("Durée").font(.subheadline).foregroundStyle(palette.textSecondary)
                        Text("\(minutes) min").font(.title2.weight(.semibold)).monospacedDigit()
                    }
                    Spacer()
                    Stepper("Durée", value: $minutes, in: 1...100_000)
                        .labelsHidden()
                        .accessibilityLabel("Durée")
                        .accessibilityIdentifier("history.manualSession.duration")
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), alignment: .leading)],
                          alignment: .leading, spacing: AevoraSpacing.xs) {
                    ForEach([25, 50, 90, 120], id: \.self) { preset in
                        Button("\(preset) min") { minutes = preset }
                            .buttonStyle(.bordered)
                            .tint(minutes == preset ? palette.identityAccent : palette.textSecondary)
                    }
                }
                Picker("Projet", selection: $projectID) {
                    Text("Sans projet").tag(nil as UUID?)
                    ForEach(projects) { project in Text(project.name).tag(Optional(project.id)) }
                }
                .accessibilityIdentifier("history.manualSession.project")
            }
        }
    }

    private var notesDetails: some View {
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraSectionHeader(title: "Notes")
                TextEditor(text: $notes)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .frame(minHeight: 112)
                    .padding(AevoraSpacing.xs)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact))
                    .overlay(RoundedRectangle(cornerRadius: AevoraRadius.compact).stroke(palette.borderSubtle, lineWidth: 1))
                    .accessibilityIdentifier("history.manualSession.notes")
            }
        }
    }

    private func save() {
        do {
            try ManualSessionStore.save(id: id, title: title, start: start, minutes: minutes,
                                        projectID: projectID, notes: notes, container: context.container)
            CloudSyncService.shared.scheduleSync()
            saved = true
        } catch { self.error = error.localizedDescription }
    }
}

#Preview("Correction du titre") {
    HistoryTitleEditor(session: PomodoroSession(title: "Préparer la prochaine journée", startedAt: .now, durationMinutes: 25))
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
}

#Preview {
    HistoryScreen()
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        #if os(macOS)
        .frame(width: 580, height: 850)
        #endif
        .aevoraThemed()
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

#Preview("Historique — Bilan macOS") {
    if let container = makeHistoryWorkspacePreviewContainer() {
        HistoryScreen()
            .modelContainer(container)
            .frame(width: 900, height: 700)
            .aevoraThemed()
    }
}
#endif
