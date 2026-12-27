import CloudKit
import Foundation
import OSLog

/// CloudKit transport for the V3 content-addressed archive. Immutable shard and
/// index records are uploaded before the mutable manifest, which is the commit point.
actor CloudSyncV3Transport: CloudArchiveTransporting {
    private static let signposter = OSSignposter(
        subsystem: Bundle.main.bundleIdentifier ?? "com.theonoel.Aevora",
        category: "iCloudSync"
    )

    private static let recordType = "AevoraSyncV3Record"
    private static let payloadKey = "payload"
    private static let kindKey = "recordKind"
    private static let versionKey = "formatVersion"
    // Keep a single response burst bounded while still fetching several records per request.
    private static let maximumFetchBatchCount = 64
    private static let maximumSaveBatchCount = 100
    private static let maximumSaveBatchPayloadBytes = 8_000_000
    private static let maximumSnapshotTransferPayloadBytes = 256_000_000

    private let container: CKContainer
    private let database: CKDatabase
    private let containerIdentifier: String
    private let legacyArchiveReader: CloudLegacyArchiveReader
    private let onEngineChanges: @Sendable () async -> Void
    private var expectedOwner: String?
    private var rootRecord: CKRecord?
    private var cachedSnapshot: CloudSyncV3Snapshot?
    private var cachedArchive: LocalBackup?
    private var archiveCutoverProof: CloudSyncV3CutoverProof?
    private var pendingArchiveCutoverAuthorization: CloudSyncV3CutoverProof?
    private var legacySourceChangeTag: String?
    private var hasObservedLegacySourceChangeTag = false
    private var subscribedAccount: String?
    private var nextSubscriptionAttempt = Date.distantPast
    private var journal: CloudSyncV3Journal?
    private var syncEngine: CloudSyncV3SyncEngine?
    private var journalOwner: String?
    private var pendingInboxAcknowledgements = Set<String>()

    init(identifier: String, onEngineChanges: @escaping @Sendable () async -> Void = {}) {
        let container = CKContainer(identifier: identifier)
        self.container = container
        database = container.privateCloudDatabase
        containerIdentifier = identifier
        legacyArchiveReader = CloudLegacyArchiveReader(identifier: identifier)
        self.onEngineChanges = onEngineChanges
    }

    func owner() async throws -> String {
        let status = try await container.accountStatus()
        if let failure = CloudKitAccountAvailability.failure(for: status) { throw failure }
        do {
            let account = try await container.userRecordID().recordName
            if expectedOwner != account {
                if let syncEngine { await syncEngine.stop() }
                syncEngine = nil
                journal = nil
                journalOwner = nil
                subscribedAccount = nil
                pendingInboxAcknowledgements.removeAll()
                rootRecord = nil
                cachedSnapshot = nil
                cachedArchive = nil
                archiveCutoverProof = nil
                pendingArchiveCutoverAuthorization = nil
                legacySourceChangeTag = nil
                hasObservedLegacySourceChangeTag = false
            }
            expectedOwner = account
            return account
        } catch let error as CKError {
            throw CloudKitTransportErrorMapper.map(error)
        }
    }

    func prepareForSync(owner expectedOwner: String) async throws {
        guard try await owner() == expectedOwner else { throw CloudTransportError.accountChanged }
        try await ensureSyncEngine(owner: expectedOwner)
        if try await syncEngine?.requiredZonesReady() == true {
            await ensureControlSubscription(owner: expectedOwner)
        }
    }

    /// Called by the app's push and foreground invalidation path. CKSyncEngine
    /// fetches only V3 Control changes. Before the cutover proof is committed,
    /// legacy data remains readable for additive migration; after proof, no
    /// V1/V2 record or change tag is read.
    func fetchChanges() async throws {
        let operationOwner = try await owner()
        try await prepareForSync(owner: operationOwner)
        guard let syncEngine else { throw CloudSyncV3SyncEngine.SyncError.notStarted }
        try await syncEngine.fetchChanges()
        try await ensureCurrentAccount(expectedOwner: operationOwner)
    }

    func usesIncrementalChanges() async -> Bool { true }

    func archiveV3MigrationStatus(owner operationOwner: String) async throws -> CloudArchiveV3MigrationStatus {
        guard try await owner() == operationOwner else { throw CloudTransportError.accountChanged }
        guard let record = try await fetchOptionalRecord(
            CloudSyncV3Manifest.recordName,
            zoneID: CloudSyncV3SyncEngine.controlZoneID,
            expectedOwner: operationOwner
        ) else {
            if archiveCutoverProof != nil {
                throw CloudTransportError.invalidArchive(
                    String(localized: "Le marqueur de migration iCloud V3 est introuvable. Aucune donnée distante n’a été modifiée.")
                )
            }
            return .reviewRequired
        }
        let manifest = try decodeManifestRecord(record, zoneID: CloudSyncV3SyncEngine.controlZoneID)
        archiveCutoverProof = manifest.cutoverProof
        guard manifest.cutoverProof != nil else { return .reviewRequired }
        return .complete
    }

    func authorizeArchiveV3Migration(_ proof: CloudSyncV3CutoverProof,
                                     owner operationOwner: String) async throws {
        try proof.validate()
        guard try await owner() == operationOwner else { throw CloudTransportError.accountChanged }
        if case .complete = try await archiveV3MigrationStatus(owner: operationOwner) {
            return
        }
        pendingArchiveCutoverAuthorization = proof
    }

    /// The caller invokes this only after the remote archive has been merged and
    /// committed locally. The journal and engine remain intact across opt-out.
    func acknowledgeRemoteChanges() async throws {
        guard let syncEngine else { throw CloudSyncV3SyncEngine.SyncError.notStarted }
        let identities = pendingInboxAcknowledgements.sorted()
        try await syncEngine.acknowledgeFetched(identities)
        pendingInboxAcknowledgements.subtract(identities)
    }

    func stop() async {
        await syncEngine?.stop()
        syncEngine = nil
        pendingInboxAcknowledgements.removeAll()
    }

    private func ensureSyncEngine(owner operationOwner: String) async throws {
        if journalOwner == operationOwner, let syncEngine {
            try await syncEngine.start()
            return
        }
        if let syncEngine { await syncEngine.stop() }

        let scope = try CloudSyncV3Journal.Scope(
            containerIdentifier: containerIdentifier,
            databaseIdentifier: "private",
            ownerRecordName: operationOwner,
            protocolVersion: CloudSyncV3Manifest.currentFormatVersion
        )
        let baseDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Aevora/CloudSyncV3", isDirectory: true)
        try FileManager.default.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        let journal = CloudSyncV3Journal(
            scope: scope,
            fileURL: CloudSyncV3Journal.fileURL(baseDirectory: baseDirectory, scope: scope)
        )
        let adapter = try CloudSyncV3SyncEngine(
            scope: scope,
            journal: journal,
            onReceivedChanges: { [onEngineChanges] _ in await onEngineChanges() },
            onRequiredZonesReady: { [weak self, onEngineChanges] in
                await self?.ensureControlSubscription(owner: operationOwner)
                await onEngineChanges()
            }
        )
        self.journal = journal
        syncEngine = adapter
        journalOwner = operationOwner
        pendingInboxAcknowledgements.removeAll()
        do { try await adapter.start() }
        catch {
            syncEngine = nil
            self.journal = nil
            journalOwner = nil
            throw error
        }
    }

    private func captureInboxKeysForCurrentManifest() async throws -> Set<String> {
        guard let journal else { return [] }
        let state = try await journal.recoveryState()
        let identity = try CloudSyncV3Journal.RecordIdentity(
            recordName: CloudSyncV3Manifest.recordName,
            zoneName: CloudSyncV3SyncEngine.controlZoneName
        )
        let savePrefix = "save.\(identity.storageKey)."
        var keys = Set(state.inboxIdentityKeys.filter { $0.hasPrefix(savePrefix) })
        let deletionKey = CloudSyncV3SyncEngine.inboxIdentity(identity, changeTag: nil, operation: "delete")
        if state.inboxDeletionKeys.contains(deletionKey) { keys.insert(deletionKey) }
        return keys
    }

    private func ensureControlSubscription(owner operationOwner: String) async {
        guard subscribedAccount != operationOwner, Date.now >= nextSubscriptionAttempt else { return }
        do {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            let subscription = CKRecordZoneSubscription(
                zoneID: CloudSyncV3SyncEngine.controlZoneID,
                subscriptionID: CloudChangeChannel.archiveV3Control.rawValue
            )
            subscription.recordType = Self.recordType
            let info = CKSubscription.NotificationInfo()
            info.shouldSendContentAvailable = true
            subscription.notificationInfo = info
            _ = try await database.save(subscription)
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            subscribedAccount = operationOwner
            nextSubscriptionAttempt = .distantPast
        } catch let error as CKError where error.code == .zoneNotFound {
            // Zone creation is managed/retried by CKSyncEngine. Retry subscription
            // as soon as the engine confirms the zones instead of delaying 5 minutes.
            nextSubscriptionAttempt = .distantPast
        } catch {
            nextSubscriptionAttempt = .now.addingTimeInterval(300)
        }
    }

    func fetch(owner operationOwner: String, reusing cachedArchive: LocalBackup?,
               recordChangeTag cachedChangeTag: String?)
        async throws -> CloudArchiveFetch {
        do {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            let coveredInboxKeys = try await captureInboxKeysForCurrentManifest()
            if let manifestRecord = try await fetchOptionalRecord(
                CloudSyncV3Manifest.recordName,
                zoneID: CloudSyncV3SyncEngine.controlZoneID,
                expectedOwner: operationOwner
            ) {
                let result = try await fetchV3Manifest(
                    manifestRecord,
                    zoneID: CloudSyncV3SyncEngine.dataZoneID,
                    isDedicated: true,
                    owner: operationOwner,
                    cachedArchive: cachedArchive,
                    cachedChangeTag: cachedChangeTag,
                    reusableSnapshot: cachedSnapshot
                )
                pendingInboxAcknowledgements.formUnion(coveredInboxKeys)
                return result
            }

            rootRecord = nil
            cachedSnapshot = nil
            if archiveCutoverProof != nil {
                throw CloudTransportError.invalidArchive(
                    String(localized: "Le marqueur de migration iCloud V3 est introuvable. Aucune donnée distante n’a été modifiée.")
                )
            }
            if let oldManifest = try await fetchOptionalRecord(
                CloudSyncV3Manifest.recordName,
                zoneID: CKRecordZone.ID.default,
                expectedOwner: operationOwner
            ) {
                let result = try await fetchV3Manifest(
                    oldManifest,
                    zoneID: CKRecordZone.ID.default,
                    isDedicated: false,
                    owner: operationOwner,
                    cachedArchive: cachedArchive,
                    cachedChangeTag: cachedChangeTag,
                    reusableSnapshot: nil
                )
                pendingInboxAcknowledgements.formUnion(coveredInboxKeys)
                return result
            }

            await syncEngine?.confirmManifestRefetched()
            // The caller's change tag may belong to the V3 manifest. A record
            // change tag only validates a cache for the same legacy record.
            let legacy = try await legacyArchiveReader.fetch(owner: operationOwner, reusing: cachedArchive,
                                                             recordChangeTag: nil)
            legacySourceChangeTag = legacy.recordChangeTag
            hasObservedLegacySourceChangeTag = true
            self.cachedArchive = legacy.archive
            pendingInboxAcknowledgements.formUnion(coveredInboxKeys)
            return CloudArchiveFetch(archive: legacy.archive, recordChangeTag: legacy.recordChangeTag,
                                     usedLegacySource: legacy.archive != nil,
                                     legacySourceChangeTag: legacy.recordChangeTag)
        } catch let error as CKError {
            throw CloudKitTransportErrorMapper.map(error)
        }
    }

    private func fetchV3Manifest(
        _ manifestRecord: CKRecord,
        zoneID: CKRecordZone.ID,
        isDedicated: Bool,
        owner operationOwner: String,
        cachedArchive: LocalBackup?,
        cachedChangeTag: String?,
        reusableSnapshot: CloudSyncV3Snapshot?
    ) async throws -> CloudArchiveFetch {
        let manifest = try decodeManifestRecord(manifestRecord, zoneID: zoneID)
        if isDedicated { rootRecord = manifestRecord }
        else { rootRecord = nil; cachedSnapshot = nil }
        archiveCutoverProof = manifest.cutoverProof
        await syncEngine?.confirmManifestRefetched()
        if isDedicated {
            _ = try await syncEngine?.rebaseConflictedManifest(with: manifestRecord)
        }

        let currentLegacyTag: String?
        let legacySourceChanged: Bool
        let lateLegacyArchive: LocalBackup?
        if manifest.cutoverProof == nil {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            currentLegacyTag = try await legacyArchiveReader.currentRecordChangeTag(owner: operationOwner)
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            legacySourceChanged = currentLegacyTag != manifest.legacySourceChangeTag
            legacySourceChangeTag = currentLegacyTag
            hasObservedLegacySourceChangeTag = true
            if legacySourceChanged {
                let legacy = try await legacyArchiveReader.fetch(owner: operationOwner, reusing: nil, recordChangeTag: nil)
                try await ensureCurrentAccount(expectedOwner: operationOwner)
                guard legacy.recordChangeTag == currentLegacyTag else {
                    throw CloudTransportError.serverRecordChanged
                }
                lateLegacyArchive = legacy.archive
            } else {
                lateLegacyArchive = nil
            }
        } else {
            currentLegacyTag = nil
            legacySourceChanged = false
            lateLegacyArchive = nil
            legacySourceChangeTag = nil
            hasObservedLegacySourceChangeTag = false
        }
        // The app can restart with its durable archive cache intact while this
        // transport's in-memory snapshot cache is empty. Re-encode that baseline
        // so content-addressed records can still be reused across a cold launch.
        // A changed remote record name/digest will never match this baseline and
        // is therefore fetched and validated normally.
        var snapshotForReuse = isDedicated ? reusableSnapshot : nil
        if isDedicated, snapshotForReuse == nil, let cachedArchive {
            snapshotForReuse = try? CloudSyncV3ArchiveCodec.encode(
                cachedArchive, legacySourceChangeTag: manifest.legacySourceChangeTag,
                cutoverProof: manifest.cutoverProof
            )
        }
        if isDedicated, let tag = manifestRecord.recordChangeTag, tag == cachedChangeTag,
           let cachedArchive, let snapshotForReuse {
            cachedSnapshot = snapshotForReuse
            self.cachedArchive = cachedArchive
            return CloudArchiveFetch(archive: cachedArchive, recordChangeTag: tag,
                usedLegacySource: manifest.cutoverProof == nil || lateLegacyArchive != nil,
                legacyArchive: lateLegacyArchive,
                legacySourceChanged: legacySourceChanged, legacySourceChangeTag: currentLegacyTag)
        }

        let signpostID = Self.signposter.makeSignpostID()
        let signpostState = Self.signposter.beginInterval("Archive Snapshot Read", id: signpostID)
        do {
            let snapshot = try await fetchSnapshot(
                manifest: manifest,
                zoneID: zoneID,
                expectedOwner: operationOwner,
                reusing: snapshotForReuse
            )
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            let archive = try CloudSyncV3ArchiveCodec.decode(manifest: manifest,
                indices: snapshot.indices, shards: snapshot.shards)
            Self.signposter.endInterval("Archive Snapshot Read", signpostState,
                "indexes \(snapshot.indices.count, privacy: .public), shards \(snapshot.shards.count, privacy: .public), outcome confirmed")
            cachedSnapshot = isDedicated ? snapshot : nil
            self.cachedArchive = archive
            return CloudArchiveFetch(archive: archive, recordChangeTag: manifestRecord.recordChangeTag,
                usedLegacySource: !isDedicated || manifest.cutoverProof == nil || lateLegacyArchive != nil,
                legacyArchive: lateLegacyArchive,
                legacySourceChanged: legacySourceChanged, legacySourceChangeTag: currentLegacyTag)
        } catch {
            Self.signposter.endInterval("Archive Snapshot Read", signpostState, "outcome failed")
            throw error
        }
    }

    private func decodeManifestRecord(_ record: CKRecord, zoneID: CKRecordZone.ID) throws
        -> CloudSyncV3Manifest {
        do { try CloudSyncV3SyncEngine.rejectNewerFormat(record) }
        catch { throw CloudTransportError.updateRequired }
        guard record.recordType == Self.recordType,
              record.recordID.recordName == CloudSyncV3Manifest.recordName,
              record.recordID.zoneID == zoneID,
              record[Self.kindKey] as? String == "manifest",
              record[Self.versionKey] as? Int64 == Int64(CloudSyncV3Manifest.currentFormatVersion),
              let data = record[Self.payloadKey] as? Data,
              data.count <= CloudSyncV3Manifest.maximumPayloadBytes else {
            throw CloudTransportError.invalidArchive(String(localized: "Le manifeste iCloud V3 est invalide."))
        }
        let manifest = try JSONDecoder().decode(CloudSyncV3Manifest.self, from: data)
        try manifest.validate()
        return manifest
    }

    func upload(_ archive: LocalBackup, owner operationOwner: String) async throws -> String? {
        do {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            guard let syncEngine else { throw CloudSyncV3SyncEngine.SyncError.notStarted }
            guard try await syncEngine.requiredZonesReady() else {
                throw CloudTransportError.networkUnavailable
            }
            let existingProof = cachedSnapshot?.manifest.cutoverProof ?? archiveCutoverProof
            let proof = existingProof ?? pendingArchiveCutoverAuthorization
            guard let proof else { throw CloudTransportError.archiveV3MigrationRequiresReview }
            let sourceChangeTag = hasObservedLegacySourceChangeTag
                ? legacySourceChangeTag : cachedSnapshot?.manifest.legacySourceChangeTag
            let snapshot = try CloudSyncV3ArchiveCodec.encode(archive,
                legacySourceChangeTag: existingProof == nil ? sourceChangeTag : nil,
                cutoverProof: proof)
            let changes = snapshot.changedReferences(comparedTo: cachedSnapshot)
            try await saveImmutableRecords(changes.immutableRecords, engine: syncEngine,
                                           expectedOwner: operationOwner)
            guard let manifestReference = changes.manifestRecord else {
                return rootRecord?.recordChangeTag
            }
            let manifestEncoder = JSONEncoder()
            manifestEncoder.outputFormatting = [.sortedKeys]
            let manifestRecord = try manifestReference.encodedRecord(using: manifestEncoder)
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            if existingProof == nil {
                guard try await legacyArchiveReader.currentRecordChangeTag(owner: operationOwner) == sourceChangeTag else {
                    throw CloudTransportError.serverRecordChanged
                }
            }
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            let value = rootRecord ?? CKRecord(recordType: Self.recordType,
                recordID: CKRecord.ID(recordName: CloudSyncV3Manifest.recordName,
                                      zoneID: CloudSyncV3SyncEngine.controlZoneID))
            value[Self.kindKey] = "manifest" as CKRecordValue
            value[Self.versionKey] = Int64(CloudSyncV3Manifest.currentFormatVersion) as CKRecordValue
            value[Self.payloadKey] = manifestRecord.payload as CKRecordValue
            let saved = try await syncEngine.enqueueAndWait(contentsOf: [value])
            guard let savedManifest = saved.first else {
                throw CloudTransportError.invalidArchive(String(localized: "iCloud n’a pas confirmé le manifeste V3."))
            }
            rootRecord = savedManifest
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            cachedSnapshot = snapshot
            cachedArchive = CloudMerge.prepare(archive)
            archiveCutoverProof = proof
            pendingArchiveCutoverAuthorization = nil
            legacySourceChangeTag = nil
            hasObservedLegacySourceChangeTag = false
            return rootRecord?.recordChangeTag
        } catch CloudSyncV3SyncEngine.SyncError.confirmationTimedOut {
            // The durable outbox remains pending and CKSyncEngine continues its
            // retry cycle; this foreground operation returns a transient status.
            throw CloudTransportError.networkUnavailable
        } catch CloudSyncV3SyncEngine.SyncError.conflictingServerRecord {
            throw CloudTransportError.invalidArchive(String(localized: "Un fragment V3 existant ne correspond pas à son empreinte."))
        } catch let error as CKError {
            throw CloudKitTransportErrorMapper.map(error)
        }
    }

    private func fetchSnapshot(manifest: CloudSyncV3Manifest, zoneID: CKRecordZone.ID,
                               expectedOwner operationOwner: String,
                               reusing previous: CloudSyncV3Snapshot?)
        async throws -> CloudSyncV3Snapshot {
        guard let root = manifest.rootIndex else {
            return CloudSyncV3Snapshot(manifest: manifest, indices: [], shards: [])
        }
        let reuse = CloudSyncV3SnapshotReuse(previous)
        var indexRecords: [String: CloudSyncV3Index] = [:]
        var totalIndexPayloadBytes = 0
        var pending = [root.recordName]
        var requested = Set<String>()
        while !pending.isEmpty {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            let current = pending.filter { requested.insert($0).inserted }
            guard !current.isEmpty else { throw CloudSyncV3ArchiveError.incompleteSnapshot }
            guard current.count <= CloudSyncV3Index.maximumRecordsPerSnapshot - indexRecords.count else {
                throw CloudSyncV3ArchiveError.incompleteSnapshot
            }
            var cachedIndexBytes = 0
            for index in current.compactMap({ reuse.index(named: $0) }) {
                let (nextBytes, overflow) = cachedIndexBytes.addingReportingOverflow(try index.encoded().count)
                guard !overflow,
                      nextBytes <= CloudSyncV3Index.maximumSnapshotPayloadBytes - totalIndexPayloadBytes else {
                    throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : totalIndexPayloadBytes + nextBytes)
                }
                cachedIndexBytes = nextBytes
            }
            let missing = reuse.missingIndexRecordNames(in: current)
            let remainingIndexBytes = CloudSyncV3Index.maximumSnapshotPayloadBytes - totalIndexPayloadBytes - cachedIndexBytes
            var cloudRecords = try await fetchRequiredRecords(
                missing,
                zoneID: zoneID,
                expectedOwner: operationOwner,
                maximumTotalPayloadBytes: remainingIndexBytes,
                maximumRecordPayloadBytes: CloudSyncV3Index.maximumPayloadBytes
            )
            pending.removeAll(keepingCapacity: true)
            for name in current {
                let index: CloudSyncV3Index
                if let cached = reuse.index(named: name) {
                    index = cached
                } else {
                    guard let record = cloudRecords.removeValue(forKey: name),
                          record[Self.kindKey] as? String == "index",
                          record[Self.versionKey] as? Int64 == Int64(CloudSyncV3Index.currentFormatVersion),
                          let payload = record[Self.payloadKey] as? Data,
                          payload.count <= CloudSyncV3Index.maximumPayloadBytes else {
                        throw CloudSyncV3ArchiveError.incompleteSnapshot
                    }
                    index = try JSONDecoder().decode(CloudSyncV3Index.self, from: payload)
                    try index.validate()
                }
                guard index.recordName == name,
                      indexRecords.count < CloudSyncV3Index.maximumRecordsPerSnapshot else {
                    throw CloudSyncV3ArchiveError.incompleteSnapshot
                }
                let (nextIndexBytes, overflow) = totalIndexPayloadBytes.addingReportingOverflow(try index.encoded().count)
                guard !overflow, nextIndexBytes <= CloudSyncV3Index.maximumSnapshotPayloadBytes else {
                    throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : nextIndexBytes)
                }
                totalIndexPayloadBytes = nextIndexBytes
                indexRecords[name] = index
                if index.level > 0 {
                    pending += index.entries.filter { $0.kind == .index }.map(\.recordName)
                }
            }
        }

        let shardNames = Set(indexRecords.values.flatMap { $0.entries }
            .filter { $0.kind == .shard }.map(\.recordName))
        let maximumReferencedShardCount = manifest.kindCounts.reduce(0) { $0 + $1.count }
        guard shardNames.count <= maximumReferencedShardCount else {
            throw CloudSyncV3ArchiveError.incompleteSnapshot
        }
        let orderedShardNames = shardNames.sorted()
        let missingShardNames = reuse.missingShardRecordNames(in: orderedShardNames)
        let cachedShardPayloadBytes = try reuse.cachedShardPayloadBytes(in: orderedShardNames)
        let remainingSnapshotTransferBytes = Self.maximumSnapshotTransferPayloadBytes - cachedShardPayloadBytes
        guard remainingSnapshotTransferBytes >= 0 else {
            throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: cachedShardPayloadBytes)
        }
        var cloudShards: [String: CloudSyncV3Shard] = try await fetchRequiredRecords(
            missingShardNames, zoneID: zoneID,
            expectedOwner: operationOwner,
            maximumTotalPayloadBytes: remainingSnapshotTransferBytes,
            maximumRecordPayloadBytes: CloudSyncV3Shard.maximumEncodedRecordPayloadBytes,
            decode: { record in
                guard record[Self.kindKey] as? String == "shard",
                      record[Self.versionKey] as? Int64 == Int64(CloudSyncV3Shard.currentFormatVersion),
                      let payload = record[Self.payloadKey] as? Data,
                      payload.count <= CloudSyncV3Shard.maximumEncodedRecordPayloadBytes else {
                    throw CloudSyncV3ArchiveError.incompleteSnapshot
                }
                let shard = try JSONDecoder().decode(CloudSyncV3Shard.self, from: payload)
                try shard.validate()
                guard shard.recordName == record.recordID.recordName else {
                    throw CloudSyncV3ArchiveError.incompleteSnapshot
                }
                return shard
            })
        var shards: [CloudSyncV3Shard] = []
        shards.reserveCapacity(shardNames.count)
        for name in orderedShardNames {
            let shard: CloudSyncV3Shard
            if let cached = reuse.shard(named: name) {
                shard = cached
            } else {
                guard let fetched = cloudShards.removeValue(forKey: name) else {
                    throw CloudSyncV3ArchiveError.incompleteSnapshot
                }
                shard = fetched
            }
            guard shard.recordName == name else { throw CloudSyncV3ArchiveError.incompleteSnapshot }
            shards.append(shard)
        }
        return CloudSyncV3Snapshot(manifest: manifest,
            indices: indexRecords.values.sorted { $0.recordName < $1.recordName },
            shards: shards.sorted { $0.recordName < $1.recordName })
    }

    private func saveImmutableRecords(
        _ references: [CloudSyncV3RecordReference],
        engine: CloudSyncV3SyncEngine,
        expectedOwner operationOwner: String
    ) async throws {
        guard !references.isEmpty else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var offset = 0
        while offset < references.count {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            var chunk: [CloudSyncV3Record] = []
            chunk.reserveCapacity(min(Self.maximumSaveBatchCount, references.count - offset))
            var batchBytes = 0
            while offset < references.count, chunk.count < Self.maximumSaveBatchCount {
                let record = try references[offset].encodedRecord(using: encoder)
                let nextBytes = record.payload.count
                guard nextBytes <= Self.maximumSaveBatchPayloadBytes else {
                    throw CloudSyncV3ArchiveError.shardTooLarge(record.recordName, bytes: nextBytes)
                }
                if !chunk.isEmpty, batchBytes + nextBytes > Self.maximumSaveBatchPayloadBytes { break }
                batchBytes += nextBytes
                chunk.append(record)
                offset += 1
            }
            guard !chunk.isEmpty else { throw CloudSyncV3ArchiveError.incompleteSnapshot }
            let values = chunk.map { makeCKRecord($0, zoneID: CloudSyncV3SyncEngine.dataZoneID) }
            _ = try await engine.enqueueAndWait(contentsOf: values)
            try await ensureCurrentAccount(expectedOwner: operationOwner)
        }
    }

    private func makeCKRecord(_ item: CloudSyncV3Record, zoneID: CKRecordZone.ID) -> CKRecord {
        let record = CKRecord(recordType: Self.recordType,
                              recordID: CKRecord.ID(recordName: item.recordName, zoneID: zoneID))
        record[Self.kindKey] = Self.kindName(for: item.kind) as CKRecordValue
        record[Self.versionKey] = Int64(CloudSyncV3Manifest.currentFormatVersion) as CKRecordValue
        record[Self.payloadKey] = item.payload as CKRecordValue
        return record
    }

    private static func kindName(for kind: CloudSyncV3Record.Kind) -> String {
        switch kind {
        case .shard: "shard"
        case .index: "index"
        case .manifest: "manifest"
        }
    }

    private func fetchOptionalRecord(_ name: String, zoneID: CKRecordZone.ID,
                                    expectedOwner operationOwner: String) async throws -> CKRecord? {
        try await ensureCurrentAccount(expectedOwner: operationOwner)
        do {
            let record = try await database.record(for: CKRecord.ID(recordName: name, zoneID: zoneID))
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            return record
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            return nil
        }
    }

    private func fetchRequiredRecords(_ names: [String], zoneID: CKRecordZone.ID,
                                      expectedOwner operationOwner: String,
                                      maximumTotalPayloadBytes: Int? = nil,
                                      maximumRecordPayloadBytes: Int? = nil) async throws -> [String: CKRecord] {
        try await fetchRequiredRecords(
            names, zoneID: zoneID, expectedOwner: operationOwner,
            maximumTotalPayloadBytes: maximumTotalPayloadBytes,
            maximumRecordPayloadBytes: maximumRecordPayloadBytes,
            decode: { $0 }
        )
    }

    /// Decodes each response record before requesting the next batch. This keeps
    /// the full CloudKit response set from coexisting with a full decoded shard set.
    private func fetchRequiredRecords<Value>(_ names: [String], zoneID: CKRecordZone.ID,
                                             expectedOwner operationOwner: String,
                                             maximumTotalPayloadBytes: Int? = nil,
                                             maximumRecordPayloadBytes: Int? = nil,
                                             decode: (CKRecord) throws -> Value) async throws -> [String: Value] {
        guard names.count <= 350_000 else { throw CloudSyncV3ArchiveError.incompleteSnapshot }
        var records: [String: Value] = [:]
        records.reserveCapacity(names.count)
        var totalPayloadBytes = 0
        var offset = 0
        while offset < names.count {
            try await ensureCurrentAccount(expectedOwner: operationOwner)
            var batchLimit = Self.maximumFetchBatchCount
            if let maximumTotalPayloadBytes {
                // Keep each response burst within the total budget, accounting for
                // already-decoded payloads retained from earlier batches.
                batchLimit = try CloudSyncV3FetchBatchPlanner.maximumBatchCount(
                    totalPayloadBudget: maximumTotalPayloadBytes,
                    previouslyFetchedPayloadBytes: totalPayloadBytes,
                    maximumRecordPayloadBytes: maximumRecordPayloadBytes
                        ?? CloudSyncV3FetchBatchPlanner.maximumCloudKitRecordPayloadBytes,
                    upperBound: batchLimit
                )
            }
            let end = min(offset + batchLimit, names.count)
            let ids = names[offset..<end].map { CKRecord.ID(recordName: $0, zoneID: zoneID) }
            var results = try await withCheckedThrowingContinuation {
                (continuation: CheckedContinuation<[CKRecord.ID: Result<CKRecord, Error>], Error>) in
                database.fetch(withRecordIDs: ids,
                    desiredKeys: [Self.kindKey, Self.versionKey, Self.payloadKey]) { result in
                        continuation.resume(with: result)
                    }
            }
            for id in ids {
                guard let result = results.removeValue(forKey: id) else {
                    throw CloudSyncV3ArchiveError.incompleteSnapshot
                }
                do {
                    let record = try result.get()
                    if let payload = record[Self.payloadKey] as? Data {
                        if let maximumRecordPayloadBytes, payload.count > maximumRecordPayloadBytes {
                            throw CloudSyncV3ArchiveError.incompleteSnapshot
                        }
                        let (nextTotal, overflow) = totalPayloadBytes.addingReportingOverflow(payload.count)
                        guard !overflow,
                              maximumTotalPayloadBytes.map({ nextTotal <= $0 }) ?? true else {
                            throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : nextTotal)
                        }
                        totalPayloadBytes = nextTotal
                    }
                    records[id.recordName] = try decode(record)
                }
                catch let error as CKError where error.code == .unknownItem {
                    throw CloudSyncV3ArchiveError.incompleteSnapshot
                } catch let error as CKError {
                    throw CloudKitTransportErrorMapper.map(error)
                } catch {
                    throw error
                }
            }
            offset = end
        }
        return records
    }

    private func ensureCurrentAccount(expectedOwner operationOwner: String) async throws {
        guard expectedOwner == operationOwner else { throw CloudTransportError.accountChanged }
        let status = try await container.accountStatus()
        if let failure = CloudKitAccountAvailability.failure(for: status) { throw failure }
        do {
            let account = try await container.userRecordID().recordName
            guard account == operationOwner else {
                rootRecord = nil
                cachedSnapshot = nil
                cachedArchive = nil
                throw CloudTransportError.accountChanged
            }
            guard expectedOwner == operationOwner else { throw CloudTransportError.accountChanged }
        } catch let error as CKError {
            throw CloudKitTransportErrorMapper.map(error)
        }
    }
}
