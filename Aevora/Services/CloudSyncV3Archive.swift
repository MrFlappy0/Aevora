import CryptoKit
import Foundation

/// Cloud archive records are versioned independently from SwiftData and LocalBackup.
/// LocalBackup V1/V2 remains the import/export and migration format.
nonisolated struct CloudSyncV3Shard: Codable, Equatable, Sendable, Identifiable {
    static let currentFormatVersion = 3
    static let maximumPayloadBytes = 700_000
    static let maximumEncodedRecordPayloadBytes = 1_000_000
    static let maximumSnapshotPayloadBytes = 128_000_000

    enum Kind: String, Codable, CaseIterable, Sendable {
        case sessions
        case tasks
        case projects
        case organization
        case categories
        case activities
        case details
        case portablePreferences
    }

    let formatVersion: Int
    let kind: Kind
    /// A lowercase hexadecimal UUID prefix; preferences use `global`.
    let partition: String
    let itemCount: Int
    let payload: Data
    let digest: Data

    var id: String { recordName }
    var digestHex: String { Self.hex(digest) }
    /// Content-addressed names keep the previously published generation readable
    /// until a new root manifest has been committed.
    var recordName: String { "archive-v3.\(kind.rawValue).\(partition).\(digestHex)" }

    init(kind: Kind, partition: String, itemCount: Int, payload: Data) {
        formatVersion = Self.currentFormatVersion
        self.kind = kind
        self.partition = partition
        self.itemCount = itemCount
        self.payload = payload
        digest = Data(SHA256.hash(data: payload))
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion else {
            throw CloudSyncV3ArchiveError.unsupportedVersion(formatVersion)
        }
        let validPartition = partition == "global"
            || ((2...32).contains(partition.utf8.count) && partition.utf8.allSatisfy(Self.isHex))
        guard validPartition, itemCount > 0 else {
            throw CloudSyncV3ArchiveError.invalidShard(recordName)
        }
        guard payload.count <= Self.maximumPayloadBytes else {
            throw CloudSyncV3ArchiveError.shardTooLarge(recordName, bytes: payload.count)
        }
        guard Data(SHA256.hash(data: payload)) == digest else {
            throw CloudSyncV3ArchiveError.digestMismatch(recordName)
        }
        if kind == .portablePreferences {
            guard partition == "global", itemCount <= 64 else {
                throw CloudSyncV3ArchiveError.invalidShard(recordName)
            }
        } else {
            guard partition != "global" else { throw CloudSyncV3ArchiveError.invalidShard(recordName) }
        }
    }

    fileprivate static func hex(_ data: Data) -> String {
        data.map { String(format: "%02x", $0) }.joined()
    }

    fileprivate static func isHex(_ byte: UInt8) -> Bool {
        (48...57).contains(byte) || (97...102).contains(byte)
    }
}

