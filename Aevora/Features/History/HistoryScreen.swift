import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers

struct HistoryScreen: View {
    var onStartFocus: (() -> Void)? = nil

    init(onStartFocus: (() -> Void)? = nil, initiallyShowsSessions: Bool = false, initiallyShowsTrash: Bool = false) {
        self.onStartFocus = onStartFocus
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
    @State private var showTrash = false
    @State private var showsSessions = false
    @State private var showsRhythmDetails = false
    #if os(macOS)
    @State private var sessionSortOrder = [KeyPathComparator(\PomodoroSession.startedAt, order: .reverse)]
    @State private var additionalVisibleSessions = 0
    #else
    @State private var selectedHeatmapDay: HistoryHeatmapDay?
    @State private var additionalMobileSessions = 0
    #endif
    @State private var heatmapYearOffset = 0
    private var showsOverview: Bool {
        !showsSessions && !showTrash
    }
    @State private var deletingSession: PomodoroSession?
    @State private var operationError: String?
    @State private var projectFilter = ""
    private var deletedIDs: Set<UUID> { Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID)) }
    private var sessions: [PomodoroSession] {
        let deleted = deletedIDs
        return storedSessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
    }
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
    @State private var reportPreviewText: String?
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                history(at: context.date)
            }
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
            .sheet(item: $editingSession) { session in
                HistoryTitleEditor(session: session)
            }
            .sheet(isPresented: Binding(get: { reportPreviewText != nil }, set: { if !$0 { reportPreviewText = nil } })) {
                if let reportText = reportPreviewText {
                    HistoryReportSheet(reportText: reportText)
                }
            }
            .onAppear {
                guard !hasLoadedPreferences else { return }
                period = HistoryPeriod(rawValue: historyDefaultPeriod) ?? .all
                hasLoadedPreferences = true
            }
            .onChange(of: historyDefaultPeriod) { _, value in
                period = HistoryPeriod(rawValue: value) ?? .all
                selectedDay = nil
                chartSelection = nil
            }
            .searchable(text: $searchText, prompt: "Rechercher une session")
        }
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
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        let deleted = deletedIDs
        let visible = showTrash ? storedSessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false } : sessions
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let filtered = HistorySearch.filter(visible, query: query).filter { session in
            let project = session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
            return (projectFilter.isEmpty || projectFilter == project)
                && (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: monthly ? .month : .day) } ?? true)
                && (period == .all || interval.map { session.startedAt >= $0.start && session.startedAt < $0.end } == true)
        }
        let projectChoices = HistoryProjectSummary.summaries(sessions: visible, organization: organization)
        let limit = [10, 30, 50, 100].contains(historyDisplayLimit) ? historyDisplayLimit : 30
        return HistorySessionsWorkspace(
            filtered: filtered,
            projectChoices: projectChoices,
            metadata: metadata,
            organization: organization,
            limit: limit,
            showTrash: showTrash,
            hasAnySessions: !sessions.isEmpty,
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
                let projects = HistoryProjectSummary.summaries(sessions: filtered, organization: organization)
                let taskEstimates = HistoryTaskEstimateSummary.summaries(sessions: filtered, organization: organization, tasks: tasks)
                reportPreviewText = HistoryExport.reportText(
                    periodTitle: period.localizedTitle(locale: locale),
                    interval: interval,
                    calendar: calendar,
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
        let today = HistorySummary(sessions: sessions, date: now, calendar: calendar)
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        let deleted = deletedIDs
        let visible = showTrash ? storedSessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false } : sessions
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
        let projectTotals = HistoryProjectSummary.summaries(sessions: filtered, organization: organization)
        let projectChoices = HistoryProjectSummary.summaries(sessions: visible, organization: organization)
        let averages = HistoryAverageSummary(sessions: filtered, interval: selectedDay == nil ? interval : nil, calendar: calendar)
        let weekdayBreakdown = HistoryWeekdaySummary.breakdown(sessions: filtered, calendar: calendar)
        let hourBreakdown = HistoryHourSummary.breakdown(sessions: filtered, calendar: calendar)
        let taskEstimates = HistoryTaskEstimateSummary.summaries(sessions: filtered, organization: organization, tasks: tasks)
        let restWeekdays = RestWeekdays.parse(restWeekdaysRaw)
        let weeklyGoal = HistoryWeeklyGoalSummary(sessions: sessions, weeklyGoalMinutes: weeklyGoalMinutes, restWeekdays: restWeekdays, now: now, calendar: calendar)
        let heatmapReference = calendar.date(byAdding: .year, value: heatmapYearOffset, to: now) ?? now
        let heatmapDays = showTrash ? [] : HistoryHeatmap.year(sessions: matching, referenceDate: heatmapReference, calendar: calendar)
        let activeProjectFilterName = projectChoices.first { $0.id == projectFilter }?.name
        #if os(macOS)
        let comparison = (!showTrash && selectedDay == nil)
            ? HistoryComparison(sessions: matching, period: period, now: now, calendar: calendar, customInterval: interval)
            : nil
        return macHistoryOverview(
            today: today,
            week: week,
            monthly: monthly,
            chartUnit: chartUnit,
            calendar: calendar,
            interval: interval,
            filtered: filtered,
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
            onOpenReport: {
                reportPreviewText = HistoryExport.reportText(
                    periodTitle: period.localizedTitle(locale: locale),
                    interval: interval,
                    calendar: calendar,
                    projectFilterName: activeProjectFilterName,
                    searchQuery: query,
                    averages: averages,
                    projects: projectTotals,
                    taskEstimates: taskEstimates
                )
            }
        )
        #else
        let recent = Array(filtered.prefix(limit))
        let days = Dictionary(grouping: recent) { calendar.startOfDay(for: $0.startedAt) }
        let reportText = HistoryExport.reportText(
            periodTitle: period.localizedTitle(locale: locale),
            interval: interval,
            calendar: calendar,
            projectFilterName: activeProjectFilterName,
            searchQuery: query,
            averages: averages,
            projects: projectTotals,
            taskEstimates: taskEstimates
        )
        return historyList(today: today, week: week, monthly: monthly, chartUnit: chartUnit, calendar: calendar, interval: interval, filtered: filtered, matching: matching, projectChoices: projectChoices, projectTotals: projectTotals, averages: averages, weekdayBreakdown: weekdayBreakdown, hourBreakdown: hourBreakdown, taskEstimates: taskEstimates, weeklyGoal: weeklyGoal, heatmapDays: heatmapDays, heatmapReference: heatmapReference, now: now, days: days, metadata: metadata, reportText: reportText, limit: limit)
        #endif
    }

    #if !os(macOS)
    // The session browser deliberately does not build charts, heatmaps or rhythm summaries.
    private func mobileSessions(at now: Date) -> some View {
        let calendar = localCalendar
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        let deleted = deletedIDs
        let visible = showTrash ? storedSessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false } : sessions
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
                    ForEach(HistoryProjectSummary.summaries(sessions: visible, organization: organization)) { project in
                        Text(project.id == "none" ? String(localized: "Sans projet") : project.name).tag(project.id)
                    }
                }
                if period == .custom {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                }
                if selectedDay != nil {
                    Button("Effacer la sélection") { selectedDay = nil; chartSelection = nil }
                }
                LabeledContent("Total", value: String(localized: "\(filtered.count) sessions · \(filtered.reduce(0) { $0 + $1.durationMinutes }.formattedDuration(locale: locale))", locale: locale))
            }
            if showTrash {
                Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            if filtered.isEmpty {
                ContentUnavailableView(searchText.isEmpty ? "Pas encore de session" : "Aucun résultat", systemImage: showTrash ? "trash" : "clock")
            }
            ForEach(days.keys.sorted(by: >), id: \.self) { day in
                Section(day.formatted(date: .complete, time: .omitted)) {
                    ForEach(days[day] ?? []) { session in
                        VStack(alignment: .leading, spacing: 8) {
                            Button { editingSession = session } label: { SessionRow(session: session) }
                                .buttonStyle(.plain)
                                .accessibilityHint("Corriger le titre ou le projet de cette session")
                            if let name = session.sessionID.flatMap({ metadata[$0]?.projectName }), !name.isEmpty {
                                Text(name).font(.subheadline).foregroundStyle(.secondary)
                            }
                            Menu {
                                if showTrash {
                                    Button("Restaurer") { setDeleted(false, session: session) }
                                } else {
                                    Button("Modifier") { editingSession = session }
                                    Button("Déplacer dans la corbeille", role: .destructive) { deletingSession = session }
                                }
                            } label: {
                                Label("Modifier", systemImage: "ellipsis.circle").frame(minHeight: 44)
                            }
                        }
                        .swipeActions(allowsFullSwipe: false) {
                            if showTrash {
                                Button("Restaurer") { setDeleted(false, session: session) }.tint(.green)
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
                    ShareLink(item: HistoryCSV(records: HistoryExport.records(sessions: filtered, organization: organization)), preview: SharePreview("Historique Aevora")) {
                        Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
    }

    private func historyList(today: HistorySummary, week: [HistoryDaySummary], monthly: Bool, chartUnit: Calendar.Component, calendar: Calendar, interval: DateInterval?, filtered: [PomodoroSession], matching: [PomodoroSession], projectChoices: [HistoryProjectSummary], projectTotals: [HistoryProjectSummary], averages: HistoryAverageSummary, weekdayBreakdown: [HistoryWeekdaySummary], hourBreakdown: [HistoryHourSummary], taskEstimates: [HistoryTaskEstimateSummary], weeklyGoal: HistoryWeeklyGoalSummary?, heatmapDays: [HistoryHeatmapDay], heatmapReference: Date, now: Date, days: [Date: [PomodoroSession]], metadata: [UUID: SessionOrganization], reportText: String, limit: Int) -> some View {
        List {
            if showTrash {
                Section {
                    Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            if !showTrash {
            Section("Aujourd’hui") {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 24) { summaryCards(today) }
                    VStack(alignment: .leading, spacing: 20) { summaryCards(today) }
                }
                .padding(.vertical, 12)
                if dailyGoalMinutes > 0 {
                    VStack(alignment: .leading, spacing: 8) {
                        LabeledContent("Objectif quotidien", value: String(localized: "\(today.minutes) / \(dailyGoalMinutes) min", locale: locale))
                            .font(.subheadline)
                        ProgressView(value: Double(min(today.minutes, dailyGoalMinutes)), total: Double(dailyGoalMinutes))
                            .accessibilityLabel("Objectif quotidien")
                            .accessibilityValue("\(today.minutes) minutes sur \(dailyGoalMinutes)")
                    }.padding(.vertical, 8)
                }
                if let weeklyGoal {
                    VStack(alignment: .leading, spacing: 8) {
                        LabeledContent("Objectif hebdomadaire", value: String(localized: "\(weeklyGoal.recordedMinutes.formattedDuration(locale: locale)) / \(weeklyGoal.weeklyGoalMinutes.formattedDuration(locale: locale))", locale: locale))
                            .font(.subheadline)
                        ProgressView(value: weeklyGoal.progress)
                            .accessibilityLabel("Objectif hebdomadaire")
                            .accessibilityValue(String(localized: "\(weeklyGoal.recordedMinutes) minutes sur \(weeklyGoal.weeklyGoalMinutes)", locale: locale))
                        HStack(spacing: 8) {
                            Text("Jours actifs cette semaine : \(weeklyGoal.activeDays)")
                                .font(.caption).foregroundStyle(.secondary)
                            if weeklyGoal.isTodayRestDay {
                                Spacer(minLength: 4)
                                Label("Jour de repos", systemImage: "leaf")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }.padding(.vertical, 8)
                }
            }
            Section(period != .all && period != .today ? period.titleKey : LocalizedStringKey("Les 7 derniers jours")) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(week.reduce(0) { $0 + $1.minutes }.formattedDurationKey)
                        .font(.title2.weight(.semibold)).monospacedDigit()
                    if monthly {
                        Text("Minutes par mois ; les mois aux bornes sont limités aux dates choisies.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Chart(week) { day in
                        BarMark(x: .value(monthly ? "Mois" : "Jour", day.date, unit: chartUnit, calendar: calendar),
                                y: .value("Minutes", day.minutes))
                            .foregroundStyle(Color.accentColor.opacity(selectedDay == nil || selectedDay == day.date ? 1 : 0.25))
                            .cornerRadius(4)
                            .accessibilityLabel(monthly ? day.date.formatted(.dateTime.month(.wide).year().locale(locale)) : day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                            .accessibilityValue("\(day.minutes) minutes")
                    }
                    .frame(height: 140)
                    .chartYScale(domain: 0...max(30, week.map(\.minutes).max() ?? 0))
                    .chartXAxis {
                        AxisMarks(values: .automatic(desiredCount: 7)) { _ in
                            AxisValueLabel(format: monthly ? .dateTime.month(.abbreviated).year() : period == .month || period == .custom ? .dateTime.day().month() : .dateTime.weekday(.narrow))
                        }
                    }
                    .chartXSelection(value: $chartSelection)
                    .onChange(of: chartSelection) { _, date in
                        guard let date,
                              week.contains(where: { calendar.isDate($0.date, equalTo: date, toGranularity: chartUnit) }) else { return }
                        selectedDay = calendar.dateInterval(of: chartUnit, for: date)?.start
                    }
                    Menu {
                        Button("Toute la période") { selectedDay = nil; chartSelection = nil }
                        ForEach(week) { day in
                            Button("\(day.date.formatted((monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale))) · \(day.minutes) min") {
                                selectedDay = day.date
                            }
                        }
                    } label: {
                        Label(selectedDay.map { $0.formatted((monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale)) } ?? (monthly ? String(localized: "Choisir un mois", locale: locale) : String(localized: "Choisir une journée", locale: locale)),
                              systemImage: "calendar")
                    }
                    if selectedDay != nil {
                        Button("Effacer la sélection") { selectedDay = nil; chartSelection = nil }
                            .font(.subheadline)
                    }
                }
                .padding(.vertical, 12)
            }
            }
            Section {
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
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                if period == .custom {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                }
                if let interval {
                    Text("Du \(interval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) au \(interval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) · \(calendar.timeZone.identifier)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent("Total", value: String(localized: "\(filtered.count) sessions · \(filtered.reduce(0) { $0 + $1.durationMinutes }.formattedDuration(locale: locale))", locale: locale))
                    .foregroundStyle(.secondary)
            }
            if !showTrash && selectedDay == nil,
               let comparison = HistoryComparison(sessions: matching,
                                                  period: period, now: now, calendar: calendar, customInterval: interval) {
                Section("Comparaison") {
                    LabeledContent("Période actuelle", value: String(localized: "\(comparison.current.count) sessions · \(comparison.current.minutes.formattedDuration(locale: locale))", locale: locale))
                    LabeledContent("Période précédente", value: String(localized: "\(comparison.previous.count) sessions · \(comparison.previous.minutes.formattedDuration(locale: locale))", locale: locale))
                    comparisonDeltaRow(current: comparison.current.minutes, previous: comparison.previous.minutes)
                    Text(period == .custom
                         ? "Période choisie complète et les \(comparison.dayCount) jours calendaires immédiatement précédents."
                         : "Les \(comparison.dayCount) premiers jours de chaque période, journée en cours incluse, limités à la période la plus courte.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Référence : \(comparison.previousInterval.start.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))) – \(comparison.previousInterval.end.addingTimeInterval(-1).formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))). Mêmes filtres tâche et projet. Durée attribuée au jour de départ, même après minuit.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if !showTrash && !heatmapDays.isEmpty {
                Section {
                    NavigationLink {
                        List { heatmapSection(days: heatmapDays, calendar: calendar, referenceDate: heatmapReference) }
                            .navigationTitle("Historique")
                    } label: {
                        Label("Activité annuelle · \(heatmapReference.formatted(Date.FormatStyle().year().locale(locale)))", systemImage: "calendar")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            if !showTrash && !filtered.isEmpty {
                Section {
                    NavigationLink {
                        List { rhythmsSection(averages: averages, weekdays: weekdayBreakdown, hours: hourBreakdown) }
                            .navigationTitle("Rythmes et moyennes")
                    } label: {
                        Label("Rythmes et moyennes", systemImage: "chart.bar")
                    }
                }
            }
            if !showTrash && !projectTotals.isEmpty {
                Section("Répartition par projet") {
                    ForEach(projectTotals) { project in
                        LabeledContent {
                            Text("\(project.count) sessions · \(project.minutes.formattedDuration(locale: locale))")
                        } label: {
                            if project.id == "none" {
                                Text("Sans projet")
                            } else {
                                Text(verbatim: project.name)
                            }
                        }
                    }
                }
            }
            if !showTrash && !taskEstimates.isEmpty {
                taskEstimatesSection(taskEstimates)
            }
            if filtered.isEmpty {
                ContentUnavailableView {
                    Label(showTrash ? "Aucune session supprimée" : sessions.isEmpty ? "Pas encore de session" : "Aucun résultat", systemImage: showTrash ? "trash" : "clock")
                } description: {
                    Text(showTrash ? "Les sessions supprimées restent récupérables ici. Vérifie les filtres si tu en attends une." : sessions.isEmpty ? "Tes concentrations enregistrées apparaîtront ici." : "Essaie une autre tâche ou période.")
                } actions: {
                    if sessions.isEmpty && !showTrash {
                        if let onStartFocus { Button("Préparer une concentration", action: onStartFocus) }
                    } else {
                        Button("Effacer les filtres") {
                            searchText = ""
                            projectFilter = ""
                            selectedDay = nil
                            chartSelection = nil
                            period = .all
                        }
                    }
                }
            } else {
                Section {
                    if !showTrash {
                        Button {
                            reportPreviewText = reportText
                        } label: {
                            Label("Consulter le bilan", systemImage: "doc.text")
                        }
                        ShareLink(
                            item: reportText,
                            preview: SharePreview("Bilan Aevora")
                        ) {
                            Label("Partager le bilan", systemImage: "square.and.arrow.up.on.square")
                        }
                        ShareLink(
                            item: HistoryCSV(records: HistoryExport.records(sessions: filtered, organization: organization)),
                            preview: SharePreview("Historique Aevora")
                        ) {
                            Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                        }
                    }
                    if filtered.count > limit {
                        Text("Les \(limit) sessions les plus récentes sont affichées. Les totaux et l’export incluent tous les résultats.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onChange(of: customStart) { _, _ in selectedDay = nil; chartSelection = nil }
        .onChange(of: customEnd) { _, _ in selectedDay = nil; chartSelection = nil }
        .buttonStyle(.borderless)
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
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

                        if filtered.isEmpty {
                            macHistoryEmptyState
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
            }
            .background(palette.canvas)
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
                item: HistoryCSV(records: HistoryExport.records(sessions: filtered, organization: organization)),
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
                            Text("· \(today.count) sessions")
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
                        .accessibilityValue("\(today.minutes) minutes sur \(dailyGoalMinutes)")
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
                        .accessibilityValue(String(localized: "\(weeklyGoal.recordedMinutes) minutes sur \(weeklyGoal.weeklyGoalMinutes)", locale: locale))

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
                        .accessibilityValue("\(day.minutes) minutes")
                    }

                    if showGoalRule {
                        RuleMark(y: .value("Objectif quotidien", dailyGoalMinutes))
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                            .foregroundStyle(palette.progressColor(for: .recovery).opacity(0.75))
                    }
                }
                .frame(height: 152)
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
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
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
                        .accessibilityLabel(String(localized: "\(item.hour) h", locale: locale))
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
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
                            LabeledContent(item.fullName, value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
                                .font(.footnote)
                        }
                        let activeHours = hours.filter { $0.count > 0 }
                        if !activeHours.isEmpty {
                            Divider()
                                .overlay(palette.borderSubtle)
                            ForEach(activeHours) { item in
                                LabeledContent(String(localized: "\(item.hour) h", locale: locale), value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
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

    private var macHistoryEmptyState: some View {
        let isCompletelyEmpty = sessions.isEmpty && !showTrash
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

    @ViewBuilder
    private func summaryCards(_ summary: HistorySummary) -> some View {
        SummaryCard(title: "Aujourd’hui", value: summary.minutes.formattedDuration(locale: locale), symbol: "timer")
        SummaryCard(title: "Sessions du jour", value: String(summary.count), symbol: "checkmark.circle")
    }

    @ViewBuilder
    private func comparisonDeltaRow(current: Int, previous: Int) -> some View {
        let delta = current - previous
        let symbol = delta > 0 ? "arrow.up.right" : delta < 0 ? "arrow.down.right" : "equal"
        let tint: Color = delta > 0 ? .green : delta < 0 ? .orange : .secondary
        let deltaText: String = {
            if delta > 0 { return "+\(delta.formattedDuration(locale: locale))" }
            if delta < 0 { return "−\(abs(delta).formattedDuration(locale: locale))" }
            return String(localized: "Égal", locale: locale)
        }()
        LabeledContent("Évolution") {
            Label(deltaText, systemImage: symbol)
                .font(.subheadline.weight(.medium).monospacedDigit())
                .foregroundStyle(tint)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(tint.opacity(0.12), in: Capsule())
        }
    }

    private func heatmapColor(for level: Int) -> Color {
        switch level {
        case 1: Color.accentColor.opacity(0.28)
        case 2: Color.accentColor.opacity(0.52)
        case 3: Color.accentColor.opacity(0.76)
        case 4: Color.accentColor
        default: Color.secondary.opacity(0.14)
        }
    }

    #if !os(macOS)
    @ViewBuilder
    private func heatmapSection(days: [HistoryHeatmapDay], calendar: Calendar, referenceDate: Date) -> some View {
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        let activeDays = days.filter { $0.minutes > 0 }.count
        let totalMinutes = days.reduce(0) { $0 + $1.minutes }
        let yearLabel = referenceDate.formatted(Date.FormatStyle().year().locale(locale))
        Section("Activité annuelle · \(yearLabel)") {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Button("Précédent", systemImage: "chevron.left") { heatmapYearOffset -= 1; selectedHeatmapDay = nil }
                    Button("Suivant", systemImage: "chevron.right") { heatmapYearOffset += 1; selectedHeatmapDay = nil }
                        .disabled(heatmapYearOffset >= 0)
                    Text("\(activeDays) jours actifs · \(totalMinutes.formattedDuration(locale: locale))")
                        .font(.subheadline.weight(.medium).monospacedDigit())
                    Spacer(minLength: 8)
                    if selectedHeatmapDay != nil {
                        Button("Effacer") { selectedHeatmapDay = nil }
                            .font(.caption)
                    }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 3) {
                        VStack(spacing: 3) {
                            Color.clear.frame(width: 44, height: 20)
                            ForEach(0..<7, id: \.self) { offset in
                                let weekday = (calendar.firstWeekday - 1 + offset) % 7
                                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                            }
                        }
                        .accessibilityHidden(true)
                        ForEach(columns.indices, id: \.self) { columnIndex in
                            VStack(spacing: 3) {
                                let monthStart = columns[columnIndex].compactMap { $0 }.first {
                                    calendar.component(.day, from: $0.date) == 1
                                }
                                Text(monthStart?.date.formatted(.dateTime.month(.abbreviated).locale(locale)) ?? "")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .fixedSize()
                                    .frame(width: 44, height: 20, alignment: .leading)
                                    .accessibilityHidden(true)
                                ForEach(0..<columns[columnIndex].count, id: \.self) { rowIndex in
                                    if let day = columns[columnIndex][rowIndex] {
                                        let isSelected = selectedHeatmapDay?.date == day.date
                                        Button {
                                            selectedHeatmapDay = isSelected ? nil : day
                                        } label: {
                                            RoundedRectangle(cornerRadius: 2.5)
                                                .fill(heatmapColor(for: day.level))
                                                .overlay {
                                                    if isSelected {
                                                        RoundedRectangle(cornerRadius: 2.5)
                                                            .strokeBorder(Color.primary, lineWidth: 1.5)
                                                    }
                                                }
                                                .frame(width: 44, height: 44)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(day.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                                        .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale))", locale: locale))
                                    } else {
                                        Color.clear.frame(width: 44, height: 44)
                                            .accessibilityHidden(true)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                if let picked = selectedHeatmapDay {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .foregroundStyle(Color.accentColor)
                            .accessibilityHidden(true)
                        Text(picked.date.formatted(Date.FormatStyle(date: .complete, time: .omitted).locale(locale)))
                            .font(.caption.weight(.medium))
                        Spacer(minLength: 8)
                        Text("\(picked.count) sessions · \(picked.minutes.formattedDuration(locale: locale))")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
                }
                HStack(spacing: 6) {
                    Text("Moins")
                        .font(.caption2).foregroundStyle(.secondary)
                    ForEach(0...4, id: \.self) { level in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(heatmapColor(for: level))
                            .frame(width: 10, height: 10)
                            .accessibilityHidden(true)
                    }
                    Text("Plus")
                        .font(.caption2).foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                }
                Text("Niveaux : 0, 1–29, 30–59, 60–119 et 120+ min par jour, selon les filtres tâche et projet. Aucune série obligatoire.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 6)
        }
    }
    #endif

    @ViewBuilder
    private func rhythmsSection(
        averages: HistoryAverageSummary,
        weekdays: [HistoryWeekdaySummary],
        hours: [HistoryHourSummary]
    ) -> some View {
        Section("Rythmes et moyennes") {
            if let averageSession = averages.averageSessionMinutes {
                LabeledContent("Durée moyenne", value: Int(averageSession.rounded()).formattedDuration(locale: locale))
            }
            if let periodDays = averages.periodDayCount {
                LabeledContent("Jours actifs", value: String(localized: "\(averages.activeDayCount) sur \(periodDays)", locale: locale))
            } else {
                LabeledContent("Jours actifs", value: String(averages.activeDayCount))
            }
            if let averageActiveDay = averages.averageActiveDayMinutes {
                LabeledContent("Moyenne par jour actif", value: Int(averageActiveDay.rounded()).formattedDuration(locale: locale))
            }
            if let averagePeriodDay = averages.averagePeriodDayMinutes,
               let periodDays = averages.periodDayCount, periodDays > 1 {
                LabeledContent("Moyenne par jour sur la période", value: Int(averagePeriodDay.rounded()).formattedDuration(locale: locale))
            }
            DisclosureGroup("Répartition hebdomadaire et horaire") {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Par jour de la semaine")
                        .font(.subheadline.weight(.medium))
                    Chart(weekdays) { item in
                        BarMark(
                            x: .value("Jour", item.shortSymbol),
                            y: .value("Minutes", item.minutes)
                        )
                        .foregroundStyle(Color.accentColor)
                        .cornerRadius(4)
                        .accessibilityLabel(item.fullName)
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
                    }
                    .frame(height: 110)
                    .chartYScale(domain: 0...max(30, weekdays.map(\.minutes).max() ?? 0))

                    DisclosureGroup("Tableau par jour de la semaine") {
                        ForEach(weekdays) { item in
                            LabeledContent(item.fullName, value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
                                .font(.footnote)
                        }
                    }

                    Text("Par heure de départ")
                        .font(.subheadline.weight(.medium))
                        .padding(.top, 4)
                    Chart(hours) { item in
                        BarMark(
                            x: .value("Heure", item.hour),
                            y: .value("Minutes", item.minutes)
                        )
                        .foregroundStyle(Color.accentColor)
                        .cornerRadius(2)
                        .accessibilityLabel(String(localized: "\(item.hour) h", locale: locale))
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
                    }
                    .frame(height: 110)
                    .chartXScale(domain: 0...23)
                    .chartXAxis {
                        AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                            AxisGridLine()
                            AxisValueLabel {
                                if let hour = value.as(Int.self) {
                                    Text("\(hour) h")
                                }
                            }
                        }
                    }
                    .chartYScale(domain: 0...max(30, hours.map(\.minutes).max() ?? 0))

                    let activeHours = hours.filter { $0.count > 0 }
                    if !activeHours.isEmpty {
                        DisclosureGroup("Tableau par heure") {
                            ForEach(activeHours) { item in
                                LabeledContent(String(localized: "\(item.hour) h", locale: locale), value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", locale: locale))
                                    .font(.footnote)
                            }
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            Text("Moyennes calculées sur les sessions affichées ; les jours sans session sont inclus dans la moyenne de période. Répartition fondée sur l’heure locale de départ, sans découpage historique.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func taskEstimatesSection(_ items: [HistoryTaskEstimateSummary]) -> some View {
        Section("Estimations et réalisé") {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.title)
                                .font(.subheadline.weight(.medium))
                            if !item.projectName.isEmpty {
                                Text(verbatim: item.projectName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 2) {
                            if let estimated = item.estimatedSessions {
                                Text("\(item.completedSessions) / \(estimated) sessions")
                                    .font(.subheadline.monospacedDigit())
                            } else {
                                Text("\(item.completedSessions) sessions · Sans estimation")
                                    .font(.subheadline.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            Text(item.recordedMinutes.formattedDurationKey)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let estimated = item.estimatedSessions {
                        ProgressView(value: Double(min(item.completedSessions, estimated)), total: Double(estimated))
                            .accessibilityLabel(item.title)
                            .accessibilityValue(String(localized: "\(item.completedSessions) / \(estimated) sessions", locale: locale))
                    }
                }
                .padding(.vertical, 4)
            }
            Text("Estimations exprimées en nombre de sessions, sans conversion en temps mesuré. Les durées conservées sont arrondies à la minute supérieure.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct HistoryTitleEditor: View {
    let session: PomodoroSession
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var saveError: String?
    @State private var projectChoice = "keep"
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]

    init(session: PomodoroSession) {
        self.session = session
        // Seed the draft once; cancellation never mutates the stored session.
        _title = State(initialValue: session.title)
    }

    private var trimmedTitle: String {
        TitleValidation.normalize(title)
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
                Section("Titre de la session") {
                    TextField("Titre", text: $title)
                    if !trimmedTitle.isEmpty,
                       case .tooLongUTF8 = validationIssue,
                       let message = validationIssue?.localizedDescription {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text("Cette correction concerne uniquement l’historique. La durée mesurée et l’événement Calendrier sont conservés.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Attribution") {
                    Picker("Projet", selection: $projectChoice) {
                        Text("Conserver l’attribution actuelle").tag("keep")
                        Text("Sans projet").tag("")
                        ForEach(projects) { Text($0.name).tag($0.id.uuidString) }
                    }
                    Text("La tâche d’origine et le temps mesuré sont conservés. Une correction du projet s’applique uniquement à cette session.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let saveError {
                    Section("Enregistrement impossible") {
                        Text(saveError).foregroundStyle(.secondary)
                        Text("Ton brouillon est conservé. Réessaie avec Enregistrer.")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Corriger le titre")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }
                        .disabled(validationIssue != nil)
                }
            }
        }
        .frame(minWidth: 300, minHeight: 280)
    }

    private func save() {
        do {
            try OrganizationStore.correctHistory(trimmedTitle, projectChoice: projectChoice,
                                                  session: session, in: modelContext)
            saveError = nil
            dismiss()
        } catch { saveError = error.localizedDescription }
    }
}

private struct HistoryCSV: Transferable {
    let records: [HistoryExport.Record]

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { item in
            await Task.detached(priority: .userInitiated) {
                Data(HistoryExport.csv(records: item.records).utf8)
            }.value
        }
        .suggestedFileName("Aevora.csv")
    }
}

private struct HistoryReportSheet: View {
    let reportText: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(verbatim: reportText)
                        .font(.callout)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 14))
                    Text("Bilan généré localement à partir des mêmes filtres et totaux que l’écran Historique.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
            }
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

private struct SummaryCard: View {
    let title: LocalizedStringKey
    let value: String
    let symbol: String

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(value).font(.system(.title, weight: .semibold).monospacedDigit())
                Text(title).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct SessionRow: View {
    let session: PomodoroSession

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark")
                .font(.caption.weight(.bold)).foregroundStyle(.secondary)
                .frame(width: 34, height: 34)
                .background(.quaternary, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title).font(.subheadline.weight(.medium))
                Text(session.startedAt, format: .dateTime.day().month().year().hour().minute())
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(session.durationMinutes.formattedDurationKey)
                .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

private extension HistoryPeriod {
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
        switch self {
        case .all: String(localized: "Tout", locale: locale)
        case .today: String(localized: "Aujourd’hui", locale: locale)
        case .week: String(localized: "Cette semaine", locale: locale)
        case .month: String(localized: "Ce mois", locale: locale)
        case .year: String(localized: "Cette année", locale: locale)
        case .custom: String(localized: "Personnalisée", locale: locale)
        }
    }
}

private extension Bundle {
    static func aevoraLocalized(for locale: Locale) -> Bundle {
        let candidates = [
            locale.identifier.replacingOccurrences(of: "_", with: "-"),
            locale.language.languageCode?.identifier
        ].compactMap { $0 }
        for code in candidates {
            if let path = Bundle.main.path(forResource: code, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return bundle
            }
        }
        return .main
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

#if os(macOS)
private struct HistoryHeatmapCard: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @State private var selectedDay: HistoryHeatmapDay?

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
                                            .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration(locale: locale))", locale: locale))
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

                    HStack(spacing: 6) {
                        Text("Moins")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                        ForEach(0...4, id: \.self) { level in
                            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                                .fill(cellColor(for: level))
                                .frame(width: 11, height: 11)
                                .accessibilityHidden(true)
                        }
                        Text("Plus")
                            .font(.caption2)
                            .foregroundStyle(palette.textTertiary)
                        Spacer(minLength: 4)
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

    let filtered: [PomodoroSession]
    let projectChoices: [HistoryProjectSummary]
    let metadata: [UUID: SessionOrganization]
    let organization: [SessionOrganization]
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
        let sorted = filtered.sorted(using: sortOrder)
        let visibleLimit = limit + additionalVisibleSessions
        let visibleRows = Array(sorted.prefix(visibleLimit))
        let totalMinutes = filtered.reduce(0) { $0 + $1.durationMinutes }
        let selectedSession = selectedSessionID.flatMap { id in
            filtered.first(where: { $0.persistentModelID == id })
        }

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
                        .contextMenu(forSelectionType: PersistentIdentifier.self) { ids in
                            if let id = ids.first, let session = filtered.first(where: { $0.persistentModelID == id }) {
                                Button("Modifier") { onEdit(session) }
                                if showTrash {
                                    Button("Restaurer") { onRestore(session) }
                                } else {
                                    Button("Déplacer dans la corbeille", role: .destructive) { onTrash(session) }
                                }
                            }
                        } primaryAction: { ids in
                            if let id = ids.first, let session = filtered.first(where: { $0.persistentModelID == id }) {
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
                                    item: HistoryCSV(records: HistoryExport.records(sessions: filtered, organization: organization)),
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
        .onChange(of: filtered.map(\.persistentModelID), initial: true) { _, ids in
            guard let firstID = ids.first else {
                selectedSessionID = nil
                return
            }
            if let currentID = selectedSessionID, ids.contains(currentID) {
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
                                item: HistoryCSV(records: HistoryExport.records(sessions: filtered, organization: organization)),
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
        .tint(.blue)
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
