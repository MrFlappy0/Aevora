import SwiftData
import SwiftUI

/// "Today" title, the day's total and what is planned next.
struct TodayMobileHeader: View {
    @Environment(\.locale) private var locale

    var body: some View {
        let next = PlanStore.shared.blocks(on: .now, calendar: .current).first { $0.end > .now }
        VStack(spacing: AevoraSpacing.md) {
            HStack(alignment: .firstTextBaseline) {
                Text("Aujourd’hui")
                    .font(.largeTitle.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: AevoraSpacing.xs)
                FocusTodaySummary(style: .compact)
            }
            if let next {
                VStack(spacing: 4) {
                    Text(verbatim: next.title).font(.title2.weight(.semibold))
                    Text("Ensuite, \(next.start.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Done, meetings and planned work of the day in one grouped list.
struct TodayAgenda: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @Query(sort: \PomodoroSession.startedAt) private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]

    var body: some View {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        let entries = DayEntry.entries(
            on: .now, calendar: calendar, sessions: sessions, organization: organization,
            blocks: PlanStore.shared.blocks,
            meetings: DayEntry.meetings(from: start, to: start.addingTimeInterval(86_400))
        )
        if !entries.isEmpty {
            VStack(spacing: 0) {
                ForEach(entries) { entry in
                    HStack(alignment: .firstTextBaseline, spacing: AevoraSpacing.xs) {
                        Circle().fill(Color.aevoraProject(entry.projectID)).frame(width: 8, height: 8)
                        Text(verbatim: entry.start.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))
                            .monospacedDigit()
                        Group {
                            if entry.title.isEmpty { Text("Concentration") } else { Text(verbatim: entry.title) }
                        }
                        .lineLimit(2)
                        Spacer(minLength: AevoraSpacing.xs)
                        kindLabel(entry.kind).foregroundStyle(palette.textSecondary)
                    }
                    .font(.subheadline)
                    .padding(.vertical, AevoraSpacing.sm)
                    .accessibilityElement(children: .combine)
                    if entry.id != entries.last?.id { Divider() }
                }
            }
            .padding(.horizontal, AevoraSpacing.md)
            .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
        }
    }

    private func kindLabel(_ kind: DayEntry.Kind) -> Text {
        switch kind {
        case .done: Text("fait")
        case .meeting: Text("Calendrier")
        case .planned: Text("prévu")
        }
    }
}
