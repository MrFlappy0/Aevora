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
    @Environment(\.calendar) private var calendar
    @State private var reference = Date.now
    @State private var meetings: [CalendarEventRecord] = []
    @State private var adding = false
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @AppStorage("plan.showCalendar.v1") private var planCalendar: Bool?

    private func refresh() {
        let start = calendar.startOfDay(for: reference)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return }
        meetings = DayEntry.meetings(from: start, to: end)
    }

    var body: some View {
        let entries = DayEntry.entries(
            on: reference, calendar: calendar, sessions: sessions, organization: organization,
            blocks: PlanStore.shared.blocks,
            meetings: meetings
        )
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(reference, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Ajouter un bloc", systemImage: "plus.circle.fill") { adding = true }
                    .labelStyle(.iconOnly)
                    .font(.title2)
                    .buttonStyle(.borderless)
                    .frame(minWidth: 44, minHeight: 44)
            }
            if entries.isEmpty {
                Button("Ajouter un bloc", systemImage: "calendar.badge.plus") { adding = true }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
            } else {
                AgendaRows(entries: entries)
            }
        }
        .historyDayRefresh($reference)
        .onChange(of: reference, initial: true) { refresh() }
        .onChange(of: planCalendar) { refresh() }
        .onChange(of: CalendarCoordinator.shared.calendarManager.hasFullAccess) { refresh() }
        .onChange(of: calendarEnabled) { refresh() }
        .sheet(isPresented: $adding) { AddBlockSheet(day: reference) }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
            refresh()
        }
    }

}

struct AgendaRows: View {
    let entries: [DayEntry]
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        LazyVStack(spacing: 10) {
            ForEach(entries) { entry in
                let color = entry.projectID.map { Color.aevoraProject($0) } ?? palette.identityAccent
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
                    : AnyLayout(HStackLayout(spacing: 10))
                layout {
                    Text(entry.start, style: .time)
                        .font(.subheadline.weight(.medium).monospacedDigit())
                        .foregroundStyle(palette.textSecondary)
                    if !typeSize.isAccessibilitySize {
                        Capsule().fill(color).frame(width: 3, height: 34)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        if entry.title.isEmpty { Text("Concentration") } else { Text(verbatim: entry.title) }
                        HStack(spacing: 5) {
                            kindLabel(entry.kind)
                            Text(verbatim: "·")
                            Text(verbatim: FocusHours.text(entry.minutes))
                        }
                        .font(.caption)
                        .foregroundStyle(palette.textSecondary)
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: entry.kind == .done ? "checkmark.circle.fill" : entry.kind == .meeting ? "calendar" : "circle.dashed")
                        .foregroundStyle(color)
                        .accessibilityHidden(true)
                }
                .padding(12)
                .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 15))
                .accessibilityElement(children: .combine)
                .modifier(MeetingActions(entry: entry))
                .modifier(PlannedBlockMenu(isPlanned: entry.isLocalBlock) {
                    if let id = UUID(uuidString: entry.id) { PlanStore.shared.remove(id) }
                })
            }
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
