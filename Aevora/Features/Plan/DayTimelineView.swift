import Combine
import EventKit
import SwiftData
import SwiftUI

/// Today's main column: day figures and the hour grid.
struct DayTimelineView: View {
    let today: Date
    @State private var day: Date
    @State private var hourGrid = false
    @AppStorage("calendarEnabled") private var calendarEnabled = false
    @AppStorage("plan.showCalendar.v1") private var planCalendar: Bool?

    init(day: Date) {
        today = day
        _day = State(initialValue: day)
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
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                weekStrip
                AevoraCardSurface(padding: 14) {
                    TimelineView(.everyMinute) { _ in figures(entries) }
                }
                DayCapacityLabel(day: day, entries: entries, sessions: sessions, organization: organization)
                HStack {
                    Text("Plan").font(.headline).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { hourGrid.toggle() } label: {
                        Image(systemName: hourGrid ? "list.bullet" : "calendar.day.timeline.left")
                            .frame(width: 44, height: AevoraPlatformMetrics.minimumHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Affichage")
                    .accessibilityValue(hourGrid ? Text("Heure") : Text("Jour"))
                    .help("Affichage")
                }
                if hourGrid {
                    HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                        PlanHourGutter(hours: hours, hourHeight: hourHeight)
                        PlanDayColumn(day: day, entries: entries, hours: hours, hourHeight: hourHeight)
                    }
                } else if entries.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.largeTitle.weight(.light)).foregroundStyle(palette.identityAccent)
                        Text("Rien pour ce jour. Touchez + pour prévoir un bloc, ou démarrez une session.")
                            .font(.subheadline)
                            .foregroundStyle(palette.textSecondary)
                            .multilineTextAlignment(.center)
                        Button("Ajouter un bloc") { isAdding = true }
                            .buttonStyle(AevoraSecondaryButtonStyle())
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 18))
                } else {
                    AgendaRows(entries: entries)
                }
                TodayBudgets()
            }
            .padding(AevoraPlatformMetrics.contentHorizontalMargin)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(palette.canvas)
        .onChange(of: today) { day = today }
        .onChange(of: planCalendar) { loadMeetings() }
        .onChange(of: CalendarCoordinator.shared.calendarManager.hasFullAccess) { loadMeetings() }
        .onChange(of: calendarEnabled) { loadMeetings() }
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

    private var weekStrip: some View {
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let days = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
        return HStack(spacing: 2) {
            ForEach(days, id: \.self) { date in
                let selected = calendar.isDate(day, inSameDayAs: date)
                Button { day = date } label: {
                    VStack(spacing: 6) {
                        Text(date, format: .dateTime.weekday(.narrow))
                            .font(.caption.weight(.medium))
                        Text(date, format: .dateTime.day())
                            .font(.body.weight(.semibold).monospacedDigit())
                        Circle()
                            .fill(calendar.isDateInToday(date) ? (selected ? palette.interactivePrimaryLabel : palette.identityAccent) : .clear)
                            .frame(width: 4, height: 4)
                    }
                    .foregroundStyle(selected ? palette.interactivePrimaryLabel : palette.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .background(selected ? palette.interactivePrimaryFill(for: .focus) : .clear, in: Capsule())
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(date, format: .dateTime.weekday(.wide).day().month()))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func figures(_ entries: [DayEntry]) -> some View {
        let focused = entries.filter { $0.kind == .done }.reduce(0) { $0 + $1.minutes }
        let inMeetings = entries.filter { $0.kind == .meeting }.reduce(0) { $0 + $1.minutes }
        let free = PlanWindow.freeMinutes(on: day, entries: entries, calendar: calendar)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                figure(focused, Text("concentré"), symbol: "scope")
                figure(free, Text("encore libre"), symbol: "clock")
                figure(inMeetings, Text("en réunion"), symbol: "calendar")
            }
            if goalMinutes > 0 {
                Divider()
                LabeledContent("Objectif quotidien", value: FocusHours.text(goalMinutes))
                    .font(.caption.weight(.medium))
                ProgressView(value: min(Double(focused) / Double(goalMinutes), 1))
                    .tint(palette.identityAccent)
                    .accessibilityLabel("Objectif quotidien")
            }
        }
    }

    private func figure(_ minutes: Int, _ caption: Text, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Image(systemName: symbol).foregroundStyle(palette.identityAccent).accessibilityHidden(true)
            Text(FocusHours.text(minutes)).font(.headline.monospacedDigit()).minimumScaleFactor(0.8)
            caption.font(.caption).foregroundStyle(palette.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func loadMeetings() {
        let start = calendar.startOfDay(for: day)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start
        meetings = DayEntry.meetings(from: start, to: end)
    }
}

/// Reading the agenda does not opt the user into automatic session writes.
struct PlanCalendarToggle: View {
    @AppStorage("calendarEnabled") private var legacy = false
    @AppStorage("plan.showCalendar.v1") private var visible: Bool?
    @AppStorage("plan.target.v1") private var target = ""
    @Environment(\.scenePhase) private var phase
    private var manager: CalendarManager { CalendarCoordinator.shared.calendarManager }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle(isOn: Binding(get: { visible ?? legacy }, set: { enabled in
                visible = enabled
                if !enabled { target = "" }
            })) {
                Label("Calendrier Apple", systemImage: "calendar")
            }
            .toggleStyle(.switch)
            if visible ?? legacy {
                if manager.hasFullAccess {
                    PlanCalendarPicker(selection: $target)
                } else {
                    CalendarAccessAction(manager: manager)
                }
            }
        }
        .onAppear { manager.loadIfAuthorized() }
        .onChange(of: phase) { if phase == .active { manager.loadIfAuthorized() } }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
            manager.loadIfAuthorized()
        }
    }
}