/// A bounded node in a content-addressed index tree. Large histories use multiple
/// small index records, so editing one UUID partition never rewrites a large manifest.
nonisolated struct CloudSyncV3Index: Codable, Equatable, Sendable, Identifiable {
    static let currentFormatVersion = 3
    static let maximumPayloadBytes = 100_000
    static let maximumEntries = 512
    static let maximumRecordsPerSnapshot = 20_000
    static let maximumSnapshotPayloadBytes = 16_000_000

    enum EntryKind: String, Codable, Sendable { case shard, index }

    struct Entry: Codable, Equatable, Sendable {
        let kind: EntryKind
        let recordName: String
        let digest: Data
        let itemCount: Int
        let shardKind: CloudSyncV3Shard.Kind?
        let partition: String?
        let indexLevel: Int?

        static func shard(_ value: CloudSyncV3Shard) -> Self {
            Self(kind: .shard, recordName: value.recordName, digest: value.digest,
                 itemCount: value.itemCount, shardKind: value.kind, partition: value.partition,
                 indexLevel: nil)
        }

        static func index(_ value: CloudSyncV3Index) -> Self {
            Self(kind: .index, recordName: value.recordName, digest: value.digest,
                 itemCount: value.entries.count, shardKind: nil, partition: nil,
                 indexLevel: value.level)
        }
    }

    struct RootDescriptor: Codable, Equatable, Sendable {
        let recordName: String
        let digest: Data
        let level: Int
        let entryCount: Int

        init(_ value: CloudSyncV3Index) {
            recordName = value.recordName
            digest = value.digest
            level = value.level
            entryCount = value.entries.count
        }

        init(recordName: String, digest: Data, level: Int, entryCount: Int) {
            self.recordName = recordName
            self.digest = digest
            self.level = level
            self.entryCount = entryCount
        }
    }

    private struct DigestInput: Codable, Sendable {
        let formatVersion: Int
        let level: Int
        let bucketPrefix: String
        let entries: [Entry]
    }

    let formatVersion: Int
    let level: Int
    let bucketPrefix: String
    let entries: [Entry]
    let digest: Data

    var id: String { recordName }
    var digestHex: String { CloudSyncV3Shard.hex(digest) }
    var recordName: String { "archive-v3.index.\(level).\(bucketPrefix).\(digestHex)" }

    static func make(level: Int, bucketPrefix: String, entries: [Entry]) throws -> Self {
        let ordered = entries.sorted { $0.recordName < $1.recordName }
        let input = DigestInput(formatVersion: currentFormatVersion, level: level,
                                bucketPrefix: bucketPrefix, entries: ordered)
        let bytes = try encoder().encode(input)
        let result = Self(formatVersion: currentFormatVersion, level: level, bucketPrefix: bucketPrefix,
                          entries: ordered, digest: Data(SHA256.hash(data: bytes)))
        try result.validate()
        return result
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion, (0...16).contains(level),
              (bucketPrefix == "root" || ((2...64).contains(bucketPrefix.utf8.count)
                && bucketPrefix.utf8.allSatisfy(CloudSyncV3Shard.isHex))),
              !entries.isEmpty, entries.count <= Self.maximumEntries,
              digest.count == 32,
              entries == entries.sorted(by: { $0.recordName < $1.recordName }),
              Set(entries.map(\.recordName)).count == entries.count else {
            throw CloudSyncV3ArchiveError.invalidIndex(recordName)
        }
        for entry in entries {
            guard entry.digest.count == 32, entry.itemCount > 0,
                  bucketPrefix == "root" || CloudSyncV3Shard.hex(entry.digest).hasPrefix(bucketPrefix) else {
                throw CloudSyncV3ArchiveError.invalidIndex(recordName)
            }
            switch (level, entry.kind) {
            case (0, .shard):
                guard let kind = entry.shardKind, let partition = entry.partition,
                      entry.indexLevel == nil,
                      Self.isValidCloudKitRecordName(entry.recordName),
                      Self.isValidShardPartition(partition, kind: kind),
                      entry.recordName == "archive-v3.\(kind.rawValue).\(partition).\(CloudSyncV3Shard.hex(entry.digest))" else {
                    throw CloudSyncV3ArchiveError.invalidIndex(recordName)
                }
            case (1...16, .index):
                guard entry.shardKind == nil, entry.partition == nil,
                      entry.indexLevel == level - 1,
                      Self.isValidRecordName(entry.recordName, level: level - 1, digest: entry.digest) else {
                    throw CloudSyncV3ArchiveError.invalidIndex(recordName)
                }
            default:
                throw CloudSyncV3ArchiveError.invalidIndex(recordName)
            }
        }
        let bytes = try Self.encoder().encode(DigestInput(formatVersion: formatVersion, level: level,
            bucketPrefix: bucketPrefix, entries: entries))
        guard bytes.count <= Self.maximumPayloadBytes else {
            throw CloudSyncV3ArchiveError.indexTooLarge(recordName, bytes: bytes.count)
        }
        guard Data(SHA256.hash(data: bytes)) == digest else {
            throw CloudSyncV3ArchiveError.digestMismatch(recordName)
        }
    }

    func encoded() throws -> Data {
        try validate()
        let bytes = try Self.encoder().encode(self)
        guard bytes.count <= Self.maximumPayloadBytes else {
            throw CloudSyncV3ArchiveError.indexTooLarge(recordName, bytes: bytes.count)
        }
        return bytes
    }

    static func isValidRecordName(_ value: String, level: Int, digest: Data) -> Bool {
        guard (0...16).contains(level), digest.count == 32,
              isValidCloudKitRecordName(value) else { return false }
        let prefix = "archive-v3.index.\(level)."
        let suffix = ".\(CloudSyncV3Shard.hex(digest))"
        guard value.hasPrefix(prefix), value.hasSuffix(suffix),
              value.utf8.count > prefix.utf8.count + suffix.utf8.count else { return false }
        let bucket = String(value.dropFirst(prefix.count).dropLast(suffix.count))
        return bucket == "root"
            || ((2...64).contains(bucket.utf8.count) && bucket.utf8.allSatisfy(CloudSyncV3Shard.isHex))
    }

    private static func isValidCloudKitRecordName(_ value: String) -> Bool {
        value.utf8.count <= 255 && value.utf8.allSatisfy { $0 >= 0x20 && $0 < 0x7f }
    }

    private static func isValidShardPartition(_ value: String, kind: CloudSyncV3Shard.Kind) -> Bool {
        let valid = value == "global"
            || ((2...32).contains(value.utf8.count) && value.utf8.allSatisfy(CloudSyncV3Shard.isHex))
        guard valid else { return false }
        return kind == .portablePreferences ? value == "global" : value != "global"
    }

    private static func encoder() -> JSONEncoder {
        let value = JSONEncoder()
        value.outputFormatting = [.sortedKeys]
        return value
    }
}

/// Durable operator attestation for the one-time archive cutover. It is included
/// in the committed manifest so later V3 clients can stop consulting V1/V2.
nonisolated struct CloudSyncV3CutoverProof: Codable, Equatable, Sendable {
    let evidenceReference: String
    let reviewedInstallationIDs: [UUID]
    let allInstallationsUpdated: Bool
    let noUnrepresentedLegacyWrites: Bool

    init(evidenceReference: String, reviewedInstallationIDs: [UUID],
         allInstallationsUpdated: Bool, noUnrepresentedLegacyWrites: Bool) {
        self.evidenceReference = evidenceReference
        self.reviewedInstallationIDs = reviewedInstallationIDs
        self.allInstallationsUpdated = allInstallationsUpdated
        self.noUnrepresentedLegacyWrites = noUnrepresentedLegacyWrites
    }

    func validate() throws {
        let trimmedEvidence = evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEvidence.isEmpty, trimmedEvidence == evidenceReference,
              evidenceReference.utf8.count <= 512,
              !reviewedInstallationIDs.isEmpty, reviewedInstallationIDs.count <= 256,
              Set(reviewedInstallationIDs).count == reviewedInstallationIDs.count,
              reviewedInstallationIDs == reviewedInstallationIDs.sorted(by: {
                  $0.uuidString < $1.uuidString
              }),
              allInstallationsUpdated, noUnrepresentedLegacyWrites else {
            throw CloudSyncV3ArchiveError.invalidManifest
        }
    }
}

