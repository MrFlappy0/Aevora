import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers

struct HistoryScreen: View {
    var onStartFocus: (() -> Void)? = nil

    init(onStartFocus: (() -> Void)? = nil, initiallyShowsSessions: Bool = false) {
        self.onStartFocus = onStartFocus
        // Initial destination only; subsequent navigation belongs to this window.
        _showsSessions = State(initialValue: initiallyShowsSessions)
    }

    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var storedSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query private var tasks: [FocusTask]
    @Environment(\.modelContext) private var modelContext
    @State private var showTrash = false
    @State private var showsSessions = false
    @State private var selectedSessionID: PersistentIdentifier?
    #if os(macOS)
    @State private var sessionSortOrder = [KeyPathComparator(\PomodoroSession.startedAt, order: .reverse)]
    @State private var additionalVisibleSessions = 0
    #endif
    @State private var heatmapYearOffset = 0
    private var showsOverview: Bool {
        #if os(macOS)
        !showsSessions && !showTrash
        #else
        !showTrash
        #endif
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
    @State private var selectedHeatmapDay: HistoryHeatmapDay?
    @State private var reportPreviewText: String?

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                history(at: context.date)
            }
            .navigationTitle(showTrash ? "Corbeille" : "Historique")
            .toolbar {
                #if os(macOS)
                ToolbarItem(placement: .principal) {
                    Picker("Historique", selection: $showsSessions) {
                        Text("Bilan").tag(false)
                        Text("Sessions").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                    .disabled(showTrash)
                }
                #endif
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
            .searchable(text: $searchText, prompt: "Rechercher une tâche")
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
        historyOverview(at: now)
        #endif
    }

    #if os(macOS)
    private func sessionsWorkspace(at now: Date) -> some View {
        let calendar = Calendar.current
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        let deleted = deletedIDs
        let visible = showTrash ? storedSessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false } : sessions
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let filtered = HistorySearch.filter(visible, query: searchText.trimmingCharacters(in: .whitespacesAndNewlines)).filter { session in
            let project = session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
            return (projectFilter.isEmpty || projectFilter == project)
                && (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: monthly ? .month : .day) } ?? true)
                && (period == .all || interval.map { session.startedAt >= $0.start && session.startedAt < $0.end } == true)
        }
        return macSessions(filtered, projectChoices: HistoryProjectSummary.summaries(sessions: visible, organization: organization), metadata: metadata, limit: [10, 30, 50, 100].contains(historyDisplayLimit) ? historyDisplayLimit : 30)
    }
    #endif

    private func historyOverview(at now: Date) -> some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let calendar = Calendar.current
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
        let recent = Array(filtered.prefix(limit))
        let days = Dictionary(grouping: recent) { calendar.startOfDay(for: $0.startedAt) }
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
        let reportText = HistoryExport.reportText(
            periodTitle: period.title,
            interval: interval,
            calendar: calendar,
            projectFilterName: activeProjectFilterName,
            searchQuery: query,
            averages: averages,
            projects: projectTotals,
            taskEstimates: taskEstimates
        )
        return historyList(today: today, week: week, monthly: monthly, chartUnit: chartUnit, calendar: calendar, interval: interval, filtered: filtered, matching: matching, projectChoices: projectChoices, projectTotals: projectTotals, averages: averages, weekdayBreakdown: weekdayBreakdown, hourBreakdown: hourBreakdown, taskEstimates: taskEstimates, weeklyGoal: weeklyGoal, heatmapDays: heatmapDays, heatmapReference: heatmapReference, now: now, days: days, metadata: metadata, reportText: reportText, limit: limit)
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
                        LabeledContent("Objectif quotidien", value: String(localized: "\(today.minutes) / \(dailyGoalMinutes) min"))
                            .font(.subheadline)
                        ProgressView(value: Double(min(today.minutes, dailyGoalMinutes)), total: Double(dailyGoalMinutes))
                            .accessibilityLabel("Objectif quotidien")
                            .accessibilityValue("\(today.minutes) minutes sur \(dailyGoalMinutes)")
                    }.padding(.vertical, 8)
                }
                if let weeklyGoal {
                    VStack(alignment: .leading, spacing: 8) {
                        LabeledContent("Objectif hebdomadaire", value: String(localized: "\(weeklyGoal.recordedMinutes.formattedDuration) / \(weeklyGoal.weeklyGoalMinutes.formattedDuration)"))
                            .font(.subheadline)
                        ProgressView(value: weeklyGoal.progress)
                            .accessibilityLabel("Objectif hebdomadaire")
                            .accessibilityValue(String(localized: "\(weeklyGoal.recordedMinutes) minutes sur \(weeklyGoal.weeklyGoalMinutes)"))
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
            Section(period != .all && period != .today ? period.title : String(localized: "Les 7 derniers jours")) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("\(week.reduce(0) { $0 + $1.minutes }.formattedDuration)")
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
                            .accessibilityLabel(monthly ? day.date.formatted(.dateTime.month(.wide).year()) : day.date.formatted(date: .complete, time: .omitted))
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
                            Button("\(day.date.formatted(monthly ? .dateTime.month(.wide).year() : .dateTime.day().month().year())) · \(day.minutes) min") {
                                selectedDay = day.date
                            }
                        }
                    } label: {
                        Label(selectedDay.map { $0.formatted(monthly ? .dateTime.month(.wide).year() : .dateTime.day().month().year()) } ?? (monthly ? String(localized: "Choisir un mois") : String(localized: "Choisir une journée")),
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
                    ForEach(projectChoices) { Text($0.name).tag($0.id) }
                }
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.title).tag($0) }
                }
                if period == .custom {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                }
                if let interval {
                    Text("Du \(interval.start.formatted(date: .abbreviated, time: .omitted)) au \(interval.end.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted)) · \(calendar.timeZone.identifier)")
                        .font(.caption).foregroundStyle(.secondary)
                }
                LabeledContent("Total", value: String(localized: "\(filtered.count) sessions · \(filtered.reduce(0) { $0 + $1.durationMinutes }.formattedDuration)"))
                    .foregroundStyle(.secondary)
            }
            if !showTrash && selectedDay == nil,
               let comparison = HistoryComparison(sessions: matching,
                                                  period: period, now: now, calendar: calendar, customInterval: interval) {
                Section("Comparaison") {
                    LabeledContent("Période actuelle", value: String(localized: "\(comparison.current.count) sessions · \(comparison.current.minutes.formattedDuration)"))
                    LabeledContent("Période précédente", value: String(localized: "\(comparison.previous.count) sessions · \(comparison.previous.minutes.formattedDuration)"))
                    comparisonDeltaRow(current: comparison.current.minutes, previous: comparison.previous.minutes)
                    Text(period == .custom
                         ? "Période choisie complète et les \(comparison.dayCount) jours calendaires immédiatement précédents."
                         : "Les \(comparison.dayCount) premiers jours de chaque période, journée en cours incluse, limités à la période la plus courte.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Référence : \(comparison.previousInterval.start.formatted(date: .abbreviated, time: .omitted)) – \(comparison.previousInterval.end.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted)). Mêmes filtres tâche et projet. Durée attribuée au jour de départ, même après minuit.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if !showTrash && !heatmapDays.isEmpty {
                heatmapSection(days: heatmapDays, calendar: calendar, referenceDate: heatmapReference)
            }
            if !showTrash && !filtered.isEmpty {
                rhythmsSection(averages: averages, weekdays: weekdayBreakdown, hours: hourBreakdown)
            }
            if !showTrash && !projectTotals.isEmpty {
                Section("Répartition par projet") {
                    ForEach(projectTotals) { project in
                        LabeledContent(project.name, value: String(localized: "\(project.count) sessions · \(project.minutes.formattedDuration)"))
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
                #if os(macOS)
                #else
                ForEach(days.keys.sorted(by: >), id: \.self) { day in
                    Section(day.formatted(date: .complete, time: .omitted)) {
                        ForEach(days[day] ?? []) { session in
                            VStack(alignment: .leading, spacing: 8) {
                                Button { editingSession = session } label: { SessionRow(session: session) }
                                    .buttonStyle(.plain)
                                    .accessibilityHint("Corriger le titre ou le projet de cette session")
                                if let name = session.sessionID.flatMap({ metadata[$0]?.projectName }), !name.isEmpty {
                                    Text(name).font(.caption).foregroundStyle(.secondary)
                                }
                                if showTrash {
                                    Button("Restaurer") { setDeleted(false, session: session) }
                                        .accessibilityLabel("Restaurer \(session.title)")
                                } else {
                                    Button("Supprimer", role: .destructive) { deletingSession = session }
                                        .accessibilityLabel("Supprimer \(session.title)")
                                }
                            }
                        }
                    }
                }
                #endif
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

    #if os(macOS)
    private func macSessions(_ filtered: [PomodoroSession], projectChoices: [HistoryProjectSummary], metadata: [UUID: SessionOrganization], limit: Int) -> some View {
        let visibleLimit = limit + additionalVisibleSessions
        return VStack(spacing: 0) {
            HStack {
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; selectedDay = nil; chartSelection = nil })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.title).tag($0) }
                }
                Picker("Projet", selection: $projectFilter) {
                    Text("Tous les projets").tag("")
                    ForEach(projectChoices) { Text($0.name).tag($0.id) }
                }
            }
            .padding(16)
            if let selectedDay {
                HStack {
                    Text(selectedDay.formatted(date: .abbreviated, time: .omitted))
                    Button("Effacer la sélection") { self.selectedDay = nil; chartSelection = nil }
                }
                .padding(.bottom, 8)
            }
            if period == .custom {
                HStack {
                    DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                    DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
                }.padding(.horizontal, 16)
            }
            Table(Array(filtered.sorted(using: sessionSortOrder).prefix(visibleLimit)), selection: $selectedSessionID, sortOrder: $sessionSortOrder) {
                TableColumn("Date", value: \.startedAt) { session in
                    Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                }.width(min: 140, ideal: 180)
                TableColumn("Titre", value: \.title) { session in Text(session.title).help(session.title) }
                    .width(min: 160, ideal: 300)
                TableColumn("Projet") { session in
                    Text(session.sessionID.flatMap { metadata[$0]?.projectName } ?? "")
                }.width(min: 100, ideal: 150)
                TableColumn("Durée", value: \.durationMinutes) { session in Text(session.durationMinutes.formattedDuration).monospacedDigit() }
                    .width(90)
            }
            .contextMenu(forSelectionType: PersistentIdentifier.self) { ids in
                if let id = ids.first, let session = filtered.first(where: { $0.persistentModelID == id }) {
                    Button("Modifier") { editingSession = session }
                    if showTrash {
                        Button("Restaurer") { setDeleted(false, session: session) }
                    } else {
                        Button("Déplacer dans la corbeille", role: .destructive) { deletingSession = session }
                    }
                }
            } primaryAction: { ids in
                if let id = ids.first { editingSession = filtered.first(where: { $0.persistentModelID == id }) }
            }
            .overlay {
                if filtered.isEmpty { ContentUnavailableView.search(text: searchText) }
            }
            Divider()
            HStack {
                Text("\(filtered.count) sessions · \(filtered.reduce(0) { $0 + $1.durationMinutes }.formattedDuration)")
                    .foregroundStyle(.secondary)
                Spacer()
                if !showTrash {
                    ShareLink(item: HistoryCSV(records: HistoryExport.records(sessions: filtered, organization: organization)), preview: SharePreview("Historique Aevora")) {
                        Label("Exporter en CSV", systemImage: "square.and.arrow.up")
                    }
                }
            }.padding(16)
            if filtered.count > visibleLimit {
                Button("Plus") {
                    additionalVisibleSessions += max(100, limit)
                }
                .padding(.bottom, 12)
            }
        }
        .onChange(of: searchText) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: period) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: projectFilter) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: showTrash) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: historyDisplayLimit) { _, _ in additionalVisibleSessions = 0 }
        .onChange(of: customStart) { _, _ in selectedDay = nil; chartSelection = nil; additionalVisibleSessions = 0 }
        .onChange(of: customEnd) { _, _ in selectedDay = nil; chartSelection = nil; additionalVisibleSessions = 0 }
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
        SummaryCard(title: "Aujourd’hui", value: summary.minutes.formattedDuration, symbol: "timer")
        SummaryCard(title: "Sessions du jour", value: String(localized: "\(summary.count)"), symbol: "checkmark.circle")
    }

    @ViewBuilder
    private func comparisonDeltaRow(current: Int, previous: Int) -> some View {
        let delta = current - previous
        let symbol = delta > 0 ? "arrow.up.right" : delta < 0 ? "arrow.down.right" : "equal"
        let tint: Color = delta > 0 ? .green : delta < 0 ? .orange : .secondary
        let deltaText: String = {
            if delta > 0 { return "+\(delta.formattedDuration)" }
            if delta < 0 { return "−\(abs(delta).formattedDuration)" }
            return String(localized: "Égal")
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

    @ViewBuilder
    private func heatmapSection(days: [HistoryHeatmapDay], calendar: Calendar, referenceDate: Date) -> some View {
        let columns = HistoryHeatmap.weekColumns(from: days, calendar: calendar)
        let activeDays = days.filter { $0.minutes > 0 }.count
        let totalMinutes = days.reduce(0) { $0 + $1.minutes }
        let yearLabel = referenceDate.formatted(.dateTime.year())
        Section("Activité annuelle · \(yearLabel)") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Button("Précédent", systemImage: "chevron.left") { heatmapYearOffset -= 1; selectedHeatmapDay = nil }
                    Button("Suivant", systemImage: "chevron.right") { heatmapYearOffset += 1; selectedHeatmapDay = nil }
                        .disabled(heatmapYearOffset >= 0)
                    Text("\(activeDays) jours actifs · \(totalMinutes.formattedDuration)")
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
                            Color.clear.frame(width: 20, height: 16)
                            ForEach(0..<7, id: \.self) { offset in
                                let weekday = (calendar.firstWeekday - 1 + offset) % 7
                                Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .frame(width: 20, height: 20)
                            }
                        }
                        .accessibilityHidden(true)
                        ForEach(columns.indices, id: \.self) { columnIndex in
                            VStack(spacing: 3) {
                                let monthStart = columns[columnIndex].compactMap { $0 }.first {
                                    calendar.component(.day, from: $0.date) == 1
                                }
                                Text(monthStart?.date.formatted(.dateTime.month(.abbreviated)) ?? "")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .fixedSize()
                                    .frame(width: 20, height: 16, alignment: .leading)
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
                                                .frame(width: 20, height: 20)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(day.date.formatted(date: .complete, time: .omitted))
                                        .accessibilityValue(String(localized: "\(day.count) sessions · \(day.minutes.formattedDuration)"))
                                    } else {
                                        Color.clear.frame(width: 20, height: 20)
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
                        Text(picked.date.formatted(date: .complete, time: .omitted))
                            .font(.caption.weight(.medium))
                        Spacer(minLength: 8)
                        Text("\(picked.count) sessions · \(picked.minutes.formattedDuration)")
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

    @ViewBuilder
    private func rhythmsSection(
        averages: HistoryAverageSummary,
        weekdays: [HistoryWeekdaySummary],
        hours: [HistoryHourSummary]
    ) -> some View {
        Section("Rythmes et moyennes") {
            if let averageSession = averages.averageSessionMinutes {
                LabeledContent("Durée moyenne", value: Int(averageSession.rounded()).formattedDuration)
            }
            if let periodDays = averages.periodDayCount {
                LabeledContent("Jours actifs", value: String(localized: "\(averages.activeDayCount) sur \(periodDays)"))
            } else {
                LabeledContent("Jours actifs", value: String(localized: "\(averages.activeDayCount)"))
            }
            if let averageActiveDay = averages.averageActiveDayMinutes {
                LabeledContent("Moyenne par jour actif", value: Int(averageActiveDay.rounded()).formattedDuration)
            }
            if let averagePeriodDay = averages.averagePeriodDayMinutes,
               let periodDays = averages.periodDayCount, periodDays > 1 {
                LabeledContent("Moyenne par jour sur la période", value: Int(averagePeriodDay.rounded()).formattedDuration)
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
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration)"))
                    }
                    .frame(height: 110)
                    .chartYScale(domain: 0...max(30, weekdays.map(\.minutes).max() ?? 0))

                    DisclosureGroup("Tableau par jour de la semaine") {
                        ForEach(weekdays) { item in
                            LabeledContent(item.fullName, value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration)"))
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
                        .accessibilityLabel(String(localized: "\(item.hour) h"))
                        .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration)"))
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
                                LabeledContent(String(localized: "\(item.hour) h"), value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration)"))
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
                            Text(item.recordedMinutes.formattedDuration)
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let estimated = item.estimatedSessions {
                        ProgressView(value: Double(min(item.completedSessions, estimated)), total: Double(estimated))
                            .accessibilityLabel(item.title)
                            .accessibilityValue(String(localized: "\(item.completedSessions) / \(estimated) sessions"))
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
                Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(session.durationMinutes.formattedDuration)
                .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }
}

private extension Int {
    var formattedDuration: String {
        if self < 60 { return String(localized: "\(self) min") }
        return self % 60 == 0 ? String(localized: "\(self / 60) h") : String(localized: "\(self / 60) h \(self % 60) min")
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
