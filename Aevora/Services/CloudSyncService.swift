import Foundation
import CloudKit
import Observation
import SwiftData

nonisolated enum CloudTransportError: LocalizedError, Equatable, Sendable {
    case notAuthenticated
    case accountRestricted
    case accountChanged
    case quotaExceeded
    case rateLimited(retryAfterSeconds: TimeInterval?)
    case networkUnavailable
    case serverRecordChanged
    case invalidArchive(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            String(localized: "Connecte un compte iCloud dans les réglages système.")
        case .accountRestricted:
            String(localized: "L’accès à iCloud est restreint sur cet appareil ou par ce compte. Vérifie les restrictions ; les données locales restent conservées.")
        case .accountChanged:
            String(localized: "Le compte iCloud a changé. La synchronisation est suspendue jusqu’à une réactivation explicite.")
        case .quotaExceeded:
            String(localized: "Espace iCloud saturé. Libère de l’espace dans les réglages iCloud puis réessaie.")
        case .rateLimited:
            String(localized: "iCloud est temporairement occupé. Réessai automatique différé.")
        case .networkUnavailable:
            String(localized: "Connexion réseau indisponible. Les données restent locales.")
        case .serverRecordChanged:
            String(localized: "Un autre appareil vient de modifier l’archive iCloud.")
        case .invalidArchive(let reason):
            reason
        }
    }
}

nonisolated enum CloudKitAccountAvailability {
    static func failure(for status: CKAccountStatus) -> CloudTransportError? {
        switch status {
        case .available:
            nil
        case .noAccount:
            .notAuthenticated
        case .restricted:
            .accountRestricted
        case .couldNotDetermine, .temporarilyUnavailable:
            .rateLimited(retryAfterSeconds: nil)
        @unknown default:
            .rateLimited(retryAfterSeconds: nil)
        }
    }
}

nonisolated enum CloudKitErrorRetryClassifier {
    static func itemErrors(in error: CKError) -> [CKError] {
        guard error.code == .partialFailure else { return [] }
        return (error.partialErrorsByItemID?.values.compactMap { $0 as? CKError } ?? [])
            .filter { $0.code != .batchRequestFailed }
    }

    static func isRetryable(_ error: CKError) -> Bool {
        if error.code == .partialFailure {
            let causes = itemErrors(in: error)
            return !causes.isEmpty && causes.allSatisfy(isRetryable)
        }
        return switch error.code {
        case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited,
             .zoneBusy, .serverRecordChanged, .changeTokenExpired, .accountTemporarilyUnavailable,
             .serverResponseLost, .operationCancelled:
            true
        default:
            false
        }
    }

    static func retryAfterSeconds(in error: CKError) -> TimeInterval? {
        let nested = itemErrors(in: error).compactMap(retryAfterSeconds(in:))
        let candidates = ([error.retryAfterSeconds] + nested).compactMap { value -> TimeInterval? in
            guard let value, value.isFinite, value > 0 else { return nil }
            return value
        }
        return candidates.max()
    }
}

nonisolated enum CloudSyncRetryPolicy {
    static let maximumAutomaticFailures = 8

    static func transientBackoffSeconds(failureCount: Int, jitterValue: Double) -> TimeInterval {
        let exponent = min(max(failureCount - 1, 0), 4)
        let nominal = min(600.0, 60.0 * pow(2.0, Double(exponent)))
        let unit = jitterValue.isFinite ? min(max(jitterValue, 0), 1) : 0.5
        return min(600.0, nominal * (0.8 + unit * 0.4))
    }
}

nonisolated protocol CloudArchiveTransporting: Sendable {
    func owner() async throws -> String
    func prepareForSync(owner: String) async throws
    func fetch(reusing cachedArchive: LocalBackup?, recordChangeTag: String?) async throws -> CloudArchiveFetch
    func upload(_ archive: LocalBackup) async throws -> String?
}

nonisolated extension CloudArchiveTransporting {
    func prepareForSync(owner: String) async throws {}
}

nonisolated struct CloudArchiveFetch: Sendable {
    let archive: LocalBackup?
    let recordChangeTag: String?
}

