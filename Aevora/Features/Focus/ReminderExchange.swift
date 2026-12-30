import Combine
import EventKit
import SwiftData
import SwiftUI

/// The link stays on this device. No notes, alarms, participants or list contents enter the archive.
struct ReminderExchange: View {
    private nonisolated struct Item: Identifiable, Sendable {
        let id: String
        let title: String
        let done: Bool
        let due: Date?

        init(_ value: EKReminder) {
            id = value.calendarItemIdentifier
            title = value.title ?? ""
            done = value.isCompleted
            due = value.dueDateComponents?.date
        }
    }

    @Query(sort: \FocusTask.position) private var tasks: [FocusTask]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var phase
    @AppStorage("reminders.links.v1") private var linkData = Data()
    @AppStorage("selectedFocusTaskID") private var selectedTaskID = ""
    @AppStorage("spotlightIndexingEnabled") private var indexed = false
    @AppStorage("focusProfiles.v1") private var profiles = Data()
    @State private var store = EKEventStore()
    @State private var access = EKEventStore.authorizationStatus(for: .reminder)
    @State private var lists: [EKCalendar] = []
    @State private var listID = ""
    @State private var items: [Item] = []
    @State private var revision = UUID()
    @State private var loading = false
    @State private var requesting = false
    @State private var failure: String?
    @State private var exporting = false
    @State private var query = ""

    private var links: [String: String] {
        (try? JSONDecoder().decode([String: String].self, from: linkData)) ?? [:]
    }

    private var target: EKCalendar? { lists.first { $0.calendarIdentifier == listID } }