nonisolated struct CloudSyncV3Manifest: Codable, Equatable, Sendable {
    static let currentFormatVersion = 3
    static let recordName = "archive-v3.manifest"
    static let maximumPayloadBytes = 100_000

    struct KindCount: Codable, Equatable, Sendable {
        let kind: CloudSyncV3Shard.Kind
        let count: Int
    }

    private struct DigestInput: Codable, Sendable {
        let formatVersion: Int
        let hasWorkspace: Bool
        let legacySourceChangeTag: String?
        let cutoverProof: CloudSyncV3CutoverProof?
        let kindCounts: [KindCount]
        let rootIndex: CloudSyncV3Index.RootDescriptor?
    }

    let formatVersion: Int
    let hasWorkspace: Bool
    let legacySourceChangeTag: String?
    let cutoverProof: CloudSyncV3CutoverProof?
    let kindCounts: [KindCount]
    let rootIndex: CloudSyncV3Index.RootDescriptor?
    let digest: Data

    static func make(shards: [CloudSyncV3Shard], rootIndex: CloudSyncV3Index.RootDescriptor?,
                     hasWorkspace: Bool, legacySourceChangeTag: String?,
                     cutoverProof: CloudSyncV3CutoverProof? = nil) throws -> Self {
        var counts = Dictionary(uniqueKeysWithValues: CloudSyncV3Shard.Kind.allCases.map { ($0, 0) })
        for shard in shards {
            let (total, overflow) = counts[shard.kind, default: 0].addingReportingOverflow(shard.itemCount)
            guard !overflow else { throw CloudSyncV3ArchiveError.invalidManifest }
            counts[shard.kind] = total
        }
        let kindCounts = CloudSyncV3Shard.Kind.allCases.map {
            KindCount(kind: $0, count: counts[$0, default: 0])
        }
        let input = DigestInput(formatVersion: currentFormatVersion, hasWorkspace: hasWorkspace,
                                legacySourceChangeTag: legacySourceChangeTag,
                                cutoverProof: cutoverProof,
                                kindCounts: kindCounts, rootIndex: rootIndex)
        let bytes = try Self.encoder().encode(input)
        let result = Self(formatVersion: currentFormatVersion, hasWorkspace: hasWorkspace,
                          legacySourceChangeTag: legacySourceChangeTag,
                          cutoverProof: cutoverProof,
                          kindCounts: kindCounts, rootIndex: rootIndex,
                          digest: Data(SHA256.hash(data: bytes)))
        try result.validate()
        return result
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion,
              kindCounts.map(\.kind) == CloudSyncV3Shard.Kind.allCases,
              (legacySourceChangeTag?.utf8.count ?? 0) <= 512,
              cutoverProof == nil || legacySourceChangeTag == nil,
              digest.count == 32 else { throw CloudSyncV3ArchiveError.invalidManifest }
        try cutoverProof?.validate()
        for item in kindCounts {
            guard item.count >= 0, item.count <= Self.maximumItems(for: item.kind) else {
                throw CloudSyncV3ArchiveError.invalidManifest
            }
        }
        let workspaceKinds: Set<CloudSyncV3Shard.Kind> = [.categories, .activities, .details, .portablePreferences]
        if !hasWorkspace, kindCounts.contains(where: { workspaceKinds.contains($0.kind) && $0.count > 0 }) {
            throw CloudSyncV3ArchiveError.invalidManifest
        }
        if let rootIndex {
            guard (0...16).contains(rootIndex.level), (1...CloudSyncV3Index.maximumEntries).contains(rootIndex.entryCount),
                  rootIndex.digest.count == 32,
                  CloudSyncV3Index.isValidRecordName(rootIndex.recordName,
                    level: rootIndex.level, digest: rootIndex.digest) else {
                throw CloudSyncV3ArchiveError.invalidManifest
            }
        } else if kindCounts.contains(where: { $0.count > 0 }) {
            throw CloudSyncV3ArchiveError.invalidManifest
        }
        if rootIndex != nil && !kindCounts.contains(where: { $0.count > 0 }) {
            throw CloudSyncV3ArchiveError.invalidManifest
        }
        let input = DigestInput(formatVersion: formatVersion, hasWorkspace: hasWorkspace,
                                legacySourceChangeTag: legacySourceChangeTag,
                                cutoverProof: cutoverProof,
                                kindCounts: kindCounts, rootIndex: rootIndex)
        let bytes = try Self.encoder().encode(input)
        guard bytes.count <= Self.maximumPayloadBytes,
              Data(SHA256.hash(data: bytes)) == digest else {
            throw CloudSyncV3ArchiveError.manifestDigestMismatch
        }
    }

    private static func maximumItems(for kind: CloudSyncV3Shard.Kind) -> Int {
        switch kind {
        case .sessions: 100_000
        case .tasks: 10_000
        case .projects, .categories: 1_000
        case .organization, .details: 110_000
        case .activities: 10_000
        case .portablePreferences: 64
        }
    }

    private init(formatVersion: Int, hasWorkspace: Bool, legacySourceChangeTag: String?,
                 cutoverProof: CloudSyncV3CutoverProof?,
                 kindCounts: [KindCount], rootIndex: CloudSyncV3Index.RootDescriptor?, digest: Data) {
        self.formatVersion = formatVersion
        self.hasWorkspace = hasWorkspace
        self.legacySourceChangeTag = legacySourceChangeTag
        self.cutoverProof = cutoverProof
        self.kindCounts = kindCounts
        self.rootIndex = rootIndex
        self.digest = digest
    }

    private static func encoder() -> JSONEncoder {
        let value = JSONEncoder()
        value.outputFormatting = [.sortedKeys]
        return value
    }
}

