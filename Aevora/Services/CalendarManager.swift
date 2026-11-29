import EventKit
import Observation

struct CalendarOption: Identifiable {
    let id: String
    let title: String
    let source: String
}

@Observable
@MainActor
final class CalendarManager {
    let store = EKEventStore()
    private(set) var calendars: [CalendarOption] = []
    private(set) var hasFullAccess = false
    var errorMessage: String?

    var accessDescription: String {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: String(localized: "Autorisé")
        case .denied: String(localized: "Refusé dans les réglages système")
        case .restricted: String(localized: "Restreint sur cet appareil")
        case .writeOnly: String(localized: "Accès complet à autoriser")
        case .notDetermined: String(localized: "À autoriser")
        @unknown default: "Indisponible"
        }
    }

    func requestAccessAndLoadCalendars() async {
        if refreshAuthorizationStatus() {
            errorMessage = nil
            refreshCalendars()
            return
        }
        do {
            let granted = try await store.requestFullAccessToEvents()
            guard granted else {
                hasFullAccess = false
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
            errorMessage = error.localizedDescription
        }
    }

    func loadIfAuthorized() {
        guard refreshAuthorizationStatus() else { return }
        refreshCalendars()
    }

    func refreshAuthorizationStatus() -> Bool {
        hasFullAccess = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        if !hasFullAccess {
            calendars = []
        }
        return hasFullAccess
    }

    func refreshCalendars() {
        calendars = store.calendars(for: .event)
            .filter(\.allowsContentModifications)
            .map { CalendarOption(id: $0.calendarIdentifier, title: $0.title, source: $0.source.title) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    func calendar(identifier: String) -> EKCalendar? {
        guard hasFullAccess else { return nil }
        return store.calendar(withIdentifier: identifier)
    }

    func events(forSessionID sessionID: UUID, startingAt startDate: Date) -> [EKEvent] {
        guard hasFullAccess else { return [] }
        let marker = "Pomodoro session \(sessionID.uuidString)"
        let searchStart = startDate.addingTimeInterval(-60)
        let searchEnd = startDate.addingTimeInterval(14_400)
        let predicate = store.predicateForEvents(withStart: searchStart, end: searchEnd, calendars: nil)
        return store.events(matching: predicate)
            .filter { $0.notes == marker }
            .sorted { $0.startDate < $1.startDate }
    }
}
