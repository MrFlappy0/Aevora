import Foundation
import Observation
import SwiftData

/// EventKit writes are identified by session UUID, independently of editable titles or dates.
@Observable @MainActor
final class CalendarHistoryService {
    enum Status: String {
        case notAdded, pending, confirmed, uncertain, failed, missing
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

    private let manager: CalendarManager
    private let context: ModelContext
    private let defaults: UserDefaults
    private let claims: SharedFocusCloudStore?
    private let ownerID: UUID
    private var busy: Set<UUID> = []
    private var appliedRevisions: [UUID: Int64] = [:]
    private(set) var messages: [UUID: String] = [:]

    init(manager: CalendarManager, context: ModelContext, defaults: UserDefaults, allowsCloud: Bool) {
        self.manager = manager; self.context = context; self.defaults = defaults
        let installationID = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)) ?? UUID()
        ownerID = installationID
        defaults.set(installationID.uuidString, forKey: "activeSessionDeviceID.v1")
        claims = allowsCloud ? CloudSyncService.configuredIdentifier.map { SharedFocusCloudStore(identifier: $0, ownerID: installationID) } : nil
    }

    func status(_ id: UUID) -> Status {
        guard let rows = try? context.fetch(FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == id })),
              !rows.isEmpty, let detail = try? WorkspaceStore.detail(id, in: context) else { return .uncertain }
        return Status(rawValue: detail.calendarState) ?? .uncertain
    }

    private func store(_ status: Status, id: UUID, reference: String? = nil) throws {
        var detail = try WorkspaceStore.detail(id, in: context)
        detail.calendarState = status.rawValue
        if let reference { detail.calendarReference = reference }
        try WorkspaceStore.stage(detail, in: context)
        try context.save()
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
                try manager.storeProvider.updateEvent(identifier: reference, title: String(localized: "Concentration · \(state.title)"),
                    startDate: nil, endDate: end)
                try store(.confirmed, id: state.id, reference: reference)
            } else {
                try await write(id: state.id, title: state.title, start: state.startedAt, end: end,
                    calendarIdentifier: identifier, allowCloudClaim: true)
            }
            appliedRevisions[state.id] = state.revision
        } catch { messages[state.id] = error.localizedDescription }
    }

    private func write(id: UUID, title: String, start: Date, end: Date,
                       calendarIdentifier: String, allowCloudClaim: Bool, validate: () throws -> Void = {}) async throws {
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
            notes: "Pomodoro session \(id.uuidString)", startDate: start, endDate: end, calendarIdentifier: calendar.id),
              !reference.isEmpty else { throw SharedFocusError.unavailable }
        try store(.confirmed, id: id, reference: reference)
        messages[id] = String(localized: "Écriture confirmée dans Calendrier. La présence actuelle peut être vérifiée séparément.")
    }
}