nonisolated struct CloudSyncV3Record: Equatable, Sendable, Identifiable {
    enum Kind: Int, Sendable { case shard, index, manifest }

    let recordName: String
    let kind: Kind
    let level: Int
    let payload: Data

    var id: String { recordName }
}

/// A lightweight reference to a record whose JSON payload is encoded only when needed.
/// `Data` values in shards retain their copy-on-write storage instead of duplicating bytes.
nonisolated struct CloudSyncV3RecordReference: Sendable {
    private enum Source: Sendable {
        case shard(CloudSyncV3Shard)
        case index(CloudSyncV3Index)
        case manifest(CloudSyncV3Manifest)
    }

    let recordName: String
    let kind: CloudSyncV3Record.Kind
    let level: Int
    private let source: Source

    private init(recordName: String, kind: CloudSyncV3Record.Kind, level: Int, source: Source) {
        self.recordName = recordName
        self.kind = kind
        self.level = level
        self.source = source
    }

    static func shard(_ value: CloudSyncV3Shard) -> Self {
        Self(recordName: value.recordName, kind: .shard, level: 0, source: .shard(value))
    }

    static func index(_ value: CloudSyncV3Index) -> Self {
        Self(recordName: value.recordName, kind: .index, level: value.level, source: .index(value))
    }

    static func manifest(_ value: CloudSyncV3Manifest) -> Self {
        Self(recordName: CloudSyncV3Manifest.recordName, kind: .manifest,
             level: Int.max, source: .manifest(value))
    }

    func encodedRecord(using encoder: JSONEncoder) throws -> CloudSyncV3Record {
        let payload: Data
        switch source {
        case .shard(let shard):
            payload = try encoder.encode(shard)
        case .index(let index):
            payload = try index.encoded()
        case .manifest(let manifest):
            payload = try encoder.encode(manifest)
        }
        return CloudSyncV3Record(recordName: recordName, kind: kind, level: level, payload: payload)
    }
}

nonisolated struct CloudSyncV3ChangeSet: Sendable {
    let immutableRecords: [CloudSyncV3RecordReference]
    let manifestRecord: CloudSyncV3RecordReference?
}

nonisolated struct CloudSyncV3Snapshot: Equatable, Sendable {
    let manifest: CloudSyncV3Manifest
    let indices: [CloudSyncV3Index]
    let shards: [CloudSyncV3Shard]

    /// Writes immutable data/index records first; the small root manifest is the commit point.
    /// Absence from a new root never emits a deletion or a user-data tombstone.
    func changedRecords(comparedTo previous: CloudSyncV3Snapshot?) throws -> [CloudSyncV3Record] {
        let changes = changedReferences(comparedTo: previous)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var result: [CloudSyncV3Record] = []
        result.reserveCapacity(changes.immutableRecords.count + (changes.manifestRecord == nil ? 0 : 1))
        for reference in changes.immutableRecords {
            result.append(try reference.encodedRecord(using: encoder))
        }
        if let manifest = changes.manifestRecord {
            result.append(try manifest.encodedRecord(using: encoder))
        }
        return result
    }

    /// Returns only changed record references. Callers can serialize a bounded batch at a time.
    func changedReferences(comparedTo previous: CloudSyncV3Snapshot?) -> CloudSyncV3ChangeSet {
        let oldShardNames = Set(previous?.shards.map(\.recordName) ?? [])
        let oldIndexNames = Set(previous?.indices.map(\.recordName) ?? [])
        var immutable = shards.filter { !oldShardNames.contains($0.recordName) }.map {
            CloudSyncV3RecordReference.shard($0)
        }
        immutable += indices.filter { !oldIndexNames.contains($0.recordName) }.map {
            CloudSyncV3RecordReference.index($0)
        }
        immutable.sort { lhs, rhs in
            if lhs.kind != rhs.kind { return lhs.kind.rawValue < rhs.kind.rawValue }
            if lhs.level != rhs.level { return lhs.level < rhs.level }
            return lhs.recordName < rhs.recordName
        }
        return CloudSyncV3ChangeSet(immutableRecords: immutable,
            manifestRecord: previous?.manifest != manifest ? .manifest(manifest) : nil)
    }
}

