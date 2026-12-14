import CloudKit
import Foundation

/// A durable, scope-bound journal for CloudSync V3.
/// Payload blobs are immutable sidecars; one atomically replaced index owns the
/// inbox, outbox references, migration state, and CKSyncEngine checkpoint.
actor CloudSyncV3Journal {
    struct Scope: Codable, Equatable, Sendable {
        let containerIdentifier: String
        let databaseIdentifier: String
        let ownerRecordName: String
        let protocolVersion: Int

        init(
            containerIdentifier: String,
            databaseIdentifier: String,
            ownerRecordName: String,
            protocolVersion: Int
        ) throws {
            self.containerIdentifier = containerIdentifier
            self.databaseIdentifier = databaseIdentifier
            self.ownerRecordName = ownerRecordName
            self.protocolVersion = protocolVersion
            try validate()
        }

        fileprivate func validate() throws {
            guard Self.isValidIdentifier(containerIdentifier, maximumBytes: 255),
                  Self.isValidIdentifier(databaseIdentifier, maximumBytes: 128),
                  Self.isValidIdentifier(ownerRecordName, maximumBytes: 255),
                  (1...1_000).contains(protocolVersion) else {
                throw JournalError.invalidScope
            }
        }

        private static func isValidIdentifier(_ value: String, maximumBytes: Int) -> Bool {
            !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && value.utf8.count <= maximumBytes
                && !value.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        }
    }

    /// Generates a distinct, path-safe journal filename for every container,
    /// database, account owner, and protocol revision.
    static func fileURL(baseDirectory: URL, scope: Scope) -> URL {
        func component(_ value: String) -> String {
            Data(value.utf8).base64EncodedString()
                .replacingOccurrences(of: "+", with: "-")
                .replacingOccurrences(of: "/", with: "_")
                .replacingOccurrences(of: "=", with: "")
        }
        let name = [scope.containerIdentifier, scope.databaseIdentifier, scope.ownerRecordName]
            .map(component)
            .joined(separator: ".")
        return baseDirectory.appendingPathComponent(
            "cloud-sync-v3.\(name).v\(scope.protocolVersion).json",
            isDirectory: false
        )
    }

    /// The complete CloudKit record identity. Record names are only unique inside
    /// a zone, and zone names are only unique for an owner.
    struct RecordIdentity: Codable, Equatable, Hashable, Sendable {
        let recordName: String
        let zoneName: String
        let zoneOwnerName: String

        static let defaultZoneName = CKRecordZone.ID.defaultZoneName
        static let currentUserDefaultZoneOwnerName = CKCurrentUserDefaultName

        init(
            recordName: String,
            zoneName: String = RecordIdentity.defaultZoneName,
            zoneOwnerName: String = RecordIdentity.currentUserDefaultZoneOwnerName
        ) throws {
            self.recordName = recordName
            self.zoneName = zoneName
            self.zoneOwnerName = zoneOwnerName
            try validate()
        }

        init(recordID: CKRecord.ID) throws {
            try self.init(
                recordName: recordID.recordName,
                zoneName: recordID.zoneID.zoneName,
                zoneOwnerName: recordID.zoneID.ownerName
            )
        }

        var storageKey: String {
            let components = [zoneOwnerName, zoneName, recordName]
                .map { Data($0.utf8).base64EncodedString() }
            return "ck1." + components.joined(separator: ".")
        }

        var cloudKitRecordID: CKRecord.ID {
            let zoneID = CKRecordZone.ID(zoneName: zoneName, ownerName: zoneOwnerName)
            return CKRecord.ID(recordName: recordName, zoneID: zoneID)
        }

        fileprivate func validate() throws {
            guard StoredRecord.isValidName(recordName, maximumBytes: 512),
                  StoredRecord.isValidName(zoneName, maximumBytes: 255),
                  zoneName.utf8.allSatisfy({ $0 < 128 }),
                  StoredRecord.isValidName(zoneOwnerName, maximumBytes: 255) else {
                throw JournalError.invalidIdentity
            }
        }
    }

    /// A complete immutable CloudRecord archive for an outbox save, or the
    /// opaque payload delivered for an inbox modification.
    struct StoredRecord: Codable, Equatable, Sendable {
        let identity: RecordIdentity
        let recordType: String
        let payload: Data

        var recordName: String { identity.recordName }
        var zoneName: String { identity.zoneName }
        var zoneOwnerName: String { identity.zoneOwnerName }

        init(identity: RecordIdentity, recordType: String, payload: Data) throws {
            self.identity = identity
            self.recordType = recordType
            self.payload = payload
            try validate()
        }

        /// Source-compatible default-zone initializer for existing journal callers.
        init(
            recordName: String,
            recordType: String,
            payload: Data,
            zoneName: String = RecordIdentity.defaultZoneName,
            zoneOwnerName: String = RecordIdentity.currentUserDefaultZoneOwnerName
        ) throws {
            try self.init(
                identity: RecordIdentity(
                    recordName: recordName,
                    zoneName: zoneName,
                    zoneOwnerName: zoneOwnerName
                ),
                recordType: recordType,
                payload: payload
            )
        }

        private enum CodingKeys: String, CodingKey {
            case recordName
            case zoneName
            case zoneOwnerName
            case recordType
            case payload
        }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            let identity = try RecordIdentity(
                recordName: values.decode(String.self, forKey: .recordName),
                zoneName: values.decodeIfPresent(String.self, forKey: .zoneName)
                    ?? RecordIdentity.defaultZoneName,
                zoneOwnerName: values.decodeIfPresent(String.self, forKey: .zoneOwnerName)
                    ?? RecordIdentity.currentUserDefaultZoneOwnerName
            )
            try self.init(
                identity: identity,
                recordType: values.decode(String.self, forKey: .recordType),
                payload: values.decode(Data.self, forKey: .payload)
            )
        }

        func encode(to encoder: Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(recordName, forKey: .recordName)
            try values.encode(zoneName, forKey: .zoneName)
            try values.encode(zoneOwnerName, forKey: .zoneOwnerName)
            try values.encode(recordType, forKey: .recordType)
            try values.encode(payload, forKey: .payload)
        }

        fileprivate func validate() throws {
            try identity.validate()
            guard Self.isValidName(recordType, maximumBytes: Self.maximumRecordTypeBytes),
                  !payload.isEmpty,
                  payload.count <= Self.maximumPayloadBytes else {
                throw JournalError.invalidRecord
            }
        }

        fileprivate static func isValidName(_ value: String, maximumBytes: Int) -> Bool {
            !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && value.utf8.count <= maximumBytes
                && !value.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
        }

        fileprivate static let maximumPayloadBytes = 1_048_576
        private static let maximumRecordTypeBytes = 128
    }

    struct Snapshot: Equatable, Sendable {
        let formatVersion: Int
        let scope: Scope
        var engineState: Data?
        /// Keys are opaque inbox change identities, not just record names.
        var inbox: [String: StoredRecord]
        var inboxDeletions: [String: RecordIdentity]
        /// Keys are RecordIdentity.storageKey values.
        var outbox: [String: StoredRecord]
        var migrationStage: String?

        fileprivate init(scope: Scope) {
            formatVersion = Self.currentFormatVersion
            self.scope = scope
            engineState = nil
            inbox = [:]
            inboxDeletions = [:]
            outbox = [:]
            migrationStage = nil
        }

        fileprivate static let currentFormatVersion = 2
    }

    /// Lightweight engine recovery view. It reads the atomic index but leaves
    /// potentially hundreds of megabytes of outbox sidecars unopened until a
    /// requested CKRecord is materialized by the engine's provider.
    struct RecoveryState: Equatable, Sendable {
        let engineState: Data?
        let inboxIdentityKeys: [String]
        let inboxDeletionKeys: [String]
        let outboxIdentities: [RecordIdentity]
        let requiredZonesReady: Bool
    }

    enum JournalError: Error, Equatable {
        case invalidScope
        case invalidIdentity
        case invalidRecord
        case invalidInboxIdentity
        case invalidMigrationStage
        case scopeMismatch
        case corruptSnapshot
        case unsupportedSnapshotVersion
        case snapshotDisappeared
        case identityConflict
        case pendingPayloadMissing
        case capacityExceeded
    }

    typealias SnapshotWriter = @Sendable (_ url: URL, _ data: Data) throws -> Void

    private struct BlobReference: Codable, Equatable, Sendable {
        let fileName: String
        let identity: RecordIdentity
        let recordType: String
        let payloadByteCount: Int
        let payloadChecksum64: UInt64
    }

    private struct DiskSnapshot: Codable, Equatable, Sendable {
        let formatVersion: Int
        let scope: Scope
        var engineState: Data?
        var inbox: [String: BlobReference]
        var inboxDeletions: [String: RecordIdentity]
        var outbox: [String: BlobReference]
        var migrationStage: String?
        var requiredZonesReady: Bool? = nil
    }

    /// Decoder for the original inline-payload journal. The next successful write
    /// promotes it to the sidecar-backed index format without discarding its state.
    private struct LegacySnapshot: Codable, Sendable {
        let formatVersion: Int
        let scope: Scope
        var engineState: Data?
        var inbox: [String: StoredRecord]
        var outbox: [String: StoredRecord]
        var migrationStage: String?
    }

    private static let legacyFormatVersion = 1
    private static let maximumEntryCount = 8_192
    private static let maximumAggregatePayloadBytes = 256 * 1_024 * 1_024
    private static let maximumEngineStateBytes = 4 * 1_024 * 1_024
    private static let maximumIndexBytes = 32 * 1_024 * 1_024
    private static let maximumInboxIdentityBytes = 2_048
    private static let maximumMigrationStageBytes = 128
    private static let maximumBlobEnvelopeBytes = StoredRecord.maximumPayloadBytes + 8_192

    let scope: Scope
    private let fileURL: URL
    private let writer: SnapshotWriter
    private var hasCommittedSnapshot = false
    private var activeDiskSnapshot: DiskSnapshot?
    private var cachedSnapshot: Snapshot?
    private var cachedIndexData: Data?

    init(scope: Scope, fileURL: URL, writer: SnapshotWriter? = nil) {
        self.scope = scope
        self.fileURL = fileURL.standardizedFileURL
        self.writer = writer ?? Self.writeAtomically
    }

    /// Loads this exact container/database/account/protocol scope.
    /// Missing data starts empty; corruption and mismatched scope fail closed.
    func load() throws -> Snapshot {
        try readCurrentSnapshot(refresh: true)
    }

    /// Loads only recovery metadata. Referenced outbox blobs remain untouched.
    func recoveryState() throws -> RecoveryState {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            guard !hasCommittedSnapshot else { throw JournalError.snapshotDisappeared }
            return RecoveryState(engineState: nil, inboxIdentityKeys: [], inboxDeletionKeys: [], outboxIdentities: [], requiredZonesReady: false)
        }
        let data = try Data(contentsOf: fileURL)
        guard data.count <= Self.maximumIndexBytes else { throw JournalError.corruptSnapshot }

        let root: [String: Any]
        do {
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw JournalError.corruptSnapshot
            }
            root = object
        } catch { throw JournalError.corruptSnapshot }
        guard let version = root["formatVersion"] as? Int else { throw JournalError.corruptSnapshot }

        if version == Self.legacyFormatVersion {
            let snapshot = try readCurrentSnapshot(refresh: true)
            return RecoveryState(
                engineState: snapshot.engineState,
                inboxIdentityKeys: Array(snapshot.inbox.keys),
                inboxDeletionKeys: Array(snapshot.inboxDeletions.keys),
                outboxIdentities: snapshot.outbox.values.map(\.identity),
                requiredZonesReady: false
            )
        }
        guard version == Snapshot.currentFormatVersion else { throw JournalError.unsupportedSnapshotVersion }

        let disk: DiskSnapshot
        do { disk = try JSONDecoder().decode(DiskSnapshot.self, from: data) }
        catch { throw JournalError.corruptSnapshot }
        guard disk.scope == scope else { throw JournalError.scopeMismatch }
        try validate(disk)
        activeDiskSnapshot = disk
        hasCommittedSnapshot = true
        cachedIndexData = data
        cachedSnapshot = nil
        return RecoveryState(
            engineState: disk.engineState,
            inboxIdentityKeys: Array(disk.inbox.keys),
            inboxDeletionKeys: Array(disk.inboxDeletions.keys),
            outboxIdentities: disk.outbox.values.map(\.identity),
            requiredZonesReady: disk.requiredZonesReady == true
        )
    }

    /// Persists an immutable save before CKSyncEngine is told to send it.
    func enqueue(_ record: StoredRecord) throws {
        try enqueue(contentsOf: [record])
    }

    /// Commits a group of immutable records through one index replacement.
    func enqueue(contentsOf records: [StoredRecord]) throws {
        guard !records.isEmpty else { return }
        for record in records { try record.validate() }
        var next = try readDiskSnapshotForMutation()
        for record in records {
            let identity = record.identity.storageKey
            if let existing = next.outbox[identity] {
                guard existing.identity == record.identity,
                      existing.recordType == record.recordType,
                      existing.payloadByteCount == record.payload.count,
                      existing.payloadChecksum64 == Self.checksum64(record.payload),
                      try readRecord(existing) == record else {
                    throw JournalError.identityConflict
                }
                continue
            }
            next.outbox[identity] = try writeRecord(record)
        }
        try commitDiskSnapshot(next)
    }

    /// Replaces the mutable V3 manifest only after the CKSyncEngine reported a
    /// divergent server version and the caller has fetched and merged that version.
    func replaceConflictedOutboxRecord(_ record: StoredRecord) throws {
        try record.validate()
        guard record.identity.recordName == CloudSyncV3Manifest.recordName,
              record.identity.zoneName == "AevoraCloudSyncV3Control",
              record.recordType == "AevoraSyncV3Record" else {
            throw JournalError.invalidRecord
        }
        var next = try readDiskSnapshotForMutation()
        let key = record.identity.storageKey
        guard let existing = next.outbox[key], existing.identity == record.identity else {
            throw JournalError.pendingPayloadMissing
        }
        guard try readRecord(existing) != record else {
            return
        }
        next.outbox[key] = try writeRecord(record)
        try commitDiskSnapshot(next)
    }

    /// Persists incoming modifications and deletions. If a checkpoint is supplied,
    /// the records and checkpoint become visible through the same atomic index write.
    func commitFetched(
        _ records: [String: StoredRecord],
        deletions: [String: RecordIdentity] = [:],
        engineState: Data?,
        pendingRecordIDs: [RecordIdentity]? = nil,
        acknowledgedOutboxIDs: [RecordIdentity] = [],
        requiredZonesReady: Bool? = nil
    ) throws {
        var next = try readDiskSnapshotForMutation()
        try validateEngineState(engineState)

        for (identity, record) in records {
            guard Self.isValidInboxIdentity(identity) else { throw JournalError.invalidInboxIdentity }
            try record.validate()
            guard next.inboxDeletions[identity] == nil else { throw JournalError.identityConflict }
            if let existing = next.inbox[identity] {
                guard existing.identity == record.identity,
                      existing.recordType == record.recordType,
                      existing.payloadByteCount == record.payload.count,
                      existing.payloadChecksum64 == Self.checksum64(record.payload),
                      try readRecord(existing) == record else {
                    throw JournalError.identityConflict
                }
            } else {
                next.inbox[identity] = try writeRecord(record)
            }
        }

        for (identity, recordIdentity) in deletions {
            guard Self.isValidInboxIdentity(identity) else { throw JournalError.invalidInboxIdentity }
            try recordIdentity.validate()
            guard next.inbox[identity] == nil else { throw JournalError.identityConflict }
            if let existing = next.inboxDeletions[identity] {
                guard existing == recordIdentity else { throw JournalError.identityConflict }
            } else {
                next.inboxDeletions[identity] = recordIdentity
            }
        }

        if let engineState {
            if let pendingRecordIDs {
                try validatePendingRecordIDs(pendingRecordIDs, in: next)
            }
            let pendingKeys = Set((pendingRecordIDs ?? []).map(\.storageKey))
            for identity in Set(acknowledgedOutboxIDs) {
                try identity.validate()
                guard !pendingKeys.contains(identity.storageKey) else {
                    throw JournalError.pendingPayloadMissing
                }
                if let existing = next.outbox[identity.storageKey] {
                    guard existing.identity == identity else { throw JournalError.identityConflict }
                    next.outbox.removeValue(forKey: identity.storageKey)
                }
            }
            next.engineState = engineState
            if let requiredZonesReady { next.requiredZonesReady = requiredZonesReady }
        } else if !acknowledgedOutboxIDs.isEmpty {
            throw JournalError.pendingPayloadMissing
        }
        try commitDiskSnapshot(next)
    }

    /// Reads only the requested outbox blob after the index has been loaded.
    /// The sync engine calls this per record when CloudKit requests a batch.
    func loadOutboxRecord(_ identity: RecordIdentity) throws -> StoredRecord? {
        try identity.validate()
        if activeDiskSnapshot == nil {
            _ = try readCurrentSnapshot()
        }
        guard let disk = activeDiskSnapshot else {
            // An unconverted format-1 snapshot has no blob references.
            return try readCurrentSnapshot().outbox[identity.storageKey]
        }
        guard let reference = disk.outbox[identity.storageKey] else { return nil }
        guard reference.identity == identity else { throw JournalError.corruptSnapshot }
        return try readRecord(reference)
    }

    /// Performs an index-only check used to hold the mutable manifest until all
    /// immutable shards and indexes have been durably acknowledged.
    func hasOutboxRecords(excludingRecordName recordName: String) throws -> Bool {
        if activeDiskSnapshot == nil, cachedSnapshot == nil {
            _ = try readCurrentSnapshot()
        }
        if let disk = activeDiskSnapshot {
            return disk.outbox.values.contains { $0.identity.recordName != recordName }
        }
        return cachedSnapshot?.outbox.values.contains { $0.recordName != recordName } ?? false
    }

    /// Commits a new engine checkpoint only when every pending save can be
    /// rebuilt from the durable outbox. Pending deletes are intentionally not
    /// represented by this passive replication journal.
    func commitEngineState(_ engineState: Data?, pendingRecordIDs: [RecordIdentity]) throws {
        var next = try readDiskSnapshotForMutation()
        try validateEngineState(engineState)
        try validatePendingRecordIDs(pendingRecordIDs, in: next)
        if let engineState { next.engineState = engineState }
        try commitDiskSnapshot(next)
    }

    func markRequiredZonesReady() throws {
        var next = try readDiskSnapshotForMutation()
        guard next.requiredZonesReady != true else { return }
        next.requiredZonesReady = true
        try commitDiskSnapshot(next)
    }

    func markRequiredZonesNotReady() throws {
        var next = try readDiskSnapshotForMutation()
        guard next.requiredZonesReady == true else { return }
        next.requiredZonesReady = false
        try commitDiskSnapshot(next)
    }

    /// Compatibility overload for pending saves in CloudKit's default zone.
    func commitEngineState(_ engineState: Data?, pendingRecordNames: [String]) throws {
        let identities = try pendingRecordNames.map {
            try RecordIdentity(recordName: $0)
        }
        try commitEngineState(engineState, pendingRecordIDs: identities)
    }

    /// Acknowledges an outbox entry idempotently after its owning domain has
    /// completed its own commit protocol.
    func acknowledge(_ identity: RecordIdentity) throws {
        var next = try readDiskSnapshotForMutation()
        guard next.outbox.removeValue(forKey: identity.storageKey) != nil else { return }
        try commitDiskSnapshot(next)
    }

    /// Compatibility overload for records in the default zone.
    func acknowledge(_ recordName: String) throws {
        try acknowledge(RecordIdentity(recordName: recordName))
    }

    /// Removes an inbox entry after its local application has committed.
    func acknowledgeFetched(_ identity: String) throws {
        try acknowledgeFetched(contentsOf: [identity])
    }

    /// Removes a batch of applied inbox entries through one index replacement.
    func acknowledgeFetched(contentsOf identities: [String]) throws {
        guard !identities.isEmpty else { return }
        guard identities.allSatisfy(Self.isValidInboxIdentity),
              Set(identities).count == identities.count else {
            throw JournalError.invalidInboxIdentity
        }
        var next = try readDiskSnapshotForMutation()
        var changed = false
        for identity in identities {
            changed = next.inbox.removeValue(forKey: identity) != nil || changed
            changed = next.inboxDeletions.removeValue(forKey: identity) != nil || changed
        }
        guard changed else { return }
        try commitDiskSnapshot(next)
    }

    func setMigrationStage(_ stage: String?) throws {
        if let stage {
            guard !stage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  stage.utf8.count <= Self.maximumMigrationStageBytes,
                  !stage.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
                throw JournalError.invalidMigrationStage
            }
        }
        var next = try readDiskSnapshotForMutation()
        guard next.migrationStage != stage else { return }
        next.migrationStage = stage
        try commitDiskSnapshot(next)
    }

    static func encodeEngineState(_ state: CKSyncEngine.State.Serialization) throws -> Data {
        let data = try makeEncoder().encode(state)
        guard data.count <= maximumEngineStateBytes else { throw JournalError.capacityExceeded }
        return data
    }

    static func decodeEngineState(_ data: Data) throws -> CKSyncEngine.State.Serialization {
        guard data.count <= maximumEngineStateBytes else { throw JournalError.capacityExceeded }
        do { return try JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: data) }
        catch { throw JournalError.corruptSnapshot }
    }

    private func readCurrentSnapshot(refresh: Bool = false) throws -> Snapshot {
        if !refresh, let cachedSnapshot { return cachedSnapshot }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            guard !hasCommittedSnapshot else { throw JournalError.snapshotDisappeared }
            activeDiskSnapshot = nil
            cachedIndexData = nil
            let empty = Snapshot(scope: scope)
            cachedSnapshot = empty
            return empty
        }

        let data = try Data(contentsOf: fileURL)
        guard data.count <= Self.maximumIndexBytes else { throw JournalError.corruptSnapshot }

        let root: [String: Any]
        do {
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw JournalError.corruptSnapshot
            }
            root = object
        } catch {
            throw JournalError.corruptSnapshot
        }

        guard let version = root["formatVersion"] as? Int else { throw JournalError.corruptSnapshot }
        if version == Self.legacyFormatVersion {
            let legacy: LegacySnapshot
            do { legacy = try JSONDecoder().decode(LegacySnapshot.self, from: data) }
            catch { throw JournalError.corruptSnapshot }
            guard legacy.scope == scope else { throw JournalError.scopeMismatch }
            var snapshot = Snapshot(scope: scope)
            snapshot.engineState = legacy.engineState
            snapshot.inbox = legacy.inbox
            snapshot.migrationStage = legacy.migrationStage
            for (legacyKey, record) in legacy.outbox {
                guard legacyKey == record.recordName || legacyKey == record.identity.storageKey else {
                    throw JournalError.corruptSnapshot
                }
                let identityKey = record.identity.storageKey
                guard snapshot.outbox[identityKey] == nil else { throw JournalError.identityConflict }
                snapshot.outbox[identityKey] = record
            }
            try validate(snapshot)
            activeDiskSnapshot = nil
            hasCommittedSnapshot = true
            cachedIndexData = data
            cachedSnapshot = snapshot
            removeOrphanedBlobs(keeping: [])
            return snapshot
        }

        guard version == Snapshot.currentFormatVersion else {
            throw JournalError.unsupportedSnapshotVersion
        }

        let disk: DiskSnapshot
        do { disk = try JSONDecoder().decode(DiskSnapshot.self, from: data) }
        catch { throw JournalError.corruptSnapshot }
        guard disk.scope == scope else { throw JournalError.scopeMismatch }
        try validate(disk)

        var snapshot = Snapshot(scope: scope)
        snapshot.engineState = disk.engineState
        snapshot.inboxDeletions = disk.inboxDeletions
        snapshot.migrationStage = disk.migrationStage
        for (identity, reference) in disk.inbox {
            snapshot.inbox[identity] = try readRecord(reference)
        }
        for (identity, reference) in disk.outbox {
            snapshot.outbox[identity] = try readRecord(reference)
        }
        try validate(snapshot)
        activeDiskSnapshot = disk
        hasCommittedSnapshot = true
        cachedIndexData = data
        cachedSnapshot = snapshot
        removeOrphanedBlobs(keeping: Set(disk.inbox.values.map(\.fileName)
            + disk.outbox.values.map(\.fileName)))
        return snapshot
    }

    private func readRecord(_ reference: BlobReference) throws -> StoredRecord {
        try validate(reference)
        let url = blobDirectoryURL.appendingPathComponent(reference.fileName, isDirectory: false)
        let data: Data
        do { data = try Data(contentsOf: url) }
        catch { throw JournalError.corruptSnapshot }
        guard data.count <= Self.maximumBlobEnvelopeBytes else { throw JournalError.corruptSnapshot }

        let record: StoredRecord
        do { record = try PropertyListDecoder().decode(StoredRecord.self, from: data) }
        catch { throw JournalError.corruptSnapshot }
        guard record.identity == reference.identity,
              record.recordType == reference.recordType,
              record.payload.count == reference.payloadByteCount,
              Self.checksum64(record.payload) == reference.payloadChecksum64 else {
            throw JournalError.corruptSnapshot
        }
        try record.validate()
        return record
    }

    private func readDiskSnapshotForMutation() throws -> DiskSnapshot {
        if let activeDiskSnapshot {
            try validateCurrentIndexIsUnchanged()
            return activeDiskSnapshot
        }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            guard !hasCommittedSnapshot else { throw JournalError.snapshotDisappeared }
            return DiskSnapshot(
                formatVersion: Snapshot.currentFormatVersion,
                scope: scope,
                engineState: nil,
                inbox: [:],
                inboxDeletions: [:],
                outbox: [:],
                migrationStage: nil
            )
        }

        let data = try Data(contentsOf: fileURL)
        guard data.count <= Self.maximumIndexBytes else { throw JournalError.corruptSnapshot }
        let root: [String: Any]
        do {
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw JournalError.corruptSnapshot
            }
            root = object
        } catch { throw JournalError.corruptSnapshot }
        guard let version = root["formatVersion"] as? Int else { throw JournalError.corruptSnapshot }
        if version == Self.legacyFormatVersion {
            let legacy = try readCurrentSnapshot(refresh: true)
            try persist(legacy, previous: Snapshot(scope: scope))
            guard let promoted = activeDiskSnapshot else { throw JournalError.corruptSnapshot }
            return promoted
        }
        guard version == Snapshot.currentFormatVersion else { throw JournalError.unsupportedSnapshotVersion }
        let disk: DiskSnapshot
        do { disk = try JSONDecoder().decode(DiskSnapshot.self, from: data) }
        catch { throw JournalError.corruptSnapshot }
        guard disk.scope == scope else { throw JournalError.scopeMismatch }
        try validate(disk)
        activeDiskSnapshot = disk
        cachedSnapshot = nil
        cachedIndexData = data
        hasCommittedSnapshot = true
        return disk
    }

    private func writeRecord(_ record: StoredRecord) throws -> BlobReference {
        try record.validate()
        let fileName = UUID().uuidString.lowercased() + ".plist"
        let data = try Self.makeBlobEncoder().encode(record)
        guard data.count <= Self.maximumBlobEnvelopeBytes else { throw JournalError.capacityExceeded }
        try writer(blobDirectoryURL.appendingPathComponent(fileName, isDirectory: false), data)
        return BlobReference(
            fileName: fileName,
            identity: record.identity,
            recordType: record.recordType,
            payloadByteCount: record.payload.count,
            payloadChecksum64: Self.checksum64(record.payload)
        )
    }

    private func commitDiskSnapshot(_ disk: DiskSnapshot) throws {
        guard disk.scope == scope else { throw JournalError.scopeMismatch }
        try validate(disk)
        try validateCurrentIndexIsUnchanged()
        let data = try Self.makeEncoder().encode(disk)
        guard data.count <= Self.maximumIndexBytes else { throw JournalError.capacityExceeded }

        // Blobs are written first; the one atomic index replacement is the commit.
        try writer(fileURL, data)
        activeDiskSnapshot = disk
        cachedSnapshot = nil
        cachedIndexData = data
        hasCommittedSnapshot = true
        removeOrphanedBlobs(keeping: Set(disk.inbox.values.map(\.fileName)
            + disk.outbox.values.map(\.fileName)))
    }

    private func validate(_ snapshot: Snapshot) throws {
        try snapshot.scope.validate()
        guard snapshot.formatVersion == Snapshot.currentFormatVersion else {
            throw JournalError.unsupportedSnapshotVersion
        }
        try validateEngineState(snapshot.engineState)
        guard snapshot.inbox.count + snapshot.inboxDeletions.count + snapshot.outbox.count
                <= Self.maximumEntryCount else {
            throw JournalError.capacityExceeded
        }

        var payloadBytes = 0
        for (identity, record) in snapshot.inbox {
            guard Self.isValidInboxIdentity(identity) else { throw JournalError.corruptSnapshot }
            try record.validate()
            let (total, overflow) = payloadBytes.addingReportingOverflow(record.payload.count)
            guard !overflow else { throw JournalError.capacityExceeded }
            payloadBytes = total
        }
        for (identity, recordIdentity) in snapshot.inboxDeletions {
            guard Self.isValidInboxIdentity(identity) else { throw JournalError.corruptSnapshot }
            try recordIdentity.validate()
        }
        for (storageKey, record) in snapshot.outbox {
            guard storageKey == record.identity.storageKey else { throw JournalError.corruptSnapshot }
            try record.validate()
            let (total, overflow) = payloadBytes.addingReportingOverflow(record.payload.count)
            guard !overflow else { throw JournalError.capacityExceeded }
            payloadBytes = total
        }
        guard payloadBytes <= Self.maximumAggregatePayloadBytes else {
            throw JournalError.capacityExceeded
        }
        try validateMigrationStage(snapshot.migrationStage)
    }

    private func validate(_ disk: DiskSnapshot) throws {
        try disk.scope.validate()
        guard disk.formatVersion == Snapshot.currentFormatVersion else {
            throw JournalError.unsupportedSnapshotVersion
        }
        try validateEngineState(disk.engineState)
        guard disk.inbox.count + disk.inboxDeletions.count + disk.outbox.count
                <= Self.maximumEntryCount else {
            throw JournalError.capacityExceeded
        }

        var payloadBytes = 0
        for (identity, reference) in disk.inbox {
            guard Self.isValidInboxIdentity(identity) else { throw JournalError.corruptSnapshot }
            try validate(reference)
            let (total, overflow) = payloadBytes.addingReportingOverflow(reference.payloadByteCount)
            guard !overflow else { throw JournalError.capacityExceeded }
            payloadBytes = total
        }
        for (identity, recordIdentity) in disk.inboxDeletions {
            guard Self.isValidInboxIdentity(identity) else { throw JournalError.corruptSnapshot }
            try recordIdentity.validate()
        }
        for (storageKey, reference) in disk.outbox {
            guard storageKey == reference.identity.storageKey else { throw JournalError.corruptSnapshot }
            try validate(reference)
            let (total, overflow) = payloadBytes.addingReportingOverflow(reference.payloadByteCount)
            guard !overflow else { throw JournalError.capacityExceeded }
            payloadBytes = total
        }
        guard payloadBytes <= Self.maximumAggregatePayloadBytes else {
            throw JournalError.capacityExceeded
        }
        try validateMigrationStage(disk.migrationStage)
        guard try Self.makeEncoder().encode(disk).count <= Self.maximumIndexBytes else {
            throw JournalError.capacityExceeded
        }
    }

    private func validate(_ reference: BlobReference) throws {
        try reference.identity.validate()
        guard StoredRecord.isValidName(reference.recordType, maximumBytes: 128),
              (1...StoredRecord.maximumPayloadBytes).contains(reference.payloadByteCount),
              reference.fileName.hasSuffix(".plist"),
              UUID(uuidString: String(reference.fileName.dropLast(".plist".count))) != nil,
              URL(fileURLWithPath: reference.fileName).lastPathComponent == reference.fileName else {
            throw JournalError.corruptSnapshot
        }
    }

    private func validateEngineState(_ engineState: Data?) throws {
        guard (engineState?.count ?? 0) <= Self.maximumEngineStateBytes else {
            throw JournalError.capacityExceeded
        }
    }

    private func validatePendingRecordIDs(_ identities: [RecordIdentity], in snapshot: Snapshot) throws {
        let keys = identities.map(\.storageKey)
        guard keys.count <= Self.maximumEntryCount,
              Set(keys).count == keys.count,
              keys.allSatisfy({ snapshot.outbox[$0] != nil }) else {
            throw JournalError.pendingPayloadMissing
        }
    }

    private func validatePendingRecordIDs(_ identities: [RecordIdentity], in snapshot: DiskSnapshot) throws {
        let keys = identities.map(\.storageKey)
        guard keys.count <= Self.maximumEntryCount,
              Set(keys).count == keys.count,
              keys.allSatisfy({ snapshot.outbox[$0] != nil }) else {
            throw JournalError.pendingPayloadMissing
        }
    }

    private func validateMigrationStage(_ stage: String?) throws {
        if let stage {
            guard !stage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  stage.utf8.count <= Self.maximumMigrationStageBytes,
                  !stage.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains) else {
                throw JournalError.corruptSnapshot
            }
        }
    }

    private func persistIfChanged(_ snapshot: Snapshot, previous: Snapshot) throws {
        guard snapshot != previous else { return }
        try persist(snapshot, previous: previous)
    }

    private func persist(_ snapshot: Snapshot, previous: Snapshot) throws {
        guard snapshot.scope == scope else { throw JournalError.scopeMismatch }
        try validate(snapshot)
        try validateCurrentIndexIsUnchanged()

        let previousIndex = activeDiskSnapshot
        removeOrphanedBlobs(keeping: Set((previousIndex?.inbox.values.map(\.fileName) ?? [])
            + (previousIndex?.outbox.values.map(\.fileName) ?? [])))
        let inboxReferences = try makeReferences(
            for: snapshot.inbox,
            previous: previous.inbox,
            previousReferences: previousIndex?.inbox ?? [:]
        )
        let outboxReferences = try makeReferences(
            for: snapshot.outbox,
            previous: previous.outbox,
            previousReferences: previousIndex?.outbox ?? [:]
        )

        let disk = DiskSnapshot(
            formatVersion: Snapshot.currentFormatVersion,
            scope: snapshot.scope,
            engineState: snapshot.engineState,
            inbox: inboxReferences,
            inboxDeletions: snapshot.inboxDeletions,
            outbox: outboxReferences,
            migrationStage: snapshot.migrationStage
        )
        try validate(disk)
        let data = try Self.makeEncoder().encode(disk)
        guard data.count <= Self.maximumIndexBytes else { throw JournalError.capacityExceeded }

        // All referenced blobs are durable before the one atomic checkpoint/index replace.
        try writer(fileURL, data)
        activeDiskSnapshot = disk
        cachedSnapshot = snapshot
        cachedIndexData = data
        hasCommittedSnapshot = true
        removeOrphanedBlobs(keeping: Set(inboxReferences.values.map(\.fileName)
            + outboxReferences.values.map(\.fileName)))
    }

    private func validateCurrentIndexIsUnchanged() throws {
        guard hasCommittedSnapshot else {
            guard !FileManager.default.fileExists(atPath: fileURL.path) else {
                throw JournalError.corruptSnapshot
            }
            return
        }
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw JournalError.snapshotDisappeared
        }
        guard let cachedIndexData, try Data(contentsOf: fileURL) == cachedIndexData else {
            throw JournalError.corruptSnapshot
        }
    }

    private func makeReferences(
        for records: [String: StoredRecord],
        previous: [String: StoredRecord],
        previousReferences: [String: BlobReference]
    ) throws -> [String: BlobReference] {
        var references: [String: BlobReference] = [:]
        references.reserveCapacity(records.count)

        for (key, record) in records {
            if previous[key] == record, let existing = previousReferences[key] {
                references[key] = existing
                continue
            }

            let fileName = UUID().uuidString.lowercased() + ".plist"
            let data = try Self.makeBlobEncoder().encode(record)
            guard data.count <= Self.maximumBlobEnvelopeBytes else { throw JournalError.capacityExceeded }
            try writer(blobDirectoryURL.appendingPathComponent(fileName, isDirectory: false), data)
            references[key] = BlobReference(
                fileName: fileName,
                identity: record.identity,
                recordType: record.recordType,
                payloadByteCount: record.payload.count,
                payloadChecksum64: Self.checksum64(record.payload)
            )
        }
        return references
    }

    private var blobDirectoryURL: URL {
        fileURL.deletingLastPathComponent()
            .appendingPathComponent(fileURL.lastPathComponent + ".records", isDirectory: true)
    }

    private func removeOrphanedBlobs(keeping names: Set<String>) {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: blobDirectoryURL,
            includingPropertiesForKeys: nil
        ) else { return }

        for url in urls where url.pathExtension == "plist" && !names.contains(url.lastPathComponent) {
            try? FileManager.default.removeItem(at: url)
        }
    }

    private static func isValidInboxIdentity(_ value: String) -> Bool {
        StoredRecord.isValidName(value, maximumBytes: maximumInboxIdentityBytes)
    }

    private static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    private static func makeBlobEncoder() -> PropertyListEncoder {
        let encoder = PropertyListEncoder()
        encoder.outputFormat = .binary
        return encoder
    }

    private static func checksum64(_ data: Data) -> UInt64 {
        var value: UInt64 = 14_695_981_039_346_656_037
        for byte in data {
            value ^= UInt64(byte)
            value &*= 1_099_511_628_211
        }
        return value
    }

    private static func writeAtomically(to url: URL, data: Data) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url, options: .atomic)
    }
}
