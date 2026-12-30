import SwiftUI
import Charts
import SwiftData

struct StatisticsScreen: View {
    let onStartFocus: () -> Void

    @Binding var showsWeeklyReview: Bool

    init(showsWeeklyReview: Binding<Bool> = .constant(false), onStartFocus: @escaping () -> Void) {
        _showsWeeklyReview = showsWeeklyReview
        self.onStartFocus = onStartFocus
    }

    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var storedSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query private var tasks: [FocusTask]
    @Query private var focusProjects: [FocusProject]
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var environmentCalendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.aevoraPalette) private var palette
    @AppStorage("historyDefaultPeriod") private var historyDefaultPeriod = "Tout"
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoalMinutes = 0

    @State private var currentDayReference = Date()
    @State private var hasLoadedPreferences = false
    @State private var period = HistoryPeriod.month
    @State private var showsPlus = false
    @State private var projectFilter = ""
    @State private var selectedDay: Date?
    @State private var chartSelection: Date?
    @State private var heatmapYearOffset = 0
    @State private var reportPreviewText: String?
    @State private var isWide = false

    private var localCalendar: Calendar {
        var calendar = environmentCalendar
        calendar.locale = locale
        return calendar
    }

    private var bundle: Bundle { Bundle.aevoraLocalized(for: locale) }

    private var bucket: Calendar.Component { period == .year ? .month : .day }

    private var accent: Color { palette.progressColor(for: .focus) }

    /// Everything derived from the store for one render pass.
    private struct Snapshot {
        let calendar: Calendar
        let lookup: HistoryLookup
        let interval: DateInterval
        let matching: [PomodoroSession]
        let filtered: [PomodoroSession]
        let summary: StatisticsSummary
        let comparison: HistoryComparison?
    }

    private func makeSnapshot() -> Snapshot {
        let now = currentDayReference
        let calendar = localCalendar
        let lookup = HistoryLookup(sessions: storedSessions, organization: organization)
        let interval = period.dateInterval(now: now, calendar: calendar) ?? DateInterval(start: now, duration: 0)
        let matching = lookup.active.filter { projectFilter.isEmpty || projectFilter == lookup.projectKey($0) }
        let filtered = matching.filter { $0.startedAt >= interval.start && $0.startedAt < interval.end }
        let entries = filtered.map { session in
            StatisticsSummary.Entry(
                startedAt: session.startedAt,
                minutes: session.durationMinutes,
                projectID: session.sessionID.flatMap { lookup.metadata[$0]?.projectID }
            )
        }
        return Snapshot(
            calendar: calendar,
            lookup: lookup,
            interval: interval,
            matching: matching,
            filtered: filtered,
            summary: StatisticsSummary(entries: entries, bucket: bucket, calendar: calendar),
            comparison: HistoryComparison(sessions: matching, period: period, now: now, calendar: calendar)
        )
    }

    var body: some View {
        NavigationStack {
            let data = makeSnapshot()
            VStack(spacing: 0) {
                HStack {
                    Picker("Statistiques", selection: $showsWeeklyReview) {
                        Text("Statistiques").tag(false)
                        Text("Bilan").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: 320)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                .padding(.top, AevoraSpacing.sm)
                .frame(maxWidth: 1100)
                if showsWeeklyReview {
                    WeeklyReviewScreen(projectFilter: projectFilter, filter: { projectMenu(data) })
                        .requiresPlus()
                } else {
                    page(data)
                }
            }
            .background(palette.canvas)
            .navigationTitle(showsWeeklyReview ? "Bilan hebdomadaire" : "Statistiques")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
                .sheet(isPresented: Binding(get: { reportPreviewText != nil }, set: { if !$0 { reportPreviewText = nil } })) {
                    if let reportPreviewText {
                        HistoryReportSheet(reportText: reportPreviewText)
                    }
                }
        }
        .historyDayRefresh($currentDayReference)
        .onChange(of: projectFilter) { clearSelection() }
        .onChange(of: currentDayReference) { clearSelection() }
        .onAppear {
            guard !hasLoadedPreferences else { return }
            period = PlusStore.shared.isLocked ? .week : Self.period(for: historyDefaultPeriod)
            hasLoadedPreferences = true
        }
        .sheet(isPresented: $showsPlus) { PlusScreen() }
        .onChange(of: PlusStore.shared.isLocked) { _, locked in
            if locked { period = .week; clearSelection() }
        }
        .onChange(of: historyDefaultPeriod) { _, value in
            period = PlusStore.shared.isLocked ? .week : Self.period(for: value)
            clearSelection()
        }
    }

    /// The page shows week, month or year; the stored preference is never rewritten.
    private static func period(for preference: String) -> HistoryPeriod {
        switch HistoryPeriod(rawValue: preference) {
        case .today, .week: .week
        case .year: .year
        default: .month
        }
    }

    private func clearSelection() {
        selectedDay = nil
        chartSelection = nil
    }

    private func page(_ data: Snapshot) -> some View {
        ScrollViewReader { pageProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.xl) {
                    header(data)
                    AevoraCardSurface { metrics(data) }
                    if data.filtered.isEmpty {
                        emptyState(hasSessions: !data.lookup.active.isEmpty)
                    } else {
                        AevoraCardSurface { activityChart(data) }
                        let layout = isWide && !dynamicTypeSize.isAccessibilitySize
                            ? AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.xl))
                            : AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xl))
                        layout {
                            AevoraCardSurface { hourGrid(data) }
                            insights(data)
                        }
                    }
                    if period == .year {
                        annualActivity(data, pageProxy: pageProxy)
                    }
                }
                .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                .padding(.vertical, AevoraSpacing.md)
                .frame(maxWidth: 1100, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("history.overviewScroll")
            .background(palette.canvas)
            .onGeometryChange(for: Bool.self) { $0.size.width >= 760 } action: { isWide = $0 }
        }
    }

    // MARK: Header

    private func periodTitle(_ data: Snapshot) -> String {
        let start = data.interval.start
        switch period {
        case .week:
            let day = start.formatted(Date.FormatStyle.dateTime.day().month(.wide).locale(locale))
            return String(localized: "Semaine du \(day)", bundle: bundle, locale: locale)
        case .year:
            return start.formatted(Date.FormatStyle.dateTime.year().locale(locale))
        default:
            return start.formatted(Date.FormatStyle.dateTime.month(.wide).locale(locale)).capitalized(with: locale)
        }
    }

    private var comparisonCaption: LocalizedStringKey {
        switch period {
        case .week: "Comparé à la semaine précédente"
        case .year: "Comparé à l’année précédente"
        default: "Comparé au mois précédent"
        }
    }

    private func header(_ data: Snapshot) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: AevoraSpacing.md) {
                periodHeading(data)
                periodSelector
                filterMenus(data)
            }
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                periodHeading(data)
                ViewThatFits(in: .horizontal) {
                    HStack { periodSelector; Spacer(); filterMenus(data) }
                    VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                        periodSelector
                        filterMenus(data)
                    }
                }
            }
        }
    }

    private func periodHeading(_ data: Snapshot) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: periodTitle(data))
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(palette.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(comparisonCaption)
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var periodSelector: some View {
        HStack(spacing: 2) {
            periodButton(.week, title: "Semaine", label: "Cette semaine")
            periodButton(.month, title: "Mois", label: "Ce mois")
            periodButton(.year, title: "Année", label: "Cette année")
        }
        .padding(3)
        .background(palette.surfaceSecondary, in: Capsule())
    }

    private func filterMenus(_ data: Snapshot) -> some View {
        HStack(spacing: AevoraSpacing.sm) {
            projectMenu(data)
            exportMenu(data)
        }
    }

    private func periodButton(_ item: HistoryPeriod, title: LocalizedStringKey, label: LocalizedStringKey) -> some View {
        let isSelected = period == item
        return Button {
            if item != .week && PlusStore.shared.isLocked {
                showsPlus = true
                return
            }
            period = item
            clearSelection()
        } label: {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 12)
                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                .background(isSelected ? palette.surfacePrimary : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func projectMenu(_ data: Snapshot) -> some View {
        let choices = HistoryProjectSummary.summaries(sessions: data.lookup.active, metadata: data.lookup.metadata)
        return Picker("Projet", selection: $projectFilter) {
            Text("Tous les projets").tag("")
            ForEach(choices) { project in
                (project.id == "none" ? Text("Sans projet") : Text(verbatim: project.name)).tag(project.id)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .fixedSize()
    }

    private func reportText(_ data: Snapshot) -> String {
        let choices = HistoryProjectSummary.summaries(sessions: data.lookup.active, metadata: data.lookup.metadata)
        return HistoryExport.reportText(
            periodTitle: period.localizedTitle(locale: locale),
            interval: data.interval,
            calendar: data.calendar,
            locale: locale,
            projectFilterName: choices.first { $0.id == projectFilter }?.name,
            searchQuery: "",
            averages: HistoryAverageSummary(sessions: data.filtered, interval: data.interval, calendar: data.calendar),
            projects: HistoryProjectSummary.summaries(sessions: data.filtered, metadata: data.lookup.metadata),
            taskEstimates: HistoryTaskEstimateSummary.summaries(sessions: data.filtered, metadata: data.lookup.metadata, tasks: tasks)
        )
    }

    private func exportMenu(_ data: Snapshot) -> some View {
        let filtered = data.filtered
        let metadata = data.lookup.metadata
        return Menu("Exporter") {
            Button("Consulter le bilan", systemImage: "doc.text") {
                reportPreviewText = reportText(data)
            }
            ShareLink(
                item: HistoryReportDocument(makeReport: { reportText(data) }),
                preview: SharePreview("Bilan Aevora")
            ) {
                Label("Partager le bilan", systemImage: "square.and.arrow.up.on.square")
            }
            ShareLink(
                item: HistoryCSV { HistoryExport.records(sessions: filtered, metadata: metadata) },
                preview: SharePreview("Historique Aevora")
            ) {
                Label("Exporter en CSV", systemImage: "square.and.arrow.up")
            }
        }
        .fixedSize()
        .disabled(filtered.isEmpty)
    }

    // MARK: Key figures

    private func metrics(_ data: Snapshot) -> some View {
        let summary = data.summary
        return LazyVGrid(
            columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 240 : 140), alignment: .topLeading)],
            alignment: .leading,
            spacing: AevoraSpacing.md
        ) {
            metric(FocusHours.text(summary.total), caption: deltaText(data))
            metric("\(summary.count)", caption: String(localized: "sessions", bundle: bundle, locale: locale))
            metric(summary.averageMinutes.map(FocusHours.text) ?? "—", caption: String(localized: "durée moyenne", bundle: bundle, locale: locale))
            metric("\(summary.longestStreak)", caption: String(localized: "jours d’affilée au mieux", bundle: bundle, locale: locale))
        }
    }

    private func deltaText(_ data: Snapshot) -> String {
        guard let comparison = data.comparison, comparison.previous.minutes > 0 else {
            return String(localized: "au total", bundle: bundle, locale: locale)
        }
        let previous = comparison.previous.minutes
        let percent = Int((Double(comparison.current.minutes - previous) / Double(previous) * 100).rounded())
        let signed = percent > 0 ? "+\(percent)" : "\(percent)"
        return String(localized: "\(signed) % sur la période précédente", bundle: bundle, locale: locale)
    }

    private func metric(_ value: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: value)
                .font(.title.weight(.bold).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
            Text(verbatim: caption)
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Chart

    private func projectName(_ id: UUID?, _ data: Snapshot) -> String {
        if let id {
            if let name = focusProjects.first(where: { $0.id == id })?.name { return name }
            if let name = data.lookup.metadata.values.first(where: { $0.projectID == id })?.projectName, !name.isEmpty { return name }
        }
        return String(localized: "Sans projet", bundle: bundle, locale: locale)
    }

    private func bucketText(_ date: Date) -> String {
        let style = bucket == .month ? Date.FormatStyle.dateTime.month(.wide) : Date.FormatStyle.dateTime.day().month()
        return date.formatted(style.locale(locale))
    }

    private var axisFormat: Date.FormatStyle {
        switch period {
        case .week: Date.FormatStyle.dateTime.weekday(.abbreviated).locale(locale)
        case .year: Date.FormatStyle.dateTime.month(.narrow).locale(locale)
        default: Date.FormatStyle.dateTime.day().locale(locale)
        }
    }

    private func activityChart(_ data: Snapshot) -> some View {
        let bars = data.summary.bars
        let showGoal = period != .year && dailyGoalMinutes > 0
        let peak = Dictionary(grouping: bars, by: \.date).values.map { $0.reduce(0) { $0 + $1.minutes } }.max() ?? 0
        let yMax = max(30, Int(Double(max(peak, showGoal ? dailyGoalMinutes : 0)) * 1.1))
        var seen: Set<UUID?> = []
        let legend = bars.map(\.projectID).filter { seen.insert($0).inserted }
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            Text(period == .year ? "Temps concentré par mois" : "Temps concentré par jour")
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), alignment: .leading)], alignment: .leading, spacing: 6) {
                ForEach(legend, id: \.self) { id in
                    HStack(spacing: 6) {
                        Circle().fill(Color.aevoraProject(id)).frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text(verbatim: projectName(id, data))
                            .font(.caption)
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            if let selectedDay {
                let minutes = bars.filter { $0.date == selectedDay }.reduce(0) { $0 + $1.minutes }
                Button {
                    clearSelection()
                } label: {
                    Label {
                        Text(verbatim: "\(bucketText(selectedDay)) · \(FocusHours.text(minutes))")
                    } icon: {
                        Image(systemName: "xmark.circle.fill")
                    }
                }
                .buttonStyle(.borderless)
                .accessibilityIdentifier("history.selectedDay")
            }
            Chart {
                ForEach(bars) { bar in
                    BarMark(
                        x: .value("Jour", bar.date, unit: bucket, calendar: data.calendar),
                        y: .value("Minutes", bar.minutes)
                    )
                    .foregroundStyle(Color.aevoraProject(bar.projectID).opacity(selectedDay == nil || selectedDay == bar.date ? 1 : 0.3))
                    .cornerRadius(3)
                    .accessibilityLabel(Text(verbatim: "\(bucketText(bar.date)), \(projectName(bar.projectID, data))"))
                    .accessibilityValue(Text(verbatim: FocusHours.text(bar.minutes)))
                }
                if showGoal {
                    RuleMark(y: .value("Objectif quotidien", dailyGoalMinutes))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                        .foregroundStyle(palette.textTertiary)
                }
            }
            .frame(height: 200)
            .chartXScale(domain: data.interval.start...data.interval.end)
            .chartYScale(domain: 0...yMax)
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let minutes = value.as(Int.self) {
                            Text(verbatim: FocusHours.text(minutes)).font(.caption2.monospacedDigit())
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: bucket, count: period == .month ? 2 : 1, calendar: data.calendar)) { _ in
                    AxisValueLabel(format: axisFormat, centered: true)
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
                guard let date, date >= data.interval.start, date < data.interval.end else { return }
                selectedDay = data.calendar.dateInterval(of: bucket, for: date)?.start
            }
            if showGoal {
                Text("Objectif quotidien : \(dailyGoalMinutes) min")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
            }
        }
    }

    // MARK: Weekday by hour

    private func hourGrid(_ data: Snapshot) -> some View {
        let cells = data.summary.cells
        let calendar = data.calendar
        let peak = max(1, cells.values.max() ?? 1)
        let first = min(8, cells.keys.map(\.hour).min() ?? 8)
        let last = max(19, cells.keys.map(\.hour).max() ?? 19)
        let hours = Array(first...last)
        let weekdays = (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            Text("Quand tu te concentres")
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
            ScrollView(.horizontal) {
                Grid(horizontalSpacing: 3, verticalSpacing: 3) {
                ForEach(weekdays, id: \.self) { weekday in
                    GridRow {
                        Text(verbatim: calendar.shortWeekdaySymbols[weekday - 1])
                            .font(.caption2)
                            .foregroundStyle(palette.textSecondary)
                            .gridColumnAlignment(.leading)
                        ForEach(hours, id: \.self) { hour in
                            let minutes = cells[StatisticsSummary.Cell(weekday: weekday, hour: hour)] ?? 0
                            RoundedRectangle(cornerRadius: 3)
                                .fill(minutes == 0 ? palette.surfaceSecondary : accent.opacity(0.2 + 0.8 * Double(minutes) / Double(peak)))
                                .frame(minWidth: 15, minHeight: 18, maxHeight: 18)
                                .accessibilityHidden(minutes == 0)
                                .accessibilityLabel(Text(verbatim: "\(calendar.weekdaySymbols[weekday - 1]), \(hour) h"))
                                .accessibilityValue(Text(verbatim: FocusHours.text(minutes)))
                        }
                    }
                }
                GridRow {
                    Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                    ForEach(hours, id: \.self) { hour in
                        Text(verbatim: hour.isMultiple(of: 2) ? "\(hour)" : " ")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                            .fixedSize()
                            .frame(maxWidth: .infinity)
                            .accessibilityHidden(true)
                    }
                }
                }
                .containerRelativeFrame(.horizontal) { available, _ in
                    max(available, CGFloat(hours.count) * 21 + 60)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    // MARK: Insights

    private func insights(_ data: Snapshot) -> some View {
        let summary = data.summary
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            Text("Ce que ça dit")
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
            VStack(spacing: AevoraSpacing.sm) {
                if let start = summary.bestWindowStart {
                    LabeledContent("Meilleur créneau") { Text("\(start) h à \(start + 2) h") }
                }
                if let weekday = summary.strongestWeekday {
                    Divider()
                    LabeledContent("Jour le plus fort", value: data.calendar.weekdaySymbols[weekday - 1].capitalized(with: locale))
                }
                if let usual = summary.usualMinutes {
                    Divider()
                    LabeledContent("Durée habituelle", value: FocusHours.text(usual))
                }
            }
            .font(.subheadline)
            .padding(AevoraSpacing.md)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        }
        .frame(maxWidth: isWide ? 340 : .infinity, alignment: .topLeading)
    }

    // MARK: Year and empty state

    private func annualActivity(_ data: Snapshot, pageProxy: ScrollViewProxy) -> some View {
        let reference = data.calendar.date(byAdding: .year, value: heatmapYearOffset, to: currentDayReference) ?? currentDayReference
        let days = HistoryHeatmap.year(sessions: data.matching, referenceDate: reference, calendar: data.calendar)
        return Group {
            if !days.isEmpty {
                #if os(macOS)
                HistoryHeatmapCard(days: days, calendar: data.calendar, referenceDate: reference, yearOffset: $heatmapYearOffset)
                #else
                HistoryHeatmapSection(days: days, calendar: data.calendar, referenceDate: reference, yearOffset: $heatmapYearOffset) {
                    pageProxy.scrollTo("history.annual.calendar", anchor: .center)
                }
                #endif
            }
        }
    }

    private func emptyState(hasSessions: Bool) -> some View {
        AevoraEmptyState(
            symbol: "clock",
            title: hasSessions ? "Aucun résultat" : "Pas encore de session",
            message: hasSessions ? "Essaie une autre tâche ou période." : "Tes concentrations enregistrées apparaîtront ici.",
            role: .focus,
            actionTitle: hasSessions ? "Effacer les filtres" : "Préparer une concentration",
            action: hasSessions ? {
                projectFilter = ""
                period = .year
                clearSelection()
            } : onStartFocus
        )
    }
}

#Preview {
    StatisticsScreen(onStartFocus: {})
        .modelContainer(for: PomodoroSchemaV2.models, inMemory: true)
        .aevoraThemed()
}
