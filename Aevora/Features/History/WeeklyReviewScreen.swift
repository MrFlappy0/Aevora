import SwiftUI
import SwiftData
import Charts

struct WeeklyReviewScreen: View {
    var searchQuery = ""
    var projectFilter = ""
    @Query(sort: \PomodoroSession.startedAt, order: .reverse) private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query private var storedDetails: [SessionDetail]
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss
    @Environment(\.aevoraPalette) private var palette
    @State private var weekOffset = -1
    @AppStorage("weeklyFocusGoalMinutes") private var weeklyGoal = 0

    var body: some View {
        let now = Date.now
        let reference = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: now) ?? now
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        let projects = Dictionary(organization.map { ($0.sessionID, $0.projectID?.uuidString ?? "none") }, uniquingKeysWith: { first, _ in first })
        let active = HistorySearch.filter(sessions, query: searchQuery).filter {
            ($0.sessionID.map { !deleted.contains($0) } ?? true)
                && (projectFilter.isEmpty || ($0.sessionID.flatMap { projects[$0] } ?? "none") == projectFilter)
        }
        let details = Dictionary(storedDetails.compactMap { stored -> (UUID, WorkspaceArchive.Detail)? in
            guard let value = try? JSONDecoder().decode(WorkspaceArchive.Detail.self, from: stored.payload) else { return nil }
            return (value.id, value)
        }, uniquingKeysWith: { first, _ in first })
        let review = HistoryWeeklyReview(sessions: active, details: details, reference: reference, now: now, calendar: calendar)
        let isCurrentWeek = weekOffset == 0

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.xl) {
                    weekHeading(review, isCurrentWeek: isCurrentWeek)

                    if !searchQuery.isEmpty || !projectFilter.isEmpty {
                        Label("Les filtres de recherche et de projet sont appliqués.", systemImage: "line.3.horizontal.decrease")
                            .font(.footnote)
                            .foregroundStyle(palette.textSecondary)
                    }

                    weeklySummary(review, isCurrentWeek: isCurrentWeek)
                    weeklyChart(review)

                    if review.leadingActivity != nil || review.leadingStartHour != nil {
                        weekPatterns(review)
                    }

                    Text("Temps enregistré, sans les pauses ni les sessions de la corbeille. Les créneaux décrivent l’heure de départ, pas la qualité du travail.")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)

                    ShareLink(item: report(review)) {
                        Label("Partager la synthèse", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, minHeight: AevoraPlatformMetrics.minControlHeight)
                    }
                    .buttonStyle(.bordered)
                }
                .padding(AevoraPlatformMetrics.contentHorizontalMargin)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .background(palette.canvas.ignoresSafeArea())
            .navigationTitle("Synthèse hebdomadaire")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } } }
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 560)
        #endif
    }

    private func weekHeading(_ review: HistoryWeeklyReview, isCurrentWeek: Bool) -> some View {
        let headingLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: AevoraSpacing.sm))
        let navigationLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: AevoraSpacing.xs))
            : AnyLayout(HStackLayout(spacing: AevoraSpacing.sm))

        return VStack(alignment: .leading, spacing: AevoraSpacing.md) {
            headingLayout {
                VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                    Text("Votre semaine")
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("\(review.interval.start.formatted(.dateTime.day().month().locale(locale))) – \(review.interval.end.addingTimeInterval(-1).formatted(.dateTime.day().month().year().locale(locale)))")
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: AevoraSpacing.xs)
                }
                Text(isCurrentWeek ? "Semaine en cours" : "Semaine terminée")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(palette.surfaceSecondary, in: Capsule())
            }

            navigationLayout {
                Button("Semaine précédente", systemImage: "chevron.left") { weekOffset -= 1 }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: AevoraPlatformMetrics.minControlHeight, minHeight: AevoraPlatformMetrics.minControlHeight)
                    .accessibilityLabel("Semaine précédente")
                Text(isCurrentWeek ? String(localized: "Cette semaine") : review.interval.start.formatted(.dateTime.month(.wide).year().locale(locale)))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.textPrimary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                Button("Semaine suivante", systemImage: "chevron.right") { weekOffset += 1 }
                    .labelStyle(.iconOnly)
                    .frame(minWidth: AevoraPlatformMetrics.minControlHeight, minHeight: AevoraPlatformMetrics.minControlHeight)
                    .disabled(weekOffset >= 0)
                    .accessibilityLabel("Semaine suivante")
            }
            .buttonStyle(.bordered)
        }
    }

    private func weeklySummary(_ review: HistoryWeeklyReview, isCurrentWeek: Bool) -> some View {
        let summaryLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .center, spacing: AevoraSpacing.md))

        return VStack(alignment: .leading, spacing: AevoraSpacing.md) {
            summaryLayout {
                VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                    Text("Temps de concentration")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
                    Text(Duration.seconds(review.minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                        .font(.system(.largeTitle, design: .rounded).weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                        .contentTransition(.numericText())
                    Text("\(review.sessions.count) sessions · \(review.activeDays) jours actifs")
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                }
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                }
                Image(systemName: "clock")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(palette.statusText(for: .focus))
                    .frame(width: 48, height: 48)
                    .background(palette.badgeFill(for: .focus), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    .accessibilityHidden(true)
            }

            Divider().overlay(palette.borderSubtle)

            let comparisonLayout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: AevoraSpacing.xxs))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs))
            comparisonLayout {
                Text("Écart avec la semaine précédente")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: AevoraSpacing.xs)
                }
                Text((review.minutes - review.previousMinutes).formatted(.number.sign(strategy: .always())) + " min")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                if let percentage = review.percentageChange {
                    Text(percentage.formatted(.percent.precision(.fractionLength(0)).sign(strategy: .always())))
                        .font(.caption.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                }
            }

            if isCurrentWeek {
                Text("Comparaison sur les mêmes jours calendaires, aujourd’hui inclus. La semaine est partielle.")
                    .font(.caption)
                    .foregroundStyle(palette.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if weeklyGoal > 0 {
                VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                    HStack {
                        Text("Objectif hebdomadaire")
                        Spacer()
                        Text("\(review.minutes) / \(weeklyGoal) min")
                            .monospacedDigit()
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.textSecondary)
                    ProgressView(value: Double(review.minutes), total: Double(max(weeklyGoal, review.minutes)))
                        .tint(palette.progressColor(for: review.minutes >= weeklyGoal ? .recovery : .focus))
                    if review.minutes >= weeklyGoal {
                        Text("Objectif atteint")
                            .font(.caption)
                            .foregroundStyle(palette.statusText(for: .recovery))
                    }
                }
                .padding(.top, AevoraSpacing.xs)
            }
        }
        .padding(.vertical, AevoraSpacing.md)
        .padding(.horizontal, AevoraSpacing.md)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
    }

    private func weeklyChart(_ review: HistoryWeeklyReview) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                Text("Évolution quotidienne")
                    .font(.headline)
                    .foregroundStyle(palette.textPrimary)
                Text("Minutes de concentration par jour")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }

            Chart(review.days) { day in
                BarMark(x: .value("Jour", day.date, unit: .day, calendar: calendar), y: .value("Minutes", day.minutes))
                    .foregroundStyle(palette.identityAccent)
                    .cornerRadius(4)
                    .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).locale(locale)))
                    .accessibilityValue("\(day.minutes) minutes")
            }
            .chartYAxis { AxisMarks(position: .leading) }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) {
                    AxisValueLabel(format: .dateTime.weekday(.narrow).locale(locale))
                }
            }
            .frame(height: 190)

            if review.sessions.isEmpty {
                Text("Aucune concentration enregistrée sur cette semaine.")
                    .font(.callout)
                    .foregroundStyle(palette.textSecondary)
            }
        }
    }

    private func weekPatterns(_ review: HistoryWeeklyReview) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            Text("Repères de la semaine")
                .font(.headline)
                .foregroundStyle(palette.textPrimary)
            if let activity = review.leadingActivity {
                LabeledContent("Activité principale", value: activity)
            }
            if let peak = review.days.filter({ $0.minutes > 0 }).max(by: { $0.minutes < $1.minutes }) {
                LabeledContent("Jour le plus actif", value: peak.date.formatted(.dateTime.weekday(.wide).locale(locale)))
            }
            if let hour = review.leadingStartHour {
                LabeledContent("Créneau de départ principal", value: "\(hour) h – \(hour + 2) h")
            }
        }
        .padding(.top, AevoraSpacing.xs)
    }

    private func report(_ review: HistoryWeeklyReview) -> String {
        [String(localized: "Synthèse hebdomadaire"),
         review.interval.start.formatted(date: .abbreviated, time: .omitted),
         String(localized: "\(review.minutes) minutes"),
         String(localized: "\(review.sessions.count) sessions · \(review.activeDays) jours actifs"),
         review.leadingActivity ?? ""].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

#if DEBUG
@MainActor
private func makeWeeklyReviewPreviewContainer() -> ModelContainer? {
    guard let container = try? ModelContainer(
        for: Schema(versionedSchema: PomodoroSchemaV2.self),
        configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    ) else { return nil }
    let calendar = Calendar.current
    let currentWeekStart = calendar.dateInterval(of: .weekOfYear, for: .now)?.start ?? calendar.startOfDay(for: .now)
    let previewWeekStart = calendar.date(byAdding: .weekOfYear, value: -1, to: currentWeekStart) ?? currentWeekStart
    for day in 0..<7 {
        guard let dayStart = calendar.date(byAdding: .day, value: day, to: previewWeekStart),
              let startedAt = calendar.date(bySettingHour: 9 + day % 4, minute: 0, second: 0, of: dayStart) else { continue }
        for session in 0..<(day.isMultiple(of: 3) ? 2 : 1) {
            let date = startedAt.addingTimeInterval(Double(session) * 3_600)
            container.mainContext.insert(PomodoroSession(
                title: session == 0 ? "Préparer le rapport" : "Relecture et notes",
                startedAt: date,
                durationMinutes: session == 0 ? 50 : 25,
                sessionID: UUID()
            ))
        }
    }
    return container
}

private func makeWeeklyReviewPreviewDefaults() -> UserDefaults? {
    guard let defaults = UserDefaults(suiteName: "com.aevora.WeeklyReviewPreview") else { return nil }
    defaults.set(600, forKey: "weeklyFocusGoalMinutes")
    return defaults
}

#Preview("Synthèse hebdomadaire") {
    if let container = makeWeeklyReviewPreviewContainer(),
       let previewDefaults = makeWeeklyReviewPreviewDefaults() {
        WeeklyReviewScreen()
            .defaultAppStorage(previewDefaults)
            .modelContainer(container)
            .frame(width: 720, height: 900)
            .aevoraThemed()
    }
}
#endif
