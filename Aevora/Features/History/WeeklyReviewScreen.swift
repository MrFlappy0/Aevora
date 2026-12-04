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

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Votre semaine").font(.largeTitle.weight(.semibold))
                        Text("\(review.interval.start.formatted(.dateTime.day().month().locale(locale))) – \(review.interval.end.addingTimeInterval(-1).formatted(.dateTime.day().month().year().locale(locale)))")
                            .font(.subheadline).foregroundStyle(.secondary)
                        HStack {
                            Button("Semaine précédente", systemImage: "chevron.left") { weekOffset -= 1 }
                                .labelStyle(.iconOnly)
                            Spacer()
                            Text(weekOffset == 0 ? "Semaine en cours" : "Semaine terminée").font(.subheadline.weight(.medium))
                            Spacer()
                            Button("Semaine suivante", systemImage: "chevron.right") { weekOffset += 1 }
                                .labelStyle(.iconOnly).disabled(weekOffset >= 0)
                        }
                        .buttonStyle(.bordered)
                    }
                    if !searchQuery.isEmpty || !projectFilter.isEmpty {
                        Label("Les filtres de recherche et de projet sont appliqués.", systemImage: "line.3.horizontal.decrease")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    AevoraCardSurface {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Temps de concentration").font(.subheadline).foregroundStyle(.secondary)
                            Text(Duration.seconds(review.minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))).font(.largeTitle.weight(.semibold).monospacedDigit())
                            Text("\(review.sessions.count) sessions · \(review.activeDays) jours actifs")
                                .font(.subheadline).foregroundStyle(.secondary)
                            LabeledContent("Écart avec la semaine précédente", value: (review.minutes - review.previousMinutes).formatted(.number.sign(strategy: .always())) + " min")
                                .font(.footnote)
                            if let percentage = review.percentageChange {
                                Text(percentage.formatted(.percent.precision(.fractionLength(0)).sign(strategy: .always())))
                                    .font(.footnote).foregroundStyle(palette.interactiveLinkText)
                            }
                            if weekOffset == 0 {
                                Text("Comparaison sur les mêmes jours calendaires, aujourd’hui inclus. La semaine est partielle.")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            if weeklyGoal > 0 {
                                ProgressView(value: Double(review.minutes), total: Double(max(weeklyGoal, review.minutes)))
                                Text("\(review.minutes) min sur un objectif de \(weeklyGoal) min").font(.caption)
                            }
                        }
                    }
                    AevoraCardSurface {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Évolution quotidienne").font(.headline)
                            Chart(review.days) { day in
                                BarMark(x: .value("Jour", day.date, unit: .day, calendar: calendar), y: .value("Minutes", day.minutes))
                                    .foregroundStyle(palette.identityAccent).cornerRadius(4)
                                    .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).locale(locale)))
                                    .accessibilityValue("\(day.minutes) minutes")
                            }
                            .frame(height: 180)
                            .chartXAxis { AxisMarks(values: .stride(by: .day)) { AxisValueLabel(format: .dateTime.weekday(.narrow)) } }
                            if review.sessions.isEmpty {
                                Text("Aucune concentration enregistrée sur cette semaine.").font(.callout).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if let activity = review.leadingActivity {
                        LabeledContent("Activité principale", value: activity)
                    }
                    if let peak = review.days.filter({ $0.minutes > 0 }).max(by: { $0.minutes < $1.minutes }) {
                        LabeledContent("Jour le plus actif", value: peak.date.formatted(.dateTime.weekday(.wide).locale(locale)))
                    }
                    if let hour = review.leadingStartHour {
                        LabeledContent("Créneau de départ principal", value: "\(hour) h – \(hour + 2) h")
                    }
                    Text("Temps enregistré, sans les pauses ni les sessions de la corbeille. Les créneaux décrivent l’heure de départ, pas la qualité du travail.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ShareLink(item: report(review)) { Label("Partager la synthèse", systemImage: "square.and.arrow.up") }
                }
                .padding(AevoraPlatformMetrics.contentHorizontalMargin)
                .frame(maxWidth: 760).frame(maxWidth: .infinity)
            }
            .background(palette.canvas)
            .navigationTitle("Synthèse hebdomadaire")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } } }
        }
        #if os(macOS)
        .frame(minWidth: 500, minHeight: 560)
        #endif
    }

    private func report(_ review: HistoryWeeklyReview) -> String {
        [String(localized: "Synthèse hebdomadaire"),
         review.interval.start.formatted(date: .abbreviated, time: .omitted),
         String(localized: "\(review.minutes) minutes"),
         String(localized: "\(review.sessions.count) sessions · \(review.activeDays) jours actifs"),
         review.leadingActivity ?? ""].filter { !$0.isEmpty }.joined(separator: "\n")
    }
}
