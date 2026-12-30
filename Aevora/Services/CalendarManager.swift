import EventKit
import Observation

enum CalendarAuthorizationState: Sendable, Equatable {
    case fullAccess
    case denied
    case restricted
    case writeOnly
    case notDetermined
    case unavailable
}

struct CalendarOption: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let source: String
}

struct CalendarDescriptor: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let source: String
    let allowsContentModifications: Bool
}

struct CalendarEventRecord: Equatable, Sendable {
    let identifier: String?
    var title: String
    var notes: String?
    var startDate: Date
    var endDate: Date
    var calendarIdentifier: String
    var isAllDay = false
}

enum CalendarSessionNotes {
    static let includeUserNotesPreferenceKey = "calendarIncludeSessionNotes.v1"

    static func marker(_ id: UUID) -> String { "Pomodoro session \(id.uuidString)" }

    /// Existing installations that had already enabled Calendar keep their previous note behavior.
    /// A fresh install has no explicit Calendar choice and therefore starts with private notes off.
    @discardableResult
    static func migrateIncludeUserNotesPreference(defaults: UserDefaults) -> Bool {
        if let stored = defaults.object(forKey: includeUserNotesPreferenceKey) as? Bool { return stored }
        let legacyCalendarWasEnabled = (defaults.object(forKey: "calendarEnabled") as? Bool) == true
        defaults.set(legacyCalendarWasEnabled, forKey: includeUserNotesPreferenceKey)
        return legacyCalendarWasEnabled
    }

    static func contents(id: UUID, note: String, includeUserNote: Bool = true) -> String {
        let marker = marker(id)
        return !includeUserNote || note.isEmpty ? marker : marker + "\n\nNotes:\n" + note
    }

    static func matches(_ text: String?, id: UUID) -> Bool {
        guard let text else { return false }
        return text.components(separatedBy: .newlines).first == marker(id)
    }
}

@MainActor
protocol CalendarStoreProviding: AnyObject {
    var authorizationStatus: CalendarAuthorizationState { get }
    func requestFullAccessToEvents() async throws -> Bool
    func addPlanBlocks(_ blocks: [PlanBlock], to calendarID: String) throws -> [String?]
    func writableCalendars() -> [CalendarDescriptor]
    func defaultCalendarForNewEvents() -> CalendarDescriptor?
    func calendar(withIdentifier identifier: String) -> CalendarDescriptor?
    func event(withIdentifier identifier: String) -> CalendarEventRecord?
    func events(matchingStart startDate: Date, end endDate: Date) -> [CalendarEventRecord]
    func createEvent(
        title: String,
        notes: String?,
        startDate: Date,
        endDate: Date,
        calendarIdentifier: String
    ) throws -> String?
    func updateEvent(
        identifier: String,
        title: String?,
        startDate: Date?,
        endDate: Date
    ) throws
    func updateEventWithNotes(identifier: String, title: String, startDate: Date, endDate: Date, notes: String) throws
    func removeEvent(identifier: String) throws
}

private enum SystemCalendarStoreError: LocalizedError {
    case calendarUnavailable

    var errorDescription: String? {
        switch self {
        case .calendarUnavailable:
            String(localized: "Le calendrier sélectionné n’est plus disponible. Choisissez-en un autre dans Réglages.")
        }
    }
}

@MainActor
private final class SystemCalendarStoreProvider: CalendarStoreProviding {
    private let store = EKEventStore()

