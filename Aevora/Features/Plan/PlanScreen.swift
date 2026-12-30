import Combine
import EventKit
import SwiftData
import SwiftUI

/// Day or week grid with the waiting tasks.
struct PlanScreen: View {
    let onStartTask: (FocusTask) -> Void

    let canPrepare: Bool

    init(onStartTask: @escaping (FocusTask) -> Void, canPrepare: Bool = true) {
        self.canPrepare = canPrepare
        self.onStartTask = onStartTask
    }

    private enum Mode: Hashable { case day, week }

    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Query private var projects: [FocusProject]
    @Environment(\.calendar) private var calendar
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.aevoraPalette) private var palette
    #if os(macOS)
    @State private var mode = Mode.week
    #else
    @State private var mode = Mode.day
    #endif
    @State private var anchor = Date.now
    @State private var meetings: [CalendarEventRecord] = []
    @State private var notice: String?
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @AppStorage("plan.showCalendar.v1") private var planCalendar: Bool?
    @AppStorage("plan.target.v1") private var target = ""
    @State private var showsWaiting = false
    private struct Draft: Identifiable {
        let id = UUID()
        var taskID: UUID?
    }
    @State private var draft: Draft?
    private struct Proposal: Identifiable {
        let id = UUID()
        let blocks: [PlanBlock]
    }
    @State private var proposal: Proposal?
    @State private var showsPlus = false

    private let hourHeight: CGFloat = 56

    private var openTasks: [FocusTask] { tasks.filter { $0.completedAt == nil } }

    var body: some View {
        GeometryReader { proxy in
            if proxy.size.width >= 760 {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                        header
                        ScrollView { grid(width: proxy.size.width - 280) }
                    }
                    .padding(AevoraPlatformMetrics.contentHorizontalMargin)
                    Divider()
                    VStack(spacing: AevoraSpacing.md) {
                        ScrollView { waiting(showHeader: true) }
                        fillButton
                    }
                    .padding(AevoraPlatformMetrics.contentHorizontalMargin)
                    .frame(width: 280)
                    .background(palette.surfacePrimary)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                        header
                        DisclosureGroup(isExpanded: $showsWaiting) {
                            VStack(spacing: 12) {
                                waiting(showHeader: false)
                                fillButton
                            }
                            .padding(.top, 10)
                        } label: {
                            HStack {
                                Label("En attente", systemImage: "checklist")
                                Spacer()
                                Text(openTasks.count, format: .number).monospacedDigit()
                            }
                            .font(.headline)
                        }
                        .padding(14)
                        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 16))
                        grid(width: proxy.size.width)
                    }
                    .padding(AevoraPlatformMetrics.contentHorizontalMargin)
                }
            }
        }
        .background(palette.canvas)
        .toolbar {
            Button("Ajouter un bloc", systemImage: "plus") { draft = Draft() }
        }
        .sheet(item: $draft, onDismiss: loadMeetings) { item in
            AddBlockSheet(day: anchor, taskID: item.taskID) { start in
                anchor = start
                notice = nil
            }
        }
        .sheet(item: $proposal) { review in
            PlanReview(blocks: review.blocks, target: target, confirm: commit)
        }
        .onAppear(perform: loadMeetings)
        .onChange(of: anchor) { loadMeetings() }
        .onChange(of: planCalendar) { loadMeetings() }
        .onChange(of: CalendarCoordinator.shared.calendarManager.hasFullAccess) { loadMeetings() }
        .onChange(of: calendarEnabled) { loadMeetings() }
        .onChange(of: scenePhase) { loadMeetings() }
        .sheet(isPresented: $showsPlus) { PlusScreen() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
            loadMeetings()
        }
    }

    // MARK: - Dates

    private var weekStart: Date {
        let start = calendar.startOfDay(for: anchor)
        let offset = (calendar.component(.weekday, from: start) + 5) % 7
        return calendar.date(byAdding: .day, value: -offset, to: start) ?? start
    }

    private var week: [Date] {
        (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
    }

    /// Monday to Friday; the weekend appears when it is today or holds something.
    private var visibleDays: [Date] {
        guard mode == .week else { return [anchor] }
        let days = week
        let needsWeekend = days.dropFirst(5).contains { calendar.isDateInToday($0) || !entries(on: $0).isEmpty }
        return needsWeekend ? days : Array(days.prefix(5))
    }

    private func entries(on day: Date) -> [DayEntry] {
        DayEntry.entries(on: day, calendar: calendar, sessions: sessions, organization: organization,
                         blocks: PlanStore.shared.blocks, meetings: meetings)
    }

    private func move(_ direction: Int) {
        anchor = calendar.date(byAdding: .day, value: direction * (mode == .week ? 7 : 1), to: anchor) ?? anchor
        notice = nil
    }

    private func loadMeetings() {
        let end = calendar.date(byAdding: .day, value: 7, to: weekStart) ?? weekStart
        meetings = DayEntry.meetings(from: weekStart, to: end)
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
            ViewThatFits(in: .horizontal) {
                HStack {
                    heading
                    Spacer()
                    controls
                }
                VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                    heading
                    controls
                }
            }
            PlanCalendarToggle()
            if mode == .day {
                DayCapacityLabel(day: anchor, entries: entries(on: anchor), sessions: sessions, organization: organization)
            }
            if let notice {
                Text(notice).font(.footnote).foregroundStyle(palette.textSecondary)
            }
        }
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 0) {
            Group {
                if mode == .week {
                    Text("Semaine \(calendar.component(.weekOfYear, from: weekStart))")
                } else {
                    Text(anchor.formatted(.dateTime.weekday(.wide)).capitalized)
                }
            }
            .font(.title.bold())
            Text(subtitle).foregroundStyle(palette.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var subtitle: String {
        let format = Date.FormatStyle.dateTime.day().month(.wide)
        guard mode == .week, let first = visibleDays.first, let last = visibleDays.last else {
            return anchor.formatted(format)
        }
        return String(localized: "du \(first.formatted(format)) au \(last.formatted(format))")
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            HStack(spacing: AevoraSpacing.xs) {
                Button { move(-1) } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel(Text("Période précédente"))
                Button("Aujourd’hui") { anchor = .now; notice = nil }
                Button { move(1) } label: { Image(systemName: "chevron.right") }
                    .accessibilityLabel(Text("Période suivante"))
            }
            ViewThatFits(in: .horizontal) {
                HStack { planningControls }
                VStack(alignment: .leading) { planningControls }
            }
        }
        .buttonStyle(.bordered)
    }

    @ViewBuilder private var planningControls: some View {
        Picker("Affichage", selection: $mode) {
            Text("Jour").tag(Mode.day)
            Text("Semaine").tag(Mode.week)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .fixedSize()
        Button("Planifier ma journée") {
            let today = Date.now
            anchor = today
            loadMeetings()
            fill([today])
        }
        .disabled(openTasks.isEmpty)
        .lineLimit(1)
        .fixedSize()
    }

    // MARK: - Grid

    private func grid(width: CGFloat) -> some View {
        let days = visibleDays
        let byDay = days.map { entries(on: $0) }
        let hours = PlanWindow.hours(for: byDay.flatMap { $0 }, calendar: calendar)
        let minimum: CGFloat = 64
        let available = width - 44 - AevoraPlatformMetrics.contentHorizontalMargin * 2
        let columnWidth = max(minimum, available / CGFloat(days.count))
        return HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                Color.clear.frame(width: 44, height: 28)
                PlanHourGutter(hours: hours, hourHeight: hourHeight)
            }
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach(Array(days.enumerated()), id: \.element) { index, day in
                        VStack(spacing: 0) {
                            Text(day.formatted(.dateTime.weekday(.abbreviated).day()))
                                .font(.caption.weight(calendar.isDateInToday(day) ? .bold : .regular))
                                .foregroundStyle(calendar.isDateInToday(day) ? AnyShapeStyle(.tint) : AnyShapeStyle(palette.textPrimary))
                                .frame(height: 28)
                                .accessibilityAddTraits(.isHeader)
                            PlanDayColumn(day: day, entries: byDay[index], hours: hours, hourHeight: hourHeight,
                                          showsDetail: mode == .day) { id, start in
                                place(id, at: start)
                            }
                        }
                        .frame(width: columnWidth)
                        .overlay(alignment: .leading) { Divider() }
                    }
                }
            }
        }
    }

    // MARK: - Waiting

    private func waiting(showHeader: Bool) -> some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            if showHeader { Text("En attente").font(.headline).accessibilityAddTraits(.isHeader) }
            if openTasks.isEmpty {
                Text("Aucune tâche en attente. Ajoutez une tâche pour la placer dans la semaine.")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
            } else {
                Text("Glissez dans un créneau libre")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
                ForEach(openTasks) { task in taskRow(task) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func taskRow(_ task: FocusTask) -> some View {
        let project = projects.first { $0.id == task.projectID }?.name
        let duration = FocusHours.text(minutes(of: task))
        return HStack(spacing: AevoraSpacing.xs) {
            Circle().fill(Color.aevoraProject(task.projectID)).frame(width: 8, height: 8)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(task.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                Text(verbatim: [project, duration].compactMap { $0 }.joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
            Menu {
                Button("Préparer une concentration", systemImage: "timer") { onStartTask(task) }.disabled(!canPrepare)
                Button("Ajouter un bloc", systemImage: "calendar.badge.plus") {
                    draft = Draft(taskID: task.id)
                }
                Button("Placer dans le prochain créneau libre", systemImage: "calendar.badge.plus") {
                    fill(mode == .week ? week : [anchor], only: task)
                }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: AevoraPlatformMetrics.minimumHitTarget, height: AevoraPlatformMetrics.minimumHitTarget)
                    .contentShape(Rectangle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .accessibilityLabel(Text("Actions pour \(task.title)"))
        }
        .padding(.leading, AevoraSpacing.sm)
        .padding(.vertical, AevoraSpacing.xxs)
        .background(palette.canvas, in: RoundedRectangle(cornerRadius: AevoraRadius.compact))
        .contentShape(Rectangle())
        .draggable(task.id.uuidString)
    }

    private var fillButton: some View {
        Button("Remplir le temps libre") {
            fill(mode == .week ? week : [anchor])
        }
        .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true))
        .disabled(openTasks.isEmpty)
    }

    // MARK: - Planning

    private func minutes(of task: FocusTask) -> Int {
        DayPlanner.estimate(sessions: task.estimatedSessions, focusMinutes: focusMinutes)
    }

    private func place(_ taskID: UUID, at start: Date) -> Bool {
        guard let task = openTasks.first(where: { $0.id == taskID }) else { return false }
        do {
            try PlanStore.shared.schedule([PlanBlock(start: start, minutes: minutes(of: task), title: task.title,
                                                     taskID: task.id, projectID: task.projectID)], calendarID: target)
            loadMeetings()
        } catch {
            notice = error.localizedDescription
            return false
        }
        notice = nil
        return true
    }

    /// Fills the days in order; a task is placed once per run and never twice on the same day.
    private func fill(_ days: [Date], only task: FocusTask? = nil) {
        if PlusStore.shared.isLocked {
            showsPlus = true
            return
        }
        var queue = task.map { [$0] } ?? openTasks
        // Over several days, work already planned on one of them is not planned again.
        if task == nil {
            let planned = Set(days.flatMap { entries(on: $0) }.compactMap(\.taskID))
            queue.removeAll { planned.contains($0.id) }
        }
        var proposed: [PlanBlock] = []
        for day in days where !queue.isEmpty {
            guard let window = PlanWindow.remaining(on: day, calendar: calendar) else { continue }
            let busy = entries(on: day).map { DateInterval(start: $0.start, duration: Double($0.minutes) * 60) }
            let onDay = Set(entries(on: day).compactMap(\.taskID))
            let waiting = queue.filter { !onDay.contains($0.id) }.map {
                (taskID: UUID?.some($0.id), projectID: $0.projectID, title: $0.title, minutes: minutes(of: $0))
            }
            let blocks = DayPlanner.fill(waiting, busy: busy, window: window)
            for block in blocks {
                proposed.append(block)
                queue.removeAll { $0.id == block.taskID }
            }
        }
        if proposed.isEmpty {
            notice = String(localized: "Rien à placer : aucun créneau libre entre 9 h et 18 h, ou tout est déjà prévu.")
        } else {
            notice = nil
            proposal = Proposal(blocks: proposed.sorted { $0.start < $1.start })
        }
    }

    private func commit(_ blocks: [PlanBlock]) -> Bool {
        guard !PlusStore.shared.isLocked, !blocks.isEmpty else { return false }
        loadMeetings()
        let store = PlanStore.shared
        let now = Date.now
        let tasksByID = Dictionary(openTasks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let byDay = Dictionary(grouping: blocks) { calendar.startOfDay(for: $0.start) }
        for (day, proposed) in byDay {
            let existing = entries(on: day)
            let planned = Set(existing.compactMap(\.taskID))
            for block in proposed {
                guard let id = block.taskID, let task = tasksByID[id], !planned.contains(id),
                      task.title == block.title, task.projectID == block.projectID,
                      minutes(of: task) == block.minutes, block.start >= now,
                      !existing.contains(where: { $0.start < block.end && block.start < $0.end })
                else { return false }
            }
        }
        do {
            try store.schedule(blocks, calendarID: target)
            loadMeetings()
        } catch {
            notice = error.localizedDescription
            return false
        }
        notice = String(localized: "Blocs ajoutés : \(blocks.count)")
        return true
    }
}

private struct PlanReview: View {
    let blocks: [PlanBlock]
    let target: String
    let confirm: ([PlanBlock]) -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var excluded: Set<UUID> = []
    @State private var stale = false

    var body: some View {
        let selected = blocks.filter { !excluded.contains($0.id) }
        NavigationStack {
            List {
                if !target.isEmpty {
                    Label(CalendarCoordinator.shared.calendarManager.calendars.first { $0.id == target }?.title
                          ?? String(localized: "Indisponible"), systemImage: "calendar")
                }
                if stale {
                    Label("Le planning a changé. Annulez puis relancez la planification.", systemImage: "exclamationmark.triangle")
                }
                ForEach(blocks) { block in
                    let included = !excluded.contains(block.id)
                    Button {
                        if included { excluded.insert(block.id) } else { excluded.remove(block.id) }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: included ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(included ? Color.accentColor : .secondary)
                            VStack(alignment: .leading) {
                                Text(verbatim: block.title).font(.headline)
                                Text(block.start, format: .dateTime.weekday().day().month().hour().minute())
                                    .font(.subheadline).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(verbatim: FocusHours.text(block.minutes)).monospacedDigit()
                        }
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(included ? .isSelected : [])
                }
            }
            .navigationTitle("Plan")
            .safeAreaInset(edge: .bottom) {
                LabeledContent("Durée", value: FocusHours.text(selected.reduce(0) { $0 + $1.minutes }))
                    .font(.headline.monospacedDigit())
                    .padding()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ajouter") {
                        if confirm(selected) { dismiss() } else { stale = true }
                    }
                    .disabled(selected.isEmpty || stale)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 340)
        #endif
    }
}
