import Combine
import EventKit
import SwiftData
import SwiftUI

/// Done, meetings and planned work of the day in one grouped list.
struct TodayAgenda: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.locale) private var locale
    @Query(sort: \PomodoroSession.startedAt) private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Environment(\.scenePhase) private var scenePhase
    @State private var calendarRevision = 0

    var body: some View {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: .now)
        let _ = calendarRevision
        let entries = DayEntry.entries(
            on: .now, calendar: calendar, sessions: sessions, organization: organization,
            blocks: PlanStore.shared.blocks,
            meetings: DayEntry.meetings(from: start, to: start.addingTimeInterval(86_400))
        )
        Group {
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
                        .modifier(MeetingActions(entry: entry))
                        if entry.id != entries.last?.id { Divider() }
                    }
                }
                .padding(.horizontal, AevoraSpacing.md)
                .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
            }
        }
        .onChange(of: scenePhase) { calendarRevision += 1 }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
            calendarRevision += 1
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
