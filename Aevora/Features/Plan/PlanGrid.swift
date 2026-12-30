import SwiftUI

/// The working window shared by free-time figures and automatic planning.
enum PlanWindow {
    static func interval(on day: Date, calendar: Calendar) -> DateInterval? {
        guard let start = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day),
              let end = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day) else { return nil }
        return DateInterval(start: start, end: end)
    }

    /// What is left of the window: never in the past.
    static func remaining(on day: Date, calendar: Calendar, now: Date = .now) -> DateInterval? {
        guard let window = interval(on: day, calendar: calendar) else { return nil }
        let rounded = Date(timeIntervalSinceReferenceDate: (now.timeIntervalSinceReferenceDate / 300).rounded(.up) * 300)
        let start = max(window.start, rounded)
        return start < window.end ? DateInterval(start: start, end: window.end) : nil
    }

    static func freeMinutes(on day: Date, entries: [DayEntry], calendar: Calendar) -> Int {
        guard let window = remaining(on: day, calendar: calendar) else { return 0 }
        var cursor = window.start
        var free: TimeInterval = 0
        for entry in entries.sorted(by: { $0.start < $1.start }) where entry.end > cursor && entry.start < window.end {
            free += max(0, entry.start.timeIntervalSince(cursor))
            cursor = entry.end
        }
        free += max(0, window.end.timeIntervalSince(cursor))
        return Int(free / 60)
    }

    /// Hours displayed: 8:00 to 19:00, widened to fit the entries.
    static func hours(for entries: [DayEntry], calendar: Calendar) -> Range<Int> {
        var first = 8
        var last = 19
        for entry in entries {
            let start = calendar.component(.hour, from: entry.start)
            first = min(first, start)
            let end = calendar.component(.hour, from: entry.start) * 60
                + calendar.component(.minute, from: entry.start) + entry.minutes
            last = max(last, min(24, (end + 59) / 60))
        }
        return first..<last
    }
}

struct PlanHourGutter: View {
    let hours: Range<Int>
    let hourHeight: CGFloat
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(hours), id: \.self) { hour in
                Text(verbatim: String(format: "%02d:00", hour))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(palette.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: hourHeight, alignment: .top)
                    .id(hour)
            }
        }
        .frame(width: 44)
        .accessibilityHidden(true)
    }
}

/// One day of the hour grid: lines, blocks and the "now" line.
struct PlanDayColumn: View {
    let day: Date
    let entries: [DayEntry]
    let hours: Range<Int>
    let hourHeight: CGFloat
    var showsDetail = true
    var onDrop: ((UUID, Date) -> Bool)?

