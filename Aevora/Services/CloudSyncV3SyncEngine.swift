import CloudKit
import Foundation
import OSLog

/// CKSyncEngine adapter for passive V3 replication in a user's private database.
/// Shared Focus commands and business receipts remain outside this engine.
actor CloudSyncV3SyncEngine: CKSyncEngineDelegate {
    private static let signposter = OSSignposter(
        subsystem: Bundle.main.bundleIdentifier ?? "com.theonoel.Aevora",
        category: "iCloudSync"
    )

    static let recordType = "AevoraSyncV3Record"
    static let controlZoneName = "AevoraCloudSyncV3Control"
    static let dataZoneName = "AevoraCloudSyncV3Data"
    static let controlZoneID = CKRecordZone.ID(
        zoneName: controlZoneName,
        ownerName: CKCurrentUserDefaultName
    )
    static let dataZoneID = CKRecordZone.ID(
        zoneName: dataZoneName,
        ownerName: CKCurrentUserDefaultName
    )
    private static let payloadKey = "payload"
    private static let kindKey = "recordKind"
    private static let versionKey = "formatVersion"

    struct ReceivedChanges: Equatable, Sendable {
        let inboxIdentityKeys: [String]
        let inboxDeletionKeys: [String]

        var isEmpty: Bool { inboxIdentityKeys.isEmpty && inboxDeletionKeys.isEmpty }
    }

    struct ZoneRecoveryChanges {
        let databaseChanges: [CKSyncEngine.PendingDatabaseChange]
        let recordChanges: [CKSyncEngine.PendingRecordZoneChange]
    }

    enum SyncError: Error, Equatable, Sendable {
        case privateDatabaseRequired
        case accountScopeMismatch
        case notStarted
        case invalidRecordArchive
        case missingPendingPayload
        case unsupportedPendingDelete
        case unknownPendingChange
        case checkpointBlocked
        case conflictingServerRecord
        case confirmationTimedOut
        case newerFormat
    }

    typealias ChangeHandler = @Sendable (ReceivedChanges) async -> Void
    typealias ErrorHandler = @Sendable (String) async -> Void
    typealias ZoneReadyHandler = @Sendable () async -> Void

    private struct PendingWaiter {
        let identities: [String]
        var records: [String: CKRecord]
        var timeoutTask: Task<Void, Never>?
        let continuation: CheckedContinuation<[CKRecord], Error>
    }

    private static let recordConfirmationTimeout: Duration = .seconds(30)

    private let scope: CloudSyncV3Journal.Scope
    private let journal: CloudSyncV3Journal
    private let container: CKContainer
    private let onReceivedChanges: ChangeHandler
    private let onError: ErrorHandler
    private let onRequiredZonesReady: ZoneReadyHandler

    private var engine: CKSyncEngine?
    private var isStarting = false
    private var isActive = false
    private var bufferedModifications: [String: CloudSyncV3Journal.StoredRecord] = [:]
    private var bufferedDeletions: [String: CloudSyncV3Journal.RecordIdentity] = [:]
    private var bufferedAcknowledgements: [CloudSyncV3Journal.RecordIdentity: CKRecord] = [:]
    private var conflictedOutboxIdentities = Set<CloudSyncV3Journal.RecordIdentity>()
    private var refetchedConflictIdentities = Set<CloudSyncV3Journal.RecordIdentity>()
    private var readyZoneIDs = Set<CKRecordZone.ID>()
    private var didNotifyZonesReady = false
    private var checkpointBlocked = false
    private var pendingWaiters: [UUID: PendingWaiter] = [:]

    init(
        scope: CloudSyncV3Journal.Scope,
        journal: CloudSyncV3Journal,
        onReceivedChanges: @escaping ChangeHandler,
        onError: @escaping ErrorHandler = { _ in },
        onRequiredZonesReady: @escaping ZoneReadyHandler = {}
    ) throws {
        guard scope.databaseIdentifier == "private" else {
            throw SyncError.privateDatabaseRequired
        }
        self.scope = scope
        self.journal = journal
        container = CKContainer(identifier: scope.containerIdentifier)
        self.onReceivedChanges = onReceivedChanges
        self.onError = onError
        self.onRequiredZonesReady = onRequiredZonesReady
    }

    /// Loads the scope-bound checkpoint and restores journaled saves into the engine.
    func start() async throws {
        guard engine == nil, !isStarting else { return }
        isStarting = true
        defer { isStarting = false }

        let currentOwner = try await container.userRecordID().recordName
        guard currentOwner == scope.ownerRecordName else {
            throw SyncError.accountScopeMismatch
        }

        let recovery = try await journal.recoveryState()
        if !recovery.inboxIdentityKeys.isEmpty || !recovery.inboxDeletionKeys.isEmpty {
            await onReceivedChanges(ReceivedChanges(
                inboxIdentityKeys: recovery.inboxIdentityKeys,
                inboxDeletionKeys: recovery.inboxDeletionKeys
            ))
        }

        let stateSerialization = try recovery.engineState.map(CloudSyncV3Journal.decodeEngineState)
        var configuration = CKSyncEngine.Configuration(
            database: container.privateCloudDatabase,
            stateSerialization: stateSerialization,
            delegate: self
        )
        // A zone subscription is routed by the app delegate and explicitly calls
        // fetchChanges(). Avoid CKSyncEngine's database-wide subscription here.
        configuration.subscriptionID = nil
        configuration.automaticallySync = true
        let syncEngine = CKSyncEngine(configuration)
        engine = syncEngine
        isActive = true
        readyZoneIDs = recovery.requiredZonesReady
            ? Set([Self.controlZoneID, Self.dataZoneID]) : []
        didNotifyZonesReady = recovery.requiredZonesReady

        do {
            let replay = try Self.pendingChangesToReplay(
                outboxIdentities: recovery.outboxIdentities,
                existingChanges: syncEngine.state.pendingRecordZoneChanges
            )
            if !replay.isEmpty {
                syncEngine.state.add(pendingRecordZoneChanges: replay)
            }
            let requiredZones = [Self.controlZoneID, Self.dataZoneID]
            let pendingDatabaseChanges = syncEngine.state.pendingDatabaseChanges
            guard !pendingDatabaseChanges.contains(where: { change in
                if case .deleteZone(let zoneID) = change { return Self.isRequiredZone(zoneID) }
                return false
            }) else { throw SyncError.unsupportedPendingDelete }
            let pendingZoneIDs = Set(pendingDatabaseChanges.compactMap { change -> CKRecordZone.ID? in
                guard case .saveZone(let zone) = change else { return nil }
                return zone.zoneID
            })
            let zoneSaves = requiredZones.filter { !recovery.requiredZonesReady && !pendingZoneIDs.contains($0) }
                .map { CKSyncEngine.PendingDatabaseChange.saveZone(CKRecordZone(zoneID: $0)) }
            if !zoneSaves.isEmpty {
                syncEngine.state.add(pendingDatabaseChanges: zoneSaves)
            }
        } catch {
            isActive = false
            await syncEngine.cancelOperations()
            engine = nil
            throw error
        }
    }

    /// Persists the complete record before CKSyncEngine is told to send it.
    /// Calling this before start is safe; start replays the outbox.
    func enqueue(_ record: CKRecord) async throws {
        try await enqueue(contentsOf: [record])
    }

    /// Commits a group of immutable records through one journal index replacement.
    func enqueue(contentsOf records: [CKRecord]) async throws {
        guard !records.isEmpty else { return }
        let stored = try records.map { record -> CloudSyncV3Journal.StoredRecord in
            try Self.validateV3Record(record)
            return try Self.store(record)
        }
        try await journal.enqueue(contentsOf: stored)
        guard isActive, let engine else { return }
        engine.state.add(pendingRecordZoneChanges: stored.map { .saveRecord($0.identity.cloudKitRecordID) })
    }

    /// Waits until CKSyncEngine confirms every durable V3 record in this batch.
    /// Recoverable CloudKit failures remain pending inside CKSyncEngine.
    func enqueueAndWait(contentsOf records: [CKRecord]) async throws -> [CKRecord] {
        guard isActive, let engine else { throw SyncError.notStarted }
        guard !records.isEmpty else { return [] }
        let stored = try records.map { record -> CloudSyncV3Journal.StoredRecord in
            try Self.validateV3Record(record)
            return try Self.store(record)
        }
        let signpostID = Self.signposter.makeSignpostID()
        let signpostState = Self.signposter.beginInterval(
            "Archive Records Save", id: signpostID,
            "records \(stored.count, privacy: .public)"
        )
        var outcome = "failed"
        defer {
            Self.signposter.endInterval(
                "Archive Records Save", signpostState,
                "records \(stored.count, privacy: .public), outcome \(outcome, privacy: .public)"
            )
        }
        let identities = stored.map(\.identity)
        var newRecords: [CloudSyncV3Journal.StoredRecord] = []
        for value in stored {
            guard value.identity.recordName == CloudSyncV3Manifest.recordName,
                  conflictedOutboxIdentities.contains(value.identity) else {
                newRecords.append(value)
                continue
            }
            guard refetchedConflictIdentities.remove(value.identity) != nil else {
                throw CloudTransportError.serverRecordChanged
            }
            try await journal.replaceConflictedOutboxRecord(value)
        }
        try await journal.enqueue(contentsOf: newRecords)
        let waiterID = UUID()
        let keys = identities.map(\.storageKey)
        do {
            let saved = try await withCheckedThrowingContinuation { continuation in
                let timeoutTask = Task { [weak self] in
                    do { try await Task.sleep(for: Self.recordConfirmationTimeout) }
                    catch { return }
                    await self?.timeoutWaiter(waiterID)
                }
                pendingWaiters[waiterID] = PendingWaiter(
                    identities: keys,
                    records: [:],
                    timeoutTask: timeoutTask,
                    continuation: continuation
                )
                engine.state.add(pendingRecordZoneChanges: identities.map { .saveRecord($0.cloudKitRecordID) })
            }
            outcome = "confirmed"
            return saved
        } catch is CancellationError {
            outcome = "cancelled"
            throw CancellationError()
        } catch {
            throw error
        }
    }

    func stop() async {
        isActive = false
        readyZoneIDs.removeAll(keepingCapacity: true)
        if let engine {
            await engine.cancelOperations()
            self.engine = nil
        }
        failAllWaiters(with: CancellationError())
    }

    /// Pushes are invalidation signals; this re-fetches only the dedicated V3 zone.
    func fetchChanges() async throws {
        guard isActive, let engine else { throw SyncError.notStarted }
        guard readyZoneIDs.contains(Self.controlZoneID) else { return }
        try await engine.fetchChanges(CKSyncEngine.FetchChangesOptions(scope: .zoneIDs([Self.controlZoneID])))
    }

    func requiredZonesReady() async throws -> Bool {
        try await journal.recoveryState().requiredZonesReady
    }

    func nextFetchChangesOptions(
        _ context: CKSyncEngine.FetchChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.FetchChangesOptions {
        var options = context.options
        options.scope = .zoneIDs([Self.controlZoneID])
        return options
    }

    /// Durable part of the delegate's fetched-record callback.
    func recordFetchedChanges(
        _ records: [CKRecord],
        deletions: [CKRecord.ID]
    ) async throws {
        do {
            var modifications: [String: CloudSyncV3Journal.StoredRecord] = [:]
            for record in records {
                guard record.recordType == Self.recordType else { continue }
                try Self.validateV3Record(record)
                guard record.recordID.zoneID.zoneName == Self.controlZoneName,
                      Self.kind(for: record.recordID.recordName) == "manifest" else {
                    throw SyncError.invalidRecordArchive
                }
                let stored = try Self.store(record)
                let key = Self.inboxIdentity(
                    stored.identity,
                    changeTag: record.recordChangeTag,
                    operation: "save"
                )
                modifications[key] = stored
            }

            var removed: [String: CloudSyncV3Journal.RecordIdentity] = [:]
            for recordID in deletions {
                guard recordID.recordName.hasPrefix("archive-v3.") else { continue }
                let identity: CloudSyncV3Journal.RecordIdentity
                do { identity = try CloudSyncV3Journal.RecordIdentity(recordID: recordID) }
                catch { throw SyncError.invalidRecordArchive }
                guard Self.isExpectedV3Identity(identity),
                      identity.zoneName == Self.controlZoneName,
                      Self.kind(for: identity.recordName) == "manifest" else {
                    throw SyncError.invalidRecordArchive
                }
                let key = Self.inboxIdentity(identity, changeTag: nil, operation: "delete")
                removed[key] = identity
            }

            bufferedModifications.merge(modifications) { old, new in old == new ? old : new }
            bufferedDeletions.merge(removed) { old, new in old == new ? old : new }
        } catch {
            checkpointBlocked = true
            throw error
        }
    }

    /// Stores the last fetched batch and its CKSyncEngine checkpoint in one index
    /// replacement, then notifies the domain owner. No CloudKit success event
    /// acknowledges a Shared Focus command receipt.
    func persistCheckpoint(
        _ engineState: Data,
        pendingChanges: [CKSyncEngine.PendingRecordZoneChange]
    ) async throws {
        guard !checkpointBlocked else { throw SyncError.checkpointBlocked }
        let pendingIDs = try Self.pendingSaveIdentities(from: pendingChanges)
        let pendingKeys = Set(pendingIDs.map(\.storageKey))
        let acknowledged = bufferedAcknowledgements.keys.filter { !pendingKeys.contains($0.storageKey) }
        try await journal.commitFetched(
            bufferedModifications,
            deletions: bufferedDeletions,
            engineState: engineState,
            pendingRecordIDs: pendingIDs,
            acknowledgedOutboxIDs: Array(acknowledged),
            requiredZonesReady: readyZoneIDs.isSuperset(of: [Self.controlZoneID, Self.dataZoneID])
        )

        let received = ReceivedChanges(
            inboxIdentityKeys: Array(bufferedModifications.keys),
            inboxDeletionKeys: Array(bufferedDeletions.keys)
        )
        bufferedModifications.removeAll(keepingCapacity: true)
        bufferedDeletions.removeAll(keepingCapacity: true)
        for identity in acknowledged {
            if let record = bufferedAcknowledgements[identity] {
                resolveWaiters(identity, record: record)
                bufferedAcknowledgements.removeValue(forKey: identity)
                conflictedOutboxIdentities.remove(identity)
                refetchedConflictIdentities.remove(identity)
            }
        }
        if !received.isEmpty { await onReceivedChanges(received) }
    }

    /// The domain owner calls this after its local archive merge commits.
    func acknowledgeFetched(_ identities: [String]) async throws {
        try await journal.acknowledgeFetched(contentsOf: identities)
    }

    /// Marks a divergent manifest conflict as safe to replace only after the
    /// transport has fetched the current canonical manifest (or confirmed absence).
    func confirmManifestRefetched() {
        refetchedConflictIdentities.formUnion(conflictedOutboxIdentities)
    }

    /// Rebase a stale manifest on the authoritative server record. CKSyncEngine
    /// must save that exact payload before its durable journal entry is removed.
    func rebaseConflictedManifest(with serverRecord: CKRecord) async throws -> Bool {
        try Self.validateV3Record(serverRecord)
        let identity = try CloudSyncV3Journal.RecordIdentity(recordID: serverRecord.recordID)
        guard identity.recordName == CloudSyncV3Manifest.recordName,
              conflictedOutboxIdentities.contains(identity) else { return false }
        refetchedConflictIdentities.insert(identity)
        try await journal.replaceConflictedOutboxRecord(try Self.store(serverRecord))
        if isActive, let engine {
            engine.state.add(pendingRecordZoneChanges: [.saveRecord(identity.cloudKitRecordID)])
        }
        return true
    }

    func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        guard isActive, !checkpointBlocked,
              readyZoneIDs.isSuperset(of: [Self.controlZoneID, Self.dataZoneID]) else { return nil }

        let scoped = Self.changes(
            syncEngine.state.pendingRecordZoneChanges,
            in: context.options.scope
        )
        guard !scoped.isEmpty else { return nil }

        let hasUnsentImmutableRecords: Bool
        do { hasUnsentImmutableRecords = try await journal.hasOutboxRecords(excludingRecordName: CloudSyncV3Manifest.recordName) }
        catch {
            checkpointBlocked = true
            await report(error)
            return nil
        }
        let allowed = scoped.filter { change in
            guard case .saveRecord(let recordID) = change else { return false }
            return recordID.recordName != CloudSyncV3Manifest.recordName || !hasUnsentImmutableRecords
        }
        guard !allowed.isEmpty else { return nil }

        if scoped.contains(where: {
            if case .deleteRecord = $0 { return true }
            return false
        }) {
            await onError("Le journal V3 passif ne prend pas en charge les suppressions CloudKit.")
            return nil
        }

        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: allowed) { [weak self] recordID in
            guard let self else { return nil }
            do {
                return try await self.recordToSave(for: recordID)
            } catch {
                await self.report(error)
                return nil
            }
        }
    }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        switch event {
        case .fetchedRecordZoneChanges(let changes):
            do {
                try await recordFetchedChanges(
                    changes.modifications.map(\.record),
                    deletions: changes.deletions.map(\.recordID)
                )
            } catch {
                await report(error)
            }

        case .stateUpdate(let update):
            do {
                let serialized = try CloudSyncV3Journal.encodeEngineState(update.stateSerialization)
                try await persistCheckpoint(
                    serialized,
                    pendingChanges: syncEngine.state.pendingRecordZoneChanges
                )
            } catch {
                checkpointBlocked = true
                failAllWaiters(with: error)
                isActive = false
                await syncEngine.cancelOperations()
                self.engine = nil
                await report(error)
            }

        case .sentRecordZoneChanges(let changes):
            do {
                try await recordSentChanges(changes.savedRecords, failedSaves: changes.failedRecordSaves)
            } catch {
                checkpointBlocked = true
                isActive = false
                await syncEngine.cancelOperations()
                self.engine = nil
                failAllWaiters(with: error)
                await report(error)
            }

        case .sentDatabaseChanges(let changes):
            for zone in changes.savedZones where Self.isRequiredZone(zone.zoneID) {
                readyZoneIDs.insert(zone.zoneID)
            }
            for failed in changes.failedZoneSaves where Self.isRequiredZone(failed.zone.zoneID) {
                do {
                    // CKError.Code has no zoneAlreadyExists case. Verify the
                    // server state before treating a failed save as an
                    // idempotent success; a missing zone is re-enqueued.
                    guard try await container.userRecordID().recordName == scope.ownerRecordName else {
                        throw SyncError.accountScopeMismatch
                    }
                    _ = try await container.privateCloudDatabase.recordZone(for: failed.zone.zoneID)
                    guard try await container.userRecordID().recordName == scope.ownerRecordName else {
                        throw SyncError.accountScopeMismatch
                    }
                    readyZoneIDs.insert(failed.zone.zoneID)
                } catch let error as CKError where error.code == .zoneNotFound {
                    do {
                        try await markRequiredZoneUnavailable(failed.zone.zoneID)
                        ensureRequiredZoneSaveIsPending(failed.zone.zoneID, on: syncEngine)
                    } catch {
                        await blockEngine(after: error, syncEngine: syncEngine)
                    }
                } catch {
                    do {
                        try await markRequiredZoneUnavailable(failed.zone.zoneID)
                    } catch let persistenceError {
                        await blockEngine(after: persistenceError, syncEngine: syncEngine)
                    }
                    await report(error)
                }
            }
            for (zoneID, error) in changes.failedZoneDeletes where Self.isRequiredZone(zoneID) {
                await report(error)
            }
            if readyZoneIDs.isSuperset(of: [Self.controlZoneID, Self.dataZoneID]) {
                do { try await journal.markRequiredZonesReady() }
                catch {
                    checkpointBlocked = true
                    isActive = false
                    await syncEngine.cancelOperations()
                    self.engine = nil
                    failAllWaiters(with: error)
                    await report(error)
                }
                if isActive, !didNotifyZonesReady {
                    didNotifyZonesReady = true
                    await onRequiredZonesReady()
                }
            }

        case .accountChange:
            // Preserve the old account journal and require explicit reactivation.
            isActive = false
            await syncEngine.cancelOperations()
            self.engine = nil
            readyZoneIDs.removeAll(keepingCapacity: true)
            failAllWaiters(with: SyncError.accountScopeMismatch)
            await report(SyncError.accountScopeMismatch)

        default: break
        }
    }

    func recordSentChanges(
        _ savedRecords: [CKRecord],
        failedSaves: [CKSyncEngine.Event.SentRecordZoneChanges.FailedRecordSave]
    ) async throws {
        for record in savedRecords {
            guard record.recordType == Self.recordType else { continue }
            try Self.validateV3Record(record)
            let identity = try CloudSyncV3Journal.RecordIdentity(recordID: record.recordID)
            guard let stored = try await journal.loadOutboxRecord(identity),
                  try Self.matchesDomainPayload(record, stored: stored) else {
                throw SyncError.missingPendingPayload
            }
            bufferedAcknowledgements[identity] = record
        }

        for failure in failedSaves {
            try await recordFailedSave(failure.record, error: failure.error)
        }
    }

    /// Applies CloudKit's failure policy to one record without requiring a
    /// synthetic CKSyncEngine event, whose initializer is intentionally private.
    func recordFailedSave(_ record: CKRecord, error: CKError) async throws {
        guard record.recordType == Self.recordType else {
            await report(error)
            return
        }
        try Self.validateV3Record(record)
        if error.code == .serverRecordChanged {
            guard let serverRecord = error.serverRecord else {
                throw SyncError.conflictingServerRecord
            }
            try Self.validateV3Record(serverRecord)
            let identity = try CloudSyncV3Journal.RecordIdentity(recordID: record.recordID)
            guard try CloudSyncV3Journal.RecordIdentity(recordID: serverRecord.recordID) == identity else {
                throw SyncError.conflictingServerRecord
            }
            guard let stored = try await journal.loadOutboxRecord(identity) else {
                throw SyncError.missingPendingPayload
            }
            if try Self.matchesDomainPayload(serverRecord, stored: stored) {
                bufferedAcknowledgements[identity] = serverRecord
            } else if identity.recordName == CloudSyncV3Manifest.recordName {
                // This is a true concurrent update. The service must fetch the
                // current manifest, merge by identity, and enqueue the result.
                conflictedOutboxIdentities.insert(identity)
                refetchedConflictIdentities.remove(identity)
                failWaiters(for: identity, with: CloudTransportError.serverRecordChanged)
            } else {
                throw SyncError.conflictingServerRecord
            }
        } else {
            if error.code == .zoneNotFound {
                let zoneID = record.recordID.zoneID
                try await markRequiredZoneUnavailable(zoneID)
                if let engine {
                    let recovery = Self.zoneNotFoundRecoveryChanges(for: record.recordID)
                    for change in recovery.databaseChanges {
                        if case .saveZone(let zone) = change {
                            ensureRequiredZoneSaveIsPending(zone.zoneID, on: engine)
                        }
                    }
                    for change in recovery.recordChanges {
                        if case .saveRecord(let recordID) = change {
                            ensureRecordSaveIsPending(recordID, on: engine)
                        }
                    }
                }
                let identity = try CloudSyncV3Journal.RecordIdentity(recordID: record.recordID)
                failWaiters(for: identity, with: CloudTransportError.networkUnavailable)
                return
            }
            // CKSyncEngine keeps recoverable changes pending and honors retryAfter.
            let identity = try CloudSyncV3Journal.RecordIdentity(recordID: record.recordID)
            failWaiters(for: identity, with: error)
            await report(error)
        }
    }

    static func changes(
        _ changes: [CKSyncEngine.PendingRecordZoneChange],
        in scope: CKSyncEngine.SendChangesOptions.Scope
    ) -> [CKSyncEngine.PendingRecordZoneChange] {
        changes.filter { scope.contains($0) }
    }

    static func zoneNotFoundRecoveryChanges(for recordID: CKRecord.ID) -> ZoneRecoveryChanges {
        guard isRequiredZone(recordID.zoneID) else {
            return ZoneRecoveryChanges(databaseChanges: [], recordChanges: [])
        }
        return ZoneRecoveryChanges(
            databaseChanges: [.saveZone(CKRecordZone(zoneID: recordID.zoneID))],
            recordChanges: [.saveRecord(recordID)]
        )
    }

    static func pendingSaveIdentities(
        from changes: [CKSyncEngine.PendingRecordZoneChange]
    ) throws -> [CloudSyncV3Journal.RecordIdentity] {
        try changes.map { change in
            switch change {
            case .saveRecord(let recordID):
                try CloudSyncV3Journal.RecordIdentity(recordID: recordID)
            case .deleteRecord:
                throw SyncError.unsupportedPendingDelete
            @unknown default:
                throw SyncError.unknownPendingChange
            }
        }
    }

    static func pendingChangesToReplay(
        outbox: [String: CloudSyncV3Journal.StoredRecord],
        existingChanges: [CKSyncEngine.PendingRecordZoneChange]
    ) throws -> [CKSyncEngine.PendingRecordZoneChange] {
        let existingIDs = try pendingSaveIdentities(from: existingChanges)
        let existingKeys = Set(existingIDs.map(\.storageKey))
        let pendingKeys = Set(outbox.keys)

        for record in outbox.values { try validateV3StoredRecord(record) }

        guard existingKeys.isSubset(of: pendingKeys) else {
            throw SyncError.missingPendingPayload
        }

        return outbox.values
            .filter { !existingKeys.contains($0.identity.storageKey) }
            .sorted { $0.identity.storageKey < $1.identity.storageKey }
            .map { .saveRecord($0.identity.cloudKitRecordID) }
    }

    static func inboxIdentity(
        _ identity: CloudSyncV3Journal.RecordIdentity,
        changeTag: String?,
        operation: String
    ) -> String {
        let revision = Data((changeTag ?? "unknown").utf8).base64EncodedString()
        return "\(operation).\(identity.storageKey).\(revision)"
    }

    static func pendingChangesToReplay(
        outboxIdentities: [CloudSyncV3Journal.RecordIdentity],
        existingChanges: [CKSyncEngine.PendingRecordZoneChange]
    ) throws -> [CKSyncEngine.PendingRecordZoneChange] {
        let keys = outboxIdentities.map(\.storageKey)
        guard Set(keys).count == keys.count,
              outboxIdentities.allSatisfy(isExpectedV3Identity) else {
            throw SyncError.invalidRecordArchive
        }
        let existingIDs = try pendingSaveIdentities(from: existingChanges)
        let existingKeys = Set(existingIDs.map(\.storageKey))
        let pendingKeys = Set(keys)
        guard existingKeys.isSubset(of: pendingKeys) else { throw SyncError.missingPendingPayload }
        return outboxIdentities
            .filter { !existingKeys.contains($0.storageKey) }
            .sorted { $0.storageKey < $1.storageKey }
            .map { .saveRecord($0.cloudKitRecordID) }
    }

    static func store(_ record: CKRecord) throws -> CloudSyncV3Journal.StoredRecord {
        let identity = try CloudSyncV3Journal.RecordIdentity(recordID: record.recordID)
        let payload = try NSKeyedArchiver.archivedData(
            withRootObject: record,
            requiringSecureCoding: true
        )
        return try CloudSyncV3Journal.StoredRecord(
            identity: identity,
            recordType: record.recordType,
            payload: payload
        )
    }

    static func materialize(_ stored: CloudSyncV3Journal.StoredRecord) throws -> CKRecord {
        guard let record = try NSKeyedUnarchiver.unarchivedObject(
            ofClass: CKRecord.self,
            from: stored.payload
        ), record.recordType == stored.recordType,
           record.recordID.recordName == stored.identity.recordName,
           record.recordID.zoneID.zoneName == stored.identity.zoneName,
           record.recordID.zoneID.ownerName == stored.identity.zoneOwnerName else {
            throw SyncError.invalidRecordArchive
        }
        return record
    }

    private func recordToSave(for recordID: CKRecord.ID) async throws -> CKRecord? {
        let identity = try CloudSyncV3Journal.RecordIdentity(recordID: recordID)
        guard let stored = try await journal.loadOutboxRecord(identity) else {
            throw SyncError.missingPendingPayload
        }
        try Self.validateV3StoredRecord(stored)
        return try Self.materialize(stored)
    }

    static func isExpectedV3Identity(_ identity: CloudSyncV3Journal.RecordIdentity) -> Bool {
        guard identity.zoneOwnerName == CKCurrentUserDefaultName,
              let kind = kind(for: identity.recordName) else { return false }
        return kind == "manifest"
            ? identity.zoneName == controlZoneName
            : identity.zoneName == dataZoneName
    }

    private static func isRequiredZone(_ zoneID: CKRecordZone.ID) -> Bool {
        zoneID == controlZoneID || zoneID == dataZoneID
    }

    private func ensureRequiredZoneSaveIsPending(_ zoneID: CKRecordZone.ID, on syncEngine: CKSyncEngine) {
        guard !syncEngine.state.pendingDatabaseChanges.contains(where: { change in
            guard case .saveZone(let zone) = change else { return false }
            return zone.zoneID == zoneID
        }) else { return }
        syncEngine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: zoneID))])
    }

    private func markRequiredZoneUnavailable(_ zoneID: CKRecordZone.ID) async throws {
        guard Self.isRequiredZone(zoneID) else { throw SyncError.invalidRecordArchive }
        readyZoneIDs.remove(zoneID)
        try await journal.markRequiredZonesNotReady()
    }

    private func blockEngine(after error: Error, syncEngine: CKSyncEngine) async {
        checkpointBlocked = true
        isActive = false
        await syncEngine.cancelOperations()
        self.engine = nil
        failAllWaiters(with: error)
        await report(error)
    }

    private func ensureRecordSaveIsPending(_ recordID: CKRecord.ID, on syncEngine: CKSyncEngine) {
        guard !syncEngine.state.pendingRecordZoneChanges.contains(where: { change in
            guard case .saveRecord(let pendingID) = change else { return false }
            return pendingID == recordID
        }) else { return }
        syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
    }

    static func kind(for recordName: String) -> String? {
        if recordName == CloudSyncV3Manifest.recordName { return "manifest" }
        let parts = recordName.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.first == "archive-v3" else { return nil }
        if parts.count == 5, parts[1] == "index" {
            guard let level = Int(parts[2]), (0...16).contains(level),
                  parts[4].count == 64, parts[4].utf8.allSatisfy(isLowerHex),
                  parts[3] == "root" || ((2...64).contains(parts[3].utf8.count)
                    && parts[3].utf8.allSatisfy(isLowerHex)) else { return nil }
            return "index"
        }
        guard parts.count == 4,
              let shardKind = CloudSyncV3Shard.Kind(rawValue: parts[1]),
              parts[3].count == 64, parts[3].utf8.allSatisfy(isLowerHex),
              parts[2] == "global" || ((2...32).contains(parts[2].utf8.count)
                && parts[2].utf8.allSatisfy(isLowerHex)) else { return nil }
        let isPreferences = shardKind == .portablePreferences
        guard isPreferences == (parts[2] == "global") else { return nil }
        return shardKind.rawValue
    }

    /// A record written by a newer app must never be reported as corruption.
    static func rejectNewerFormat(_ record: CKRecord) throws {
        if let version = record[versionKey] as? Int64,
           version > Int64(CloudSyncV3Manifest.currentFormatVersion) {
            throw SyncError.newerFormat
        }
    }

    static func validateV3Record(_ record: CKRecord) throws {
        try rejectNewerFormat(record)
        let identity: CloudSyncV3Journal.RecordIdentity
        do { identity = try CloudSyncV3Journal.RecordIdentity(recordID: record.recordID) }
        catch { throw SyncError.invalidRecordArchive }
        guard record.recordType == Self.recordType,
              isExpectedV3Identity(identity),
              let kind = kind(for: identity.recordName),
              record[kindKey] as? String == kind,
              record[versionKey] as? Int64 == Int64(CloudSyncV3Manifest.currentFormatVersion),
              let payload = record[payloadKey] as? Data else {
            throw SyncError.invalidRecordArchive
        }
        do {
            switch kind {
            case "manifest":
                guard payload.count <= CloudSyncV3Manifest.maximumPayloadBytes else {
                    throw SyncError.invalidRecordArchive
                }
                let value = try JSONDecoder().decode(CloudSyncV3Manifest.self, from: payload)
                try value.validate()
            case "index":
                guard payload.count <= CloudSyncV3Index.maximumPayloadBytes else {
                    throw SyncError.invalidRecordArchive
                }
                let value = try JSONDecoder().decode(CloudSyncV3Index.self, from: payload)
                try value.validate()
                guard value.recordName == identity.recordName else { throw SyncError.invalidRecordArchive }
            default:
                guard payload.count <= CloudSyncV3Shard.maximumEncodedRecordPayloadBytes else {
                    throw SyncError.invalidRecordArchive
                }
                let value = try JSONDecoder().decode(CloudSyncV3Shard.self, from: payload)
                try value.validate()
                guard value.recordName == identity.recordName else { throw SyncError.invalidRecordArchive }
            }
        } catch {
            throw SyncError.invalidRecordArchive
        }
    }

    private static func validateV3StoredRecord(_ stored: CloudSyncV3Journal.StoredRecord) throws {
        guard stored.recordType == Self.recordType else { throw SyncError.invalidRecordArchive }
        try validateV3Record(materialize(stored))
    }

    private static func matchesDomainPayload(
        _ record: CKRecord,
        stored: CloudSyncV3Journal.StoredRecord
    ) throws -> Bool {
        let expected = try materialize(stored)
        return record.recordType == expected.recordType
            && record.recordID == expected.recordID
            && (record[kindKey] as? String) == (expected[kindKey] as? String)
            && (record[versionKey] as? Int64) == (expected[versionKey] as? Int64)
            && (record[payloadKey] as? Data) == (expected[payloadKey] as? Data)
    }

    private static func isLowerHex(_ byte: UInt8) -> Bool {
        (48...57).contains(byte) || (97...102).contains(byte)
    }

    private func report(_ error: Error) async {
        await onError(String(describing: error))
    }

    private func resolveWaiters(
        _ identity: CloudSyncV3Journal.RecordIdentity,
        record: CKRecord
    ) {
        let key = identity.storageKey
        for waiterID in Array(pendingWaiters.keys) {
            guard var waiter = pendingWaiters[waiterID], waiter.identities.contains(key) else { continue }
            waiter.records[key] = record
            if waiter.records.count == waiter.identities.count {
                pendingWaiters.removeValue(forKey: waiterID)
                waiter.timeoutTask?.cancel()
                let values = waiter.identities.compactMap { waiter.records[$0] }
                waiter.continuation.resume(returning: values)
            } else {
                pendingWaiters[waiterID] = waiter
            }
        }
    }

    private func failWaiters(
        for identity: CloudSyncV3Journal.RecordIdentity,
        with error: Error
    ) {
        let key = identity.storageKey
        for waiterID in Array(pendingWaiters.keys) {
            guard let waiter = pendingWaiters[waiterID], waiter.identities.contains(key) else { continue }
            pendingWaiters.removeValue(forKey: waiterID)
            waiter.timeoutTask?.cancel()
            waiter.continuation.resume(throwing: error)
        }
    }

    private func failAllWaiters(with error: Error) {
        let waiters = pendingWaiters.values
        pendingWaiters.removeAll()
        for waiter in waiters {
            waiter.timeoutTask?.cancel()
            waiter.continuation.resume(throwing: error)
        }
    }

    private func timeoutWaiter(_ waiterID: UUID) {
        guard let waiter = pendingWaiters.removeValue(forKey: waiterID) else { return }
        waiter.continuation.resume(throwing: SyncError.confirmationTimedOut)
    }
}