/// Reuses already validated, content-addressed records while fetching a newer
/// manifest. A record name includes its content digest, so a matching name is
/// immutable and safe to reuse within the same account-scoped transport cache.
nonisolated struct CloudSyncV3SnapshotReuse: Sendable {
    private let indicesByName: [String: CloudSyncV3Index]
    private let shardsByName: [String: CloudSyncV3Shard]

    init(_ snapshot: CloudSyncV3Snapshot?) {
        indicesByName = Dictionary(uniqueKeysWithValues: (snapshot?.indices ?? []).map {
            ($0.recordName, $0)
        })
        shardsByName = Dictionary(uniqueKeysWithValues: (snapshot?.shards ?? []).map {
            ($0.recordName, $0)
        })
    }

    func index(named recordName: String) -> CloudSyncV3Index? {
        indicesByName[recordName]
    }

    func shard(named recordName: String) -> CloudSyncV3Shard? {
        shardsByName[recordName]
    }

    func missingIndexRecordNames(in recordNames: [String]) -> [String] {
        recordNames.filter { indicesByName[$0] == nil }
    }

    func missingShardRecordNames(in recordNames: [String]) -> [String] {
        recordNames.filter { shardsByName[$0] == nil }
    }

    func cachedShardPayloadBytes(in recordNames: [String]) throws -> Int {
        var seen = Set<String>()
        var total = 0
        for name in recordNames {
            guard seen.insert(name).inserted else { throw CloudSyncV3ArchiveError.incompleteSnapshot }
            guard let shard = shardsByName[name] else { continue }
            let (next, overflow) = total.addingReportingOverflow(shard.payload.count)
            guard !overflow, next <= CloudSyncV3Shard.maximumSnapshotPayloadBytes else {
                throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : next)
            }
            total = next
        }
        return total
    }
}

/// Sizes each sequential CloudKit fetch so retained records and the next
/// response batch stay within a known payload budget, with at most one
/// service-sized record required to cross a sub-record remainder.
nonisolated enum CloudSyncV3FetchBatchPlanner {
    static let maximumCloudKitRecordPayloadBytes = 1_000_000

    static func maximumBatchCount(
        totalPayloadBudget: Int,
        previouslyFetchedPayloadBytes: Int,
        maximumRecordPayloadBytes: Int,
        upperBound: Int
    ) throws -> Int {
        guard totalPayloadBudget >= 0, previouslyFetchedPayloadBytes >= 0,
              maximumRecordPayloadBytes > 0, upperBound > 0 else {
            throw CloudSyncV3ArchiveError.incompleteSnapshot
        }
        guard previouslyFetchedPayloadBytes <= totalPayloadBudget else {
            throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: previouslyFetchedPayloadBytes)
        }
        let remainingBytes = totalPayloadBudget - previouslyFetchedPayloadBytes
        guard remainingBytes > 0 else {
            throw CloudSyncV3ArchiveError.snapshotTooLarge(
                bytes: previouslyFetchedPayloadBytes == Int.max ? Int.max : previouslyFetchedPayloadBytes + 1
            )
        }
        let serviceBoundedRecordSize = max(maximumRecordPayloadBytes, maximumCloudKitRecordPayloadBytes)
        let worstCaseCapacity = max(1, remainingBytes / serviceBoundedRecordSize)
        return min(upperBound, worstCaseCapacity)
    }
}

nonisolated enum CloudSyncV3ArchiveError: Error, Equatable, Sendable, LocalizedError {
    case unsupportedVersion(Int)
    case invalidShard(String)
    case shardTooLarge(String, bytes: Int)
    case digestMismatch(String)
    case invalidIndex(String)
    case indexTooLarge(String, bytes: Int)
    case invalidManifest
    case manifestDigestMismatch
    case incompleteSnapshot
    case snapshotTooLarge(bytes: Int)

    var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version):
            String(localized: "La version d’archive iCloud V3 \(version) n’est pas prise en charge.")
        case .invalidShard:
            String(localized: "Un fragment de l’archive iCloud V3 est invalide.")
        case .shardTooLarge:
            String(localized: "Un fragment de l’archive iCloud V3 dépasse sa taille autorisée.")
        case .digestMismatch:
            String(localized: "L’intégrité d’un fragment de l’archive iCloud V3 ne peut pas être vérifiée.")
        case .invalidIndex, .indexTooLarge:
            String(localized: "Un index de l’archive iCloud V3 est invalide ou trop volumineux.")
        case .invalidManifest, .manifestDigestMismatch:
            String(localized: "Le manifeste de l’archive iCloud V3 est invalide.")
        case .incompleteSnapshot:
            String(localized: "L’archive iCloud V3 est incomplète. Les données locales restent conservées.")
        case .snapshotTooLarge(let bytes):
            String(localized: "L’archive iCloud V3 dépasse sa limite de transfert sûre (\(bytes) octets). Les données locales restent conservées.")
        }
    }
}

