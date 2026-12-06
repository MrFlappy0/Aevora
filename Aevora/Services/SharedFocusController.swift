import CloudKit
import Foundation
import Observation
import SwiftData
#if os(iOS)
import UIKit
#endif

/// Durable, serialized commands. A network failure retains the exact command and revision.
@Observable @MainActor
final class SharedFocusController {
    struct Pending: Codable, Equatable {
        var command: SharedFocusCommand
        var title: String?
        var minutes: Int?
        var expected: SharedFocusState?
        var detail: WorkspaceArchive.Detail?
        var organization: SessionOrganizationSnapshot?
        var plan: SharedFocusPlan?
        var prepared: Bool?
    }
    struct Journal: Codable, Equatable {
        var enabled = false
        var account: String?
        var state: SharedFocusState?
        var pending: Pending?
        var changeToken: Data?
        var archiveReservation: UUID?
        var archiveReservationConfirmed: Bool?
    }

    static let authorityKey = "sharedFocusAuthority.v2"
    nonisolated static var journalURL: URL {
        URL.applicationSupportDirectory.appending(path: "Aevora/SharedFocus-v2.json")
    }
    static func restoreAuthority(in defaults: UserDefaults) {
        // Existence alone locks on corruption; never fall back to a second local engine.
        if FileManager.default.fileExists(atPath: journalURL.path) {
            let journal = try? JSONDecoder().decode(Journal.self, from: Data(contentsOf: journalURL))
            defaults.set(journal?.enabled ?? true, forKey: authorityKey)
        }
    }

    private let defaults: UserDefaults
    private let transport: (any SharedFocusTransporting)?
    private let storageURL: URL
    private let automaticallyPolls: Bool
    private let confirmed: (SharedFocusState) -> Void
    private let timer: TimerSessionModel
    private let context: ModelContext
    private var journal: Journal
    private(set) var busy = false
    private(set) var message: String?
    private(set) var checkedAt: Date?
    private var polling: Task<Void, Never>?
    private var remoteChangePending = false
    private var storageFailed = false
    private var rejectedCommand = false
    private var presentedState: SharedFocusState?
    var enabled: Bool { journal.enabled }
    var protectedSessionIDs: Set<UUID> { Set([state?.id, journal.pending?.command.sessionID].compactMap { $0 }) }
    var available: Bool { transport != nil }
    var canResolveConflict: Bool { rejectedCommand }
    var pending: Bool { journal.pending != nil || journal.archiveReservation != nil }
    var state: SharedFocusState? { journal.state }
    var status: String {
        if let message { return message }
        if pending { return String(localized: "Commande en attente de confirmation iCloud") }
        if busy { return String(localized: "Connexion à la session commune…") }
        if !available { return String(localized: "iCloud indisponible") }
        if checkedAt != nil { return String(localized: "État confirmé par iCloud") }
        return String(localized: "Une session commune sur vos appareils")
    }