    @Environment(\.calendar) private var calendar
    @Environment(\.aevoraPalette) private var palette
    @State private var isTargeted = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    ForEach(Array(hours), id: \.self) { _ in
                        VStack(spacing: 0) {
                            Divider()
                            Spacer(minLength: 0)
                        }
                        .frame(height: hourHeight)
                    }
                }
                .accessibilityHidden(true)

                ForEach(placed) { item in
                    let width = proxy.size.width / CGFloat(item.laneCount)
                    let height = max(22, CGFloat(item.entry.minutes) / 60 * hourHeight - 2)
                    PlanBlockView(entry: item.entry, showsDetail: showsDetail)
                        .modifier(MeetingActions(entry: item.entry))
                        .frame(width: max(0, width - 4), height: height)
                        .offset(x: CGFloat(item.lane) * width + 2, y: y(for: item.entry.start))
                }

                if calendar.isDateInToday(day) {
                    TimelineView(.everyMinute) { context in
                        if hours.contains(calendar.component(.hour, from: context.date)) {
                            ZStack(alignment: .leading) {
                                Rectangle().fill(.tint).frame(height: 2)
                                Circle().fill(.tint).frame(width: 8, height: 8)
                            }
                            .frame(height: 8)
                            .offset(y: y(for: context.date) - 4)
                        }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
        }
        .frame(height: CGFloat(hours.count) * hourHeight)
        .background(isTargeted ? palette.selectionFill : .clear)
        .contentShape(Rectangle())
        .dropDestination(for: String.self) { items, location in
            guard let onDrop, let id = items.first.flatMap(UUID.init(uuidString:)) else { return false }
            let raw = hours.lowerBound * 60 + Int(location.y / hourHeight * 60)
            let minute = max(0, min(24 * 60 - 15, raw / 15 * 15))
            guard let date = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day) else { return false }
            return onDrop(id, date)
        } isTargeted: { isTargeted = onDrop != nil && $0 }
    }

    private func y(for date: Date) -> CGFloat {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0) - hours.lowerBound * 60
        return CGFloat(minutes) / 60 * hourHeight
    }

    private struct Placed: Identifiable {
        let entry: DayEntry
        let lane: Int
        var laneCount: Int
        var id: String { entry.id }
    }

    /// Overlapping entries share the width side by side.
    private var placed: [Placed] {
        var result: [Placed] = []
        var laneEnds: [Date] = []
        var clusterStart = 0
        func close() {
            for index in clusterStart..<result.count { result[index].laneCount = max(1, laneEnds.count) }
            clusterStart = result.count
            laneEnds = []
        }
        for entry in entries.sorted(by: { $0.start < $1.start }) {
            if let latest = laneEnds.max(), entry.start >= latest { close() }
            let lane = laneEnds.firstIndex { $0 <= entry.start } ?? laneEnds.count
            if lane == laneEnds.count { laneEnds.append(entry.end) } else { laneEnds[lane] = entry.end }
            result.append(Placed(entry: entry, lane: lane, laneCount: 1))
        }
        close()
        return result
    }
}

private struct PlanBlockView: View {
    let entry: DayEntry
    let showsDetail: Bool
    @Environment(\.aevoraPalette) private var palette

    private var color: Color {
        entry.kind == .meeting ? .gray : Color.aevoraProject(entry.projectID)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: AevoraRadius.field)
        HStack(alignment: .top, spacing: AevoraSpacing.xs) {
            Text(entry.title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.textPrimary)
                .lineLimit(2)
            Spacer(minLength: 0)
            if showsDetail {
                detail
                    .font(.caption2)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, AevoraSpacing.xs)
        .padding(.vertical, AevoraSpacing.xxs)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            if entry.kind == .planned {
                palette.selectionFill
            } else {
                color.opacity(entry.kind == .done ? 0.14 : 0.12)
                    .overlay(alignment: .leading) { color.frame(width: 3) }
            }
        }
        .clipShape(shape)
        .overlay {
            if entry.kind == .planned {
                shape.strokeBorder(palette.identityAccent.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            }
        }
        .contentShape(shape)
        .modifier(PlannedBlockMenu(isPlanned: entry.isLocalBlock, delete: delete))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(entry.title), \(entry.start.formatted(date: .omitted, time: .shortened)), \(FocusHours.text(entry.minutes)), \(kindName)"))
        .accessibilityActions {
            if entry.isLocalBlock {
                Button("Supprimer le bloc", action: delete)
            }
        }
    }

    private var detail: Text {
        switch entry.kind {
        case .done: Text("\(FocusHours.text(entry.minutes)), fait")
        case .planned: Text("\(FocusHours.text(entry.minutes)), prévu")
        case .meeting: Text("Calendrier")
        }
    }

    private var kindName: String {
        switch entry.kind {
        case .done: String(localized: "fait")
        case .planned: String(localized: "prévu")
        case .meeting: String(localized: "Calendrier")
        }
    }

    private func delete() {
        if let id = UUID(uuidString: entry.id) { PlanStore.shared.remove(id) }
    }
}

struct PlannedBlockMenu: ViewModifier {
    let isPlanned: Bool
    let delete: () -> Void

    func body(content: Content) -> some View {
        if isPlanned {
            content.contextMenu {
                Button("Supprimer le bloc", systemImage: "trash", role: .destructive, action: delete)
            }
        } else {
            content
        }
    }
}
