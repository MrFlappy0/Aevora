import SwiftUI
import Charts
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers

struct HistoryScreen: View {
    var onStartFocus: (() -> Void)? = nil
    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var storedSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Environment(\.modelContext) private var modelContext
    @State private var showTrash = false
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

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 60)) { context in
                history(at: context.date)
            }
            .navigationTitle(showTrash ? "Corbeille" : "Historique")
            .toolbar {
                Button(showTrash ? "Voir l’historique" : "Corbeille", systemImage: showTrash ? "clock" : "trash") {
                    showTrash.toggle(); selectedDay = nil; chartSelection = nil; period = .all; projectFilter = ""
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

    private func history(at now: Date) -> some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let calendar = Calendar.current
        let today = HistorySummary(sessions: sessions, date: now, calendar: calendar)
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        let deleted = deletedIDs
        let visible = showTrash ? storedSessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false } : sessions
        let matching = visible.filter { session in
            let project = session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
            return (query.isEmpty || session.title.localizedStandardContains(query)) && (projectFilter.isEmpty || projectFilter == project)
        }
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let chartUnit: Calendar.Component = monthly ? .month : .day
        let week = period != .all && period != .today && !showTrash
            ? HistoryDaySummary.days(sessions: matching, interval: interval, calendar: calendar, component: chartUnit)
            : HistoryDaySummary.lastSevenDays(sessions: matching, now: now, calendar: calendar)
        let filtered = matching.filter { session in
            (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: chartUnit) } ?? true)
                && (period == .all || (interval.map { interval in session.startedAt >= interval.start && session.startedAt < interval.end } == true))
                && (query.isEmpty || session.title.localizedStandardContains(query))
        }
        let limit = [10, 30, 50, 100].contains(historyDisplayLimit) ? historyDisplayLimit : 30
        let recent = Array(filtered.prefix(limit))
        let days = Dictionary(grouping: recent) { calendar.startOfDay(for: $0.startedAt) }
        let projectTotals = HistoryProjectSummary.summaries(sessions: filtered, organization: organization)
        let projectChoices = HistoryProjectSummary.summaries(sessions: visible, organization: organization)
        return List {
            if showTrash {
                Section {
                    Text("Les sessions de la corbeille ne comptent pas dans les objectifs, statistiques et exports. Elles restent récupérables sans limite de temps.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            if !showTrash {
            Section("Aujourd’hui") {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 28) { summaryCards(today) }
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
                    Text(period == .custom
                         ? "Période choisie complète et les \(comparison.dayCount) jours calendaires immédiatement précédents."
                         : "Les \(comparison.dayCount) premiers jours de chaque période, journée en cours incluse, limités à la période la plus courte.")
                        .font(.caption).foregroundStyle(.secondary)
                    Text("Référence : \(comparison.previousInterval.start.formatted(date: .abbreviated, time: .omitted)) – \(comparison.previousInterval.end.addingTimeInterval(-1).formatted(date: .abbreviated, time: .omitted)). Mêmes filtres tâche et projet. Durée attribuée au jour de départ, même après minuit.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            if !showTrash && !projectTotals.isEmpty {
                Section("Répartition par projet") {
                    ForEach(projectTotals) { project in
                        LabeledContent(project.name, value: String(localized: "\(project.count) sessions · \(project.minutes.formattedDuration)"))
                    }
                }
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
                Section {
                    if !showTrash {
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

    private func setDeleted(_ deleted: Bool, session: PomodoroSession) {
        do {
            try OrganizationStore.setDeleted(deleted, session: session, in: modelContext)
            deletingSession = nil
        } catch { operationError = error.localizedDescription }
    }

    @ViewBuilder
    private func summaryCards(_ summary: HistorySummary) -> some View {
        SummaryCard(title: "Aujourd’hui", value: summary.minutes.formattedDuration, symbol: "timer")
        SummaryCard(title: "Sessions du jour", value: String(localized: "\(summary.count)"), symbol: "checkmark.circle")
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
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Titre de la session") {
                    TextField("Titre", text: $title)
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
                        .disabled(trimmedTitle.isEmpty)
                }
            }
        }
        .frame(minWidth: 300, minHeight: 280)
    }

    private func save() {
        do {
            try OrganizationStore.correctHistory(trimmedTitle, projectChoice: projectChoice,
                                                  session: session, in: modelContext)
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

private struct SummaryCard: View {
    let title: LocalizedStringKey
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(value).font(.system(.largeTitle, weight: .semibold).monospacedDigit())
            Text(title).font(.caption).foregroundStyle(.secondary)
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