    init(timer: TimerSessionModel, context: ModelContext, defaults: UserDefaults,
         transport: (any SharedFocusTransporting)? = nil, storageURL: URL = SharedFocusController.journalURL,
         automaticallyPolls: Bool = true, confirmed: @escaping (SharedFocusState) -> Void = { _ in }) {
        self.timer = timer; self.context = context; self.defaults = defaults
        self.storageURL = storageURL; self.automaticallyPolls = automaticallyPolls; self.confirmed = confirmed
        let owner = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)) ?? UUID()
        defaults.set(owner.uuidString, forKey: "activeSessionDeviceID.v1")
        self.transport = transport ?? CloudSyncService.configuredIdentifier.map { SharedFocusCloudStore(identifier: $0, ownerID: owner) }
        if FileManager.default.fileExists(atPath: storageURL.path) {
            do { journal = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: storageURL)) }
            catch {
                journal = Journal(enabled: true)
                storageFailed = true
                message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
                return
            }
        } else { journal = Journal() }
        if enabled { beginPolling() }
    }

    private func persist(_ next: Journal) throws {
        guard next != journal || !FileManager.default.fileExists(atPath: storageURL.path) else { return }
        let url = storageURL
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: url, options: .atomic)
        journal = next
        defaults.set(next.enabled, forKey: Self.authorityKey)
    }

    func setEnabled(_ value: Bool) {
        guard !storageFailed, !busy, !pending, state?.terminal != false, !timer.hasStarted, timer.pendingCompletion == nil else {
            message = String(localized: "Terminez la session et confirmez les commandes avant de changer de mode.")
            return
        }
        guard !value || available else { return }
        do {
            var next = journal; next.enabled = value
            try persist(next)
            if value {
                beginPolling()
            } else { polling?.cancel(); polling = nil }
            message = nil
        } catch { message = error.localizedDescription }
    }

    private func beginPolling() {
        guard automaticallyPolls, polling == nil else { return }
        polling = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.enabled else { return }
                await self.synchronize()
                do { try await Task.sleep(for: .seconds(5)) } catch { return }
            }
        }
    }

    /// Keep a durable, non-expiring reservation until the synchronous local transaction has ended.
    /// A process that restarts only releases its previous reservation; it never replays the mutation.
    func withArchiveReservation(_ operation: () throws -> Void) async throws {
        guard enabled, !pending, !busy, let transport, let account = journal.account else {
            throw SharedFocusError.unavailable
        }
        busy = true
        defer { busy = false }
        let id = UUID()
        var next = journal
        next.archiveReservation = id
        try persist(next)
        do {
            try await transport.reserveArchive(id: id, account: account)
        } catch let error as SharedFocusError where error == .conflict || error == .notApplicable {
            next.archiveReservation = nil
            try persist(next)
            throw error
        }
        next.archiveReservationConfirmed = true
        try persist(next)
        let result = Result {
            try Task.checkCancellation()
            try operation()
        }
        // Keep the journal token if release cannot be confirmed. Polling retries the release.
        do {
            try await transport.releaseArchive(id: id, account: account)
            next.archiveReservation = nil
            next.archiveReservationConfirmed = nil
            try persist(next)
        } catch {
            checkedAt = nil
        }
        try result.get()
    }

    func enqueue(_ action: SharedFocusCommand.Action, id: UUID = UUID(), minutes: Int? = nil) throws {
        guard !busy, enabled, !pending, let state, !state.terminal || action.isRecommendation else {
            throw SharedFocusError.notApplicable
        }
        var next = journal
        next.pending = Pending(command: .init(id: id, sessionID: state.id,
                                              expectedRevision: state.revision, action: action, minutes: minutes))
        try persist(next) // Must precede any network operation or local transition.
        if automaticallyPolls { Task { await synchronize() } }
    }

    func updateDetail(_ detail: WorkspaceArchive.Detail, expectedRevision: Int64) throws {
        guard !busy, enabled, !pending, let state, !state.terminal, !state.isBreak,
              state.id == detail.id, state.revision == expectedRevision else { throw SharedFocusError.conflict }
        var next = journal
        next.pending = Pending(command: .init(id: UUID(), sessionID: state.id,
            expectedRevision: expectedRevision, action: .updateDetail, detail: detail))
        try persist(next)
        if automaticallyPolls { Task { await synchronize() } }
    }

    func start(id: UUID, title: String, minutes: Int, detail: WorkspaceArchive.Detail?, organization: SessionOrganizationSnapshot?, plan: SharedFocusPlan? = nil, commandID: UUID) throws {
        guard enabled, !pending, !busy, checkedAt != nil, state?.terminal != false,
              journal.account != nil else { throw SharedFocusError.unavailable }
        var next = journal
        next.pending = Pending(command: .init(id: commandID, sessionID: id,
                                              expectedRevision: state?.revision ?? 0, action: .resume),
                               title: title, minutes: minutes, expected: state, detail: detail, organization: organization, plan: plan)
        try persist(next)
        if automaticallyPolls { Task { await synchronize() } }
    }

    func remoteDataChanged() async {
        guard enabled else { return }
        if busy { remoteChangePending = true; return }
        await synchronize()
    }

    func synchronize(forceClock: Bool = false) async {
        guard !storageFailed, enabled, !busy, let transport else { return }
        busy = true
        defer {
            busy = false
            if remoteChangePending {
                remoteChangePending = false
                Task { [weak self] in await self?.remoteDataChanged() }
            }
        }
        do {
            let submitted = journal.pending
            let account = try await transport.account()
            guard journal.account == nil || journal.account == account else { throw SharedFocusError.accountChanged }
            if journal.account == nil {
                var next = journal; next.account = account; try persist(next)
            }
            if let id = journal.archiveReservation {
                if journal.archiveReservationConfirmed != true {
                    // Resolve an ambiguous acquisition with the same CAS identity before releasing it.
                    do {
                        try await transport.reserveArchive(id: id, account: account)
                    } catch let error as SharedFocusError where error == .conflict || error == .notApplicable {
                        // Another canonical write won. The old acquisition cannot commit over that change tag.
                    }
                }
                try await transport.releaseArchive(id: id, account: account)
                var next = journal
                next.archiveReservation = nil
                next.archiveReservationConfirmed = nil
                try persist(next)
            }
            let acknowledgement: SharedFocusCloudStore.Receipt
            if let pending = journal.pending {
                if let title = pending.title, let minutes = pending.minutes {
                    #if os(macOS)
                    let device = "Mac"
                    #else
                    let device = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
                    #endif
                    acknowledgement = try await transport.start(id: pending.command.sessionID, device: device,
                        title: title, minutes: minutes, commandID: pending.command.id,
                        expected: pending.expected, detail: pending.detail, organization: pending.organization, plan: pending.plan, prepared: pending.prepared ?? false, account: account)
                } else {
                    acknowledgement = try await transport.send(pending.command, account: account)
                }
            } else {
                acknowledgement = try await transport.fetch(account: account, resampleClock: forceClock)
            }
            let receipt: SharedFocusCloudStore.Receipt
            if acknowledgement.historical, let completed = acknowledgement.state {
                try materialize(completed)
                confirmed(completed)
                receipt = try await transport.fetch(account: account, resampleClock: forceClock)
            } else {
                receipt = acknowledgement
            }
            // Save completed receipts before advancing the cursor or clearing the durable command.
            var token = try journal.changeToken.flatMap {
                try NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: $0)
            }
            repeat {
                let page = try await transport.changes(account: account, since: token)
                for completed in page.completed { try materialize(completed); confirmed(completed) }
                token = page.token
                if !page.more { break }
            } while true
            if let state = receipt.state {
                try materialize(state)
                if !state.terminal, !state.isBreak {
                    let id = state.id
                    var canonical = state.detail ?? .init(id: id)
                    let existing = try WorkspaceStore.detail(id, in: context)
                    canonical.calendarState = existing.calendarState; canonical.calendarReference = existing.calendarReference
                    let missing = try context.fetch(FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == id })).isEmpty
                    if canonical != existing || missing {
                        try WorkspaceStore.stage(canonical, in: context)
                        try context.save()
                    }
                }
            }
            var next = journal
            next.pending = nil; next.state = receipt.state
            next.changeToken = try token.map { try NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true) }
            try persist(next)
            if let submitted, submitted.title != nil, let state = acknowledgement.state,
               state.id == submitted.command.sessionID,
               state.acceptedCommandIDs.contains(submitted.command.id) {
                let detail = submitted.detail
                if (defaults.string(forKey: "focusPreparationNote.v1") ?? "") == (detail?.notes ?? "") {
                    defaults.removeObject(forKey: "focusPreparationNote.v1")
                }
                if (defaults.string(forKey: "selectedFocusActivityID.v1") ?? "") == (detail?.activityID?.uuidString ?? "") {
                    defaults.removeObject(forKey: "selectedFocusActivityID.v1")
                }
            }
            checkedAt = .now; message = nil; rejectedCommand = false
            if let state = receipt.state {
                let serverNow = receipt.estimatedServerNow
                if presentedState != state || forceClock {
                    timer.applyShared(state, serverNow: serverNow)
                    presentedState = state
                }
                confirmed(state)
                if state.phase == .completed, let nextPlan = state.plan?.successor(), let nextID = state.nextID {
                    Task { try? self.queueSuccessor(of: state, id: nextID, plan: nextPlan) }
                }
                if state.phase == .focusing, state.remaining(at: serverNow) == 0 {
                    Task { try? self.enqueue(.reconcile) }
                }
            }
        } catch let error as CKError where error.code == .changeTokenExpired {
            do { var next = journal; next.changeToken = nil; try persist(next) }
            catch { storageFailed = true }
            message = String(localized: "La lecture iCloud sera reprise sans modifier les données locales.")
        } catch let error as SharedFocusError where [.conflict, .staleSession, .staleCommand, .notApplicable].contains(error) {
            rejectedCommand = true
            message = String(localized: "La session a changé sur un autre appareil. Actualisez avant de renouveler votre commande.")
        } catch SharedFocusError.accountChanged {
            message = String(localized: "Compte iCloud modifié. La session et sa commande sont conservées pour le compte d’origine.")
        } catch {
            message = pending
                ? String(localized: "Confirmation iCloud indisponible. La commande reste conservée ; réessayez à la reconnexion.")
                : String(localized: "La lecture iCloud sera reprise sans modifier les données locales.")
        }
    }

    private func queueSuccessor(of previous: SharedFocusState, id: UUID, plan: SharedFocusPlan) throws {
        guard !busy, !pending, state == previous else { return }
        var detail = previous.detail
        detail?.id = id
        if !plan.isBreak { detail?.notes = "" }
        let organization = previous.organization.map {
            SessionOrganizationSnapshot(sessionID: id, taskID: $0.taskID, projectID: $0.projectID, projectName: $0.projectName)
        }
        var next = journal
        next.pending = Pending(command: .init(id: previous.id, sessionID: id, expectedRevision: previous.revision, action: .resume),
            title: previous.title, minutes: plan.duration, expected: previous, detail: detail,
            organization: organization, plan: plan, prepared: plan.isBreak && !plan.autoStartBreak)
        try persist(next)
        if automaticallyPolls { Task { await synchronize() } }
    }

    /// Explicitly discards only a rejected CAS intent; never a command with an unknown outcome.
    func resolveConflict() async {
        guard !busy, rejectedCommand else { return }
        do {
            var next = journal; next.pending = nil; try persist(next)
            message = nil; rejectedCommand = false
            await synchronize()
        } catch { message = error.localizedDescription }
    }

    private func materialize(_ state: SharedFocusState) throws {
        guard let minutes = state.completionMinutes, let ended = state.completedAt else { return }
        // Receipt insertion is isolated from unsaved UI edits and commits as one local transaction.
        let isolated = ModelContext(context.container)
        try SessionHistoryStore.saveIfNeeded(.init(id: state.id, startedAt: state.startedAt,
            completedAt: ended, durationMinutes: minutes, calendarEventIdentifier: nil, title: state.title),
            in: isolated, save: { context in
                let id = state.id
                if let organization = state.organization,
                   try context.fetch(FetchDescriptor<SessionOrganization>(predicate: #Predicate { $0.sessionID == id })).isEmpty {
                    context.insert(SessionOrganization(sessionID: id, taskID: organization.taskID,
                        projectID: organization.projectID, projectName: organization.projectName))
                }
                if var detail = state.detail {
                    let existing = try WorkspaceStore.detail(id, in: context)
                    detail.calendarState = existing.calendarState; detail.calendarReference = existing.calendarReference
                    try WorkspaceStore.stage(detail, in: context)
                }
                try context.save()
            })
    }
}