/// Deterministic, bounded CloudKit payloads. Updating one item rewrites its UUID partition,
/// a short path of content-addressed index nodes, and the root manifest.
nonisolated enum CloudSyncV3ArchiveCodec {
    /// Merge baselines may exceed the 20 MB user-export limit. They still need a
    /// strict ceiling because the legacy archive service keeps them in memory.
    static let maximumLocalBaselineBytes = 192_000_000

    private static func makeEncoder() -> JSONEncoder {
        let value = JSONEncoder()
        value.outputFormatting = [.sortedKeys]
        return value
    }

    static func encodeLocalBaseline(_ archive: LocalBackup) throws -> Data {
        try archive.validate()
        let data = try makeEncoder().encode(archive)
        guard data.count <= maximumLocalBaselineBytes else {
            throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: data.count)
        }
        return data
    }

    static func decodeLocalBaseline(_ data: Data) throws -> LocalBackup {
        guard data.count <= maximumLocalBaselineBytes else {
            throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: data.count)
        }
        let archive = try JSONDecoder().decode(LocalBackup.self, from: data)
        try archive.validate()
        return CloudMerge.prepare(archive)
    }

    static func encode(_ source: LocalBackup, legacySourceChangeTag: String? = nil,
                       cutoverProof: CloudSyncV3CutoverProof? = nil) throws -> CloudSyncV3Snapshot {
        try source.validate()
        let archive = CloudMerge.prepare(source)
        try archive.validate()
        let encoder = makeEncoder()
        var shards: [CloudSyncV3Shard] = []
        var totalPayloadBytes = 0

        try append(archive.sessions, kind: .sessions, id: { $0.id }, encoder: encoder,
                   totalBytes: &totalPayloadBytes, into: &shards)
        try append(archive.tasks, kind: .tasks, id: { $0.id }, encoder: encoder,
                   totalBytes: &totalPayloadBytes, into: &shards)
        try append(archive.projects, kind: .projects, id: { $0.id }, encoder: encoder,
                   totalBytes: &totalPayloadBytes, into: &shards)
        try append(archive.organization, kind: .organization, id: { $0.sessionID }, encoder: encoder,
                   totalBytes: &totalPayloadBytes, into: &shards)
        if let workspace = archive.workspace {
            try append(workspace.categories, kind: .categories, id: { $0.id }, encoder: encoder,
                       totalBytes: &totalPayloadBytes, into: &shards)
            try append(workspace.activities, kind: .activities, id: { $0.id }, encoder: encoder,
                       totalBytes: &totalPayloadBytes, into: &shards)
            try append(workspace.details, kind: .details, id: { $0.id }, encoder: encoder,
                       totalBytes: &totalPayloadBytes, into: &shards)
            let preferences = workspace.portablePreferences ?? [:]
            if !preferences.isEmpty {
                let shard = CloudSyncV3Shard(kind: .portablePreferences, partition: "global",
                                             itemCount: preferences.count, payload: try encoder.encode(preferences))
                try shard.validate()
                try append(shard, totalBytes: &totalPayloadBytes, into: &shards)
            }
        }

        shards.sort { $0.recordName < $1.recordName }
        for shard in shards { try shard.validate() }
        let indices = try makeIndexTree(shards)
        let root = indices.max(by: { $0.level < $1.level }).map(CloudSyncV3Index.RootDescriptor.init)
        let manifest = try CloudSyncV3Manifest.make(shards: shards, rootIndex: root,
            hasWorkspace: archive.workspace != nil, legacySourceChangeTag: legacySourceChangeTag,
            cutoverProof: cutoverProof)
        try manifest.validate()
        return CloudSyncV3Snapshot(manifest: manifest, indices: indices, shards: shards)
    }

    /// Rejects partial, mixed, cyclic, oversized or count-inconsistent snapshots before
    /// any decoded value can reach local storage.
    static func decode(manifest: CloudSyncV3Manifest, indices: [CloudSyncV3Index],
                       shards: [CloudSyncV3Shard]) throws -> LocalBackup {
        try manifest.validate()
        guard indices.count <= CloudSyncV3Index.maximumRecordsPerSnapshot,
              Set(indices.map(\.recordName)).count == indices.count,
              Set(shards.map(\.recordName)).count == shards.count else {
            throw CloudSyncV3ArchiveError.invalidManifest
        }
        var totalPayloadBytes = 0
        for shard in shards {
            try shard.validate()
            let (sum, overflow) = totalPayloadBytes.addingReportingOverflow(shard.payload.count)
            guard !overflow, sum <= CloudSyncV3Shard.maximumSnapshotPayloadBytes else {
                throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : sum)
            }
            totalPayloadBytes = sum
        }
        var totalIndexBytes = 0
        for index in indices { try index.validate() }
        for index in indices {
            let size = try index.encoded().count
            let (sum, overflow) = totalIndexBytes.addingReportingOverflow(size)
            guard !overflow, sum <= CloudSyncV3Index.maximumSnapshotPayloadBytes else {
                throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : sum)
            }
            totalIndexBytes = sum
        }

        let indexByName = Dictionary(uniqueKeysWithValues: indices.map { ($0.recordName, $0) })
        let shardByName = Dictionary(uniqueKeysWithValues: shards.map { ($0.recordName, $0) })
        var visitedIndices = Set<String>()
        var visitedShards = Set<String>()
        var dataDescriptors: [CloudSyncV3Index.Entry] = []

        func visit(_ descriptor: CloudSyncV3Index.RootDescriptor) throws {
            guard visitedIndices.insert(descriptor.recordName).inserted,
                  let index = indexByName[descriptor.recordName],
                  index.level == descriptor.level, index.digest == descriptor.digest,
                  index.entries.count == descriptor.entryCount else {
                throw CloudSyncV3ArchiveError.incompleteSnapshot
            }
            try index.validate()
            for entry in index.entries {
                switch entry.kind {
                case .shard:
                    guard index.level == 0,
                          let shard = shardByName[entry.recordName],
                          shard.kind == entry.shardKind, shard.partition == entry.partition,
                          shard.itemCount == entry.itemCount, shard.digest == entry.digest,
                          visitedShards.insert(entry.recordName).inserted else {
                        throw CloudSyncV3ArchiveError.incompleteSnapshot
                    }
                    dataDescriptors.append(entry)
                case .index:
                    guard index.level > 0, let childLevel = entry.indexLevel else {
                        throw CloudSyncV3ArchiveError.incompleteSnapshot
                    }
                    try visit(.init(recordName: entry.recordName, digest: entry.digest,
                                    level: childLevel, entryCount: entry.itemCount))
                }
            }
        }
        if let rootIndex = manifest.rootIndex { try visit(rootIndex) }

        var counts = Dictionary(uniqueKeysWithValues: CloudSyncV3Shard.Kind.allCases.map { ($0, 0) })
        for entry in dataDescriptors {
            guard let kind = entry.shardKind else { throw CloudSyncV3ArchiveError.incompleteSnapshot }
            let (sum, overflow) = counts[kind, default: 0].addingReportingOverflow(entry.itemCount)
            guard !overflow else { throw CloudSyncV3ArchiveError.invalidManifest }
            counts[kind] = sum
        }
        guard manifest.kindCounts.allSatisfy({ counts[$0.kind] == $0.count }) else {
            throw CloudSyncV3ArchiveError.incompleteSnapshot
        }
        if !manifest.hasWorkspace,
           [.categories, .activities, .details, .portablePreferences].contains(where: { counts[$0, default: 0] > 0 }) {
            throw CloudSyncV3ArchiveError.invalidManifest
        }

        var sessions: [LocalBackup.Session] = []
        var tasks: [LocalBackup.TaskRecord] = []
        var projects: [LocalBackup.Project] = []
        var organization: [LocalBackup.Organization] = []
        var categories: [WorkspaceArchive.Category] = []
        var activities: [WorkspaceArchive.Activity] = []
        var details: [WorkspaceArchive.Detail] = []
        var portablePreferences: [String: Data] = [:]
        for entry in dataDescriptors {
            guard let shard = shardByName[entry.recordName], let kind = entry.shardKind else {
                throw CloudSyncV3ArchiveError.incompleteSnapshot
            }
            switch kind {
            case .sessions:
                let values = try JSONDecoder().decode([LocalBackup.Session].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.id }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                sessions += values
            case .tasks:
                let values = try JSONDecoder().decode([LocalBackup.TaskRecord].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.id }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                tasks += values
            case .projects:
                let values = try JSONDecoder().decode([LocalBackup.Project].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.id }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                projects += values
            case .organization:
                let values = try JSONDecoder().decode([LocalBackup.Organization].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.sessionID }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                organization += values
            case .categories:
                let values = try JSONDecoder().decode([WorkspaceArchive.Category].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.id }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                categories += values
            case .activities:
                let values = try JSONDecoder().decode([WorkspaceArchive.Activity].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.id }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                activities += values
            case .details:
                let values = try JSONDecoder().decode([WorkspaceArchive.Detail].self, from: shard.payload)
                try validatePartition(values, partition: shard.partition, id: { $0.id }, recordName: shard.recordName)
                guard values.count == shard.itemCount else { throw CloudSyncV3ArchiveError.invalidShard(shard.recordName) }
                details += values
            case .portablePreferences:
                let values = try JSONDecoder().decode([String: Data].self, from: shard.payload)
                guard shard.partition == "global", values.count == shard.itemCount else {
                    throw CloudSyncV3ArchiveError.invalidShard(shard.recordName)
                }
                for (key, value) in values {
                    guard portablePreferences.updateValue(value, forKey: key) == nil else {
                        throw CloudSyncV3ArchiveError.invalidShard(shard.recordName)
                    }
                }
            }
        }
        sessions.sort { UUID.isOrderedBefore($0.id, $1.id) }
        tasks.sort { UUID.isOrderedBefore($0.id, $1.id) }
        projects.sort { UUID.isOrderedBefore($0.id, $1.id) }
        organization.sort { UUID.isOrderedBefore($0.sessionID, $1.sessionID) }
        categories.sort { UUID.isOrderedBefore($0.id, $1.id) }
        activities.sort { UUID.isOrderedBefore($0.id, $1.id) }
        details.sort { UUID.isOrderedBefore($0.id, $1.id) }

        let workspace = manifest.hasWorkspace
            ? WorkspaceArchive(categories: categories, activities: activities, details: details,
                               portablePreferences: portablePreferences)
            : nil
        let localPreferences = LocalBackup.Preferences(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
            dailyGoalMinutes: 0, autoStartBreak: false, autoStartFocus: false, immersionAutomatically: false)
        let archive = LocalBackup(sessions: sessions, tasks: tasks, projects: projects,
                                  organization: organization, preferences: localPreferences, workspace: workspace)
        try archive.validate()
        return CloudMerge.prepare(archive)
    }

    private static func makeIndexTree(_ shards: [CloudSyncV3Shard]) throws -> [CloudSyncV3Index] {
        guard !shards.isEmpty else { return [] }
        var entries = shards.map(CloudSyncV3Index.Entry.shard)
        var level = 0
        var result: [CloudSyncV3Index] = []
        while !entries.isEmpty {
            let parents = try makeIndexLevel(entries, level: level)
            result += parents
            if parents.count == 1 { return result }
            guard level < 16 else { throw CloudSyncV3ArchiveError.invalidManifest }
            entries = parents.map(CloudSyncV3Index.Entry.index)
            level += 1
        }
        return result
    }

    private static func makeIndexLevel(_ entries: [CloudSyncV3Index.Entry], level: Int) throws -> [CloudSyncV3Index] {
        if entries.count <= CloudSyncV3Index.maximumEntries {
            do { return [try CloudSyncV3Index.make(level: level, bucketPrefix: "root", entries: entries)] }
            catch CloudSyncV3ArchiveError.indexTooLarge { /* Split by digest below. */ }
        }
        var prefixLength = 2
        while prefixLength <= 64 {
            var groups: [String: [CloudSyncV3Index.Entry]] = [:]
            for entry in entries {
                let digest = CloudSyncV3Shard.hex(entry.digest)
                groups[String(digest.prefix(prefixLength)), default: []].append(entry)
            }
            guard groups.values.allSatisfy({ $0.count <= CloudSyncV3Index.maximumEntries }) else {
                prefixLength += 1
                continue
            }
            do {
                return try groups.keys.sorted().map { prefix in
                    try CloudSyncV3Index.make(level: level, bucketPrefix: prefix, entries: groups[prefix] ?? [])
                }
            } catch CloudSyncV3ArchiveError.indexTooLarge {
                prefixLength += 1
            }
        }
        throw CloudSyncV3ArchiveError.invalidManifest
    }

    private static func append<Value: Codable & Sendable>(
        _ values: [Value], kind: CloudSyncV3Shard.Kind, id: (Value) -> UUID,
        encoder: JSONEncoder, totalBytes: inout Int, into result: inout [CloudSyncV3Shard]
    ) throws {
        guard !values.isEmpty else { return }
        var partitions: [String: [Value]] = [:]
        partitions.reserveCapacity(min(values.count, 256))
        for value in values {
            let compactID = id(value).uuidString.replacingOccurrences(of: "-", with: "").lowercased()
            partitions[String(compactID.prefix(2)), default: []].append(value)
        }
        for partition in partitions.keys.sorted() {
            guard let records = partitions[partition] else { continue }
            try appendBucket(records, kind: kind, partition: partition, id: id, encoder: encoder,
                             totalBytes: &totalBytes, into: &result)
        }
    }

    private static func appendBucket<Value: Codable & Sendable>(
        _ values: [Value], kind: CloudSyncV3Shard.Kind, partition: String, id: (Value) -> UUID,
        encoder: JSONEncoder, totalBytes: inout Int, into result: inout [CloudSyncV3Shard]
    ) throws {
        if values.count > 2_000 {
            try splitBucket(values, kind: kind, partition: partition, id: id, encoder: encoder,
                            totalBytes: &totalBytes, into: &result)
            return
        }
        let ordered = values.sorted { UUID.isOrderedBefore(id($0), id($1)) }
        let payload = try encoder.encode(ordered)
        if payload.count <= CloudSyncV3Shard.maximumPayloadBytes {
            let shard = CloudSyncV3Shard(kind: kind, partition: partition, itemCount: ordered.count, payload: payload)
            try shard.validate()
            try append(shard, totalBytes: &totalBytes, into: &result)
            return
        }
        guard partition.utf8.count < 32 else {
            throw CloudSyncV3ArchiveError.shardTooLarge("archive-v3.\(kind.rawValue).\(partition)", bytes: payload.count)
        }
        try splitBucket(values, kind: kind, partition: partition, id: id, encoder: encoder,
                        totalBytes: &totalBytes, into: &result)
    }

    private static func splitBucket<Value: Codable & Sendable>(
        _ values: [Value], kind: CloudSyncV3Shard.Kind, partition: String, id: (Value) -> UUID,
        encoder: JSONEncoder, totalBytes: inout Int, into result: inout [CloudSyncV3Shard]
    ) throws {
        guard partition.utf8.count < 32 else {
            throw CloudSyncV3ArchiveError.shardTooLarge("archive-v3.\(kind.rawValue).\(partition)", bytes: 0)
        }
        var children: [String: [Value]] = [:]
        for value in values {
            let compactID = id(value).uuidString.replacingOccurrences(of: "-", with: "").lowercased()
            children[String(compactID.prefix(partition.utf8.count + 1)), default: []].append(value)
        }
        for child in children.keys.sorted() {
            guard let records = children[child] else { continue }
            try appendBucket(records, kind: kind, partition: child, id: id, encoder: encoder,
                             totalBytes: &totalBytes, into: &result)
        }
    }

    private static func append(_ shard: CloudSyncV3Shard, totalBytes: inout Int,
                               into result: inout [CloudSyncV3Shard]) throws {
        let (sum, overflow) = totalBytes.addingReportingOverflow(shard.payload.count)
        guard !overflow, sum <= CloudSyncV3Shard.maximumSnapshotPayloadBytes else {
            throw CloudSyncV3ArchiveError.snapshotTooLarge(bytes: overflow ? Int.max : sum)
        }
        totalBytes = sum
        result.append(shard)
    }

    private static func validatePartition<Value>(
        _ values: [Value], partition: String, id: (Value) -> UUID, recordName: String
    ) throws {
        guard values.allSatisfy({
            let compactID = id($0).uuidString.replacingOccurrences(of: "-", with: "").lowercased()
            return compactID.hasPrefix(partition)
        }) else { throw CloudSyncV3ArchiveError.invalidShard(recordName) }
    }
}
