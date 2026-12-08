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
        var unifiedConsentVersion: Int?
        var suspended: Bool?
        var account: String?
        var state: SharedFocusState?
        var pending: Pending?
        var changeToken: Data?
        var archiveReservation: UUID?
        var archiveReservationFence: UUID?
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
    private var activeSceneIDs = Set<UUID>()
    private var visibleFocusSceneIDs = Set<UUID>()
    private let confirmed: (SharedFocusState) -> Void
    private let accountChanged: () -> Void
    private let timer: TimerSessionModel
    private let context: ModelContext
    private var journal: Journal
    private(set) var busy = false
    private(set) var message: String?
    private(set) var blockingMessage: String?
    private(set) var checkedAt: Date?
    private var polling: Task<Void, Never>?
    private var consecutivePollingFailures = 0
    private var cloudRetryAfter: TimeInterval?
    private var cloudRetryNotBeforeUptime: TimeInterval?
    private let uptime: () -> TimeInterval
    private var generation = UUID()
    private var historyTask: Task<Void, Never>?
    private var remoteChangePending = false
    private var storageFailed = false
    private var rejectedCommand = false
    private var presentedState: SharedFocusState?
    var enabled: Bool { journal.enabled }
    var protectedSessionIDs: Set<UUID> {
        Set([state?.terminal == false ? state?.id : nil, journal.pending?.command.sessionID].compactMap { $0 })
    }
    var available: Bool { transport != nil }
    var hasForegroundScene: Bool { !activeSceneIDs.isEmpty }
    var canResolveConflict: Bool { rejectedCommand }
    var pending: Bool { journal.pending != nil || journal.archiveReservation != nil }
    var state: SharedFocusState? { journal.state }
    var status: String {
        if let message { return message }
        if pending { return String(localized: "Commande en attente de confirmation iCloud") }
        if !available { return String(localized: "iCloud indisponible") }
        if checkedAt != nil { return String(localized: "État confirmé par iCloud") }
        return String(localized: "Une session commune sur vos appareils")
    }

    init(timer: TimerSessionModel, context: ModelContext, defaults: UserDefaults,
         transport: (any SharedFocusTransporting)? = nil, storageURL: URL = SharedFocusController.journalURL,
         automaticallyPolls: Bool = true, uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         accountChanged: @escaping () -> Void = {}, confirmed: @escaping (SharedFocusState) -> Void = { _ in }) {
        self.timer = timer; self.context = context; self.defaults = defaults
        self.storageURL = storageURL; self.automaticallyPolls = automaticallyPolls; self.confirmed = confirmed
        self.uptime = uptime
        self.accountChanged = accountChanged
        let owner = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)) ?? UUID()
        defaults.set(owner.uuidString, forKey: "activeSessionDeviceID.v1")
        self.transport = transport ?? CloudSyncService.configuredIdentifier.map { SharedFocusCloudStore(identifier: $0, ownerID: owner) }
        if FileManager.default.fileExists(atPath: storageURL.path) {
            do { journal = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: storageURL)) }
            catch {
                journal = Journal(enabled: true)
                storageFailed = true
                message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
                blockingMessage = message
                return
            }
        } else { journal = Journal() }
        if transport == nil, let identifier = CloudSyncService.configuredIdentifier,
           let owner = defaults.string(forKey: "cloudSyncOwner.v1"), !owner.hasPrefix(identifier + ":") {
            defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        }
        if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1")
            || (transport == nil && !defaults.bool(forKey: "cloudSyncEnabled.v1")) { journal.suspended = true }
        if enabled && journal.suspended != true { beginPolling() }
    }

    private func persist(_ next: Journal) throws {
        guard next != journal || !FileManager.default.fileExists(atPath: storageURL.path) else { return }
        let url = storageURL
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: url, options: .atomic)
        journal = next
        defaults.set(next.enabled, forKey: Self.authorityKey)
    }

    /// Preserve authority and the durable intent, but stop every old-account response.
    func suspendForAccountChange() {
        generation = UUID()
        historyTask?.cancel(); historyTask = nil
        polling?.cancel(); polling = nil
        remoteChangePending = false
        checkedAt = nil
        defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        message = String(localized: "Compte iCloud modifié. La session et sa commande sont conservées pour le compte d’origine.")
        blockingMessage = message
        var next = journal; next.suspended = true
        do { try persist(next) }
        catch { journal.suspended = true; storageFailed = true }
    }

    func activateUnifiedIfIdle() {
        guard !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"),
              !timer.hasStarted, timer.pendingCompletion == nil,
              !busy, !pending, state?.terminal != false else { return }
        if enabled && journal.suspended != true && journal.unifiedConsentVersion == 1 { return }
        setEnabled(true)
    }

    func setEnabled(_ value: Bool) {
        guard !storageFailed, !busy, !pending, state?.terminal != false, !timer.hasStarted, timer.pendingCompletion == nil else {
            message = String(localized: "Terminez la session et confirmez les commandes avant de changer de mode.")
            blockingMessage = nil
            return
        }
        guard !value || available else { return }
        do {
            var next = journal; next.enabled = value
            if value {
                guard !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") else { return }
                if next.suspended == true {
                    next.account = nil; next.state = nil; next.changeToken = nil
                }
                next.unifiedConsentVersion = 1; next.suspended = false
            }
            generation = UUID()
            try persist(next)
            if value {
                beginPolling()
            } else { polling?.cancel(); polling = nil }
            message = nil
            blockingMessage = nil
        } catch {
            message = error.localizedDescription
            blockingMessage = message
        }
    }

    /// Keep a scene-aware fallback poll while the app is foregrounded. A visible
    /// Focus surface gets a shorter fallback for missed CloudKit notifications.
    func updateScenePresence(sceneID: UUID, isActive: Bool, focusVisible: Bool) {
        let wasActive = activeSceneIDs.contains(sceneID)
        let wasFocusVisible = visibleFocusSceneIDs.contains(sceneID)
        if isActive { activeSceneIDs.insert(sceneID) } else { activeSceneIDs.remove(sceneID) }
        if isActive && focusVisible { visibleFocusSceneIDs.insert(sceneID) }
        else { visibleFocusSceneIDs.remove(sceneID) }
        let becameForeground = isActive && !wasActive
        let becameFocusVisible = isActive && focusVisible && !wasFocusVisible
        guard wasActive != isActive || wasFocusVisible != (isActive && focusVisible) else { return }

        polling?.cancel()
        polling = nil
        guard !activeSceneIDs.isEmpty else { return }
        if busy && (becameForeground || becameFocusVisible) { remoteChangePending = true }
        beginPolling(immediately: becameForeground || becameFocusVisible)
    }

    private func beginPolling(immediately: Bool = true) {
        guard automaticallyPolls, polling == nil, enabled, journal.suspended != true,
              !storageFailed, !activeSceneIDs.isEmpty else { return }
        polling = Task { [weak self] in
            var shouldSynchronize = immediately
            while !Task.isCancelled {
                guard let self, self.enabled else { return }
                if shouldSynchronize { await self.synchronize() }
                let base = Self.automaticPollingIntervalSeconds(
                    hasPendingCommand: self.journal.pending != nil || self.journal.archiveReservation != nil,
                    hasActiveSession: self.journal.state?.terminal == false,
                    hasVisibleFocus: !self.visibleFocusSceneIDs.isEmpty,
                    rejectedCommand: self.rejectedCommand,
                    consecutiveFailures: self.consecutivePollingFailures,
                    retryAfter: self.cloudRetryAfter
                )
                let localBackoff = base * Double.random(in: 0.9...1.1)
                let delay = min(300, max(1, self.cloudRetryAfter.map { max($0, localBackoff) } ?? localBackoff))
                do { try await Task.sleep(for: .milliseconds(Int(delay * 1_000))) } catch { return }
                shouldSynchronize = true
            }
        }
    }

    static func automaticPollingIntervalSeconds(hasPendingCommand: Bool, hasActiveSession: Bool,
                                                hasVisibleFocus: Bool = false,
                                                rejectedCommand: Bool, consecutiveFailures: Int,
                                                retryAfter: TimeInterval?) -> TimeInterval {
        if let retryAfter, retryAfter.isFinite, retryAfter > 0 {
            return max(1, retryAfter)
        }
        if rejectedCommand { return 60 }
        let base: TimeInterval = hasPendingCommand ? 2 : (hasVisibleFocus ? 5 : (hasActiveSession ? 15 : 60))
        guard consecutiveFailures > 0 else { return base }
        let multiplier = pow(2, Double(min(consecutiveFailures, 7)))
        return min(300, base * multiplier)
    }

    private func recordServerRetryAfter(_ retryAfter: TimeInterval?) {
        guard let retryAfter, retryAfter.isFinite, retryAfter > 0 else {
            cloudRetryAfter = nil
            cloudRetryNotBeforeUptime = nil
            return
        }
        cloudRetryAfter = retryAfter
        cloudRetryNotBeforeUptime = uptime() + retryAfter
    }

    /// Keep a durable, fenced lease around the synchronous local transaction.
    /// A process that restarts only releases its previous reservation; it never replays the mutation.
    func withArchiveReservation(_ operation: () throws -> Void) async throws {
        guard enabled, journal.suspended != true, !pending, !busy, let transport, let account = journal.account else {
            throw SharedFocusError.unavailable
        }
        let currentGeneration = generation
        busy = true
        defer {
            busy = false
            if remoteChangePending {
                remoteChangePending = false
                Task { [weak self] in await self?.remoteDataChanged() }
            }
        }
        let id = UUID()
        var next = journal
        next.archiveReservation = id
        try persist(next)
        var acquiredLease: SharedFocusCloudStore.ArchiveLease?
        do {
            let lease = try await transport.reserveArchive(id: id, account: account)
            acquiredLease = lease
            next.archiveReservationFence = lease.fence
            guard currentGeneration == generation, !Task.isCancelled, lease.isValid(at: uptime()) else {
                throw SharedFocusError.conflict
            }
        } catch let error as SharedFocusError where error == .conflict || error == .notApplicable {
            guard currentGeneration == generation else { throw SharedFocusError.accountChanged }
            next.archiveReservation = nil
            next.archiveReservationFence = nil
            next.archiveReservationConfirmed = nil
            try persist(next)
            throw error
        }
        guard currentGeneration == generation, !Task.isCancelled else { throw SharedFocusError.accountChanged }
        next.archiveReservationConfirmed = true
        try persist(next)
        let result = Result {
            try Task.checkCancellation()
            guard currentGeneration == generation, let acquiredLease,
                  acquiredLease.isValid(at: uptime()) else {
                throw SharedFocusError.conflict
            }
            try operation()
        }
        // Keep the journal token if release cannot be confirmed. Polling retries the release.
        do {
            guard let fence = next.archiveReservationFence else { throw SharedFocusError.invalid }
            try await transport.releaseArchive(id: id, fence: fence, account: account)
            guard currentGeneration == generation else { throw SharedFocusError.accountChanged }
            next.archiveReservation = nil
            next.archiveReservationFence = nil
            next.archiveReservationConfirmed = nil
            try persist(next)
        } catch {
            checkedAt = nil
        }
        try result.get()
    }

    func enqueue(_ action: SharedFocusCommand.Action, id: UUID = UUID(), minutes: Int? = nil) throws {
        guard enabled, journal.suspended != true, !pending, let state, !state.terminal || action.isRecommendation else {
            throw SharedFocusError.notApplicable
        }
        var next = journal
        next.pending = Pending(command: .init(id: id, sessionID: state.id,
                                              expectedRevision: state.revision, action: action, minutes: minutes))
        try persist(next) // Must precede any network operation or local transition.
        if busy { remoteChangePending = true }
        if automaticallyPolls { Task { await synchronize() } }
    }

    func updateDetail(_ detail: WorkspaceArchive.Detail, expectedRevision: Int64) throws {
        guard enabled, journal.suspended != true, !pending, let state, !state.terminal, !state.isBreak,
              state.id == detail.id, state.revision == expectedRevision else { throw SharedFocusError.conflict }
        var next = journal
        next.pending = Pending(command: .init(id: UUID(), sessionID: state.id,
            expectedRevision: expectedRevision, action: .updateDetail, detail: detail))
        try persist(next)
        if busy { remoteChangePending = true }
        if automaticallyPolls { Task { await synchronize() } }
    }

    func start(id: UUID, title: String, minutes: Int, detail: WorkspaceArchive.Detail?, organization: SessionOrganizationSnapshot?, plan: SharedFocusPlan? = nil, commandID: UUID) throws {
        guard enabled, journal.suspended != true, !pending, checkedAt != nil, state?.terminal != false,
              journal.account != nil else { throw SharedFocusError.unavailable }
        var next = journal
        next.pending = Pending(command: .init(id: commandID, sessionID: id,
                                              expectedRevision: state?.revision ?? 0, action: .resume),
                               title: title, minutes: minutes, expected: state, detail: detail, organization: organization, plan: plan)
        try persist(next)
        if busy { remoteChangePending = true }
        if automaticallyPolls { Task { await synchronize() } }
    }

    func remoteDataChanged() async {
        guard enabled else { return }
        if busy { remoteChangePending = true; return }
        await synchronize()
    }

    func synchronize(forceClock: Bool = false) async {
        guard !storageFailed, enabled, journal.suspended != true, !busy, let transport else { return }
        if let retryNotBefore = cloudRetryNotBeforeUptime, uptime() < retryNotBefore { return }
        let currentGeneration = generation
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
            guard currentGeneration == generation, !Task.isCancelled else { return }
            guard journal.account == nil || journal.account == account else { throw SharedFocusError.accountChanged }
            if journal.account == nil {
                var next = journal; next.account = account; try persist(next)
            }
            if let id = journal.archiveReservation {
                var fence = journal.archiveReservationFence
                if journal.archiveReservationConfirmed != true || fence == nil {
                    // Resolve an ambiguous acquisition with the same CAS identity before releasing it.
                    do {
                        fence = try await transport.reserveArchive(id: id, account: account).fence
                        var next = journal
                        next.archiveReservationFence = fence
                        next.archiveReservationConfirmed = true
                        try persist(next)
                    } catch let error as SharedFocusError where error == .conflict || error == .notApplicable {
                        // Another canonical write won. The old acquisition cannot commit over that change tag.
                        fence = nil
                    }
                }
                guard currentGeneration == generation, !Task.isCancelled else { return }
                if let fence {
                    try await transport.releaseArchive(id: id, fence: fence, account: account)
                }
                guard currentGeneration == generation, !Task.isCancelled else { return }
                var next = journal
                next.archiveReservation = nil
                next.archiveReservationFence = nil
                next.archiveReservationConfirmed = nil
                try persist(next)
            }
            let acknowledgement: SharedFocusCloudStore.Receipt
            if let pending = submitted {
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
            guard currentGeneration == generation, !Task.isCancelled else { return }
            let receipt: SharedFocusCloudStore.Receipt
            if acknowledgement.historical, let completed = acknowledgement.state {
                try materialize(completed)
                confirmed(completed)
                receipt = try await transport.fetch(account: account, resampleClock: forceClock)
            } else {
                receipt = acknowledgement
            }
            guard currentGeneration == generation, !Task.isCancelled else { return }
            // Publish canonical state before the independent historical feed.
            let token = try journal.changeToken.flatMap {
                try NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: $0)
            }
            if let state = receipt.state {
                try materialize(state)
                if !state.terminal, !state.isBreak {
                    let context = ModelContext(self.context.container)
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
            if next.pending?.command.id == submitted?.command.id { next.pending = nil }
            next.state = receipt.state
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
            checkedAt = .now; message = nil; blockingMessage = nil; rejectedCommand = false
            consecutivePollingFailures = 0
            cloudRetryAfter = nil
            cloudRetryNotBeforeUptime = nil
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
            scheduleHistory(account: account, generation: currentGeneration, token: token)
        } catch let error as CKError where error.code == .changeTokenExpired {
            guard currentGeneration == generation else { return }
            consecutivePollingFailures += 1
            recordServerRetryAfter(error.retryAfterSeconds)
            do { var next = journal; next.changeToken = nil; try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune ne peut pas être actualisé. Il reste conservé ; le minuteur local est verrouillé.")
                blockingMessage = message
                return
            }
            message = String(localized: "La lecture iCloud sera reprise sans modifier les données locales.")
            blockingMessage = nil
        } catch let error as SharedFocusError where [.conflict, .staleSession, .staleCommand, .notApplicable].contains(error) {
            guard currentGeneration == generation else { return }
            rejectedCommand = true
            message = String(localized: "La session a changé sur un autre appareil. Actualisez avant de renouveler votre commande.")
            blockingMessage = message
        } catch SharedFocusError.accountChanged {
            guard currentGeneration == generation else { return }
            suspendForAccountChange()
            accountChanged()
            message = String(localized: "Compte iCloud modifié. La session et sa commande sont conservées pour le compte d’origine.")
            blockingMessage = message
        } catch {
            guard currentGeneration == generation else { return }
            consecutivePollingFailures += 1
            recordServerRetryAfter((error as? CKError)?.retryAfterSeconds)
            message = pending
                ? String(localized: "Confirmation iCloud indisponible. La commande reste conservée ; réessayez à la reconnexion.")
                : String(localized: "La lecture iCloud sera reprise sans modifier les données locales.")
            blockingMessage = pending ? message : nil
        }
    }

    private func scheduleHistory(account: String, generation expected: UUID, token initialToken: CKServerChangeToken?) {
        guard historyTask == nil, let transport else { return }
        historyTask = Task { [weak self] in
            guard let self else { return }
            defer { if generation == expected { historyTask = nil } }
            var token = initialToken
            do {
                repeat {
                    let page = try await transport.changes(account: account, since: token)
                    guard generation == expected, !Task.isCancelled else { return }
                    for completed in page.completed { try materialize(completed); confirmed(completed) }
                    token = page.token
                    var updated = journal
                    updated.changeToken = try token.map { try NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true) }
                    try persist(updated)
                    if !page.more { break }
                } while true
            } catch let error as CKError where error.code == .changeTokenExpired {
                guard generation == expected else { return }
                var updated = journal; updated.changeToken = nil
                try? persist(updated)
            } catch { /* Retry at the next poll; canonical acknowledgement remains confirmed. */ }
        }
    }

    private func queueSuccessor(of previous: SharedFocusState, id: UUID, plan: SharedFocusPlan) throws {
        guard enabled, journal.suspended != true, !busy, !pending, state == previous else { return }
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
        if busy { remoteChangePending = true }
        if automaticallyPolls { Task { await synchronize() } }
    }

    /// Explicitly discards only a rejected CAS intent; never a command with an unknown outcome.
    func resolveConflict() async {
        guard !busy, rejectedCommand else { return }
        do {
            var next = journal; next.pending = nil; try persist(next)
            message = nil; blockingMessage = nil; rejectedCommand = false
            await synchronize()
        } catch {
            message = error.localizedDescription
            blockingMessage = message
        }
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
