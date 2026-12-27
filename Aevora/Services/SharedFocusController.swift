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
    private nonisolated static let maximumTrackedFailureCount = 1_000_000

    private nonisolated static func nextFailureCount(after current: Int) -> Int {
        let normalized = max(0, current)
        return normalized >= maximumTrackedFailureCount ? maximumTrackedFailureCount : normalized + 1
    }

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
        var containerIdentifier: String?
        var state: SharedFocusState?
        var pending: Pending?
        var changeToken: Data?
        var archiveReservation: UUID?
        var archiveReservationFence: UUID?
        var archiveReservationConfirmed: Bool?
        var retryFailureCount: Int?
        var retryObservedUptime: TimeInterval?
        var retryDeadlineUptime: TimeInterval?
        var serverRetryObservedUptime: TimeInterval?
        var serverRetryDeadlineUptime: TimeInterval?
        var automaticRetryPaused: Bool?
        var retryFailureMessage: String?
        var historyRetryFailureCount: Int?
        var historyRetryObservedUptime: TimeInterval?
        var historyRetryDeadlineUptime: TimeInterval?
        var historyRetryPaused: Bool?
        var historyFailureMessage: String?
        var commandNeedsReview: Bool?
        var suspensionReason: String?
        var accountAvailabilityFailure: Bool?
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
    private let journalWriter: ((URL, Data) throws -> Void)?
    private var journal: Journal
    private(set) var busy = false
    private(set) var archiveReservationActive = false
    private(set) var message: String?
    private(set) var blockingMessage: String?
    private(set) var checkedAt: Date?
    private var polling: Task<Void, Never>?
    private var consecutivePollingFailures: Int { journal.retryFailureCount ?? 0 }
    private var transientRetryNotBeforeUptime: TimeInterval?
    private var cloudRetryAfter: TimeInterval?
    private var cloudRetryNotBeforeUptime: TimeInterval?
    private var historyRetryNotBeforeUptime: TimeInterval?
    private var historyRetryStoppedInMemory = false
    private(set) var historyFailureMessage: String?
    private let uptime: () -> TimeInterval
    private let retryJitter: () -> Double
    private var generation = UUID()
    private var historyTask: Task<Void, Never>?
    /// Identifies the task currently occupying the history slot. A cancelled task from
    /// an older generation must never clear a handle that belongs to a newer task.
    private var historyTaskToken: UUID?
    private var remoteChangePending = false
    private var storageFailed = false
    private var rejectedCommand = false
    private var presentedState: SharedFocusState?
    private var v3MigrationInProgress = false
    var enabled: Bool { journal.enabled }
    var protectedSessionIDs: Set<UUID> {
        Set([state?.terminal == false ? state?.id : nil, journal.pending?.command.sessionID].compactMap { $0 })
    }
    var available: Bool { transport != nil }
    var canStartFocus: Bool {
        enabled && transport != nil && journal.suspended != true && !storageFailed && !busy && !pending
            && !archiveReservationActive
            && checkedAt != nil && journal.account != nil
            && journal.containerIdentifier == transport?.containerIdentifier
            && state?.terminal != false
    }
    var archiveReservationStatus: String {
        String(localized: "Une opération de l’archive iCloud est en cours. Le démarrage reprendra après sa libération.")
    }
    var hasForegroundScene: Bool { !activeSceneIDs.isEmpty }
    var canResolveConflict: Bool { rejectedCommand }
    var accountOwner: String? { journal.account }
    var requiresOriginalAccountReactivation: Bool {
        journal.enabled && journal.suspended == true && journal.account != nil && transport != nil
    }
    var canVerifyOriginalAccountReactivation: Bool {
        requiresOriginalAccountReactivation
            && journal.containerIdentifier == transport?.containerIdentifier
    }
    var canManuallyRetrySync: Bool {
        journal.suspended != true && !rejectedCommand
            && !(cloudRetryNotBeforeUptime.map { uptime() < $0 } ?? false)
            && (hasPendingCommand || automaticRetryPaused)
    }
    var canManuallyRetryHistory: Bool {
        enabled && journal.suspended != true && historyFailureMessage != nil && historyTask == nil
            && !(cloudRetryNotBeforeUptime.map { uptime() < $0 } ?? false)
            && !(historyRetryNotBeforeUptime.map { uptime() < $0 } ?? false)
    }
    var canManuallyRetry: Bool { canManuallyRetrySync || canManuallyRetryHistory }
    var automaticRetryPaused: Bool { journal.automaticRetryPaused == true }
    var pending: Bool { journal.pending != nil || journal.archiveReservation != nil || v3MigrationInProgress }
    var hasPendingCommand: Bool { journal.pending != nil }
    var state: SharedFocusState? { journal.state }
    var status: String {
        if let message { return message }
        if hasPendingCommand { return String(localized: "Commande en attente de confirmation iCloud") }
        if !available { return String(localized: "iCloud indisponible") }
        if checkedAt != nil { return String(localized: "État confirmé par iCloud") }
        return String(localized: "Vérification de la session commune sur iCloud…")
    }

    init(timer: TimerSessionModel, context: ModelContext, defaults: UserDefaults,
         transport: (any SharedFocusTransporting)? = nil, storageURL: URL = SharedFocusController.journalURL,
         automaticallyPolls: Bool = true, uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         retryJitter: @escaping () -> Double = { Double.random(in: 0...1) },
         accountChanged: @escaping () -> Void = {}, confirmed: @escaping (SharedFocusState) -> Void = { _ in },
         journalWriter: ((URL, Data) throws -> Void)? = nil) {
        self.timer = timer; self.context = context; self.defaults = defaults
        self.storageURL = storageURL; self.automaticallyPolls = automaticallyPolls; self.confirmed = confirmed
        self.journalWriter = journalWriter
        self.uptime = uptime
        self.retryJitter = retryJitter
        self.accountChanged = accountChanged
        let owner = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)) ?? UUID()
        defaults.set(owner.uuidString, forKey: "activeSessionDeviceID.v1")
        let resolvedTransport = transport ?? CloudSyncService.configuredIdentifier.map {
            SharedFocusCloudStore(identifier: $0, ownerID: owner)
        }
        self.transport = resolvedTransport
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
        historyFailureMessage = journal.historyFailureMessage
        if let scope = resolvedTransport?.containerIdentifier {
            let legacyOwner = defaults.string(forKey: "cloudSyncOwner.v1")
            if journal.containerIdentifier == nil {
                // Older journals did not record the container. Their only supported
                // CloudKit container was the app's configured container; pin it now.
                // If a surviving archive owner explicitly names another scope, fail closed.
                if journal.account == nil || legacyOwner == nil
                    || legacyOwner == "\(scope):\(journal.account ?? "")" {
                    journal.containerIdentifier = scope
                    do { try persist(journal) }
                    catch {
                        storageFailed = true
                        message = String(localized: "Le journal de la session commune ne peut pas enregistrer son conteneur iCloud. Il reste conservé et la session est verrouillée.")
                        blockingMessage = message
                    }
                } else {
                    defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
                    journal.suspended = true
                    journal.suspensionReason = String(localized: "Le conteneur iCloud d’origine de cette session ne peut pas être vérifié. Sa commande reste conservée sur cet appareil ; restaurez la configuration iCloud d’origine avant de reprendre.")
                    do { try persist(journal) }
                    catch { storageFailed = true }
                }
            } else if journal.containerIdentifier != scope {
                defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
                journal.suspended = true
                journal.suspensionReason = String(localized: "Le conteneur iCloud a changé. La session et sa commande restent conservées pour le conteneur d’origine ; restaurez cette configuration avant de reprendre.")
                do { try persist(journal) }
                catch { storageFailed = true }
            }
        }
        rejectedCommand = journal.commandNeedsReview == true
        restoreRetryDeadlines()
        if rejectedCommand {
            message = String(localized: "La session a changé sur un autre appareil. Actualisez avant de renouveler votre commande.")
            blockingMessage = message
        } else if automaticRetryPaused {
            message = journal.retryFailureMessage ?? String(localized: "Erreur permanente de synchronisation. Vérifie le compte, les droits ou la configuration avant de relancer ; les données locales et commandes en attente sont conservées.")
            blockingMessage = message
        }
        if transport == nil, let identifier = CloudSyncService.configuredIdentifier,
           let owner = defaults.string(forKey: "cloudSyncOwner.v1"), !owner.hasPrefix(identifier + ":") {
            defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        }
        if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1")
            || (transport == nil && !defaults.bool(forKey: "cloudSyncEnabled.v1")) { journal.suspended = true }
        if journal.suspended == true, let suspensionReason = journal.suspensionReason {
            message = suspensionReason
            blockingMessage = suspensionReason
        }
        if let historyFailureMessage {
            if message == nil { message = historyFailureMessage }
            if blockingMessage == nil { blockingMessage = historyFailureMessage }
        }
        if enabled && journal.suspended != true { beginPolling() }
    }

    private func persist(_ next: Journal, force: Bool = false) throws {
        guard force || next != journal || !FileManager.default.fileExists(atPath: storageURL.path) else { return }
        let url = storageURL
        let data = try JSONEncoder().encode(next)
        if let journalWriter {
            try journalWriter(url, data)
        } else {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
        }
        journal = next
        defaults.set(next.enabled, forKey: Self.authorityKey)
    }

    /// Preserve authority and the durable intent, but stop every old-account response.
    func suspendForAccountChange() {
        suspend(message: String(localized: "Compte iCloud modifié. La session et sa commande sont conservées pour le compte d’origine."),
                clearServerRetryDeadline: true)
    }

    /// An explicit opt-out releases shared authority after the UI confirms an idle
    /// shared state. Keep CloudKit's server retry minimum for a later opt-in.
    func suspendForCloudOptOut() {
        // The UI allows opt-out only after iCloud confirmed that no shared session
        // or command is active. Release shared authority so the local timer remains usable.
        // This is a consent change, not an account change: retain server retryAfter,
        // but do not require original-account recovery on the next launch.
        setEnabled(false)
    }

    private func suspend(message: String, clearServerRetryDeadline: Bool) {
        generation = UUID()
        historyTask?.cancel(); historyTask = nil
        historyTaskToken = nil
        polling?.cancel(); polling = nil
        remoteChangePending = false
        checkedAt = nil
        defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        self.message = message
        blockingMessage = message
        var next = journal
        next.suspended = true
        next.suspensionReason = message
        next.commandNeedsReview = false
        clearLocalRetryFields(in: &next)
        if clearServerRetryDeadline {
            next.serverRetryObservedUptime = nil
            next.serverRetryDeadlineUptime = nil
            cloudRetryAfter = nil
            cloudRetryNotBeforeUptime = nil
        }
        do { try persist(next) }
        catch { journal.suspended = true; storageFailed = true }
    }

    /// Explicitly resume only after the transport confirms that the original account is active.
    /// A different account never receives the retained command.
    func resumeOnOriginalAccount() async {
        guard requiresOriginalAccountReactivation, !busy, !storageFailed,
              let transport, let originalAccount = journal.account else { return }
        guard journal.containerIdentifier == transport.containerIdentifier else {
            setSuspensionMessage(String(localized: "Le conteneur iCloud de cette session est différent ou inconnu. Sa commande reste conservée ; restaurez la configuration iCloud d’origine avant de reprendre."))
            return
        }
        let expectedGeneration = generation
        busy = true
        do {
            let currentAccount = try await transport.account()
            guard expectedGeneration == generation, !Task.isCancelled else { busy = false; return }
            guard currentAccount == originalAccount else {
                setSuspensionMessage(String(localized: "Reconnecte le compte iCloud d’origine pour reprendre la session. La commande reste conservée sur cet appareil."))
                busy = false
                return
            }
            defaults.removeObject(forKey: "unifiedCloudReactivationRequired.v1")
            var next = journal
            next.suspended = false
            next.suspensionReason = nil
            clearLocalRetryFields(in: &next)
            try persist(next)
            message = nil
            blockingMessage = nil
            busy = false
            await synchronize()
        } catch {
            guard expectedGeneration == generation else { busy = false; return }
            if Task.isCancelled && (error is CancellationError || (error as? CKError)?.code == .operationCancelled) {
                busy = false
                return
            }
            setSuspensionMessage(String(localized: "Le compte iCloud d’origine n’est pas accessible. Reconnecte-le pour reprendre ; la session et la commande restent conservées."))
            busy = false
        }
    }

    /// A CloudKit account-availability notification may signal recovery of the same identity.
    /// This resumes existing consent only when the stored owner matches the verified owner.
    func resumeAfterVerifiedAccountAvailability(account: String) async {
        guard enabled, journal.suspended != true, journal.account == account,
              !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"), !storageFailed else { return }
        let shouldRestart = journal.accountAvailabilityFailure == true
        if shouldRestart {
            var next = journal
            clearLocalRetryFields(in: &next)
            next.accountAvailabilityFailure = false
            do { try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune ne peut pas être enregistré. La commande reste conservée ; vérifie le stockage avant de reprendre.")
                blockingMessage = message
                return
            }
            message = nil
            blockingMessage = nil
        }
        await synchronize(automatic: true)
    }

    private func setSuspensionMessage(_ value: String) {
        var next = journal
        next.suspended = true
        next.suspensionReason = value
        do { try persist(next) }
        catch { storageFailed = true }
        message = value
        blockingMessage = value
    }

    func activateUnifiedIfIdle() {
        guard !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"),
              journal.containerIdentifier == transport?.containerIdentifier,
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
        guard !value || !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"),
              !value || journal.containerIdentifier == transport?.containerIdentifier else { return }
        do {
            var next = journal; next.enabled = value
            if value {
                guard !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") else { return }
                if next.suspended == true {
                    next.account = nil; next.state = nil; next.changeToken = nil
                }
                next.unifiedConsentVersion = 1; next.suspended = false; next.suspensionReason = nil
                next.accountAvailabilityFailure = false
                clearLocalRetryFields(in: &next)
                next.commandNeedsReview = false
            } else {
                clearLocalRetryFields(in: &next)
            }
            generation = UUID()
            historyTask?.cancel()
            historyTask = nil
            historyTaskToken = nil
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
              !automaticRetryPaused,
              !storageFailed, !activeSceneIDs.isEmpty else { return }
        polling = Task { [weak self] in
            var shouldSynchronize = immediately
            while !Task.isCancelled {
                guard let self, self.enabled else { return }
                if shouldSynchronize { await self.synchronize(automatic: true) }
                if self.automaticRetryPaused || self.rejectedCommand {
                    self.polling = nil
                    return
                }
                let base = Self.automaticPollingIntervalSeconds(
                    hasPendingCommand: self.journal.pending != nil || self.journal.archiveReservation != nil,
                    hasActiveSession: self.journal.state?.terminal == false,
                    hasArchiveReservation: self.archiveReservationActive,
                    hasVisibleFocus: !self.visibleFocusSceneIDs.isEmpty,
                    rejectedCommand: self.rejectedCommand,
                    consecutiveFailures: self.consecutivePollingFailures,
                    retryAfter: nil
                )
                let jitterValue = self.retryJitter()
                let jitter = jitterValue.isFinite ? min(max(jitterValue, 0), 1) : 0.5
                let localBackoff = base * (0.9 + jitter * 0.2)
                let delay = Self.automaticRetryWakeDelay(
                    localBackoff: localBackoff,
                    transientDeadline: self.transientRetryNotBeforeUptime,
                    serverDeadline: self.cloudRetryNotBeforeUptime,
                    historyDeadline: self.historyRetryNotBeforeUptime,
                    now: self.uptime()
                )
                do { try await Task.sleep(for: .milliseconds(Int(delay * 1_000))) } catch { return }
                shouldSynchronize = true
            }
        }
    }

    static func automaticPollingIntervalSeconds(hasPendingCommand: Bool, hasActiveSession: Bool,
                                                hasArchiveReservation: Bool = false,
                                                hasVisibleFocus: Bool = false,
                                                rejectedCommand: Bool, consecutiveFailures: Int,
                                                retryAfter: TimeInterval?) -> TimeInterval {
        if let retryAfter, retryAfter.isFinite, retryAfter > 0 {
            return max(1, retryAfter)
        }
        if rejectedCommand { return 60 }
        let base: TimeInterval = hasPendingCommand || hasArchiveReservation
            ? 2 : (hasVisibleFocus ? 5 : (hasActiveSession ? 15 : 60))
        guard consecutiveFailures > 0 else { return base }
        let multiplier = pow(2, Double(min(max(consecutiveFailures, 0), 7)))
        return min(300, base * multiplier)
    }

    static func automaticRetryWakeDelay(localBackoff: TimeInterval,
                                        transientDeadline: TimeInterval?,
                                        serverDeadline: TimeInterval?,
                                        historyDeadline: TimeInterval? = nil,
                                        now: TimeInterval) -> TimeInterval {
        let maximumSleep: TimeInterval = 300
        let deadlines = [transientDeadline, serverDeadline, historyDeadline].compactMap { value -> TimeInterval? in
            guard let value, value.isFinite else { return nil }
            return value
        }
        let remaining = (deadlines.max() ?? now) - now
        if remaining > 0 { return min(maximumSleep, remaining) }
        guard localBackoff.isFinite else { return maximumSleep }
        return min(maximumSleep, max(1, localBackoff))
    }

    private func recordServerRetryAfter(_ retryAfter: TimeInterval?) {
        guard let retryAfter, retryAfter.isFinite, retryAfter > 0 else {
            cloudRetryAfter = nil
            cloudRetryNotBeforeUptime = nil
            var next = journal
            next.serverRetryObservedUptime = nil
            next.serverRetryDeadlineUptime = nil
            do { try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
                blockingMessage = message
            }
            return
        }
        cloudRetryAfter = retryAfter
        let observed = uptime()
        let deadline = observed + retryAfter
        cloudRetryNotBeforeUptime = deadline
        var next = journal
        next.serverRetryObservedUptime = observed
        next.serverRetryDeadlineUptime = deadline
        do { try persist(next) }
        catch {
            storageFailed = true
            message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
            blockingMessage = message
        }
    }

    private func restoreRetryDeadlines() {
        let now = uptime()
        var next = journal
        let legacyThrottledHistoryRetry = next.historyRetryPaused == true
            && next.historyRetryObservedUptime != nil
            && next.historyRetryDeadlineUptime != nil
        if let observed = next.retryObservedUptime, let deadline = next.retryDeadlineUptime,
           now < observed, deadline > observed {
            next.retryObservedUptime = now
            next.retryDeadlineUptime = now + (deadline - observed)
        }
        if let observed = next.serverRetryObservedUptime, let deadline = next.serverRetryDeadlineUptime,
           now < observed, deadline > observed {
            next.serverRetryObservedUptime = now
            next.serverRetryDeadlineUptime = now + (deadline - observed)
        }
        if let observed = next.historyRetryObservedUptime, let deadline = next.historyRetryDeadlineUptime,
           now < observed, deadline > observed {
            next.historyRetryObservedUptime = now
            next.historyRetryDeadlineUptime = now + (deadline - observed)
        }
        if let observed = next.retryObservedUptime, let deadline = next.retryDeadlineUptime,
           observed.isFinite, deadline.isFinite, deadline > now {
            transientRetryNotBeforeUptime = deadline
        } else {
            transientRetryNotBeforeUptime = nil
            if next.retryDeadlineUptime != nil { next.retryObservedUptime = nil; next.retryDeadlineUptime = nil }
        }
        if let observed = next.serverRetryObservedUptime, let deadline = next.serverRetryDeadlineUptime,
           observed.isFinite, deadline.isFinite, deadline > now {
            cloudRetryNotBeforeUptime = deadline
            cloudRetryAfter = deadline - now
        } else {
            cloudRetryNotBeforeUptime = nil
            cloudRetryAfter = nil
            next.serverRetryObservedUptime = nil
            next.serverRetryDeadlineUptime = nil
        }
        if let observed = next.historyRetryObservedUptime, let deadline = next.historyRetryDeadlineUptime,
           observed.isFinite, deadline.isFinite, deadline > now {
            historyRetryNotBeforeUptime = deadline
        } else {
            historyRetryNotBeforeUptime = nil
            next.historyRetryObservedUptime = nil
            next.historyRetryDeadlineUptime = nil
        }
        // Older builds paused history retries after eight transient failures
        // only when CloudKit supplied a server retry deadline. Permanent history
        // failures never persisted such a deadline, so this legacy case can be
        // resumed safely without clearing actionable permanent-error pauses.
        if legacyThrottledHistoryRetry {
            next.historyRetryPaused = false
        }
        if next != journal {
            do { try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
                blockingMessage = message
            }
        }
    }

    private func clearRetryFields(in journal: inout Journal) {
        clearLocalRetryFields(in: &journal)
        journal.accountAvailabilityFailure = false
        journal.serverRetryObservedUptime = nil
        journal.serverRetryDeadlineUptime = nil
        cloudRetryAfter = nil
        cloudRetryNotBeforeUptime = nil
    }

    private func clearHistoryRetryFields(in journal: inout Journal) {
        journal.historyRetryFailureCount = nil
        journal.historyRetryObservedUptime = nil
        journal.historyRetryDeadlineUptime = nil
        journal.historyRetryPaused = nil
        journal.historyFailureMessage = nil
        historyRetryNotBeforeUptime = nil
        historyRetryStoppedInMemory = false
    }

    private func clearVisibleHistoryFailure(_ previousMessage: String?) {
        historyFailureMessage = nil
        if message == previousMessage { message = nil }
        if blockingMessage == previousMessage { blockingMessage = nil }
    }

    private func recordHistoryFailure(_ error: Error, permanent: Bool? = nil, message override: String? = nil) {
        let isPermanent = permanent ?? Self.isPermanent(error)
        var next = journal
        let failureCount = Self.nextFailureCount(after: next.historyRetryFailureCount ?? 0)
        next.historyRetryFailureCount = failureCount
        let retryAfter = (error as? CKError).flatMap(CloudKitErrorRetryClassifier.retryAfterSeconds(in:))

        let failureMessage: String
        if let override {
            next.historyRetryPaused = true
            next.historyRetryObservedUptime = nil
            next.historyRetryDeadlineUptime = nil
            historyRetryNotBeforeUptime = nil
            failureMessage = override
        } else if isPermanent {
            next.historyRetryPaused = true
            next.historyRetryObservedUptime = nil
            next.historyRetryDeadlineUptime = nil
            historyRetryNotBeforeUptime = nil
            failureMessage = String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez.")
        } else {
            next.historyRetryPaused = false
            let observed = uptime()
            let exponent = min(max(failureCount - 1, 0), 6)
            let nominalDelay = min(300, 5 * pow(2, Double(exponent)))
            let jitterValue = retryJitter()
            let jitter = jitterValue.isFinite ? min(max(jitterValue, 0), 1) : 0.5
            let delay = max(nominalDelay * (0.9 + jitter * 0.2), retryAfter ?? 0)
            let deadline = observed + delay
            next.historyRetryObservedUptime = observed
            next.historyRetryDeadlineUptime = deadline
            historyRetryNotBeforeUptime = deadline
            failureMessage = String(localized: "Lecture de l’historique iCloud temporairement indisponible. Aucune session n’a été ignorée ; une nouvelle tentative automatique est prévue.")
        }
        next.historyFailureMessage = failureMessage
        let previousMessage = historyFailureMessage
        do {
            try persist(next, force: true)
            historyRetryStoppedInMemory = false
            historyFailureMessage = failureMessage
        } catch {
            // A history-feed bookkeeping failure must not take ownership of or stop
            // the local timer. Stop automatic cursor work in this process and explain
            // that the persisted cursor remains untouched.
            historyRetryStoppedInMemory = true
            historyFailureMessage = String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez.")
        }
        if blockingMessage == nil || blockingMessage == previousMessage { blockingMessage = historyFailureMessage }
        if message == nil || message == previousMessage { message = historyFailureMessage }
    }

    func retryHistory() async {
        guard canManuallyRetryHistory, !busy, journal.account != nil, transport != nil else { return }
        let previousMessage = historyFailureMessage
        var next = journal
        clearHistoryRetryFields(in: &next)
        do {
            try persist(next, force: true)
            clearVisibleHistoryFailure(previousMessage)
            await synchronize()
        } catch {
            recordHistoryFailure(error, permanent: true,
                message: String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez."))
        }
    }

    private func clearLocalRetryFields(in journal: inout Journal) {
        journal.retryFailureCount = 0
        journal.retryObservedUptime = nil
        journal.retryDeadlineUptime = nil
        journal.automaticRetryPaused = false
        journal.retryFailureMessage = nil
        journal.accountAvailabilityFailure = false
        transientRetryNotBeforeUptime = nil
        rejectedCommand = false
    }

    private func recordTransientFailure(_ error: Error, retryAfter: TimeInterval? = nil) {
        if Self.isPermanent(error) {
            var next = journal
            clearRetryFields(in: &next)
            next.automaticRetryPaused = true
            next.accountAvailabilityFailure = Self.isAccountAvailabilityFailure(error)
            let diagnostic: String
            if let cloud = error as? CKError, cloud.code == .quotaExceeded {
                diagnostic = CloudTransportError.quotaExceeded.localizedDescription
            } else if let cloud = error as? CKError, cloud.code == .notAuthenticated {
                diagnostic = CloudTransportError.notAuthenticated.localizedDescription
            } else {
                diagnostic = error.localizedDescription
            }
            next.retryFailureMessage = String(localized: "Erreur permanente de synchronisation. Vérifie le compte, les droits ou la configuration avant de relancer ; les données locales et commandes en attente sont conservées.")
                + " " + diagnostic
            do { try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
                blockingMessage = message
                return
            }
            message = next.retryFailureMessage
            blockingMessage = message
            return
        }

        let failures = Self.nextFailureCount(after: consecutivePollingFailures)
        let observed = uptime()
        let base: TimeInterval = journal.pending != nil || journal.archiveReservation != nil || archiveReservationActive
            ? 2 : (journal.state?.terminal == false ? 15 : 60)
        let nominal = min(300, base * pow(2, Double(min(max(failures - 1, 0), 7))))
        let jitterValue = retryJitter()
        let jitter = jitterValue.isFinite ? min(max(jitterValue, 0), 1) : 0.5
        let delay = min(300, nominal * (0.9 + jitter * 0.2))
        var next = journal
        next.retryFailureCount = failures
        next.retryFailureMessage = error.localizedDescription
        next.automaticRetryPaused = false
        let deadline = observed + delay
        next.retryObservedUptime = observed
        next.retryDeadlineUptime = deadline
        transientRetryNotBeforeUptime = deadline
        next.accountAvailabilityFailure = false
        if let retryAfter, retryAfter.isFinite, retryAfter > 0 {
            next.serverRetryObservedUptime = observed
            next.serverRetryDeadlineUptime = observed + retryAfter
            cloudRetryAfter = retryAfter
            cloudRetryNotBeforeUptime = observed + retryAfter
        }
        do { try persist(next) }
        catch {
            storageFailed = true
            message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
            blockingMessage = message
            return
        }
        message = journal.pending != nil
            ? String(localized: "Confirmation iCloud indisponible. La commande reste conservée ; réessayez à la reconnexion.")
            : String(localized: "La lecture iCloud sera reprise sans modifier les données locales.")
        blockingMessage = journal.pending == nil ? nil : message
    }

    private nonisolated static func isPermanent(_ error: Error) -> Bool {
        if error is CancellationError { return false }
        if let transport = error as? CloudTransportError {
            switch transport {
            case .notAuthenticated, .accountRestricted, .accountChanged, .quotaExceeded,
                 .archiveV3MigrationRequiresReview, .updateRequired, .invalidArchive:
                return true
            case .rateLimited, .networkUnavailable, .serverRecordChanged:
                return false
            }
        }
        if let shared = error as? SharedFocusError {
            switch shared {
            case .invalid: return true
            case .accountChanged, .conflict, .staleSession, .staleCommand, .notApplicable: return true
            case .unavailable, .uncertainClock: return false
            }
        }
        guard let cloud = error as? CKError else { return true }
        return !CloudKitErrorRetryClassifier.isRetryable(cloud)
    }

    private nonisolated static func isAccountAvailabilityFailure(_ error: Error) -> Bool {
        if let transport = error as? CloudTransportError {
            return transport == .notAuthenticated || transport == .accountRestricted
        }
        guard let cloud = error as? CKError else { return false }
        return cloud.code == .notAuthenticated || cloud.code == .managedAccountRestricted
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
        guard enabled, journal.suspended != true, !pending, !archiveReservationActive,
              let state, !state.terminal || action.isRecommendation else {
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
        guard enabled, journal.suspended != true, !pending, !archiveReservationActive,
              let state, !state.terminal, !state.isBreak,
              state.id == detail.id, state.revision == expectedRevision else { throw SharedFocusError.conflict }
        var next = journal
        next.pending = Pending(command: .init(id: UUID(), sessionID: state.id,
            expectedRevision: expectedRevision, action: .updateDetail, detail: detail))
        try persist(next)
        if busy { remoteChangePending = true }
        if automaticallyPolls { Task { await synchronize() } }
    }

    func start(id: UUID, title: String, minutes: Int, detail: WorkspaceArchive.Detail?, organization: SessionOrganizationSnapshot?, plan: SharedFocusPlan? = nil, commandID: UUID) throws {
        guard enabled, journal.suspended != true, !pending, !archiveReservationActive,
              checkedAt != nil, state?.terminal != false,
              journal.account != nil else { throw SharedFocusError.unavailable }
        var next = journal
        next.pending = Pending(command: .init(id: commandID, sessionID: id,
                                              expectedRevision: state?.revision ?? 0, action: .resume),
                               title: title, minutes: minutes, expected: state, detail: detail, organization: organization, plan: plan)
        try persist(next)
        if busy { remoteChangePending = true }
        if automaticallyPolls { Task { await synchronize() } }
    }

    /// Locks this installation while a reviewed V2-to-V3 cutover is running.
    /// The adapter then atomically pins the V2 state and Calendar claim fence.
    func beginV3Migration() -> Bool {
        guard transport is SharedFocusV3TransportAdapter, enabled,
              !storageFailed, !busy, !pending, checkedAt != nil,
              journal.suspended != true else { return false }
        v3MigrationInProgress = true
        message = String(localized: "Migration iCloud en cours. Les commandes restent temporairement suspendues.")
        return true
    }

    func endV3Migration(message: String? = nil) {
        guard v3MigrationInProgress else { return }
        v3MigrationInProgress = false
        self.message = message
        blockingMessage = message
        if automaticallyPolls { Task { await synchronize() } }
    }

    func remoteDataChanged() async {
        guard enabled, !v3MigrationInProgress else { return }
        if busy { remoteChangePending = true; return }
        await synchronize(automatic: true)
    }

    func synchronize(forceClock: Bool = false) async {
        await synchronize(forceClock: forceClock, automatic: false)
    }

    private func synchronize(forceClock: Bool = false, automatic: Bool) async {
        guard !storageFailed, enabled, journal.suspended != true, !busy,
              !v3MigrationInProgress, let transport else { return }
        if let retryNotBefore = cloudRetryNotBeforeUptime {
            if uptime() < retryNotBefore { return }
            recordServerRetryAfter(nil)
        }
        if automatic {
            guard !automaticRetryPaused, !rejectedCommand else { return }
            if let transientRetryNotBeforeUptime, uptime() < transientRetryNotBeforeUptime { return }
        } else {
            var next = journal
            next.retryFailureCount = 0
            next.retryObservedUptime = nil
            next.retryDeadlineUptime = nil
            next.automaticRetryPaused = false
            next.retryFailureMessage = nil
            do { try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune est illisible. Il reste conservé ; le minuteur local est verrouillé.")
                blockingMessage = message
                return
            }
            transientRetryNotBeforeUptime = nil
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
        do {
            let submitted = journal.pending
            let account = try await transport.account()
            guard currentGeneration == generation, !Task.isCancelled else { return }
            guard journal.account == nil || journal.account == account else { throw SharedFocusError.accountChanged }
            if journal.account == nil {
                var next = journal
                next.account = account
                next.containerIdentifier = transport.containerIdentifier
                try persist(next)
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
            clearRetryFields(in: &next)
            next.commandNeedsReview = false
            try persist(next)
            archiveReservationActive = receipt.archiveReservationActive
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
            checkedAt = .now
            message = historyFailureMessage
            blockingMessage = historyFailureMessage
            rejectedCommand = false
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
        } catch let expiredError as CKError where expiredError.code == .changeTokenExpired {
            guard currentGeneration == generation else { return }
            do { var next = journal; next.changeToken = nil; try persist(next, force: true) }
            catch {
                recordHistoryFailure(error, permanent: true,
                    message: String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez."))
                recordTransientFailure(expiredError, retryAfter: CloudKitErrorRetryClassifier.retryAfterSeconds(in: expiredError))
                return
            }
            recordTransientFailure(expiredError, retryAfter: CloudKitErrorRetryClassifier.retryAfterSeconds(in: expiredError))
        } catch let error as SharedFocusError where [.conflict, .staleSession, .staleCommand, .notApplicable].contains(error) {
            guard currentGeneration == generation else { return }
            rejectedCommand = true
            var next = journal
            next.commandNeedsReview = true
            next.automaticRetryPaused = false
            next.retryFailureCount = 0
            next.retryObservedUptime = nil
            next.retryDeadlineUptime = nil
            next.serverRetryObservedUptime = nil
            next.serverRetryDeadlineUptime = nil
            do { try persist(next) }
            catch {
                storageFailed = true
                message = String(localized: "Le journal de la session commune ne peut pas être enregistré. La commande reste conservée ; vérifie le stockage avant de reprendre.")
                blockingMessage = message
                return
            }
            cloudRetryAfter = nil
            cloudRetryNotBeforeUptime = nil
            transientRetryNotBeforeUptime = nil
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
            if Task.isCancelled && (error is CancellationError || (error as? CKError)?.code == .operationCancelled) {
                return
            }
            recordTransientFailure(error, retryAfter: (error as? CKError).flatMap(CloudKitErrorRetryClassifier.retryAfterSeconds(in:)))
        }
    }

    private func scheduleHistory(account: String, generation expected: UUID, token initialToken: CKServerChangeToken?) {
        guard historyTask == nil, let transport, !historyRetryStoppedInMemory,
              journal.historyRetryPaused != true,
              !(historyRetryNotBeforeUptime.map { uptime() < $0 } ?? false) else { return }
        let taskToken = UUID()
        historyTaskToken = taskToken
        historyTask = Task { [weak self] in
            guard let self else { return }
            defer {
                if historyTaskToken == taskToken {
                    historyTask = nil
                    historyTaskToken = nil
                }
            }
            var token = initialToken
            var didResetExpiredToken = false
            do {
                while true {
                    let page: (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool)
                    do {
                        page = try await transport.changes(account: account, since: token)
                    } catch let error as CKError where error.code == .changeTokenExpired {
                        guard generation == expected, !Task.isCancelled else { return }
                        guard !didResetExpiredToken else {
                            recordHistoryFailure(error, permanent: true,
                                message: String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez."))
                            return
                        }
                        var updated = journal
                        updated.changeToken = nil
                        do { try persist(updated, force: true) }
                        catch {
                            recordHistoryFailure(error, permanent: true,
                                message: String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez."))
                            return
                        }
                        token = nil
                        didResetExpiredToken = true
                        continue
                    }
                    guard generation == expected, !Task.isCancelled else { return }
                    for completed in page.completed { try materialize(completed); confirmed(completed) }
                    token = page.token
                    var updated = journal
                    updated.changeToken = try token.map { try NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true) }
                    try persist(updated)
                    if !page.more { break }
                }
                guard generation == expected, !Task.isCancelled else { return }
                let previousMessage = historyFailureMessage
                var updated = journal
                clearHistoryRetryFields(in: &updated)
                do {
                    try persist(updated)
                    clearVisibleHistoryFailure(previousMessage)
                } catch {
                    recordHistoryFailure(error, permanent: true,
                        message: String(localized: "Historique iCloud indisponible : le curseur est conservé et le minuteur local continue. Corrigez le problème, puis réessayez."))
                }
            } catch {
                guard generation == expected, !Task.isCancelled else { return }
                recordHistoryFailure(error)
            }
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
            var next = journal; next.pending = nil; next.commandNeedsReview = false; try persist(next)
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