actor CloudArchiveTransport: CloudArchiveTransporting {
    private let container: CKContainer
    private var record: CKRecord?
    private let recordID = CKRecord.ID(recordName: "pomodoro.organization.v1")
    private var subscribedAccount: String?
    private var recordAccount: String?
    private var nextSubscriptionAttempt = Date.distantPast
    private var cachedArchive: LocalBackup?

    init(identifier: String) { container = CKContainer(identifier: identifier) }

    func owner() async throws -> String {
        let status = try await container.accountStatus()
        if let failure = CloudKitAccountAvailability.failure(for: status) { throw failure }
        do {
            let account = try await container.userRecordID().recordName
            if recordAccount != account {
                record = nil
                cachedArchive = nil
            }
            recordAccount = account
            return account
        } catch let error as CKError {
            throw Self.mapCKError(error)
        }
    }

    func prepareForSync(owner expectedOwner: String) async throws {
        guard try await owner() == expectedOwner else { throw CloudTransportError.accountChanged }
        if subscribedAccount != expectedOwner, Date.now >= nextSubscriptionAttempt {
            nextSubscriptionAttempt = .now.addingTimeInterval(300)
            do {
                let subscription = CKQuerySubscription(recordType: "PomodoroArchive", predicate: NSPredicate(value: true),
                    subscriptionID: CloudChangeChannel.archive.rawValue,
                    options: [.firesOnRecordCreation, .firesOnRecordUpdate, .firesOnRecordDeletion])
                let info = CKSubscription.NotificationInfo()
                info.shouldSendContentAvailable = true
                subscription.notificationInfo = info
                _ = try await container.privateCloudDatabase.save(subscription)
                guard try await owner() == expectedOwner else { throw CloudTransportError.accountChanged }
                subscribedAccount = expectedOwner
            } catch let error as CloudTransportError {
                throw error
            } catch {
                // Polling remains available when notification registration fails.
            }
        }
    }

    private func ensureCurrentAccount() async throws {
        guard let expectedOwner = recordAccount else { throw CloudTransportError.accountChanged }
        let status = try await container.accountStatus()
        if let failure = CloudKitAccountAvailability.failure(for: status) { throw failure }
        do {
            let currentOwner = try await container.userRecordID().recordName
            guard currentOwner == expectedOwner else {
                record = nil
                cachedArchive = nil
                throw CloudTransportError.accountChanged
            }
        } catch let error as CKError {
            throw Self.mapCKError(error)
        }
    }

    func fetch(reusing cachedArchive: LocalBackup?, recordChangeTag cachedChangeTag: String?) async throws -> CloudArchiveFetch {
        do {
            try await ensureCurrentAccount()
            let metadata = try await fetchMetadata()
            try await ensureCurrentAccount()
            guard let metadata else {
                record = nil
                self.cachedArchive = nil
                return CloudArchiveFetch(archive: nil, recordChangeTag: nil)
            }
            let changeTag = metadata.recordChangeTag
            if let changeTag, changeTag == cachedChangeTag, let cachedArchive {
                record = metadata
                self.cachedArchive = cachedArchive
                return CloudArchiveFetch(archive: cachedArchive, recordChangeTag: changeTag)
            }
            if let changeTag, changeTag == record?.recordChangeTag, let cachedArchive = self.cachedArchive {
                record = metadata
                return CloudArchiveFetch(archive: cachedArchive, recordChangeTag: changeTag)
            }
            try await ensureCurrentAccount()
            let value = try await container.privateCloudDatabase.record(for: metadata.recordID)
            try await ensureCurrentAccount()
            guard let asset = value["archive"] as? CKAsset, let url = asset.fileURL else {
                throw CloudTransportError.invalidArchive(String(localized: "Archive iCloud incomplète."))
            }
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= 20_000_000 else {
                throw CloudTransportError.invalidArchive(String(localized: "Archive iCloud trop volumineuse."))
            }
            let archive = try LocalBackup.decode(Data(contentsOf: url))
            record = value
            self.cachedArchive = archive
            return CloudArchiveFetch(archive: archive, recordChangeTag: value.recordChangeTag)
        } catch let error as CKError where error.code == .unknownItem {
            try await ensureCurrentAccount()
            record = nil
            self.cachedArchive = nil
            return CloudArchiveFetch(archive: nil, recordChangeTag: nil)
        } catch let error as CKError {
            throw Self.mapCKError(error)
        }
    }

    /// Fetch only CloudKit system fields on the unchanged path; the archive CKAsset is
    /// downloaded and decoded only when the server change tag differs from our cache.
    private func fetchMetadata() async throws -> CKRecord? {
        try await withCheckedThrowingContinuation { continuation in
            container.privateCloudDatabase.fetch(withRecordIDs: [recordID], desiredKeys: []) { result in
                switch result {
                case .failure(let error):
                    continuation.resume(throwing: error)
                case .success(let records):
                    guard let fetched = records[self.recordID] else {
                        continuation.resume(throwing: CloudTransportError.invalidArchive("Réponse de métadonnées iCloud incomplète."))
                        return
                    }
                    switch fetched {
                    case .success(let record): continuation.resume(returning: record)
                    case .failure(let error): continuation.resume(throwing: error)
                    }
                }
            }
        }
    }

    func upload(_ archive: LocalBackup) async throws -> String? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        try archive.encodedCloudArchive().write(to: url, options: .atomic)
        defer { try? FileManager.default.removeItem(at: url) }
        let value = record ?? CKRecord(recordType: "PomodoroArchive", recordID: recordID)
        value["archive"] = CKAsset(fileURL: url)
        value["formatVersion"] = archive.formatVersion as CKRecordValue
        // A legacy or concurrent writer can win before the cutover. Retry against its new revision.
        do {
            try await ensureCurrentAccount()
            let result = try await container.privateCloudDatabase.modifyRecords(
                saving: [value], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
            guard let saved = result.saveResults[value.recordID] else {
                throw CloudTransportError.serverRecordChanged
            }
            record = try saved.get()
            try await ensureCurrentAccount()
            cachedArchive = archive
            return record?.recordChangeTag
        } catch let error as CKError {
            record = nil
            cachedArchive = nil
            throw Self.mapCKError(error)
        }
    }

    static func mapCKError(_ error: CKError) -> Error {
        if error.code == .partialFailure {
            let itemErrors = CloudKitErrorRetryClassifier.itemErrors(in: error)
            if let permanent = itemErrors.first(where: { !CloudKitErrorRetryClassifier.isRetryable($0) }) {
                return mapCKError(permanent)
            }
            if !itemErrors.isEmpty {
                if itemErrors.contains(where: { $0.code == .serverRecordChanged }) {
                    return CloudTransportError.serverRecordChanged
                }
                if itemErrors.contains(where: {
                    [.accountTemporarilyUnavailable, .requestRateLimited, .zoneBusy, .serviceUnavailable].contains($0.code)
                }) {
                    return CloudTransportError.rateLimited(retryAfterSeconds: CloudKitErrorRetryClassifier.retryAfterSeconds(in: error))
                }
                return CloudTransportError.networkUnavailable
            }
        }
        switch error.code {
        case .notAuthenticated:
            return CloudTransportError.notAuthenticated
        case .managedAccountRestricted:
            return CloudTransportError.accountRestricted
        case .serverResponseLost:
            return CloudTransportError.networkUnavailable
        case .accountTemporarilyUnavailable:
            return CloudTransportError.rateLimited(retryAfterSeconds: error.retryAfterSeconds)
        case .quotaExceeded:
            return CloudTransportError.quotaExceeded
        case .requestRateLimited, .zoneBusy, .serviceUnavailable:
            return CloudTransportError.rateLimited(retryAfterSeconds: error.retryAfterSeconds)
        case .networkUnavailable, .networkFailure:
            return CloudTransportError.networkUnavailable
        case .serverRecordChanged:
            return CloudTransportError.serverRecordChanged
        default:
            return error
        }
    }
}

@Observable @MainActor
final class CloudSyncService {
    enum SyncState: Equatable, Sendable {
        case disabled
        case unavailable
        case pending
        case syncing
        case pausedForTimer
        case waitingForAccount
        case accountRestricted
        case offline
        case quotaExceeded
        case rateLimited(retryAt: Date)
        case conflict(count: Int)
        case accountChanged
        case error(String)
        case synced(Date)

        var hasAttention: Bool {
            switch self {
            case .waitingForAccount, .accountRestricted, .quotaExceeded, .conflict, .accountChanged, .error:
                true
            case .disabled, .unavailable, .pending, .syncing, .pausedForTimer, .offline, .rateLimited, .synced:
                false
            }
        }

        var shortStatus: String { shortStatus(locale: .current) }

        func shortStatus(locale: Locale) -> String {
            let bundle = Bundle.aevoraLocalized(for: locale)
            return switch self {
            case .disabled:
                String(localized: "Désactivée", bundle: bundle, locale: locale)
            case .unavailable:
                String(localized: "Indisponible", bundle: bundle, locale: locale)
            case .pending:
                String(localized: "En attente", bundle: bundle, locale: locale)
            case .syncing:
                String(localized: "Synchronisation…", bundle: bundle, locale: locale)
            case .pausedForTimer:
                String(localized: "Enregistrement local en cours", bundle: bundle, locale: locale)
            case .waitingForAccount:
                String(localized: "Compte iCloud requis", bundle: bundle, locale: locale)
            case .accountRestricted:
                String(localized: "Accès iCloud restreint", bundle: bundle, locale: locale)
            case .offline:
                String(localized: "Hors ligne", bundle: bundle, locale: locale)
            case .quotaExceeded:
                String(localized: "Espace iCloud saturé", bundle: bundle, locale: locale)
            case .rateLimited:
                String(localized: "Réessai différé", bundle: bundle, locale: locale)
            case .conflict(let count):
                String(localized: "\(count) conflits à résoudre", bundle: bundle, locale: locale)
            case .accountChanged:
                String(localized: "Compte iCloud modifié", bundle: bundle, locale: locale)
            case .error:
                String(localized: "Erreur de synchronisation", bundle: bundle, locale: locale)
            case .synced(let date):
                String(localized: "À jour · \(date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))", bundle: bundle, locale: locale)
            }
        }
    }

    enum SyncTrigger: Sendable {
        case manual, polling, event
    }

    static let shared = CloudSyncService()
    static var configuredIdentifier: String? {
        #if DEBUG
        // Isolated UI validation and unit-test hosts must never create a live CKContainer.
        let environment = ProcessInfo.processInfo.environment
        if environment["XCTestConfigurationFilePath"] != nil
            || environment["XCTestBundlePath"] != nil
            || NSClassFromString("XCTestCase") != nil
            || !(environment["AEVORA_ISOLATED_VALIDATION_DIR"] ?? "").isEmpty
            || !(environment["AEVORA_ISOLATED_DEFAULTS_SUITE"] ?? "").isEmpty {
            return nil
        }
        #endif
        guard TimerSurfaceSnapshot.sharedStorageAvailable,
              let value = Bundle.main.object(forInfoDictionaryKey: "AevoraCloudContainerIdentifier") as? String,
              value.hasPrefix("iCloud."), !value.contains("placeholder") else { return nil }
        return value
    }