    var authorizationStatus: CalendarAuthorizationState {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .fullAccess
        case .denied: .denied
        case .restricted: .restricted
        case .writeOnly: .writeOnly
        case .notDetermined: .notDetermined
        @unknown default: .unavailable
        }
    }

    func requestFullAccessToEvents() async throws -> Bool {
        try await store.requestFullAccessToEvents()
    }

    func writableCalendars() -> [CalendarDescriptor] {
        store.calendars(for: .event)
            .filter(\.allowsContentModifications)
            .map(Self.descriptor(for:))
    }

    func defaultCalendarForNewEvents() -> CalendarDescriptor? {
        store.defaultCalendarForNewEvents.map(Self.descriptor(for:))
    }

    func calendar(withIdentifier identifier: String) -> CalendarDescriptor? {
        store.calendar(withIdentifier: identifier).map(Self.descriptor(for:))
    }

    func event(withIdentifier identifier: String) -> CalendarEventRecord? {
        store.event(withIdentifier: identifier).map(Self.record(for:))
    }

    func events(matchingStart startDate: Date, end endDate: Date) -> [CalendarEventRecord] {
        let predicate = store.predicateForEvents(withStart: startDate, end: endDate, calendars: nil)
        return store.events(matching: predicate).map(Self.record(for:))
    }

    func addPlanBlocks(_ blocks: [PlanBlock], to calendarID: String) throws -> [String?] {
        // Keep staged changes separate from session writes and their retry queue.
        let writer = EKEventStore()
        guard let target = writer.calendar(withIdentifier: calendarID), target.allowsContentModifications else {
            throw SystemCalendarStoreError.calendarUnavailable
        }
        let events = try blocks.map { block in
            let event = EKEvent(eventStore: writer)
            event.calendar = target
            event.title = try TitleValidation.validateRequired(block.title).get()
            event.startDate = block.start
            event.endDate = block.end
            try writer.save(event, span: .thisEvent, commit: false)
            return event
        }
        try writer.commit()
        return events.map { $0.eventIdentifier }
    }

    func createEvent(
        title: String,
        notes: String?,
        startDate: Date,
        endDate: Date,
        calendarIdentifier: String
    ) throws -> String? {
        guard let targetCalendar = store.calendar(withIdentifier: calendarIdentifier),
              targetCalendar.allowsContentModifications else {
            throw SystemCalendarStoreError.calendarUnavailable
        }
        let event = EKEvent(eventStore: store)
        event.title = title
        event.notes = notes
        event.startDate = startDate
        event.endDate = max(endDate, startDate.addingTimeInterval(60))
        event.calendar = targetCalendar
        try store.save(event, span: .thisEvent)
        return event.eventIdentifier
    }

    func updateEvent(
        identifier: String,
        title: String?,
        startDate: Date?,
        endDate: Date
    ) throws {
        guard let event = store.event(withIdentifier: identifier) else { return }
        if let startDate {
            event.startDate = startDate
        }
        event.endDate = max(endDate, event.startDate.addingTimeInterval(60))
        if let title {
            event.title = title
        }
        try store.save(event, span: .thisEvent)
    }

    func removeEvent(identifier: String) throws {
        guard let event = store.event(withIdentifier: identifier) else { return }
        try store.remove(event, span: .thisEvent)
    }

    func updateEventWithNotes(identifier: String, title: String, startDate: Date, endDate: Date, notes: String) throws {
        guard let event = store.event(withIdentifier: identifier) else { throw SystemCalendarStoreError.calendarUnavailable }
        event.title = title
        event.startDate = startDate
        event.endDate = max(endDate, startDate.addingTimeInterval(60))
        event.notes = notes
        try store.save(event, span: .thisEvent)
    }

    private static func descriptor(for calendar: EKCalendar) -> CalendarDescriptor {
        CalendarDescriptor(
            id: calendar.calendarIdentifier,
            title: calendar.title,
            source: calendar.source.title,
            allowsContentModifications: calendar.allowsContentModifications
        )
    }

    private static func record(for event: EKEvent) -> CalendarEventRecord {
        CalendarEventRecord(
            identifier: event.eventIdentifier,
            title: event.title ?? "",
            notes: event.notes,
            startDate: event.startDate,
            endDate: event.endDate,
            calendarIdentifier: event.calendar.calendarIdentifier,
            isAllDay: event.isAllDay
        )
    }
}

@Observable
@MainActor
final class CalendarManager {
    let storeProvider: any CalendarStoreProviding
    private(set) var calendars: [CalendarOption] = []
    private(set) var hasFullAccess = false
    var errorMessage: String?

