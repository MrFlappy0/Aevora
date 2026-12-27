import SwiftUI
import SwiftData

/// Today's sessions, daily goal and week total, read from the stored history.
struct FocusTodaySummary: View {
    enum Style {
        /// Grouped rows of today's sessions.
        case sessions
        /// Daily goal and week totals.
        case totals
        /// One-line daily total.
        case compact
    }

    let style: Style
    @State private var date = Date.now

    var body: some View {
        FocusTodayQuery(style: style, date: date)
            .id(Calendar.current.startOfDay(for: date))
            .onAppear { date = .now }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    date = .now
                }
            }
    }
}

private struct FocusTodayQuery: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @AppStorage("dailyFocusGoalMinutes") private var dailyGoal = 0
    @AppStorage("weeklyFocusGoalMinutes") private var weeklyGoal = 0
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    let style: FocusTodaySummary.Style
    let date: Date

    init(style: FocusTodaySummary.Style, date: Date) {
        self.style = style
        self.date = date
        let week = Calendar.current.dateInterval(of: .weekOfYear, for: date)
        let start = week?.start ?? date
        let end = week?.end ?? date
        _sessions = Query(
            filter: #Predicate<PomodoroSession> { $0.startedAt >= start && $0.startedAt < end },
            sort: \PomodoroSession.startedAt
        )
        _organization = Query(filter: #Predicate<SessionOrganization> { $0.deletedAt != nil })
    }

    private var visibleSessions: [PomodoroSession] {
        let deleted = Set(organization.map(\.sessionID))
        return sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
    }

    var body: some View {
        let week = visibleSessions
        let today = week.filter { Calendar.current.isDate($0.startedAt, inSameDayAs: date) }
        let todayMinutes = HistorySummary(sessions: today, date: date).minutes

        switch style {
        case .compact:
            if todayMinutes > 0 || dailyGoal > 0 {
                Text(verbatim: total(todayMinutes, goal: dailyGoal))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(palette.textSecondary)
                    .accessibilityLabel("Aujourd’hui")
                    .accessibilityValue(total(todayMinutes, goal: dailyGoal))
            }
        case .sessions:
            if !today.isEmpty {
                rows(today)
            }
        case .totals:
            VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                totalRow("Aujourd’hui", minutes: todayMinutes, goal: dailyGoal)
                totalRow("Cette semaine", minutes: week.reduce(0) { $0 + $1.durationMinutes }, goal: weeklyGoal)
            }
        }
    }

    private func rows(_ today: [PomodoroSession]) -> some View {
        VStack(spacing: 0) {
            ForEach(today) { session in
                HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                    Text(verbatim: session.startedAt.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))
                        .monospacedDigit()
                    Group {
                        if session.title.isEmpty {
                            Text("Concentration")
                        } else {
                            Text(verbatim: session.title)
                        }
                    }
                    .lineLimit(2)
                    Spacer(minLength: AevoraSpacing.xs)
                    Text("\(session.durationMinutes) min")
                        .monospacedDigit()
                        .foregroundStyle(palette.textSecondary)
                }
                .font(.subheadline)
                .foregroundStyle(palette.textPrimary)
                .padding(.vertical, AevoraSpacing.sm)
                .accessibilityElement(children: .combine)

                if session.persistentModelID != today.last?.persistentModelID {
                    Divider()
                }
            }
        }
        .padding(.horizontal, AevoraSpacing.md)
        .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
    }

    private func totalRow(_ title: LocalizedStringKey, minutes: Int, goal: Int) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: AevoraSpacing.xs)
                Text(verbatim: total(minutes, goal: goal))
                    .monospacedDigit()
                    .foregroundStyle(palette.textSecondary)
            }
            .font(.subheadline)
            if goal > 0 {
                AevoraProgressTrack(progress: Double(minutes) / Double(goal), role: .focus, height: 4)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func total(_ minutes: Int, goal: Int) -> String {
        goal > 0 ? "\(duration(minutes)) / \(duration(goal))" : duration(minutes)
    }

    private func duration(_ minutes: Int) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        if minutes < 60 { return String(localized: "\(minutes) min", bundle: bundle, locale: locale) }
        return minutes % 60 == 0
            ? String(localized: "\(minutes / 60) h", bundle: bundle, locale: locale)
            : String(localized: "\(minutes / 60) h \(minutes % 60) min", bundle: bundle, locale: locale)
    }
}