    private(set) var syncState: SyncState
    private(set) var status: String
    private(set) var conflicts: [String] = []
    private(set) var conflictDetails: [CloudMerge.ConflictDetail] = []
    private(set) var isSyncing = false
    private(set) var lastSyncedAt: Date?
    private var container: ModelContainer?
    private var transport: (any CloudArchiveTransporting)?
    private var polling: Task<Void, Never>?
    private var activeSceneIDs: Set<UUID> = []
    private var remoteChangePending = false
    private var debounceTask: Task<Void, Never>?
    private var accountObserverTask: Task<Void, Never>?
    private let defaults: UserDefaults
    private let identifier: String?
    private let canApplyArchive: @MainActor () -> Bool
    private let uptime: () -> TimeInterval
    private let retryJitter: () -> Double
    private let pollingIntervalOverride: (() -> TimeInterval)?
    private let baselineURL: URL
    private var revision = UUID()
    private var reviewedLocal: LocalBackup?
    private var reviewedRemote: LocalBackup?
    private var consecutiveFailures = 0
    private var nextAutoAttemptAt: Date = .distantPast
    private var serverRetryNotBeforeUptime: TimeInterval?
    private var transientRetryNotBeforeUptime: TimeInterval?
    private var lastTransientFailure: String?
    private var automaticRetryPaused: Bool

    private static let enabledKey = "cloudSyncEnabled.v1"
    private static let archiveUpgradeOwnerKey = "cloudSyncArchiveUpgradeOwner.v1"
    private static let ownerKey = "cloudSyncOwner.v1"
    private static let legacyBaselineKey = "cloudSyncBaseline.v1"
    private static let lastSyncedAtKey = "cloudSyncLastSyncedAt.v1"
    private static let baselineArchiveOwnerKey = "cloudSyncBaselineArchiveOwner.v1"
    private static let baselineRecordChangeTagKey = "cloudSyncBaselineRecordChangeTag.v1"
    private static let baselineRecordOwnerKey = "cloudSyncBaselineRecordOwner.v1"
    private static let serverRetryDeadlineUptimeKey = "cloudSyncServerRetryDeadlineUptime.v1"
    private static let serverRetryObservedUptimeKey = "cloudSyncServerRetryObservedUptime.v1"
    private static let transientRetryDeadlineUptimeKey = "cloudSyncTransientRetryDeadlineUptime.v1"
    private static let transientRetryObservedUptimeKey = "cloudSyncTransientRetryObservedUptime.v1"
    private static let transientRetryFailureCountKey = "cloudSyncTransientRetryFailureCount.v1"
    private static let transientRetryMessageKey = "cloudSyncTransientRetryMessage.v1"
    private static let automaticRetryPausedKey = "cloudSyncAutomaticRetryPaused.v1"
    private static let automaticRetryPausedMessageKey = "cloudSyncAutomaticRetryPausedMessage.v1"

