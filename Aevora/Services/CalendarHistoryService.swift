import Foundation
import Observation
import SwiftData

/// EventKit writes are identified by session UUID, independently of editable titles or dates.
@Observable @MainActor
final class CalendarHistoryService {
    enum Status: String {
        case notAdded, pending, confirmed, uncertain, failed, missing
        init(storedValue: String) {
            switch storedValue {
            case "added": self = .confirmed
            case "unverifiable": self = .uncertain
            default: self = Status(rawValue: storedValue) ?? .uncertain
            }
        }
        var title: String {
            switch self {
            case .notAdded: String(localized: "Non ajouté")
            case .pending: String(localized: "Ajout en cours")
            case .confirmed: String(localized: "Ajout confirmé")
            case .uncertain: String(localized: "À vérifier")
            case .failed: String(localized: "Échec de l’ajout")
            case .missing: String(localized: "Événement introuvable")
            }
        }
    }

    struct Presentation: Equatable {
        let title: String
        let symbol: String
        var canRequestAccess = false
        var canAdd = false
        var canVerify = false
    }

    static func presentation(status: Status, authorization: CalendarAuthorizationState, hasWritableCalendar: Bool = true) -> Presentation {
        switch authorization {
        case .notDetermined, .writeOnly:
            return .init(title: String(localized: "Autorisation Calendrier requise"), symbol: "calendar.badge.exclamationmark", canRequestAccess: true)
        case .denied:
            return .init(title: String(localized: "Accès Calendrier refusé"), symbol: "calendar.badge.exclamationmark")
        case .restricted, .unavailable:
            return .init(title: String(localized: "Calendrier indisponible sur cet appareil"), symbol: "calendar.badge.exclamationmark")
        case .fullAccess:
            if !hasWritableCalendar, status == .notAdded || status == .failed {
                return .init(title: String(localized: "Aucun calendrier modifiable"), symbol: "calendar.badge.exclamationmark", canVerify: true)
            }
            switch status {
            case .notAdded:
                return .init(title: String(localized: "Peut être ajoutée à Calendrier"), symbol: "calendar.badge.plus", canAdd: true)
            case .failed:
                return .init(title: status.title, symbol: "calendar.badge.exclamationmark", canAdd: true, canVerify: true)
            case .pending:
                return .init(title: status.title, symbol: "clock")
            case .confirmed:
                return .init(title: status.title, symbol: "checkmark.circle", canVerify: true)
            case .uncertain, .missing:
                return .init(title: status.title, symbol: "calendar.badge.exclamationmark", canVerify: true)
            }
        }
    }

    private let manager: CalendarManager
    private let context: ModelContext
    private let defaults: UserDefaults
    private let claims: (any SharedFocusCalendarClaiming)?
    private let ownerID: UUID
    private var busy: Set<UUID> = []
    private var appliedRevisions: [UUID: Int64] = [:]
    private var lastVerificationUptime: [UUID: TimeInterval] = [:]
    private(set) var messages: [UUID: String] = [:]

