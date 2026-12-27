import SwiftUI
import Charts
import SwiftData

struct StatisticsScreen: View {
    let onStartFocus: () -> Void

    init(onStartFocus: @escaping () -> Void) {
        self.onStartFocus = onStartFocus
    }

    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var storedSessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query private var tasks: [FocusTask]
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var environmentCalendar
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.aevoraPalette) private var palette
    @AppStorage("historyDefaultPeriod") private var historyDefaultPeriod = "Tout"
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoalMinutes = 0
    @AppStorage("weeklyFocusGoalMinutes") private var weeklyGoalMinutes = 0
    @AppStorage("restWeekdays.v1") private var restWeekdaysRaw = ""

    @State private var currentDayReference = Date()
    @State private var hasLoadedPreferences = false
    @State private var period = HistoryPeriod.all
    @State private var projectFilter = ""
    @State private var selectedDay: Date?
    @State private var chartSelection: Date?
    @State private var customStart = Calendar.current.startOfDay(for: .now)
    @State private var customEnd = Calendar.current.startOfDay(for: .now)
    @State private var heatmapYearOffset = 0
    @State private var showsRhythmDetails = false
    @State private var showsWeeklyReview = false
    @State private var reportPreviewText: String?
    @State private var isWide = false

    private var localCalendar: Calendar {
        var calendar = environmentCalendar
        calendar.locale = locale
        return calendar
    }

    private var bundle: Bundle { Bundle.aevoraLocalized(for: locale) }

    /// Everything derived from the store for one render pass.
    private struct Snapshot {
        let calendar: Calendar
        let lookup: HistoryLookup
        let interval: DateInterval?
        let monthly: Bool
        let chartUnit: Calendar.Component
        let days: [HistoryDaySummary]
        let matching: [PomodoroSession]
        let filtered: [PomodoroSession]
        let projectChoices: [HistoryProjectSummary]
        let projectTotals: [HistoryProjectSummary]
        let comparison: HistoryComparison?
        let averages: HistoryAverageSummary
    }

    private func makeSnapshot() -> Snapshot {
        let now = currentDayReference
        let calendar = localCalendar
        let lookup = HistoryLookup(sessions: storedSessions, organization: organization)
        let interval = period.dateInterval(now: now, calendar: calendar, customStart: customStart, customEnd: customEnd)
        let matching = lookup.active.filter { projectFilter.isEmpty || projectFilter == lookup.projectKey($0) }
        let monthly = period == .year || (period == .custom && (interval.map { calendar.dateComponents([.day], from: $0.start, to: $0.end).day ?? 0 } ?? 0) > 62)
        let chartUnit: Calendar.Component = monthly ? .month : .day
        let days = period != .all && period != .today
            ? HistoryDaySummary.days(sessions: matching, interval: interval, calendar: calendar, component: chartUnit)
            : HistoryDaySummary.lastSevenDays(sessions: matching, now: now, calendar: calendar)
        let filtered = matching.filter { session in
            (selectedDay.map { calendar.isDate(session.startedAt, equalTo: $0, toGranularity: chartUnit) } ?? true)
                && (period == .all || (interval.map { session.startedAt >= $0.start && session.startedAt < $0.end } == true))
        }
        return Snapshot(
            calendar: calendar,
            lookup: lookup,
            interval: interval,
            monthly: monthly,
            chartUnit: chartUnit,
            days: days,
            matching: matching,
            filtered: filtered,
            projectChoices: HistoryProjectSummary.summaries(sessions: lookup.active, metadata: lookup.metadata),
            projectTotals: HistoryProjectSummary.summaries(sessions: filtered, metadata: lookup.metadata),
            comparison: selectedDay == nil
                ? HistoryComparison(sessions: matching, period: period, now: now, calendar: calendar, customInterval: interval)
                : nil,
            averages: HistoryAverageSummary(sessions: filtered, interval: selectedDay == nil ? interval : nil, calendar: calendar)
        )
    }

    private func reportText(_ data: Snapshot) -> String {
        HistoryExport.reportText(
            periodTitle: period.localizedTitle(locale: locale),
            interval: data.interval,
            calendar: data.calendar,
            locale: locale,
            projectFilterName: data.projectChoices.first { $0.id == projectFilter }?.name,
            searchQuery: "",
            averages: data.averages,
            projects: data.projectTotals,
            taskEstimates: HistoryTaskEstimateSummary.summaries(sessions: data.filtered, metadata: data.lookup.metadata, tasks: tasks)
        )
    }

    var body: some View {
        NavigationStack {
            page(makeSnapshot())
                .navigationTitle("Statistiques")
                .toolbar {
                    ToolbarItem {
                        Button("Synthèse hebdomadaire", systemImage: "calendar") { showsWeeklyReview = true }
                    }
                }
                .sheet(isPresented: $showsWeeklyReview) {
                    WeeklyReviewScreen(searchQuery: "", projectFilter: projectFilter)
                        #if os(iOS)
                        .presentationDetents([.large])
                        .presentationBackground(palette.canvas)
                        #endif
                }
                .sheet(isPresented: Binding(get: { reportPreviewText != nil }, set: { if !$0 { reportPreviewText = nil } })) {
                    if let reportPreviewText {
                        HistoryReportSheet(reportText: reportPreviewText)
                    }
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
            clearSelection()
        }
        .onChange(of: customStart) { _, _ in clearSelection() }
        .onChange(of: customEnd) { _, _ in clearSelection() }
    }

    private func clearSelection() {
        selectedDay = nil
        chartSelection = nil
    }

    private func page(_ data: Snapshot) -> some View {
        ScrollViewReader { pageProxy in
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.xl) {
                    filters(data)
                    metrics(data)
                    Divider()
                    goals(data)
                    // Keep date navigation available when the selected day has no sessions.
                    if data.filtered.isEmpty && selectedDay == nil {
                        emptyState(hasSessions: !data.lookup.active.isEmpty)
                    } else {
                        activityChart(data)
                        columns {
                            heatmap(data, pageProxy: pageProxy)
                            insights(data)
                        }
                        rhythms(data)
                        columns {
                            projects(data)
                            estimates(data)
                        }
                        exports(data)
                    }
                }
                .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                .padding(.vertical, AevoraSpacing.md)
                .frame(maxWidth: 1100, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("history.overviewScroll")
            .background(palette.canvas)
            .onGeometryChange(for: Bool.self) { $0.size.width >= 820 } action: { isWide = $0 }
        }
    }

    private func columns<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let layout = isWide && !dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.xl))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xl))
        return layout { content() }
    }

    private func flatPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) { content() }
            .padding(AevoraSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
    }

    private func dateText(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale))
    }

    // MARK: Filters

    private func filters(_ data: Snapshot) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            if dynamicTypeSize.isAccessibilitySize {
                Picker("Période", selection: Binding(get: { period }, set: { period = $0; clearSelection() })) {
                    ForEach(HistoryPeriod.allCases) { Text($0.titleKey).tag($0) }
                }
                .pickerStyle(.menu)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        ForEach(HistoryPeriod.allCases) { item in
                            periodButton(item)
                        }
                    }
                    .padding(3)
                    .background(palette.surfaceSecondary, in: Capsule())
                }
            }

            Picker("Projet", selection: $projectFilter) {
                Text("Tous les projets").tag("")
                ForEach(data.projectChoices) { project in
                    projectTitle(project).tag(project.id)
                }
            }
            .pickerStyle(.menu)
            .fixedSize()

            if period == .custom {
                DatePicker("Du", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                DatePicker("Au (inclus)", selection: $customEnd, in: customStart..., displayedComponents: .date)
            }

            Group {
                if let interval = data.interval {
                    Text("Du \(dateText(interval.start)) au \(dateText(interval.end.addingTimeInterval(-1))) · \(data.calendar.timeZone.identifier)")
                } else {
                    Text("Fuseau horaire : \(data.calendar.timeZone.identifier)")
                }
            }
            .font(.caption)
            .foregroundStyle(palette.textTertiary)

            if let selectedDay {
                Button {
                    clearSelection()
                } label: {
                    Label(dateText(selectedDay), systemImage: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .accessibilityIdentifier("history.selectedDay")
            }
        }
    }

    private func periodButton(_ item: HistoryPeriod) -> some View {
        let isSelected = period == item
        return Button {
            period = item
            clearSelection()
        } label: {
            Text(item.titleKey)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(palette.textPrimary)
                .padding(.horizontal, 12)
                .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
                .background(isSelected ? palette.surfacePrimary : .clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func projectTitle(_ project: HistoryProjectSummary) -> Text {
        project.id == "none" ? Text("Sans projet") : Text(verbatim: project.name)
    }

    // MARK: Totals

    private func metrics(_ data: Snapshot) -> some View {
        let averages = data.averages
        let totalMinutes = data.filtered.reduce(0) { $0 + $1.durationMinutes }
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 240 : 140), alignment: .topLeading)],
                alignment: .leading,
                spacing: AevoraSpacing.md
            ) {
                metric(totalMinutes.formattedDuration(locale: locale), label: "Total")
                metric("\(data.filtered.count)", label: "Sessions")
                metric(averages.averageSessionMinutes.map { Int($0.rounded()).formattedDuration(locale: locale) } ?? "—", label: "Durée moyenne")
                metric(
                    averages.periodDayCount.map { String(localized: "\(averages.activeDayCount) sur \($0)", bundle: bundle, locale: locale) }
                        ?? "\(averages.activeDayCount)",
                    label: "Jours actifs"
                )
                metric(averages.averageActiveDayMinutes.map { Int($0.rounded()).formattedDuration(locale: locale) } ?? "—", label: "Moyenne par jour actif")
                if let average = averages.averagePeriodDayMinutes, let count = averages.periodDayCount, count > 1 {
                    metric(Int(average.rounded()).formattedDuration(locale: locale), label: "Moyenne par jour sur la période")
                }
            }
            if let comparison = data.comparison {
                comparisonLine(comparison)
            }
        }
    }

    private func metric(_ value: String, label: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: value)
                .font(.title.weight(.bold).monospacedDigit())
                .foregroundStyle(palette.textPrimary)
            Text(label)
                .font(.caption)
                .foregroundStyle(palette.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private func comparisonLine(_ comparison: HistoryComparison) -> some View {
        let delta = comparison.current.minutes - comparison.previous.minutes
        let deltaText = delta > 0
            ? "+\(delta.formattedDuration(locale: locale))"
            : delta < 0
                ? "−\(abs(delta).formattedDuration(locale: locale))"
                : String(localized: "Égal", bundle: bundle, locale: locale)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text(verbatim: deltaText).fontWeight(.semibold)
                Text(verbatim: "·")
                Text("Période précédente")
                Text(verbatim: "·")
                Text("\(comparison.previous.count) sessions")
                Text(verbatim: "·")
                Text(comparison.previous.minutes.formattedDurationKey)
            }
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(palette.textSecondary)
            Text("Référence : \(dateText(comparison.previousInterval.start)) – \(dateText(comparison.previousInterval.end.addingTimeInterval(-1))) (\(comparison.dayCount) j).")
                .font(.caption)
                .foregroundStyle(palette.textTertiary)
        }
    }

    // MARK: Goals

    @ViewBuilder
    private func goals(_ data: Snapshot) -> some View {
        let today = HistorySummary(sessions: data.lookup.active, date: currentDayReference, calendar: data.calendar)
        let weekly = HistoryWeeklyGoalSummary(
            sessions: data.lookup.active,
            weeklyGoalMinutes: weeklyGoalMinutes,
            restWeekdays: RestWeekdays.parse(restWeekdaysRaw),
            now: currentDayReference,
            calendar: data.calendar
        )
        flatPanel {
            HStack(alignment: .firstTextBaseline) {
                AevoraSectionHeader(title: "Aujourd’hui")
                Spacer(minLength: AevoraSpacing.xs)
                Text("\(today.count) sessions · \(today.minutes.formattedDuration(locale: locale))")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
            }
            if dailyGoalMinutes > 0 {
                Text("Objectif quotidien : \(today.minutes) / \(dailyGoalMinutes) min")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
                AevoraProgressTrack(progress: min(1, Double(today.minutes) / Double(dailyGoalMinutes)), role: .focus, height: 5)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Objectif quotidien")
                    .accessibilityValue(String(localized: "\(today.minutes) minutes sur \(dailyGoalMinutes)", bundle: bundle, locale: locale))
            }
            if let weekly {
                Divider()
                HStack(alignment: .firstTextBaseline) {
                    Text("Objectif hebdomadaire")
                    Spacer(minLength: AevoraSpacing.xs)
                    Text(verbatim: "\(weekly.recordedMinutes.formattedDuration(locale: locale)) / \(weekly.weeklyGoalMinutes.formattedDuration(locale: locale))")
                        .monospacedDigit()
                }
                .font(.subheadline)
                .foregroundStyle(palette.textPrimary)
                AevoraProgressTrack(progress: weekly.progress, role: .focus, height: 5)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Objectif hebdomadaire")
                    .accessibilityValue(String(localized: "\(weekly.recordedMinutes) minutes sur \(weekly.weeklyGoalMinutes)", bundle: bundle, locale: locale))
                HStack {
                    Text("Jours actifs cette semaine : \(weekly.activeDays)")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                    if weekly.isTodayRestDay {
                        Spacer(minLength: AevoraSpacing.xs)
                        AevoraStatusPill(title: "Jour de repos", systemImage: "leaf", role: .neutral)
                    }
                }
            }
        }
    }

    // MARK: Chart

    private struct Segment: Identifiable {
        let id: String
        let date: Date
        let project: String?
        var minutes: Int
    }

    /// Splits each chart bucket by project.
    private func segments(_ data: Snapshot) -> [Segment] {
        var buckets: [Date: Date] = [:]
        for day in data.days {
            if let start = data.calendar.dateInterval(of: data.chartUnit, for: day.date)?.start {
                buckets[start] = day.date
            }
        }
        let limits = period != .all && period != .today ? data.interval : nil
        var result: [String: Segment] = [:]
        for session in data.matching {
            if let limits, session.startedAt < limits.start || session.startedAt >= limits.end { continue }
            guard let start = data.calendar.dateInterval(of: data.chartUnit, for: session.startedAt)?.start,
                  let date = buckets[start] else { continue }
            let key = "\(date.timeIntervalSinceReferenceDate)|\(data.lookup.projectKey(session))"
            if result[key] == nil {
                result[key] = Segment(id: key, date: date, project: data.lookup.projectName(session), minutes: 0)
            }
            result[key]?.minutes += session.durationMinutes
        }
        return result.values.sorted { $0.id < $1.id }
    }

    private func bucketStyle(monthly: Bool) -> Date.FormatStyle {
        (monthly ? Date.FormatStyle.dateTime.month(.wide).year() : Date.FormatStyle.dateTime.day().month().year()).locale(locale)
    }

    private func activityChart(_ data: Snapshot) -> some View {
        let showGoalRule = !data.monthly && dailyGoalMinutes > 0 && data.days.count <= 31
        let peak = data.days.map(\.minutes).max() ?? 0
        let yMax = max(30, Int(Double(max(peak, showGoalRule ? dailyGoalMinutes : 0)) * 1.15))
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(period != .all && period != .today ? period.titleKey : LocalizedStringKey("Les 7 derniers jours"))
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                    Text(data.days.reduce(0) { $0 + $1.minutes }.formattedDurationKey)
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer(minLength: AevoraSpacing.xs)
                Menu {
                    Button("Toute la période") { clearSelection() }
                    ForEach(data.days) { day in
                        Button {
                            selectedDay = day.date
                        } label: {
                            Text(verbatim: "\(day.date.formatted(bucketStyle(monthly: data.monthly))) · \(day.minutes.formattedDuration(locale: locale))")
                        }
                    }
                } label: {
                    Label(data.monthly ? "Choisir un mois" : "Choisir une journée", systemImage: "calendar")
                }
                .fixedSize()
            }

            Chart {
                ForEach(segments(data)) { segment in
                    let isDimmed = selectedDay.map { !data.calendar.isDate($0, equalTo: segment.date, toGranularity: data.chartUnit) } ?? false
                    BarMark(
                        x: .value(data.monthly ? "Mois" : "Jour", segment.date, unit: data.chartUnit, calendar: data.calendar),
                        y: .value("Minutes", segment.minutes)
                    )
                    .foregroundStyle(HistoryProjectColor.color(for: segment.project).opacity(isDimmed ? 0.3 : 1))
                    .cornerRadius(3)
                    .accessibilityLabel(Text(verbatim: "\(segment.date.formatted(bucketStyle(monthly: data.monthly))), \(segment.project ?? String(localized: "Sans projet", bundle: bundle, locale: locale))"))
                    .accessibilityValue(String(localized: "\(segment.minutes) minutes", bundle: bundle, locale: locale))
                }
                if showGoalRule {
                    RuleMark(y: .value("Objectif quotidien", dailyGoalMinutes))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4]))
                        .foregroundStyle(palette.textTertiary)
                }
            }
            .frame(height: 200)
            .chartYScale(domain: 0...yMax)
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 7)) { _ in
                    AxisValueLabel(
                        format: (data.monthly
                            ? Date.FormatStyle.dateTime.month(.abbreviated)
                            : (period == .month || period == .custom
                                ? Date.FormatStyle.dateTime.day()
                                : Date.FormatStyle.dateTime.weekday(.abbreviated))
                        ).locale(locale)
                    )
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
                      data.days.contains(where: { data.calendar.isDate($0.date, equalTo: date, toGranularity: data.chartUnit) }) else { return }
                selectedDay = data.calendar.dateInterval(of: data.chartUnit, for: date)?.start
            }

            if data.monthly {
                Text("Minutes par mois ; les mois aux bornes sont limités aux dates choisies.")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
            }
            if showGoalRule {
                Text("Objectif quotidien : \(dailyGoalMinutes) min")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
            }
        }
    }

    // MARK: Heatmap and insights

    private func heatmap(_ data: Snapshot, pageProxy: ScrollViewProxy) -> some View {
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
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    private func insights(_ data: Snapshot) -> some View {
        let weekday = HistoryWeekdaySummary.breakdown(sessions: data.filtered, calendar: data.calendar)
            .filter { $0.minutes > 0 }.max { $0.minutes < $1.minutes }
        let hour = HistoryHourSummary.breakdown(sessions: data.filtered, calendar: data.calendar)
            .filter { $0.count > 0 }.max { $0.count < $1.count }
        return Group {
            if weekday != nil || hour != nil {
                flatPanel {
                    if let weekday {
                        LabeledContent("Jour le plus actif", value: weekday.fullName)
                    }
                    if let hour {
                        Divider()
                        LabeledContent("Créneau de départ principal", value: String(localized: "\(hour.hour) h", bundle: bundle, locale: locale))
                    }
                }
                .frame(maxWidth: isWide ? 340 : .infinity)
            }
        }
    }

    private func rhythms(_ data: Snapshot) -> some View {
        let weekdays = HistoryWeekdaySummary.breakdown(sessions: data.filtered, calendar: data.calendar)
        let hours = HistoryHourSummary.breakdown(sessions: data.filtered, calendar: data.calendar)
        return VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            AevoraSectionHeader(title: "Rythmes de concentration")
            Text("Répartition fondée sur l’heure locale de départ, sans découpage historique.")
                .font(.caption)
                .foregroundStyle(palette.textTertiary)
            columns {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Par jour de la semaine")
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                    Chart(weekdays) { item in
                        BarMark(x: .value("Jour", item.shortSymbol), y: .value("Minutes", item.minutes), width: .ratio(0.56))
                            .foregroundStyle(palette.progressColor(for: .focus))
                            .cornerRadius(3)
                            .accessibilityLabel(item.fullName)
                            .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: bundle, locale: locale))
                    }
                    .frame(height: 110)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Par heure de départ")
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                    Chart(hours) { item in
                        BarMark(x: .value("Heure", item.hour), y: .value("Minutes", item.minutes), width: .ratio(0.68))
                            .foregroundStyle(palette.progressColor(for: .focus))
                            .cornerRadius(2)
                            .accessibilityLabel(String(localized: "\(item.hour) h", bundle: bundle, locale: locale))
                            .accessibilityValue(String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: bundle, locale: locale))
                    }
                    .frame(height: 110)
                    .chartXScale(domain: -0.6...23.6)
                    .chartXAxis { AxisMarks(values: [0, 6, 12, 18, 23]) }
                }
            }
            DisclosureGroup("Tableaux détaillés", isExpanded: $showsRhythmDetails) {
                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    ForEach(weekdays) { item in
                        LabeledContent(
                            item.fullName,
                            value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: bundle, locale: locale)
                        )
                    }
                    Divider()
                    ForEach(hours.filter { $0.count > 0 }) { item in
                        LabeledContent(
                            String(localized: "\(item.hour) h", bundle: bundle, locale: locale),
                            value: String(localized: "\(item.count) sessions · \(item.minutes.formattedDuration(locale: locale))", bundle: bundle, locale: locale)
                        )
                    }
                }
                .font(.footnote)
                .padding(.top, AevoraSpacing.xs)
            }
        }
    }

    // MARK: Projects and estimates

    @ViewBuilder
    private func projects(_ data: Snapshot) -> some View {
        if !data.projectTotals.isEmpty {
            let maxMinutes = max(1, data.projectTotals.map(\.minutes).max() ?? 1)
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraSectionHeader(title: "Répartition par projet")
                ForEach(data.projectTotals) { project in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(alignment: .firstTextBaseline) {
                            projectTitle(project)
                                .foregroundStyle(palette.textPrimary)
                            Spacer(minLength: AevoraSpacing.xs)
                            Text("\(project.count) sessions · \(project.minutes.formattedDuration(locale: locale))")
                                .monospacedDigit()
                                .foregroundStyle(palette.textSecondary)
                        }
                        .font(.subheadline)
                        bar(
                            fraction: Double(project.minutes) / Double(maxMinutes),
                            color: HistoryProjectColor.color(for: project.id == "none" ? nil : project.name)
                        )
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    private func bar(fraction: Double, color: Color) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.surfaceSecondary)
                Capsule().fill(color).frame(width: proxy.size.width * min(1, max(0, fraction)))
            }
        }
        .frame(height: 5)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func estimates(_ data: Snapshot) -> some View {
        let items = HistoryTaskEstimateSummary.summaries(sessions: data.filtered, metadata: data.lookup.metadata, tasks: tasks)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraSectionHeader(title: "Estimations et réalisé")
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: item.title)
                            .font(.subheadline)
                            .foregroundStyle(palette.textPrimary)
                        if !item.projectName.isEmpty {
                            Text(verbatim: item.projectName)
                                .font(.caption)
                                .foregroundStyle(palette.textTertiary)
                        }
                        HStack {
                            if let estimated = item.estimatedSessions {
                                Text("\(item.completedSessions) / \(estimated) sessions")
                            } else {
                                Text("\(item.completedSessions) sessions · Sans estimation")
                            }
                            Spacer(minLength: AevoraSpacing.xs)
                            Text(item.recordedMinutes.formattedDurationKey)
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                        if let estimated = item.estimatedSessions, estimated > 0 {
                            AevoraProgressTrack(progress: Double(item.completedSessions) / Double(estimated), role: .focus, height: 4)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("Estimations exprimées en nombre de sessions, sans conversion en temps mesuré. Les durées conservées sont arrondies à la minute supérieure.")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    // MARK: Exports and empty state

    private func exports(_ data: Snapshot) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.xs))
        let filtered = data.filtered
        let metadata = data.lookup.metadata
        return layout {
            Button {
                reportPreviewText = reportText(data)
            } label: {
                Label("Consulter le bilan", systemImage: "doc.text")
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
        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: dynamicTypeSize.isAccessibilitySize))
        .disabled(filtered.isEmpty)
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
                period = .all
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