    init(defaults: UserDefaults = .standard, identifier: String? = nil,
         transport: (any CloudArchiveTransporting)? = nil, baselineURL: URL? = nil,
         uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         pollingIntervalOverride: (() -> TimeInterval)? = nil,
         canApplyArchive: @escaping @MainActor () -> Bool = {
             let coordinator = CalendarCoordinator.shared
             return coordinator.canSynchronizeArchive
         },
         retryJitter: @escaping () -> Double = { Double.random(in: 0...1) }) {
        self.defaults = defaults
        let resolvedIdentifier = identifier ?? Self.configuredIdentifier
        self.identifier = resolvedIdentifier
        self.transport = transport
        self.uptime = uptime
        self.retryJitter = retryJitter
        self.pollingIntervalOverride = pollingIntervalOverride
        self.baselineURL = baselineURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Pomodoro/CloudBaseline-v1.json")
        self.canApplyArchive = canApplyArchive
        let initialLastSyncedAt = defaults.object(forKey: Self.lastSyncedAtKey) as? Date
        self.lastSyncedAt = initialLastSyncedAt
        let currentUptime = uptime()
        let restoredServerRetryDeadline = Self.restoreServerRetryDeadline(
            defaults: defaults,
            currentUptime: currentUptime
        )
        self.serverRetryNotBeforeUptime = restoredServerRetryDeadline
        let restoredTransientRetry = Self.restoreTransientRetry(
            defaults: defaults,
            currentUptime: currentUptime
        )
        self.transientRetryNotBeforeUptime = restoredTransientRetry.deadline
        self.consecutiveFailures = restoredTransientRetry.failureCount
        self.lastTransientFailure = restoredTransientRetry.message
        let automaticRetryPaused = defaults.bool(forKey: Self.automaticRetryPausedKey)
        self.automaticRetryPaused = automaticRetryPaused
        let restoredRetryAt = restoredServerRetryDeadline.map {
            Date.now.addingTimeInterval(max(0, $0 - currentUptime))
        }
        let restoredTransientRetryAt = restoredTransientRetry.deadline.map {
            Date.now.addingTimeInterval(max(0, $0 - currentUptime))
        }
        let retryDates = [restoredRetryAt, restoredTransientRetryAt].compactMap { $0 }
        self.nextAutoAttemptAt = retryDates.max() ?? .distantPast

        if resolvedIdentifier == nil {
            self.syncState = .unavailable
            self.status = String(localized: "iCloud indisponible")
        } else if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") {
            // Identity recovery does not prove that CloudKit's server retryAfter elapsed.
            // Keep persisted deadlines; a successful sync or confirmed owner change can clear them.
            self.syncState = .accountChanged
            self.status = String(localized: "Compte ou conteneur iCloud à vérifier. Les données locales et les commandes en attente sont conservées.")
        } else if defaults.bool(forKey: Self.enabledKey) {
            if automaticRetryPaused {
                let pausedMessage = defaults.string(forKey: Self.automaticRetryPausedMessageKey)
                    ?? String(localized: "Erreur permanente de synchronisation. Vérifie le compte, les droits ou la configuration avant de relancer ; les données locales et commandes en attente sont conservées.")
                self.syncState = .error(pausedMessage)
                self.status = pausedMessage
            } else if restoredTransientRetry.failureCount >= CloudSyncRetryPolicy.maximumAutomaticFailures {
                let pausedMessage = String(localized: "Les tentatives automatiques sont suspendues. Vos données locales sont conservées ; appuyez sur Réessayer pour continuer.")
                self.syncState = .error(restoredTransientRetry.message ?? pausedMessage)
                if let retryAt = restoredRetryAt, restoredServerRetryDeadline != nil {
                    let serverDelay = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
                        + retryAt.formatted(date: .omitted, time: .shortened)
                    self.status = pausedMessage + "\n" + serverDelay
                } else {
                    self.status = pausedMessage
                }
            } else if let retryAt = retryDates.max(), restoredServerRetryDeadline != nil {
                self.syncState = .rateLimited(retryAt: retryAt)
                self.status = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
                    + retryAt.formatted(date: .omitted, time: .shortened)
            } else if let retryAt = retryDates.max() {
                self.syncState = .offline
                self.status = String(localized: "La synchronisation reprendra automatiquement vers \(retryAt.formatted(date: .omitted, time: .shortened))")
            } else if let synced = initialLastSyncedAt {
                self.syncState = .synced(synced)
                self.status = String(localized: "Synchronisé à \(synced.formatted(date: .omitted, time: .shortened))")
            } else {
                self.syncState = .pending
                self.status = String(localized: "Synchronisation en attente")
            }
        } else {
            self.syncState = .disabled
            self.status = String(localized: "Synchronisation désactivée")
        }
    }

    private nonisolated static func readBaseline(at baselineURL: URL) -> LocalBackup? {
        let size = (try? baselineURL.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        guard size <= 20_000_000, let data = try? Data(contentsOf: baselineURL) else { return nil }
        return try? LocalBackup.decode(data)
    }

    private nonisolated static func writeBaseline(_ archive: LocalBackup, to baselineURL: URL) throws {
        try FileManager.default.createDirectory(at: baselineURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try archive.encodedCloudArchive().write(to: baselineURL, options: .atomic)
    }

    var isEnabled: Bool {
        isAvailable && defaults.bool(forKey: Self.enabledKey)
            && !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1")
    }
    var isAvailable: Bool { identifier != nil }
    private var modeChangeCoordinator: CalendarCoordinator? {
        guard self === Self.shared else { return nil }
        return CalendarCoordinator.shared
    }
    private var localTimerAllowsModeChange: Bool {
        guard let coordinator = modeChangeCoordinator else { return true }
        return !coordinator.timerSession.hasStarted
            && coordinator.timerSession.pendingCompletion == nil
    }
    private var sharedStateAllowsModeChange: Bool {
        guard let shared = modeChangeCoordinator?.sharedFocus, shared.enabled else { return true }
        return shared.checkedAt != nil
            && !shared.pending
            && !shared.busy
            && shared.state?.terminal != false
    }
    var canEnableModeFromUI: Bool {
        guard isAvailable else { return false }
        if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") {
            if let shared = modeChangeCoordinator?.sharedFocus,
               shared.requiresOriginalAccountReactivation {
                return shared.canVerifyOriginalAccountReactivation && !shared.busy
            }
            return localTimerAllowsModeChange && sharedStateAllowsModeChange
        }
        guard localTimerAllowsModeChange else { return false }
        return sharedStateAllowsModeChange
    }
    var canDisableModeFromUI: Bool {
        guard !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1"),
              localTimerAllowsModeChange else { return false }
        return sharedStateAllowsModeChange
    }
    var canSetEnabledFromUI: Bool {
        isEnabled ? canDisableModeFromUI : canEnableModeFromUI
    }
    var modeChangeRestriction: String? {
        guard isAvailable else { return String(localized: "iCloud est indisponible sur cette installation.") }
        if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") {
            if let shared = modeChangeCoordinator?.sharedFocus,
               shared.requiresOriginalAccountReactivation,
               !shared.canVerifyOriginalAccountReactivation {
                return shared.blockingMessage ?? String(localized: "Restaurez le conteneur iCloud d’origine pour vérifier cette session.")
            }
            return String(localized: "Vérifiez le compte iCloud d’origine pour reprendre la session et ses commandes conservées.")
        }
        guard let coordinator = modeChangeCoordinator else { return nil }
        if coordinator.timerSession.hasStarted {
            return String(localized: "Terminez la session Focus en cours avant de modifier ce réglage.")
        }
        if coordinator.timerSession.pendingCompletion != nil {
            return String(localized: "Enregistrez la fin de session en attente avant de modifier ce réglage.")
        }
        if let shared = coordinator.sharedFocus, shared.enabled {
            if shared.checkedAt == nil || shared.busy {
                return String(localized: "Attendez qu’iCloud confirme l’état de la session sur vos appareils.")
            }
            if shared.pending {
                return String(localized: "Confirmez les commandes partagées avant de modifier ce réglage.")
            }
            if shared.state?.terminal == false {
                return String(localized: "Terminez la session partagée sur vos appareils avant de modifier ce réglage.")
            }
        }
        return nil
    }
    var canChangeModeFromUI: Bool {
        canSetEnabledFromUI
    }
    var canManuallySynchronize: Bool {
        guard isEnabled, conflicts.isEmpty, syncState != .pausedForTimer else { return false }
        // The server minimum applies even when the visible state is `.error` after
        // automatic retries are exhausted. Wall-clock changes cannot enable the button.
        if let serverRetryNotBeforeUptime, uptime() < serverRetryNotBeforeUptime { return false }
        return switch syncState {
        case .waitingForAccount, .accountRestricted, .accountChanged:
            false
        case .rateLimited:
            true
        default:
            true
        }
    }

    func configure(container: ModelContainer) {
        guard self.container == nil else { return }
        self.container = container
        let usesLiveTransport = (transport == nil)
        if transport == nil, let identifier {
            transport = CloudArchiveTransport(identifier: identifier)
        }
        if usesLiveTransport, accountObserverTask == nil {
            observeAccountChanges()
        }
        if isEnabled && isAvailable { beginPolling() }
    }

    /// Archive history is a foreground fallback; remote notifications and explicit
    /// local-change triggers still synchronize without an active scene.
    func updateScenePresence(sceneID: UUID, isActive: Bool) {
        let wasActive = activeSceneIDs.contains(sceneID)
        guard wasActive != isActive else { return }
        if isActive { activeSceneIDs.insert(sceneID) }
        else { activeSceneIDs.remove(sceneID) }

        if activeSceneIDs.isEmpty {
            polling?.cancel()
            polling = nil
        } else if isActive {
            if polling == nil { beginPolling() }
            else { Task { [weak self] in await self?.remoteDataChanged() } }
        }
    }

    /// UI mode changes can wait; security invalidation must never wait for a timer.
    func setEnabledFromUI(_ enabled: Bool) {
        if enabled, defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") {
            guard canEnableModeFromUI else { return }
            if let shared = modeChangeCoordinator?.sharedFocus,
               shared.requiresOriginalAccountReactivation {
                Task { [weak self] in
                    await shared.resumeOnOriginalAccount()
                    guard let self,
                          !self.defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") else { return }
                    self.setEnabled(true, suspendingSharedFocusForOptOut: false)
                    await self.synchronize(source: .event)
                }
            } else {
                defaults.removeObject(forKey: "unifiedCloudReactivationRequired.v1")
                setEnabled(true, suspendingSharedFocusForOptOut: false)
                Task { [weak self] in await self?.synchronize(source: .event) }
            }
            return
        }
        guard enabled ? canEnableModeFromUI : canDisableModeFromUI else { return }
        setEnabled(enabled)
        if enabled {
            Task { [weak self] in await self?.synchronize(source: .event) }
        }
    }

    func setEnabled(_ enabled: Bool) {
        setEnabled(enabled, suspendingSharedFocusForOptOut: true)
    }

    private func setEnabled(_ enabled: Bool, suspendingSharedFocusForOptOut: Bool) {
        if self === Self.shared, !enabled, suspendingSharedFocusForOptOut {
            CalendarCoordinator.shared.sharedFocus?.suspendForCloudOptOut()
        }
        revision = UUID()
        defaults.set(enabled && isAvailable, forKey: Self.enabledKey)
        polling?.cancel(); polling = nil
        debounceTask?.cancel(); debounceTask = nil
        conflicts = []
        conflictDetails = []
        reviewedLocal = nil; reviewedRemote = nil
        consecutiveFailures = 0
        nextAutoAttemptAt = .distantPast
        // Turning sync off is an opt-out, not evidence that CloudKit's server
        // retry minimum has elapsed. Keep that deadline for the next opt-in.
        clearLocalRetryState()
        if !isAvailable {
            syncState = .unavailable
            status = String(localized: "iCloud indisponible")
        } else if enabled {
            if self === Self.shared { CalendarCoordinator.shared.enableUnifiedCloudIfIdle() }
            if let serverRetryNotBeforeUptime, uptime() < serverRetryNotBeforeUptime {
                let retryAt = Date.now.addingTimeInterval(serverRetryNotBeforeUptime - uptime())
                nextAutoAttemptAt = retryAt
                syncState = .rateLimited(retryAt: retryAt)
                status = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
                    + retryAt.formatted(date: .omitted, time: .shortened)
            } else {
                syncState = .pending
                status = String(localized: "Synchronisation en attente")
            }
            beginPolling()
        } else {
            syncState = .disabled
            status = String(localized: "Synchronisation désactivée ; données locales conservées")
        }
    }

    @discardableResult
    func scheduleSync(immediate: Bool = false) -> Task<Void, Never>? {
        guard isEnabled, isAvailable, container != nil else { return nil }
        debounceTask?.cancel()
        let task = Task { [weak self] in
            if !immediate {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
            }
            guard !Task.isCancelled else { return }
            // This API is used by automatic local-change notifications. Immediate skips
            // coalescing, but it never bypasses CloudKit's server retry minimum.
            await self?.synchronize(source: .event)
        }
        debounceTask = task
        return task
    }

    /// A push is an invalidation, never evidence that a specific record was applied.
    func remoteDataChanged() async {
        guard isEnabled, isAvailable else { return }
        if isSyncing { remoteChangePending = true; return }
        await synchronize(source: .event)
    }

    private func observeAccountChanges() {
        accountObserverTask = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .CKAccountChanged) {
                guard !Task.isCancelled, let self else { return }
                await self.handleAccountChange()
            }
        }
    }

    /// CKAccountChanged can mean the same account has become available again.
    /// Re-read identity before invalidating consent or fencing pending commands.
    func handleAccountChange() async {
        guard defaults.bool(forKey: Self.enabledKey) else { return }
        if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") {
            setEnabled(false, suspendingSharedFocusForOptOut: false)
            syncState = .accountChanged
            status = String(localized: "Compte iCloud modifié. Les données locales sont conservées ; réactive explicitement la synchronisation après avoir vérifié le compte.")
            return
        }
        guard let transport else { return }
        do {
            let account = try await transport.owner()
            guard defaults.bool(forKey: Self.enabledKey),
                  !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") else { return }
            let currentOwner = (identifier ?? "") + ":" + account
            let previousOwner = defaults.string(forKey: Self.ownerKey)
            let sharedOwner = self === Self.shared ? CalendarCoordinator.shared.sharedFocus?.accountOwner : nil
            if (previousOwner != nil && previousOwner != currentOwner)
                || (sharedOwner != nil && sharedOwner != account) {
                requireAccountReactivation()
                return
            }
            if previousOwner == nil { defaults.set(currentOwner, forKey: Self.ownerKey) }
            switch syncState {
            case .waitingForAccount, .accountRestricted, .offline:
                clearLocalRetryState() // Keep any server retryAfter deadline intact.
                syncState = .pending
                status = String(localized: "Le compte iCloud est de nouveau accessible. La synchronisation reprend.")
            case .rateLimited:
                clearLocalRetryState()
                if let serverRetryNotBeforeUptime, uptime() < serverRetryNotBeforeUptime {
                    let retryAt = Date.now.addingTimeInterval(serverRetryNotBeforeUptime - uptime())
                    nextAutoAttemptAt = retryAt
                    syncState = .rateLimited(retryAt: retryAt)
                    status = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
                        + retryAt.formatted(date: .omitted, time: .shortened)
                } else {
                    syncState = .pending
                    status = String(localized: "Le compte iCloud est de nouveau accessible. La synchronisation reprend.")
                }
            default:
                break
            }
            if self === Self.shared {
                await CalendarCoordinator.shared.sharedFocus?.resumeAfterVerifiedAccountAvailability(account: account)
            }
            beginPolling()
            await synchronize(source: .event)
        } catch {
            applyFailure(error)
        }
    }

    private func requireAccountReactivation() {
        defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        if self === Self.shared { CalendarCoordinator.shared.sharedFocus?.suspendForAccountChange() }
        clearServerRetryDeadline()
        setEnabled(false, suspendingSharedFocusForOptOut: false)
        defaults.removeObject(forKey: Self.legacyBaselineKey)
        defaults.removeObject(forKey: Self.archiveUpgradeOwnerKey)
        defaults.removeObject(forKey: Self.ownerKey)
        defaults.removeObject(forKey: Self.baselineArchiveOwnerKey)
        defaults.removeObject(forKey: Self.baselineRecordChangeTagKey)
        defaults.removeObject(forKey: Self.baselineRecordOwnerKey)
        try? FileManager.default.removeItem(at: baselineURL)
        defaults.removeObject(forKey: Self.lastSyncedAtKey)
        lastSyncedAt = nil
        syncState = .accountChanged
        status = String(localized: "Compte iCloud modifié. Les données locales sont conservées ; réactive explicitement la synchronisation après avoir vérifié le compte.")
    }

    private struct PreparedSyncStep: Sendable {
        enum Outcome: Sendable {
            case refreshedConflicts(local: LocalBackup, remote: LocalBackup, result: CloudMerge.Result)
            case conflicts(local: LocalBackup, remote: LocalBackup, result: CloudMerge.Result)
            case ready(local: LocalBackup, baseline: LocalBackup?, merged: LocalBackup, needsUpload: Bool)
        }
        let outcome: Outcome
    }

    private func beginPolling() {
        guard polling == nil, !activeSceneIDs.isEmpty, !automaticRetryPaused,
              consecutiveFailures < CloudSyncRetryPolicy.maximumAutomaticFailures else { return }
        polling = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.consecutiveFailures < CloudSyncRetryPolicy.maximumAutomaticFailures else { return }
                await self.synchronize(source: .polling)
                guard !Task.isCancelled else { return }
                if self.automaticRetryPaused || self.consecutiveFailures >= CloudSyncRetryPolicy.maximumAutomaticFailures {
                    self.polling = nil
                    return
                }
                let fallback: TimeInterval
                if let serverRetryNotBeforeUptime = self.serverRetryNotBeforeUptime {
                    fallback = min(300.0, max(15.0, serverRetryNotBeforeUptime - self.uptime()))
                } else {
                    fallback = min(300.0, max(15.0, self.nextAutoAttemptAt.timeIntervalSinceNow))
                }
                let delay = max(0.01, self.pollingIntervalOverride?() ?? fallback)
                do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            }
        }
    }

    func synchronize(preferRemote: Bool? = nil) async {
        await synchronize(preferRemote: preferRemote, source: .manual)
    }

    func synchronize(preferRemote: Bool? = nil, source: SyncTrigger) async {
        guard isEnabled, !isSyncing, let transport, let container,
              conflicts.isEmpty || preferRemote != nil else { return }
        // CloudKit's retryAfter is a server minimum, including for a manual retry.
        // Manual retries may bypass our local backoff, but must not bypass that deadline.
        if let serverRetryNotBeforeUptime {
            if uptime() < serverRetryNotBeforeUptime { return }
            clearServerRetryDeadline()
            nextAutoAttemptAt = transientRetryNotBeforeUptime.map {
                Date.now.addingTimeInterval(max(0, $0 - uptime()))
            } ?? .distantPast
        }
        if source != .manual {
            guard !automaticRetryPaused else { return }
            guard consecutiveFailures < CloudSyncRetryPolicy.maximumAutomaticFailures else { return }
            if let transientRetryNotBeforeUptime, uptime() < transientRetryNotBeforeUptime { return }
        }
        if source == .manual {
            clearTransientRetryState()
            clearAutomaticRetryPause()
        }
        guard canApplyArchive() else {
            syncState = .pausedForTimer
            status = String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement.")
            return
        }
        if self === Self.shared { CalendarCoordinator.shared.enableUnifiedCloudIfIdle() }
        isSyncing = true
        syncState = .syncing
        defer {
            isSyncing = false
            if remoteChangePending {
                remoteChangePending = false
                Task { [weak self] in await self?.remoteDataChanged() }
            }
        }
        let generation = revision
        var upgradedLegacyArchive = false
        do {
            let cloudAccount = try await transport.owner()
            let owner = (identifier ?? "") + ":" + cloudAccount
            guard generation == revision && isEnabled && !Task.isCancelled else { return }
            let previousOwner = defaults.string(forKey: Self.ownerKey)
            let sharedOwner = self === Self.shared ? CalendarCoordinator.shared.sharedFocus?.accountOwner : nil
            if (previousOwner != nil && previousOwner != owner)
                || (sharedOwner != nil && sharedOwner != cloudAccount) {
                requireAccountReactivation()
                return
            }
            let legacyBaselineOwner = previousOwner == owner
                && defaults.string(forKey: Self.baselineRecordOwnerKey) == owner
                ? owner : nil
            let baselineOwner = defaults.string(forKey: Self.baselineArchiveOwnerKey) ?? legacyBaselineOwner
            let baselineURL = self.baselineURL
            let baseline: LocalBackup? = if baselineOwner == owner {
                await Task.detached(priority: .utility) {
                    Self.readBaseline(at: baselineURL)
                }.value
            } else {
                nil
            }
            guard generation == revision && isEnabled && !Task.isCancelled else { return }
            defaults.set(owner, forKey: Self.ownerKey)
            try await transport.prepareForSync(owner: cloudAccount)
            guard generation == revision && isEnabled && !Task.isCancelled else { return }
            if self === Self.shared { CalendarCoordinator.shared.enableUnifiedCloudIfIdle() }

            let baselineChangeTag = baseline != nil && defaults.string(forKey: Self.baselineRecordOwnerKey) == owner
                ? defaults.string(forKey: Self.baselineRecordChangeTagKey) : nil
            let reusableBaseline = baselineChangeTag == nil ? nil : baseline
            for attempt in 0...1 {
                let fetched = try await transport.fetch(reusing: reusableBaseline,
                                                        recordChangeTag: baselineChangeTag)
                let remote = fetched.archive
                var remoteChangeTag = fetched.recordChangeTag
                guard generation == revision && isEnabled && !Task.isCancelled else { return }
                // A focus or pause can start in another window while CloudKit is awaiting a response.
                guard canApplyArchive() else {
                    syncState = .pausedForTimer
                    status = String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement.")
                    return
                }

                let localSnapshot = try BackupStore.snapshot(in: ModelContext(container), defaults: defaults)
                if remote?.formatVersion == 1, localSnapshot.formatVersion == 2 {
                    // iCloud opt-in, stable account, no active timer, and validated local data are required above.
                    upgradedLegacyArchive = true
                    if defaults.string(forKey: Self.archiveUpgradeOwnerKey) != owner {
                        defaults.set(owner, forKey: Self.archiveUpgradeOwnerKey)
                    }
                }
                let previousReviewedLocal = reviewedLocal
                let previousReviewedRemote = reviewedRemote
                let resolution = preferRemote

                let step = try await Task.detached(priority: .utility) {
                    try Task.checkCancellation()
                    let local = CloudMerge.prepare(localSnapshot)
                    let dataChangedSinceReview = resolution != nil && (previousReviewedLocal != local || previousReviewedRemote != remote)

                    if let remote {
                        if dataChangedSinceReview {
                            let refreshed = try CloudMerge.merge(local: local, remote: remote, baseline: baseline, preferRemote: nil)
                            if !refreshed.conflicts.isEmpty {
                                return PreparedSyncStep(outcome: .refreshedConflicts(local: local, remote: remote, result: refreshed))
                            }
                            let merged = refreshed.archive
                            return PreparedSyncStep(outcome: .ready(local: local, baseline: baseline, merged: merged, needsUpload: merged != remote))
                        } else {
                            let result = try CloudMerge.merge(local: local, remote: remote, baseline: baseline, preferRemote: resolution)
                            if !result.conflicts.isEmpty && resolution == nil {
                                return PreparedSyncStep(outcome: .conflicts(local: local, remote: remote, result: result))
                            }
                            let merged = result.archive
                            return PreparedSyncStep(outcome: .ready(local: local, baseline: baseline, merged: merged, needsUpload: merged != remote))
                        }
                    } else {
                        return PreparedSyncStep(outcome: .ready(local: local, baseline: baseline, merged: local, needsUpload: true))
                    }
                }.value

                guard generation == revision && isEnabled && !Task.isCancelled else { return }
                guard canApplyArchive() else {
                    syncState = .pausedForTimer
                    status = String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement.")
                    return
                }

                let local: LocalBackup
                let baseline: LocalBackup?
                let merged: LocalBackup
                let needsUpload: Bool
                switch step.outcome {
                case .refreshedConflicts(let preparedLocal, let checkedRemote, let refreshed):
                    reviewedLocal = preparedLocal
                    reviewedRemote = checkedRemote
                    conflicts = refreshed.conflicts
                    conflictDetails = refreshed.conflictDetails
                    syncState = .conflict(count: refreshed.conflicts.count)
                    status = String(localized: "Les données ont changé. Vérifie les conflits actualisés puis confirme à nouveau.")
                    return
                case .conflicts(let preparedLocal, let checkedRemote, let result):
                    reviewedLocal = preparedLocal
                    reviewedRemote = checkedRemote
                    conflicts = result.conflicts
                    conflictDetails = result.conflictDetails
                    syncState = .conflict(count: result.conflicts.count)
                    status = String(localized: "Choisis comment résoudre les conflits avant toute synchronisation.")
                    return
                case .ready(let preparedLocal, let loadedBaseline, let mergedArchive, let shouldUpload):
                    local = preparedLocal
                    baseline = loadedBaseline
                    merged = mergedArchive
                    needsUpload = shouldUpload
                }

                // Polling still fetches remote changes, but an identical archive needs no upload.
                if needsUpload {
                    do {
                        remoteChangeTag = try await transport.upload(merged)
                    } catch where Self.isServerRecordChanged(error) && attempt == 0 {
                        guard generation == revision && isEnabled && !Task.isCancelled else { return }
                        continue
                    }
                }
                guard generation == revision && isEnabled && !Task.isCancelled else { return }
                guard canApplyArchive() else {
                    syncState = .pausedForTimer
                    status = String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement.")
                    return
                }
                // A disk edit during upload must survive; retry with a fresh three-way comparison.
                let verifySnapshot = try BackupStore.snapshot(in: ModelContext(container), defaults: defaults)
                let verification = await Task.detached(priority: .utility) { () -> (unchanged: Bool, needsApply: Bool, needsBaselineWrite: Bool, completedIDs: Set<UUID>) in
                    let currentPrepared = CloudMerge.prepare(verifySnapshot)
                    guard currentPrepared == local else {
                        return (false, false, false, [])
                    }
                    let needsApply = merged != local
                    let needsBaselineWrite = merged != baseline
                    var completedIDs = Set<UUID>()
                    if needsApply {
                        completedIDs.reserveCapacity(local.sessions.count)
                        for session in local.sessions { completedIDs.insert(session.id) }
                    }
                    return (true, needsApply, needsBaselineWrite, completedIDs)
                }.value

                guard generation == revision && isEnabled && !Task.isCancelled else { return }
                guard canApplyArchive() else {
                    syncState = .pausedForTimer
                    status = String(localized: "Une modification locale est en cours d’enregistrement. La synchronisation reprendra automatiquement.")
                    return
                }
                guard verification.unchanged else {
                    remoteChangePending = true
                    syncState = .pending
                    status = String(localized: "Des données locales ont changé pendant l’envoi. Nouvelle tentative au prochain passage.")
                    return
                }
                // The local active interval and its attribution never leave the device.
                if verification.needsApply {
                    let active = try ModelContext(container).fetch(FetchDescriptor<SessionOrganization>())
                        .filter { entry in !verification.completedIDs.contains(entry.sessionID) }
                    var applied = merged
                    applied.organization.reserveCapacity(applied.organization.count + active.count)
                    for entry in active {
                        applied.organization.append(.init(sessionID: entry.sessionID, taskID: entry.taskID,
                                                         projectID: entry.projectID, projectName: entry.projectName, deletedAt: entry.deletedAt))
                    }
                    // This is an additive merge, not a user-requested restore. It is synchronous
                    // on MainActor and excludes the active timer's rows from mutation.
                    let protectedIDs = self === Self.shared ? CalendarCoordinator.shared.activeCloudProtectedIDs : []
                    try BackupStore.apply(applied, container: container, defaults: defaults,
                        preferences: false, portablePreferences: true, protectedSessionIDs: protectedIDs)
                    let spotlightEnabled = defaults.bool(forKey: "spotlightIndexingEnabled")
                    let profilesData = defaults.data(forKey: "focusProfiles.v1") ?? Data()
                    await SpotlightIndexer.sync(
                        enabled: spotlightEnabled,
                        profilesData: profilesData,
                        modelContext: ModelContext(container),
                        skipIfAlreadyDisabled: true
                    )
                }
                if verification.needsBaselineWrite {
                    // Commit without suspension so account invalidation cannot race this write.
                    try Self.writeBaseline(merged, to: baselineURL)
                    guard generation == revision && isEnabled && !Task.isCancelled else { return }
                    defaults.removeObject(forKey: Self.legacyBaselineKey)
                }
                guard generation == revision && isEnabled && !Task.isCancelled else { return }
                defaults.set(owner, forKey: Self.baselineArchiveOwnerKey)
                if let remoteChangeTag {
                    defaults.set(remoteChangeTag, forKey: Self.baselineRecordChangeTagKey)
                    defaults.set(owner, forKey: Self.baselineRecordOwnerKey)
                } else {
                    defaults.removeObject(forKey: Self.baselineRecordChangeTagKey)
                    defaults.removeObject(forKey: Self.baselineRecordOwnerKey)
                }
                reviewedLocal = nil; reviewedRemote = nil
                conflicts = []
                conflictDetails = []
                clearTransientRetryState()
                clearAutomaticRetryPause()
                nextAutoAttemptAt = .distantPast
                clearServerRetryDeadline()
                let completedAt = Date.now
                lastSyncedAt = completedAt
                defaults.set(completedAt, forKey: Self.lastSyncedAtKey)
                syncState = .synced(completedAt)
                status = upgradedLegacyArchive
                    ? String(localized: "L’archive iCloud a été mise à niveau automatiquement. Les appareils Aevora 3.0 ne pourront plus la synchroniser.")
                    : String(localized: "Synchronisé à \(completedAt.formatted(date: .omitted, time: .shortened))")
                break
            }
        } catch {
            guard generation == revision && isEnabled && !Task.isCancelled else { return }
            applyFailure(error)
        }
    }

    private func applyFailure(_ error: Error) {
        // Swift task cancellation is expected during teardown. The caller normally
        // filters it with Task.isCancelled; if a transport surfaces CancellationError
        // independently, keep it transient rather than persisting a permanent failure.
        if error is CancellationError {
            recordTransientFailure(error.localizedDescription)
            return
        }
        if let cloudError = error as? CKError {
            let mapped = CloudArchiveTransport.mapCKError(cloudError)
            if !(mapped is CKError) {
                applyFailure(mapped)
                return
            }
        }
        if let transportError = error as? CloudTransportError {
            switch transportError {
            case .notAuthenticated:
                pauseAutomaticRetry(syncState: .waitingForAccount, reason: transportError.localizedDescription,
                                    status: transportError.localizedDescription)
                return
            case .accountRestricted:
                pauseAutomaticRetry(syncState: .accountRestricted, reason: transportError.localizedDescription,
                                    status: transportError.localizedDescription)
                return
            case .accountChanged:
                requireAccountReactivation()
                return
            case .quotaExceeded:
                pauseAutomaticRetry(syncState: .quotaExceeded, reason: transportError.localizedDescription,
                                    status: transportError.localizedDescription)
                return
            case .rateLimited(let retryAfter):
                setServerRetryNotBefore(retryAfter)
                recordTransientFailure(transportError.localizedDescription, serverRetryAfter: retryAfter)
                return
            case .networkUnavailable:
                recordTransientFailure(transportError.localizedDescription)
                return
            case .serverRecordChanged:
                recordTransientFailure(transportError.localizedDescription)
                return
            case .invalidArchive(let reason):
                pauseAutomaticRetry(syncState: .error(reason), reason: reason,
                                    status: String(localized: "L’archive iCloud est illisible. Les données locales sont intactes ; une réparation de l’archive distante est nécessaire avant toute nouvelle synchronisation."))
                return
            }
        }

        if let ckError = error as? CKError {
            switch ckError.code {
            case .notAuthenticated:
                pauseAutomaticRetry(syncState: .waitingForAccount, reason: CloudTransportError.notAuthenticated.localizedDescription,
                                    status: CloudTransportError.notAuthenticated.localizedDescription)
                return
            case .managedAccountRestricted:
                let restricted = CloudTransportError.accountRestricted
                pauseAutomaticRetry(syncState: .accountRestricted, reason: restricted.localizedDescription,
                                    status: restricted.localizedDescription)
                return
            case .accountTemporarilyUnavailable:
                let retryAfter = ckError.retryAfterSeconds
                setServerRetryNotBefore(retryAfter)
                recordTransientFailure(CloudTransportError.rateLimited(retryAfterSeconds: retryAfter).localizedDescription,
                                       serverRetryAfter: retryAfter)
                return
            case .quotaExceeded:
                pauseAutomaticRetry(syncState: .quotaExceeded, reason: CloudTransportError.quotaExceeded.localizedDescription,
                                    status: CloudTransportError.quotaExceeded.localizedDescription)
                return
            case .requestRateLimited, .zoneBusy, .serviceUnavailable:
                let retryAfter = ckError.retryAfterSeconds
                setServerRetryNotBefore(retryAfter)
                recordTransientFailure(CloudTransportError.rateLimited(retryAfterSeconds: retryAfter).localizedDescription,
                                       serverRetryAfter: retryAfter)
                return
            case .networkUnavailable, .networkFailure, .serverResponseLost:
                recordTransientFailure(CloudTransportError.networkUnavailable.localizedDescription)
                return
            case .operationCancelled:
                recordTransientFailure(ckError.localizedDescription)
                return
            case .serverRecordChanged:
                recordTransientFailure(CloudTransportError.serverRecordChanged.localizedDescription)
                return
            default:
                break
            }
        }

        // Unknown CloudKit/configuration errors require inspection; retrying them forever
        // cannot repair a missing entitlement, invalid container, or malformed archive.
        pauseAutomaticRetry(syncState: .error(error.localizedDescription), reason: error.localizedDescription,
                            status: String(localized: "Erreur permanente de synchronisation. Vérifie le compte, les droits ou la configuration avant de relancer ; les données locales et commandes en attente sont conservées."))
    }

    private func recordTransientFailure(_ message: String, serverRetryAfter: TimeInterval? = nil) {
        consecutiveFailures += 1
        lastTransientFailure = message
        defaults.set(consecutiveFailures, forKey: Self.transientRetryFailureCountKey)
        defaults.set(message, forKey: Self.transientRetryMessageKey)

        if consecutiveFailures >= CloudSyncRetryPolicy.maximumAutomaticFailures {
            transientRetryNotBeforeUptime = nil
            defaults.removeObject(forKey: Self.transientRetryObservedUptimeKey)
            defaults.removeObject(forKey: Self.transientRetryDeadlineUptimeKey)
            syncState = .error(message)
            let pausedMessage = String(localized: "Les tentatives automatiques sont suspendues. Vos données locales sont conservées ; appuyez sur Réessayer pour continuer.")
            if let serverRetryNotBeforeUptime, uptime() < serverRetryNotBeforeUptime {
                let retryAt = Date.now.addingTimeInterval(serverRetryNotBeforeUptime - uptime())
                nextAutoAttemptAt = retryAt
                let serverDelay = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
                    + retryAt.formatted(date: .omitted, time: .shortened)
                status = pausedMessage + "\n" + serverDelay
            } else {
                nextAutoAttemptAt = .distantPast
                status = pausedMessage
            }
            return
        }

        let delay = CloudSyncRetryPolicy.transientBackoffSeconds(
            failureCount: consecutiveFailures,
            jitterValue: retryJitter()
        )
        let observedUptime = uptime()
        let deadline = observedUptime + delay
        transientRetryNotBeforeUptime = deadline
        defaults.set(observedUptime, forKey: Self.transientRetryObservedUptimeKey)
        defaults.set(deadline, forKey: Self.transientRetryDeadlineUptimeKey)
        let localRetryAt = Date.now.addingTimeInterval(delay)
        let serverRetryAt = serverRetryAfter.flatMap { value -> Date? in
            guard value.isFinite, value > 0 else { return nil }
            return Date.now.addingTimeInterval(value)
        }
        let retryAt = max(localRetryAt, serverRetryAt ?? .distantPast)
        nextAutoAttemptAt = retryAt
        if let serverRetryAfter, serverRetryAfter.isFinite, serverRetryAfter > 0 {
            syncState = .rateLimited(retryAt: retryAt)
            status = String(localized: "iCloud est temporairement occupé. Prochain essai vers ")
                + retryAt.formatted(date: .omitted, time: .shortened)
        } else {
            syncState = .offline
            status = String(localized: "La synchronisation reprendra automatiquement vers \(retryAt.formatted(date: .omitted, time: .shortened))")
        }
    }

    private func clearRetryState() {
        clearServerRetryDeadline()
        clearLocalRetryState()
    }

    private func clearLocalRetryState() {
        clearTransientRetryState()
        clearAutomaticRetryPause()
        nextAutoAttemptAt = .distantPast
    }

    private func pauseAutomaticRetry(syncState: SyncState, reason: String, status: String) {
        clearRetryState()
        automaticRetryPaused = true
        defaults.set(true, forKey: Self.automaticRetryPausedKey)
        let actionableStatus = status.localizedCaseInsensitiveContains(reason) ? status : status + " " + reason
        defaults.set(actionableStatus, forKey: Self.automaticRetryPausedMessageKey)
        self.syncState = syncState
        self.status = actionableStatus
    }

    private func clearAutomaticRetryPause() {
        automaticRetryPaused = false
        defaults.removeObject(forKey: Self.automaticRetryPausedKey)
        defaults.removeObject(forKey: Self.automaticRetryPausedMessageKey)
    }

    private func clearTransientRetryState() {
        consecutiveFailures = 0
        transientRetryNotBeforeUptime = nil
        lastTransientFailure = nil
        Self.clearPersistedTransientRetry(defaults: defaults)
    }

    private static func clearPersistedTransientRetry(defaults: UserDefaults) {
        defaults.removeObject(forKey: Self.transientRetryObservedUptimeKey)
        defaults.removeObject(forKey: Self.transientRetryDeadlineUptimeKey)
        defaults.removeObject(forKey: Self.transientRetryFailureCountKey)
        defaults.removeObject(forKey: Self.transientRetryMessageKey)
    }

    private static func restoreTransientRetry(defaults: UserDefaults, currentUptime: TimeInterval)
        -> (failureCount: Int, deadline: TimeInterval?, message: String?) {
        let failureCount = defaults.integer(forKey: Self.transientRetryFailureCountKey)
        guard failureCount > 0 else {
            clearPersistedTransientRetry(defaults: defaults)
            return (0, nil, nil)
        }
        let message = defaults.string(forKey: Self.transientRetryMessageKey)
        guard currentUptime.isFinite, currentUptime >= 0,
              let observed = defaults.object(forKey: Self.transientRetryObservedUptimeKey) as? Double,
              let storedDeadline = defaults.object(forKey: Self.transientRetryDeadlineUptimeKey) as? Double,
              observed.isFinite, observed >= 0, storedDeadline.isFinite, storedDeadline > observed else {
            return (failureCount, nil, message)
        }
        var deadline = storedDeadline
        if currentUptime < observed {
            deadline = currentUptime + (storedDeadline - observed)
            defaults.set(currentUptime, forKey: Self.transientRetryObservedUptimeKey)
            defaults.set(deadline, forKey: Self.transientRetryDeadlineUptimeKey)
        }
        return (failureCount, deadline > currentUptime ? deadline : nil, message)
    }

    private func setServerRetryNotBefore(_ retryAfter: TimeInterval?) {
        guard let retryAfter, retryAfter.isFinite, retryAfter > 0 else {
            clearServerRetryDeadline()
            return
        }
        let observedUptime = uptime()
        let deadline = observedUptime + retryAfter
        serverRetryNotBeforeUptime = deadline
        defaults.set(observedUptime, forKey: Self.serverRetryObservedUptimeKey)
        defaults.set(deadline, forKey: Self.serverRetryDeadlineUptimeKey)
    }

    private func clearServerRetryDeadline() {
        serverRetryNotBeforeUptime = nil
        Self.clearPersistedServerRetryDeadline(defaults: defaults)
    }

    private static func clearPersistedServerRetryDeadline(defaults: UserDefaults) {
        defaults.removeObject(forKey: Self.serverRetryObservedUptimeKey)
        defaults.removeObject(forKey: Self.serverRetryDeadlineUptimeKey)
    }

    private static func restoreServerRetryDeadline(defaults: UserDefaults, currentUptime: TimeInterval) -> TimeInterval? {
        guard currentUptime.isFinite, currentUptime >= 0,
              let observedUptime = defaults.object(forKey: Self.serverRetryObservedUptimeKey) as? Double,
              let storedDeadline = defaults.object(forKey: Self.serverRetryDeadlineUptimeKey) as? Double,
              observedUptime.isFinite, observedUptime >= 0,
              storedDeadline.isFinite, storedDeadline > observedUptime else {
            clearPersistedServerRetryDeadline(defaults: defaults)
            return nil
        }

        var deadline = storedDeadline
        if currentUptime < observedUptime {
            // systemUptime reset after a reboot; wait the full server minimum again.
            deadline = currentUptime + (storedDeadline - observedUptime)
            defaults.set(currentUptime, forKey: Self.serverRetryObservedUptimeKey)
            defaults.set(deadline, forKey: Self.serverRetryDeadlineUptimeKey)
        }
        guard deadline > currentUptime else {
            clearPersistedServerRetryDeadline(defaults: defaults)
            return nil
        }
        return deadline
    }

    private static func isServerRecordChanged(_ error: Error) -> Bool {
        if let transportError = error as? CloudTransportError, transportError == .serverRecordChanged {
            return true
        }
        if let ckError = error as? CKError, ckError.code == .serverRecordChanged {
            return true
        }
        return false
    }
}
