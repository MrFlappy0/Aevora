#if os(macOS)
import SwiftUI
import SwiftData

/// Bounded daily summary rendered outside the second-by-second timer timeline.
struct MenuDailySummary: View {
    private let fixedReferenceDate: Date?
    let onOpenHistory: () -> Void
    @State private var date: Date
    @State private var visible = true

    init(referenceDate: Date? = nil, onOpenHistory: @escaping () -> Void) {
        self.fixedReferenceDate = referenceDate
        self.onOpenHistory = onOpenHistory
        _date = State(initialValue: referenceDate ?? Date())
    }

    var body: some View {
        let activeDate = fixedReferenceDate ?? date
        Group {
            if visible {
                MenuDayQuery(date: activeDate, onOpenHistory: onOpenHistory)
                    .id(Calendar.current.startOfDay(for: activeDate))
            }
        }
        .onAppear {
            date = fixedReferenceDate ?? .now
            visible = true
        }
        .onDisappear { visible = false }
        .task(id: visible && fixedReferenceDate == nil ? activeDate : nil) {
            guard visible, fixedReferenceDate == nil else { return }
            while !Task.isCancelled {
                let now = Date()
                guard let end = Calendar.current.dateInterval(of: .day, for: now)?.end else { return }
                do { try await Task.sleep(for: .seconds(max(1, end.timeIntervalSince(now)))) }
                catch { return }
                date = .now
            }
        }
        .task(id: fixedReferenceDate == nil) {
            guard fixedReferenceDate == nil else { return }
            for await _ in NotificationCenter.default.notifications(named: NSNotification.Name.NSSystemTimeZoneDidChange) {
                date = .now
            }
        }
        .task(id: fixedReferenceDate == nil) {
            guard fixedReferenceDate == nil else { return }
            for await _ in NotificationCenter.default.notifications(named: NSNotification.Name.NSSystemClockDidChange) {
                date = .now
            }
        }
    }
}

private struct MenuDayQuery: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @AppStorage("dailyFocusGoalMinutes") private var goal = 0
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    let date: Date
    let onOpenHistory: () -> Void

    init(date: Date, onOpenHistory: @escaping () -> Void) {
        self.date = date
        self.onOpenHistory = onOpenHistory
        let interval = Calendar.current.dateInterval(of: .day, for: date)
        let start = interval?.start ?? date
        let end = interval?.end ?? date
        _sessions = Query(filter: #Predicate<PomodoroSession> { $0.startedAt >= start && $0.startedAt < end })
        _organization = Query(filter: #Predicate<SessionOrganization> { $0.deletedAt != nil })
    }

    var body: some View {
        let deleted = Set(organization.map(\.sessionID))
        let visible = sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
        let summary = HistorySummary(sessions: visible, date: date)
        let goalReached = goal > 0 && summary.minutes >= goal
        let progress = goal > 0 ? min(1, Double(summary.minutes) / Double(goal)) : 0

        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                Text("Aujourd’hui")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.textSecondary)
                Spacer(minLength: 4)
                Button("Historique", action: onOpenHistory)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.interactiveLinkText)
                    .buttonStyle(.plain)
            }

            HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(verbatim: summary.minutes.formattedMenuDuration(locale: locale))
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                    Text(verbatim: "·")
                        .font(.caption)
                        .foregroundStyle(palette.textTertiary)
                        .accessibilityHidden(true)
                    Text("\(summary.count) sessions")
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer(minLength: 4)
                if goal > 0 {
                    HStack(spacing: 4) {
                        if goalReached {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(palette.statusText(for: .recovery))
                                .accessibilityLabel("Objectif atteint")
                        }
                        Text(verbatim: "\(summary.minutes.formattedMenuDuration(locale: locale)) / \(goal.formattedMenuDuration(locale: locale))")
                            .font(.caption.weight(.medium).monospacedDigit())
                            .foregroundStyle(goalReached ? palette.statusText(for: .recovery) : palette.textSecondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Objectif quotidien")
                    .accessibilityValue(
                        String(
                            localized: "\(summary.minutes) minutes sur \(goal)",
                            bundle: Bundle.aevoraLocalized(for: locale),
                            locale: locale
                        )
                    )
                }
            }

            if goal > 0 {
                AevoraProgressTrack(
                    progress: progress,
                    role: goalReached ? .recovery : .focus,
                    height: 3.5
                )
            }
        }
        .foregroundStyle(palette.textPrimary)
    }
}

private extension Int {
    func formattedMenuDuration(locale: Locale) -> String {
        let bundle = Bundle.aevoraLocalized(for: locale)
        if self < 60 { return String(localized: "\(self) min", bundle: bundle, locale: locale) }
        return self % 60 == 0
            ? String(localized: "\(self / 60) h", bundle: bundle, locale: locale)
            : String(localized: "\(self / 60) h \(self % 60) min", bundle: bundle, locale: locale)
    }
}
#endif