private struct PlanCalendarPicker: View {
    @Binding var selection: String
    private var calendars: [CalendarOption] { CalendarCoordinator.shared.calendarManager.calendars }

    var body: some View {
        Picker("Nouveaux blocs", selection: $selection) {
            Text("Aevora").tag("")
            if !selection.isEmpty && !calendars.contains(where: { $0.id == selection }) {
                Text("Indisponible").tag(selection)
            }
            ForEach(calendars) { option in
                Text(verbatim: [option.title, option.source].filter { !$0.isEmpty }.joined(separator: " · ")).tag(option.id)
            }
        }
        if !selection.isEmpty {
            Text("Les blocs sont enregistrés dans Calendrier et suivent ses modifications.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }
}

private struct CalendarAccessAction: View {
    let manager: CalendarManager
    @Environment(\.openURL) private var openURL
    @State private var requesting = false

    var body: some View {
        if manager.authorization == .notDetermined || manager.authorization == .writeOnly {
            Button("Autoriser Calendrier") {
                requesting = true
                Task {
                    await manager.requestAccessAndLoadCalendars()
                    requesting = false
                }
            }
            .disabled(requesting)
        } else {
            Text(manager.accessDescription).font(.footnote)
            ApplePrivacySettingsButton()
        }
        if let message = manager.errorMessage { Text(message).font(.footnote) }
    }
}

struct ApplePrivacySettingsButton: View {
    var reminders = false
    @Environment(\.openURL) private var openURL
    var body: some View {
        Button("Ouvrir les réglages système") {
            #if os(iOS)
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            #else
            let pane = reminders ? "Privacy_Reminders" : "Privacy_Calendars"
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") { openURL(url) }
            #endif
        }
    }
}

struct AddBlockSheet: View {
    let day: Date
    var onAdded: (Date) -> Void
    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.calendar) private var calendar
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("focusMinutes") private var focusMinutes = 25
    @AppStorage("plan.target.v1") private var target = ""
    @AppStorage("plan.showCalendar.v1") private var visible: Bool?
    @State private var taskID: UUID?
    @State private var apple = false
    @State private var title = ""
    @State private var time = Date.now
    @State private var minutes = 25
    @State private var calendarID = ""
    @State private var message: String?
    @State private var saved = false
    @State private var initialized = false
    private var manager: CalendarManager { CalendarCoordinator.shared.calendarManager }

    init(day: Date, taskID: UUID? = nil, onAdded: @escaping (Date) -> Void = { _ in }) {
        self.day = day
        self.onAdded = onAdded
        _taskID = State(initialValue: taskID)
    }

    private var task: FocusTask? { tasks.first { $0.id == taskID && $0.completedAt == nil } }
    private var resolvedTitle: String {
        taskID == nil ? TitleValidation.normalize(title) : task?.title ?? ""
    }

    private var canAdd: Bool {
        !saved && TitleValidation.isValidArchiveRequired(resolvedTitle)
            && (!apple || (manager.hasFullAccess && manager.calendars.contains { $0.id == calendarID }))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Tâche", selection: $taskID) {
                        Text("Titre libre").tag(UUID?.none)
                        ForEach(tasks.filter { $0.completedAt == nil }) { task in
                            Text(task.title).tag(UUID?.some(task.id))
                        }
                    }
                    if taskID == nil {
                        TextField("Titre", text: $title)
                        if !resolvedTitle.isEmpty, case .failure(let issue) = TitleValidation.validateRequired(title) {
                            Text(issue.localizedDescription).foregroundStyle(.secondary)
                        }
                    }
                    DatePicker("Début", selection: $time)
                    Stepper(value: $minutes, in: 1...180) { Text("Durée : \(FocusHours.text(minutes))") }
                    Text("Fin à \(time.addingTimeInterval(Double(minutes) * 60).formatted(date: .omitted, time: .shortened))")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Toggle("Ajouter au calendrier", isOn: $apple)
                    if apple {
                        if !manager.hasFullAccess {
                            CalendarAccessAction(manager: manager)
                        } else if manager.calendars.isEmpty {
                            Text("Aucun calendrier modifiable n’a été trouvé.")
                        } else {
                            Picker("Calendrier cible", selection: $calendarID) {
                                Text("Choisir un calendrier").tag("")
                                if !calendarID.isEmpty && !manager.calendars.contains(where: { $0.id == calendarID }) {
                                    Text("Indisponible").tag(calendarID)
                                }
                                ForEach(manager.calendars) { option in
                                    Text(verbatim: [option.title, option.source].filter { !$0.isEmpty }.joined(separator: " · ")).tag(option.id)
                                }
                            }
                            Text("Les blocs sont enregistrés dans Calendrier et suivent ses modifications.").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
                if let message { Text(message).foregroundStyle(.red) }
            }
            .formStyle(.grouped)
            .navigationTitle("Nouveau bloc")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Annuler") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(apple ? "Ajouter au calendrier" : "Ajouter", action: add).disabled(!canAdd)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 450, minHeight: 470)
        #else
        .presentationDetents([.large])
        #endif
        .onAppear {
            guard !initialized else { return }
            initialized = true
            apple = !target.isEmpty
            calendarID = target
            updateEstimate()
            time = PlanWindow.remaining(on: day, calendar: calendar)?.start
                ?? (calendar.isDateInToday(day) ? Date.now : PlanWindow.interval(on: day, calendar: calendar)?.start ?? day)
        }
        .onChange(of: calendarID) { message = nil }
        .onChange(of: taskID) { updateEstimate() }
        .onChange(of: apple, initial: true) { message = nil; if apple { refresh() } }
        .onChange(of: manager.hasFullAccess) { if apple { refresh() } }
        .onChange(of: scenePhase) { if apple && scenePhase == .active { refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged).receive(on: RunLoop.main)) { _ in
            if apple && !saved { refresh() }
        }
    }

    private func updateEstimate() {
        minutes = DayPlanner.estimate(sessions: task?.estimatedSessions ?? 1, focusMinutes: focusMinutes)
    }

    private func refresh() {
        manager.loadIfAuthorized()
        guard manager.hasFullAccess else { return }
        if !calendarID.isEmpty {
            if !manager.calendars.contains(where: { $0.id == calendarID }) {
                message = String(localized: "Indisponible")
            }
            return
        }
        let preferred = manager.defaultCalendarIdentifier
        calendarID = manager.calendars.first(where: { $0.id == preferred })?.id ?? ""
    }

    private func add() {
        guard canAdd, let start = calendar.dateInterval(of: .minute, for: time)?.start else { return }
        let block = PlanBlock(start: start, minutes: minutes, title: resolvedTitle,
                              taskID: task?.id, projectID: task?.projectID)
        do {
            try PlanStore.shared.schedule([block], calendarID: apple ? calendarID : "")
            if apple { visible = true }
        } catch {
            message = error.localizedDescription
            refresh()
            return
        }
        saved = true
        onAdded(start)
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