    init(storeProvider: (any CalendarStoreProviding)? = nil) {
        let provider = storeProvider ?? SystemCalendarStoreProvider()
        self.storeProvider = provider
        self.authorization = provider.authorizationStatus
    }

    private(set) var authorization: CalendarAuthorizationState

    var accessDescription: String {
        switch storeProvider.authorizationStatus {
        case .fullAccess: String(localized: "Autorisé")
        case .denied: String(localized: "Refusé dans les réglages système")
        case .restricted: String(localized: "Restreint sur cet appareil")
        case .writeOnly: String(localized: "Accès complet à autoriser")
        case .notDetermined: String(localized: "À autoriser")
        case .unavailable: String(localized: "Indisponible")
        }
    }

    var defaultCalendarIdentifier: String? {
        guard hasFullAccess else { return nil }
        return storeProvider.defaultCalendarForNewEvents()?.id
    }

    func requestAccessAndLoadCalendars() async {
        if refreshAuthorizationStatus() {
            errorMessage = nil
            refreshCalendars()
            return
        }
        do {
            let granted = try await storeProvider.requestFullAccessToEvents()
            guard granted else {
                _ = refreshAuthorizationStatus()
                errorMessage = String(localized: "L’accès à Calendrier n’a pas été autorisé. Vous pouvez le modifier dans Réglages système.")
                return
            }
            guard refreshAuthorizationStatus() else {
                errorMessage = String(localized: "L’accès à Calendrier a été retiré. Le minuteur continue normalement.")
                return
            }
            errorMessage = nil
            refreshCalendars()
        } catch {
            _ = refreshAuthorizationStatus()
            errorMessage = error.localizedDescription
        }
    }

    func loadIfAuthorized() {
        guard refreshAuthorizationStatus() else { return }
        errorMessage = nil
        refreshCalendars()
    }

    func refreshAuthorizationStatus() -> Bool {
        authorization = storeProvider.authorizationStatus
        hasFullAccess = authorization == .fullAccess
        if !hasFullAccess {
            calendars = []
        }
        return hasFullAccess
    }

    func refreshCalendars() {
        calendars = storeProvider.writableCalendars()
            .filter(\.allowsContentModifications)
            .map { CalendarOption(id: $0.id, title: $0.title, source: $0.source) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    func calendar(identifier: String) -> CalendarDescriptor? {
        guard hasFullAccess else { return nil }
        return storeProvider.calendar(withIdentifier: identifier)
    }

    func events(forSessionID sessionID: UUID, startingAt startDate: Date) -> [CalendarEventRecord] {
        guard hasFullAccess else { return [] }
        let searchStart = startDate.addingTimeInterval(-60)
        let searchEnd = startDate.addingTimeInterval(14_400)
        return storeProvider.events(matchingStart: searchStart, end: searchEnd)
            .filter { CalendarSessionNotes.matches($0.notes, id: sessionID) }
            .sorted { $0.startDate < $1.startDate }
    }
}

extension CalendarManager {
    func addPlanBlocks(_ blocks: [PlanBlock], to calendarID: String) throws {
        guard !blocks.isEmpty, refreshAuthorizationStatus(),
              calendar(identifier: calendarID)?.allowsContentModifications == true else {
            throw SystemCalendarStoreError.calendarUnavailable
        }
        for block in blocks {
            let duplicate = storeProvider.events(matchingStart: block.start, end: block.end).contains {
                $0.calendarIdentifier == calendarID && $0.startDate == block.start &&
                    $0.endDate == block.end && $0.title == block.title
            }
            guard !duplicate else {
                throw NSError(domain: "Aevora.Plan", code: 1, userInfo: [
                    NSLocalizedDescriptionKey: String(localized: "Cet événement existe déjà dans ce calendrier.")
                ])
            }
        }
        let identifiers = try storeProvider.addPlanBlocks(blocks, to: calendarID)
        for (block, identifier) in zip(blocks, identifiers) {
            if let identifier {
                PlanStore.shared.link(identifier, taskID: block.taskID, projectID: block.projectID)
            }
        }
    }
}