    var body: some View {
        NavigationStack {
            Group {
                if access == .fullAccess {
                    exchange
                } else {
                    ContentUnavailableView {
                        Label("Rappels Apple", systemImage: "list.bullet.circle")
                    } description: {
                        Text("Choisis les tâches à copier entre Aevora et Rappels. Seuls le titre et l’état sont transférés.")
                    } actions: {
                        if access == .notDetermined {
                            Button("Autoriser Rappels") {
                                requesting = true
                                Task {
                                    defer { requesting = false }
                                    do { _ = try await store.requestFullAccessToReminders() }
                                    catch { failure = error.localizedDescription }
                                    reload()
                                }
                            }
                            .disabled(requesting)
                            .buttonStyle(.borderedProminent)
                        } else {
                            ApplePrivacySettingsButton(reminders: true)
                        }
                    }
                }
            }
            .navigationTitle("Rappels Apple")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fermer") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Actualiser la liste", systemImage: "arrow.clockwise", action: reload)
                        .disabled(loading || requesting)
                }
            }
            .alert("Modification impossible", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button("OK") { failure = nil }
            } message: { Text(failure ?? "") }
        }
        #if os(macOS)
        .frame(minWidth: 480, minHeight: 470)
        #endif
        .onAppear(perform: reload)
        .onChange(of: phase) { if phase == .active { reload() } }
        .onChange(of: listID) { items = []; query = ""; revision = UUID() }
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged, object: store).receive(on: RunLoop.main)) { _ in reload() }
        .task(id: revision) { await fetch() }
    }

    private var exchange: some View {
        let mapping = links
        let taskByID = Dictionary(tasks.map { ($0.id.uuidString, $0) }, uniquingKeysWith: { first, _ in first })
        let linkedIDs = Set(mapping.values)
        let candidates = tasks.filter { $0.completedAt == nil && !linkedIDs.contains($0.id.uuidString) && matches($0.title) }
        let visible = items.filter { item in
            let linked = mapping[item.id].flatMap { taskByID[$0] } != nil
            return matches(item.title) && (linked || (!item.done && !exporting))
        }
        return VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Liste", selection: $listID) {
                    Text("Choisir une liste").tag("")
                    ForEach(lists, id: \.calendarIdentifier) { list in
                        Text(verbatim: "\(list.title) · \(list.source.title)").tag(list.calendarIdentifier)
                    }
                }
                Picker("Rappels Apple", selection: $exporting) {
                    Text("Vers Aevora").tag(false)
                    Text("Vers Rappels").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                Text("Choisis les tâches à copier entre Aevora et Rappels. Seuls le titre et l’état sont transférés.")
                    .font(.footnote).foregroundStyle(.secondary)
                TextField("Rechercher une tâche", text: $query).textFieldStyle(.roundedBorder)
            }
            .padding()
            Divider()
            if loading {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if target == nil {
                ContentUnavailableView("Choisir une liste", systemImage: "list.bullet")
            } else {
                List {
                    if exporting {
                        ForEach(candidates) { task in
                            HStack {
                                Text(verbatim: task.title)
                                Spacer()
                                Button("Ajouter") { send(task) }.disabled(target?.allowsContentModifications != true)
                            }
                        }
                    }
                    ForEach(visible) { item in
                        let task = mapping[item.id].flatMap { taskByID[$0] }
                        if !exporting || task != nil {
                            row(item, task: task)
                        }
                    }
                    if visible.isEmpty && (!exporting || candidates.isEmpty) { Text("Aucun résultat") }
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private func matches(_ text: String) -> Bool { query.isEmpty || text.localizedStandardContains(query) }

    private func row(_ item: Item, task: FocusTask?) -> some View {
        let differs = task.map { $0.title != item.title || ($0.completedAt != nil) != item.done } ?? true
        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                Label(item.title, systemImage: item.done ? "checkmark.circle.fill" : "circle")
                if let due = item.due { Text(due, style: .date).font(.caption).foregroundStyle(.secondary) }
                if let task, differs {
                    Label(task.title, systemImage: task.completedAt != nil ? "checkmark.square" : "square")
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if !differs {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint).accessibilityLabel("Terminé")
            } else if exporting, let task {
                Button("Vers Rappels") { send(task, replacing: item) }.disabled(target?.allowsContentModifications != true)
            } else {
                Button("Vers Aevora") { receive(item, task: task) }
            }
        }
        .padding(.vertical, 6)
    }

    private func reload() {
        access = EKEventStore.authorizationStatus(for: .reminder)
        guard access == .fullAccess else { lists = []; items = []; listID = ""; return }
        lists = store.calendars(for: .reminder)
        if target == nil { listID = "" }
        revision = UUID()
    }

    private func fetch() async {
        let request = revision
        guard access == .fullAccess, let target else { loading = false; return }
        loading = true
        let predicate = store.predicateForIncompleteReminders(withDueDateStarting: nil, ending: nil, calendars: [target])
        let pending: [Item]? = await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { @Sendable reminders in
                continuation.resume(returning: reminders?.map(Item.init))
            }
        }
        guard !Task.isCancelled, request == revision, access == .fullAccess else { return }
        loading = false
        guard var pending else { items = []; failure = String(localized: "Actualiser la liste"); return }
        let fetched = Set(pending.map(\.id))
        for id in links.keys where !fetched.contains(id) {
            if let reminder = store.calendarItem(withIdentifier: id) as? EKReminder,
               reminder.calendar.calendarIdentifier == listID { pending.append(Item(reminder)) }
        }
        items = pending.sorted { ($0.due ?? .distantFuture, $0.title) < ($1.due ?? .distantFuture, $1.title) }
    }

    private func current(_ item: Item) -> EKReminder? {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess,
              let value = store.calendarItem(withIdentifier: item.id) as? EKReminder,
              value.calendar.calendarIdentifier == listID, value.title == item.title, value.isCompleted == item.done else {
            failure = String(localized: "Actualiser après conflit")
            reload()
            return nil
        }
        return value
    }

    private func link(_ identifier: String, to task: FocusTask) {
        var mapping = links
        mapping[identifier] = task.id.uuidString
        if let encoded = try? JSONEncoder().encode(mapping) { linkData = encoded }
    }

    private func receive(_ item: Item, task: FocusTask?) {
        guard current(item) != nil else { return }
        let previous = task?.completedAt
        do {
            if task == nil && item.done { return }
            task?.completedAt = item.done ? (previous ?? .now) : nil
            let saved = try OrganizationStore.saveTask(task, title: item.title, projectID: task?.projectID,
                estimatedSessions: task?.estimatedSessions ?? 0, position: (tasks.map(\.position).max() ?? -1) + 1, in: context)
            link(item.id, to: saved)
            if item.done && selectedTaskID == saved.id.uuidString { selectedTaskID = "" }
            CloudSyncService.shared.scheduleSync()
            Task { await SpotlightIndexer.sync(enabled: indexed, profilesData: profiles, modelContext: context, skipIfAlreadyDisabled: true) }
        } catch {
            task?.completedAt = previous
            failure = error.localizedDescription
        }
    }

    private func send(_ task: FocusTask, replacing item: Item? = nil) {
        guard EKEventStore.authorizationStatus(for: .reminder) == .fullAccess,
              let calendar = store.calendar(withIdentifier: listID), calendar.allowsContentModifications else { reload(); return }
        let reminder: EKReminder
        if let item {
            guard links[item.id] == task.id.uuidString, let existing = current(item) else { return }
            reminder = existing
        } else {
            guard !links.values.contains(task.id.uuidString) else { return }
            reminder = EKReminder(eventStore: store)
            reminder.calendar = calendar
        }
        let previous = (reminder.title, reminder.isCompleted)
        reminder.title = task.title
        reminder.isCompleted = task.completedAt != nil
        do {
            try store.save(reminder, commit: true)
            link(reminder.calendarItemIdentifier, to: task)
            reload()
        } catch {
            reminder.title = previous.0
            reminder.isCompleted = previous.1
            failure = error.localizedDescription
        }
    }
}