    init(manager: CalendarManager, context: ModelContext, defaults: UserDefaults, allowsCloud: Bool,
         claimTransport: (any SharedFocusCalendarClaiming)? = nil) {
        self.manager = manager; self.context = context; self.defaults = defaults
        CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults)
        let installationID = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)) ?? UUID()
        ownerID = installationID
        defaults.set(installationID.uuidString, forKey: "activeSessionDeviceID.v1")
        claims = allowsCloud ? (claimTransport ?? CloudSyncService.configuredIdentifier.map {
            SharedFocusCloudStore(identifier: $0, ownerID: installationID)
        }) : nil
    }

    func status(_ id: UUID) -> Status {
        guard let rows = try? context.fetch(FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == id })),
              !rows.isEmpty, let detail = try? WorkspaceStore.detail(id, in: context) else { return .uncertain }
        return Status(storedValue: detail.calendarState)
    }

    /// Read-only EventKit lookup. Never asks permission, creates an event or guesses a legacy identity.
    func verifyIfNeeded(_ id: UUID, force: Bool = false) {
        guard !busy.contains(id), !context.hasChanges, manager.refreshAuthorizationStatus() else { return }
        let uptime = ProcessInfo.processInfo.systemUptime
        if !force, let previous = lastVerificationUptime[id], uptime - previous < 30 { return }
        do {
            let query = FetchDescriptor<PomodoroSession>(predicate: #Predicate { $0.sessionID == id })
            guard let session = try context.fetch(query).first else { return }
            let metadata = try context.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == id }
            guard metadata?.deletedAt == nil else { return }
            try check(session)
            lastVerificationUptime[id] = uptime
        } catch { messages[id] = error.localizedDescription }
    }

    private func event(for session: PomodoroSession) throws -> CalendarEventRecord? {
        guard let id = session.sessionID, manager.storeProvider.authorizationStatus == .fullAccess else { return nil }
        let detail = try WorkspaceStore.detail(id, in: context)
        return detail.calendarReference.flatMap { manager.storeProvider.event(withIdentifier: $0) }
            ?? manager.events(forSessionID: id, startingAt: detail.originalStartedAt ?? session.startedAt).first
    }

    func canUpdateEvent(for session: PomodoroSession) -> Bool {
        guard let event = try? event(for: session), event.identifier != nil else { return false }
        return manager.calendar(identifier: event.calendarIdentifier)?.allowsContentModifications == true
    }

    /// Explicit action for title/date changes; note edits sync separately after the user saves them.
    func updateEvent(for session: PomodoroSession) throws {
        guard let id = session.sessionID, !busy.contains(id), !session.isDeleted else { throw SharedFocusError.unavailable }
        let metadata = try context.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == id }
        guard metadata?.deletedAt == nil else { throw SharedFocusError.notApplicable }
        guard let event = try event(for: session), let reference = event.identifier,
              manager.calendar(identifier: event.calendarIdentifier)?.allowsContentModifications == true else {
            throw SharedFocusError.unavailable
        }
        let detail = try WorkspaceStore.detail(id, in: context)
        if CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults) {
            try manager.storeProvider.updateEventWithNotes(identifier: reference, title: String(localized: "Concentration · \(session.title)"),
                startDate: session.startedAt, endDate: session.startedAt.addingTimeInterval(Double(session.durationMinutes) * 60),
                notes: CalendarSessionNotes.contents(id: id, note: detail.notes))
        } else {
            try manager.storeProvider.updateEvent(identifier: reference, title: String(localized: "Concentration · \(session.title)"),
                startDate: session.startedAt, endDate: session.startedAt.addingTimeInterval(Double(session.durationMinutes) * 60))
        }
        try store(.confirmed, id: id, reference: reference)
        messages[id] = String(localized: "Écriture confirmée dans Calendrier. La présence actuelle peut être vérifiée séparément.")
    }

    /// Best-effort note sync for an existing event. Never prompts for access or creates an event.
    func updateLinkedEventNotes(for id: UUID, note: String) {
        guard CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults),
              !busy.contains(id), manager.refreshAuthorizationStatus() else { return }
        do {
            let query = FetchDescriptor<PomodoroSession>(predicate: #Predicate { $0.sessionID == id })
            guard let session = try context.fetch(query).first, !session.isDeleted else { return }
            let metadata = try context.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == id }
            guard metadata?.deletedAt == nil,
                  let event = try event(for: session), let reference = event.identifier,
                  manager.calendar(identifier: event.calendarIdentifier)?.allowsContentModifications == true else { return }
            let notes = CalendarSessionNotes.contents(id: id, note: note)
            guard event.notes != notes else { return }
            try manager.storeProvider.updateEventWithNotes(identifier: reference, title: event.title,
                startDate: event.startDate, endDate: event.endDate, notes: notes)
            try store(.confirmed, id: id, reference: reference)
        } catch { messages[id] = error.localizedDescription }
    }

    private func store(_ status: Status, id: UUID, reference: String? = nil) throws {
        var detail = try WorkspaceStore.detail(id, in: context)
        let previous = detail
        detail.calendarState = status.rawValue
        if let reference { detail.calendarReference = reference }
        let query = FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == id })
        let exists = try context.fetchCount(query) > 0
        guard detail != previous || !exists else { return }
        try WorkspaceStore.stage(detail, in: context)
        try context.save()
        CloudSyncService.shared.scheduleSync()
    }

    func check(_ session: PomodoroSession) throws {
        guard let id = session.sessionID else { throw SharedFocusError.invalid }
        guard manager.refreshAuthorizationStatus() else {
            messages[id] = manager.accessDescription
            return
        }
        let detail = try WorkspaceStore.detail(id, in: context)
        let found = detail.calendarReference.flatMap { manager.storeProvider.event(withIdentifier: $0) }
            ?? manager.events(forSessionID: id, startingAt: detail.originalStartedAt ?? session.startedAt).first
        if let found, let reference = found.identifier {
            try store(.confirmed, id: id, reference: reference)
            messages[id] = String(localized: "Présence vérifiée sur cet appareil.")
        } else if status(id) != .notAdded {
            try store(.missing, id: id)
            messages[id] = String(localized: "Aucune réinsertion automatique. L’événement peut avoir été déplacé ou supprimé.")
        }
    }

    func add(_ session: PomodoroSession, calendarIdentifier: String, allowMissing: Bool = false) async {
        guard let id = session.sessionID, !busy.contains(id) else { return }
        busy.insert(id)
        defer { busy.remove(id) }
        do {
            // A trash operation or an edit during the permission dialog must invalidate this request.
            let startedAt = session.startedAt, minutes = session.durationMinutes, title = session.title
            await manager.requestAccessAndLoadCalendars()
            guard manager.hasFullAccess else { throw SharedFocusError.unavailable }
            let metadata = try context.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == id }
            guard metadata?.deletedAt == nil, !session.isDeleted,
                  session.startedAt == startedAt, session.durationMinutes == minutes, session.title == title else {
                throw SharedFocusError.staleSession
            }
            let detail = try WorkspaceStore.detail(id, in: context)
            if allowMissing, status(id) == .missing { try store(.notAdded, id: id) }
            let eventStart = detail.originalStartedAt ?? startedAt
            let eventMinutes = detail.originalMinutes ?? minutes
            try await write(id: id, title: title, start: eventStart,
                end: eventStart.addingTimeInterval(Double(eventMinutes) * 60), calendarIdentifier: calendarIdentifier,
                allowCloudClaim: defaults.bool(forKey: SharedFocusController.authorityKey) || CloudSyncService.shared.isEnabled,
                note: detail.notes,
                validate: {
                    let metadata = try self.context.fetch(FetchDescriptor<SessionOrganization>()).first { $0.sessionID == id }
                    guard metadata?.deletedAt == nil, !session.isDeleted,
                          session.startedAt == startedAt, session.durationMinutes == minutes, session.title == title else {
                        throw SharedFocusError.staleSession
                    }
                })
            CloudSyncService.shared.scheduleSync()
        } catch {
            messages[id] = error.localizedDescription
            // Keep uncertain/confirmed states: a failed follow-up does not prove that no event exists.
            if status(id) == .notAdded { try? store(.failed, id: id) }
        }
    }

    func reconcile(_ state: SharedFocusState) async {
        guard !state.isBreak, state.plan?.calendarOwnerID == ownerID,
              let identifier = state.plan?.calendarIdentifier, !busy.contains(state.id),
              appliedRevisions[state.id].map({ $0 < state.revision }) ?? true else { return }
        busy.insert(state.id)
        defer { busy.remove(state.id) }
        do {
            guard manager.refreshAuthorizationStatus() else {
                messages[state.id] = manager.accessDescription
                return
            }
            let detail = try WorkspaceStore.detail(state.id, in: context)
            let existing = detail.calendarReference.flatMap { manager.storeProvider.event(withIdentifier: $0) }
                ?? manager.events(forSessionID: state.id, startingAt: state.startedAt).first
            if state.phase == .abandoned {
                if let reference = existing?.identifier { try manager.storeProvider.removeEvent(identifier: reference) }
                try store(.notAdded, id: state.id)
                appliedRevisions[state.id] = state.revision
                return
            }
            let end = state.completedAt ?? state.deadline ?? Date.now.addingTimeInterval(Double(state.remainingSeconds))
            if let reference = existing?.identifier {
                let title = String(localized: "Concentration · \(state.title)")
                let includeUserNotes = CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults)
                let notes = CalendarSessionNotes.contents(id: state.id, note: state.detail?.notes ?? "", includeUserNote: includeUserNotes)
                if includeUserNotes, existing?.notes != notes, let existing {
                    try manager.storeProvider.updateEventWithNotes(identifier: reference, title: title,
                        startDate: existing.startDate, endDate: end, notes: notes)
                } else {
                    try manager.storeProvider.updateEvent(identifier: reference, title: title, startDate: nil, endDate: end)
                }
                try store(.confirmed, id: state.id, reference: reference)
            } else {
                try await write(id: state.id, title: state.title, start: state.startedAt, end: end,
                    calendarIdentifier: identifier, allowCloudClaim: true, note: state.detail?.notes ?? "")
            }
            appliedRevisions[state.id] = state.revision
        } catch { messages[state.id] = error.localizedDescription }
    }

    private func write(id: UUID, title: String, start: Date, end: Date,
                       calendarIdentifier: String, allowCloudClaim: Bool, note: String, validate: () throws -> Void = {}) async throws {
        let detail = try WorkspaceStore.detail(id, in: context)
        if let reference = detail.calendarReference, manager.storeProvider.event(withIdentifier: reference) != nil {
            try store(.confirmed, id: id, reference: reference)
            return
        }
        if let existing = manager.events(forSessionID: id, startingAt: detail.originalStartedAt ?? start).first,
           let reference = existing.identifier {
            try store(.confirmed, id: id, reference: reference)
            return
        }
        // Confirmed or uncertain creation is never repeated merely because EventKit cannot find it.
        guard status(id) == .notAdded || status(id) == .failed else { throw SharedFocusError.notApplicable }
        let calendar = calendarIdentifier.isEmpty ? manager.storeProvider.defaultCalendarForNewEvents()
            : manager.calendar(identifier: calendarIdentifier)
        guard let calendar, calendar.allowsContentModifications else { throw SharedFocusError.unavailable }
        if allowCloudClaim {
            guard let claims else { throw SharedFocusError.unavailable }
            let account = try await claims.account()
            let key = "calendarClaimsAccount.v1"
            guard defaults.string(forKey: key) == nil || defaults.string(forKey: key) == account else {
                throw SharedFocusError.accountChanged
            }
            defaults.set(account, forKey: key)
            guard try await claims.claimCalendar(id: id, account: account) else {
                try store(.uncertain, id: id)
                throw SharedFocusError.conflict
            }
        }
        try validate()
        // Persist uncertainty BEFORE EventKit; a crash between its commit and ours cannot cause a second insertion.
        try store(.uncertain, id: id)
        guard let reference = try manager.storeProvider.createEvent(title: String(localized: "Concentration · \(title)"),
            notes: CalendarSessionNotes.contents(id: id, note: note,
                includeUserNote: CalendarSessionNotes.migrateIncludeUserNotesPreference(defaults: defaults)),
            startDate: start, endDate: end, calendarIdentifier: calendar.id),
              !reference.isEmpty else { throw SharedFocusError.unavailable }
        try store(.confirmed, id: id, reference: reference)
        messages[id] = String(localized: "Écriture confirmée dans Calendrier. La présence actuelle peut être vérifiée séparément.")
    }
}
