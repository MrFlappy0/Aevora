import Foundation
import CloudKit
import Observation
import SwiftData

nonisolated enum CloudTransportError: LocalizedError, Equatable, Sendable {
    case notAuthenticated
    case quotaExceeded
    case rateLimited(retryAfterSeconds: TimeInterval?)
    case networkUnavailable
    case serverRecordChanged
    case invalidArchive(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            String(localized: "Connecte un compte iCloud dans les réglages système.")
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

nonisolated protocol CloudArchiveTransporting: Sendable {
    func owner() async throws -> String
    func fetch() async throws -> LocalBackup?
    func upload(_ archive: LocalBackup) async throws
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
        guard status == .available else {
            throw CloudTransportError.notAuthenticated
        }
        do {
            let account = try await container.userRecordID().recordName
            if recordAccount != account {
                record = nil
                cachedArchive = nil
            }
            recordAccount = account
            if subscribedAccount != account, Date.now >= nextSubscriptionAttempt {
                nextSubscriptionAttempt = .now.addingTimeInterval(300)
                do {
                    let subscription = CKQuerySubscription(recordType: "PomodoroArchive", predicate: NSPredicate(value: true),
                        subscriptionID: CloudChangeChannel.archive.rawValue,
                        options: [.firesOnRecordCreation, .firesOnRecordUpdate, .firesOnRecordDeletion])
                    let info = CKSubscription.NotificationInfo()
                    info.shouldSendContentAvailable = true
                    subscription.notificationInfo = info
                    _ = try await container.privateCloudDatabase.save(subscription)
                    subscribedAccount = account
                } catch { /* Polling remains available when notification registration fails. */ }
            }
            return account
        } catch let error as CKError {
            throw Self.mapCKError(error)
        }
    }

    func fetch() async throws -> LocalBackup? {
        do {
            let metadata = try await fetchMetadata()
            if let metadata, let changeTag = metadata.recordChangeTag,
               changeTag == record?.recordChangeTag,
               let cachedArchive {
                record = metadata
                return cachedArchive
            }
            guard let metadata else {
                record = nil
                cachedArchive = nil
                return nil
            }
            let value = try await container.privateCloudDatabase.record(for: metadata.recordID)
            guard let asset = value["archive"] as? CKAsset, let url = asset.fileURL else {
                throw CloudTransportError.invalidArchive(String(localized: "Archive iCloud incomplète."))
            }
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= 20_000_000 else {
                throw CloudTransportError.invalidArchive(String(localized: "Archive iCloud trop volumineuse."))
            }
            let archive = try LocalBackup.decode(Data(contentsOf: url))
            record = value
            cachedArchive = archive
            return archive
        } catch let error as CKError where error.code == .unknownItem {
            record = nil
            cachedArchive = nil
            return nil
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

    func upload(_ archive: LocalBackup) async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        try archive.encodedCloudArchive().write(to: url, options: .atomic)
        defer { try? FileManager.default.removeItem(at: url) }
        let value = record ?? CKRecord(recordType: "PomodoroArchive", recordID: recordID)
        value["archive"] = CKAsset(fileURL: url)
        value["formatVersion"] = archive.formatVersion as CKRecordValue
        // A legacy or concurrent writer can win before the cutover. Retry against its new revision.
        do {
            let result = try await container.privateCloudDatabase.modifyRecords(
                saving: [value], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
            guard let saved = result.saveResults[value.recordID] else {
                throw CloudTransportError.serverRecordChanged
            }
            record = try saved.get()
            cachedArchive = archive
        } catch let error as CKError {
            record = nil
            cachedArchive = nil
            throw Self.mapCKError(error)
        }
    }

    static func mapCKError(_ error: CKError) -> Error {
        switch error.code {
        case .notAuthenticated, .accountTemporarilyUnavailable:
            return CloudTransportError.notAuthenticated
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
        case offline
        case quotaExceeded
        case rateLimited(retryAt: Date)
        case conflict(count: Int)
        case accountChanged
        case error(String)
        case synced(Date)

        var hasAttention: Bool {
            switch self {
            case .waitingForAccount, .quotaExceeded, .conflict, .accountChanged, .error:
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
    private var remoteChangePending = false
    private var debounceTask: Task<Void, Never>?
    private var accountObserverTask: Task<Void, Never>?
    private let defaults: UserDefaults
    private let identifier: String?
    private let canApplyArchive: @MainActor () -> Bool
    private let uptime: () -> TimeInterval
    private let baselineURL: URL
    private var revision = UUID()
    private var reviewedLocal: LocalBackup?
    private var reviewedRemote: LocalBackup?
    private var consecutiveFailures = 0
    private var nextAutoAttemptAt: Date = .distantPast
    private var serverRetryNotBeforeUptime: TimeInterval?

    private static let enabledKey = "cloudSyncEnabled.v1"
    private static let archiveUpgradeOwnerKey = "cloudSyncArchiveUpgradeOwner.v1"
    private static let ownerKey = "cloudSyncOwner.v1"
    private static let legacyBaselineKey = "cloudSyncBaseline.v1"
    private static let lastSyncedAtKey = "cloudSyncLastSyncedAt.v1"

    init(defaults: UserDefaults = .standard, identifier: String? = nil,
         transport: (any CloudArchiveTransporting)? = nil, baselineURL: URL? = nil,
         uptime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
         canApplyArchive: @escaping @MainActor () -> Bool = {
             let coordinator = CalendarCoordinator.shared
             return coordinator.canSynchronizeArchive
         }) {
        self.defaults = defaults
        let resolvedIdentifier = identifier ?? Self.configuredIdentifier
        self.identifier = resolvedIdentifier
        self.transport = transport
        self.uptime = uptime
        self.baselineURL = baselineURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Pomodoro/CloudBaseline-v1.json")
        self.canApplyArchive = canApplyArchive
        let initialLastSyncedAt = defaults.object(forKey: Self.lastSyncedAtKey) as? Date
        self.lastSyncedAt = initialLastSyncedAt

        if resolvedIdentifier == nil {
            self.syncState = .unavailable
            self.status = String(localized: "iCloud indisponible")
        } else if defaults.bool(forKey: "unifiedCloudReactivationRequired.v1") {
            self.syncState = .accountChanged
            self.status = String(localized: "Compte iCloud modifié")
        } else if defaults.bool(forKey: Self.enabledKey) {
            if let synced = initialLastSyncedAt {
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
        try archive.encoded().write(to: baselineURL, options: .atomic)
    }

    var isEnabled: Bool {
        isAvailable && defaults.bool(forKey: Self.enabledKey)
            && !defaults.bool(forKey: "unifiedCloudReactivationRequired.v1")
    }
    var isAvailable: Bool { identifier != nil }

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

    /// UI mode changes can wait; security invalidation must never wait for a timer.
    func setEnabledFromUI(_ enabled: Bool) {
        if self === Self.shared {
            let coordinator = CalendarCoordinator.shared
            guard !coordinator.timerSession.hasStarted,
                  coordinator.timerSession.pendingCompletion == nil,
                  coordinator.sharedFocus?.pending != true,
                  coordinator.sharedFocus?.busy != true,
                  coordinator.sharedFocus?.state?.terminal != false else { return }
        }
        if enabled { defaults.removeObject(forKey: "unifiedCloudReactivationRequired.v1") }
        setEnabled(enabled)
    }

    func setEnabled(_ enabled: Bool) {
        if self === Self.shared, !enabled {
            CalendarCoordinator.shared.sharedFocus?.suspendForAccountChange()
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
        if !isAvailable {
            syncState = .unavailable
            status = String(localized: "iCloud indisponible")
        } else if enabled {
            if self === Self.shared { CalendarCoordinator.shared.enableUnifiedCloudIfIdle() }
            syncState = .pending
            status = String(localized: "Synchronisation en attente")
            beginPolling()
        } else {
            syncState = .disabled
            status = String(localized: "Synchronisation désactivée ; données locales conservées")
        }
    }

    func scheduleSync(immediate: Bool = false) {
        guard isEnabled, isAvailable, container != nil else { return }
        if immediate {
            consecutiveFailures = 0
            nextAutoAttemptAt = serverRetryNotBeforeUptime.map {
                Date.now.addingTimeInterval(max(0, $0 - uptime()))
            } ?? .distantPast
        }
        debounceTask?.cancel()
        debounceTask = Task { [weak self] in
            if !immediate {
                do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
            }
            guard !Task.isCancelled else { return }
            await self?.synchronize(source: immediate ? .manual : .event)
        }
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
                self.handleAccountChange()
            }
        }
    }

    func handleAccountChange() {
        guard defaults.bool(forKey: Self.enabledKey) else { return }
        defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
        setEnabled(false)
        syncState = .accountChanged
        status = String(localized: "Compte iCloud modifié")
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
        guard polling == nil else { return }
        polling = Task { [weak self] in
            while !Task.isCancelled {
                await self?.synchronize(source: .polling)
                guard let self, !Task.isCancelled else { return }
                let delay = min(300.0, max(15.0, nextAutoAttemptAt.timeIntervalSinceNow))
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
        if source != .manual, let serverRetryNotBeforeUptime {
            if uptime() < serverRetryNotBeforeUptime { return }
        } else if source != .manual && Date.now < nextAutoAttemptAt {
            return
        }
        if source == .manual {
            consecutiveFailures = 0
            nextAutoAttemptAt = .distantPast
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
            let owner = (identifier ?? "") + ":" + (try await transport.owner())
            guard generation == revision && isEnabled && !Task.isCancelled else { return }
            if let previousOwner = defaults.string(forKey: Self.ownerKey), previousOwner != owner {
                defaults.set(true, forKey: "unifiedCloudReactivationRequired.v1")
                setEnabled(false)
                defaults.removeObject(forKey: Self.legacyBaselineKey)
                defaults.removeObject(forKey: Self.archiveUpgradeOwnerKey)
                defaults.removeObject(forKey: Self.lastSyncedAtKey)
                lastSyncedAt = nil
                try? FileManager.default.removeItem(at: baselineURL)
                defaults.removeObject(forKey: Self.ownerKey)
                syncState = .accountChanged
                status = String(localized: "Le compte iCloud a changé. Les données locales sont conservées. Réactive explicitement pour fusionner avec ce compte.")
                return
            }
            defaults.set(owner, forKey: Self.ownerKey)
            if self === Self.shared { CalendarCoordinator.shared.enableUnifiedCloudIfIdle() }

            let baselineURL = self.baselineURL
            for attempt in 0...1 {
                let remote = try await transport.fetch()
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
                    let baseline = Self.readBaseline(at: baselineURL)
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
                        try await transport.upload(merged)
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
                reviewedLocal = nil; reviewedRemote = nil
                conflicts = []
                conflictDetails = []
                consecutiveFailures = 0
                nextAutoAttemptAt = .distantPast
                serverRetryNotBeforeUptime = nil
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
        consecutiveFailures += 1
        let backoff = min(600.0, 60.0 * pow(2.0, Double(min(consecutiveFailures - 1, 4))))

        if let transportError = error as? CloudTransportError {
            switch transportError {
            case .notAuthenticated:
                nextAutoAttemptAt = Date.now.addingTimeInterval(max(backoff, 300))
                syncState = .waitingForAccount
                status = transportError.localizedDescription
                return
            case .quotaExceeded:
                nextAutoAttemptAt = Date.now.addingTimeInterval(900)
                syncState = .quotaExceeded
                status = transportError.localizedDescription
                return
            case .rateLimited(let retryAfter):
                let delay = max(retryAfter.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0, 60)
                setServerRetryNotBefore(retryAfter)
                let retryAt = Date.now.addingTimeInterval(delay)
                nextAutoAttemptAt = retryAt
                syncState = .rateLimited(retryAt: retryAt)
                status = String(localized: "iCloud est temporairement occupé. Prochain essai vers ") + retryAt.formatted(date: .omitted, time: .shortened)
                return
            case .networkUnavailable:
                nextAutoAttemptAt = Date.now.addingTimeInterval(backoff)
                syncState = .offline
                status = transportError.localizedDescription
                return
            case .serverRecordChanged:
                nextAutoAttemptAt = Date.now.addingTimeInterval(15)
                syncState = .pending
                status = String(localized: "Un autre appareil vient de modifier iCloud. Nouvelle tentative automatique bientôt.")
                return
            case .invalidArchive(let reason):
                nextAutoAttemptAt = Date.now.addingTimeInterval(backoff)
                syncState = .error(reason)
                status = String(localized: "Synchronisation en attente : \(reason) Les données restent locales ; réessai automatique.")
                return
            }
        }

        if let ckError = error as? CKError {
            switch ckError.code {
            case .notAuthenticated, .accountTemporarilyUnavailable:
                nextAutoAttemptAt = Date.now.addingTimeInterval(max(backoff, 300))
                syncState = .waitingForAccount
                status = CloudTransportError.notAuthenticated.localizedDescription
                return
            case .quotaExceeded:
                nextAutoAttemptAt = Date.now.addingTimeInterval(900)
                syncState = .quotaExceeded
                status = CloudTransportError.quotaExceeded.localizedDescription
                return
            case .requestRateLimited, .zoneBusy, .serviceUnavailable:
                let retryAfter = ckError.retryAfterSeconds
                let delay = max(retryAfter.flatMap { $0.isFinite && $0 > 0 ? $0 : nil } ?? 0, 60)
                setServerRetryNotBefore(retryAfter)
                let retryAt = Date.now.addingTimeInterval(delay)
                nextAutoAttemptAt = retryAt
                syncState = .rateLimited(retryAt: retryAt)
                status = String(localized: "iCloud est temporairement occupé. Prochain essai vers ") + retryAt.formatted(date: .omitted, time: .shortened)
                return
            case .networkUnavailable, .networkFailure:
                nextAutoAttemptAt = Date.now.addingTimeInterval(backoff)
                syncState = .offline
                status = CloudTransportError.networkUnavailable.localizedDescription
                return
            case .serverRecordChanged:
                nextAutoAttemptAt = Date.now.addingTimeInterval(15)
                syncState = .pending
                status = String(localized: "Un autre appareil vient de modifier iCloud. Nouvelle tentative automatique bientôt.")
                return
            default:
                break
            }
        }

        nextAutoAttemptAt = Date.now.addingTimeInterval(backoff)
        syncState = .error(error.localizedDescription)
        status = String(localized: "Synchronisation en attente : \(error.localizedDescription) Les données restent locales ; réessai automatique.")
    }

    private func setServerRetryNotBefore(_ retryAfter: TimeInterval?) {
        guard let retryAfter, retryAfter.isFinite, retryAfter > 0 else {
            serverRetryNotBeforeUptime = nil
            return
        }
        serverRetryNotBeforeUptime = uptime() + retryAfter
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
