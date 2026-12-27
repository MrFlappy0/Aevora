import Combine
import EventKit
import SwiftData
import SwiftUI

/// Today's main column: day figures and the hour grid.
struct DayTimelineView: View {
    let day: Date

    init(day: Date) {
        self.day = day
    }

    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @AppStorage("dailyFocusGoalMinutes") private var goalMinutes = 0
    @Environment(\.calendar) private var calendar
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.aevoraPalette) private var palette
    @State private var meetings: [CalendarEventRecord] = []
    @State private var isAdding = false

    private let hourHeight: CGFloat = 70

    private var entries: [DayEntry] {
        DayEntry.entries(on: day, calendar: calendar, sessions: sessions, organization: organization,
                         blocks: PlanStore.shared.blocks, meetings: meetings)
    }

    var body: some View {
        let entries = entries
        let hours = PlanWindow.hours(for: entries, calendar: calendar)
        VStack(alignment: .leading, spacing: AevoraSpacing.md) {
            header
            TimelineView(.everyMinute) { _ in figures(entries) }
            DayCapacityLabel(day: day, entries: entries, sessions: sessions, organization: organization)
            if entries.isEmpty {
                Text("Rien pour ce jour. Touchez + pour prévoir un bloc, ou démarrez une session.")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
            }
            Divider()
            ScrollViewReader { scroll in
                ScrollView {
                    HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                        PlanHourGutter(hours: hours, hourHeight: hourHeight)
                        PlanDayColumn(day: day, entries: entries, hours: hours, hourHeight: hourHeight)
                    }
                    .padding(.top, AevoraSpacing.xs)
                }
                .onAppear {
                    if calendar.isDateInToday(day) {
                        scroll.scrollTo(max(hours.lowerBound, calendar.component(.hour, from: .now) - 2), anchor: .top)
                    }
                }
            }
        }
        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
        .padding(.top, AevoraSpacing.md)
        .onAppear(perform: loadMeetings)
        .onChange(of: day) { loadMeetings() }
        .onChange(of: scenePhase) { loadMeetings() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
            loadMeetings()
        }
        .sheet(isPresented: $isAdding) {
            AddBlockSheet(day: day)
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                Text(day.formatted(.dateTime.weekday(.wide)).capitalized)
                    .font(.title.bold())
                Text(day.formatted(.dateTime.day().month(.wide)))
                    .foregroundStyle(palette.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            Spacer()
            Button {
                isAdding = true
            } label: {
                Image(systemName: "plus")
                    .frame(width: AevoraPlatformMetrics.minimumHitTarget, height: AevoraPlatformMetrics.minimumHitTarget)
                    .background(palette.surfaceSecondary, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Ajouter un bloc"))
        }
    }

    private func figures(_ entries: [DayEntry]) -> some View {
        let focused = entries.filter { $0.kind == .done }.reduce(0) { $0 + $1.minutes }
        let inMeetings = entries.filter { $0.kind == .meeting }.reduce(0) { $0 + $1.minutes }
        let free = PlanWindow.freeMinutes(on: day, entries: entries, calendar: calendar)
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: AevoraSpacing.xl) { figureItems(focused: focused, free: free, meetings: inMeetings) }
            HStack(spacing: AevoraSpacing.sm) { figureItems(focused: focused, free: free, meetings: inMeetings) }
            VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                figureItems(focused: focused, free: free, meetings: inMeetings)
            }
        }
    }

    @ViewBuilder
    private func figureItems(focused: Int, free: Int, meetings: Int) -> some View {
        if goalMinutes > 0 {
            ZStack {
                Circle().stroke(palette.progressTrack(for: .focus), lineWidth: 5)
                Circle()
                    .trim(from: 0, to: min(1, Double(focused) / Double(goalMinutes)))
                    .stroke(.tint, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 36, height: 36)
            .accessibilityHidden(true)
        }
        figure(focused, goalMinutes > 0 ? Text("concentré sur \(FocusHours.text(goalMinutes))") : Text("concentré"))
        figure(free, Text("encore libre"))
        figure(meetings, Text("en réunion"))
    }

    private func figure(_ minutes: Int, _ caption: Text) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(FocusHours.text(minutes)).font(.title3.weight(.semibold)).monospacedDigit()
            caption.font(.caption).foregroundStyle(palette.textSecondary)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }

    private func loadMeetings() {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        meetings = DayEntry.meetings(from: start, to: end)
    }
}

private struct AddBlockSheet: View {
    let day: Date

    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.calendar) private var calendar
    @State private var taskID: UUID?
    @State private var title = ""
    @State private var time = Date.now
    @State private var minutes = 25

    private var task: FocusTask? { tasks.first { $0.id == taskID } }
    private var resolvedTitle: String {
        task?.title ?? title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Tâche", selection: $taskID) {
                    Text("Titre libre").tag(UUID?.none)
                    ForEach(tasks.filter { $0.completedAt == nil }) { task in
                        Text(task.title).tag(UUID?.some(task.id))
                    }
                }
                if taskID == nil {
                    TextField("Titre du bloc", text: $title)
                }
                DatePicker("Heure", selection: $time, displayedComponents: .hourAndMinute)
                Stepper(value: $minutes, in: 5...180, step: 5) {
                    Text("Durée : \(FocusHours.text(minutes))")
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Nouveau bloc")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajouter", action: add).disabled(resolvedTitle.isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 360, minHeight: 280)
        #else
        .presentationDetents([.medium])
        #endif
        .onAppear {
            time = PlanWindow.remaining(on: day, calendar: calendar)?.start
                ?? PlanWindow.interval(on: day, calendar: calendar)?.start ?? day
        }
        .onChange(of: taskID) {
            if let task { minutes = min(100, max(25, 25 * task.estimatedSessions)) }
        }
    }

    private func add() {
        let parts = calendar.dateComponents([.hour, .minute], from: time)
        guard let start = calendar.date(bySettingHour: parts.hour ?? 9, minute: parts.minute ?? 0,
                                        second: 0, of: day) else { return }
        PlanStore.shared.save(PlanBlock(start: start, minutes: minutes, title: resolvedTitle,
                                        taskID: task?.id, projectID: task?.projectID))
        dismiss()
    }
}

/// Planned and done time against a usual day; silent until there is enough history.
struct DayCapacityLabel: View {
    let day: Date
    let entries: [DayEntry]
    let sessions: [PomodoroSession]
    let organization: [SessionOrganization]

    @Environment(\.calendar) private var calendar
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        let planned = entries.filter { $0.kind != .meeting }.reduce(0) { $0 + $1.minutes }
        if entries.contains(where: { $0.kind == .planned }),
           let typical = DayCapacity.typicalMinutes(
               before: day, sessions: HistoryLookup(sessions: sessions, organization: organization).active,
               calendar: calendar) {
            let heavy = DayCapacity.isHeavy(planned: planned, typical: typical)
            Label {
                Text("Prévu et fait : \(FocusHours.text(planned)). Habituellement : \(FocusHours.text(typical)) par jour.")
            } icon: {
                Image(systemName: heavy ? "exclamationmark.triangle" : "gauge.with.dots.needle.50percent")
            }
            .font(.footnote)
            .foregroundStyle(heavy ? palette.textPrimary : palette.textSecondary)
            .accessibilityValue(heavy ? Text("Journée chargée") : Text(verbatim: ""))
        }
    }
}
