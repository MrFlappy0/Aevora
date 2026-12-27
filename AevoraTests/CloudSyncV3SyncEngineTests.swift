#if !SWIFT_PACKAGE
import CloudKit
import Foundation
import Testing
@testable import Aevora

struct CloudSyncV3SyncEngineTests {
    private actor ChangeRecorder {
        private var values: [CloudSyncV3SyncEngine.ReceivedChanges] = []

        func append(_ value: CloudSyncV3SyncEngine.ReceivedChanges) {
            values.append(value)
        }

        func all() -> [CloudSyncV3SyncEngine.ReceivedChanges] { values }
    }

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CloudSyncV3SyncEngineTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func scope(owner: String = "isolated-owner") throws -> CloudSyncV3Journal.Scope {
        try .init(
            containerIdentifier: "iCloud.example.Aevora",
            databaseIdentifier: "private",
            ownerRecordName: owner,
            protocolVersion: 3
        )
    }

    private func recordID(_ name: String, zone: String) -> CKRecord.ID {
        CKRecord.ID(
            recordName: name,
            zoneID: CKRecordZone.ID(zoneName: zone, ownerName: CKCurrentUserDefaultName)
        )
    }

    private func shardRecord(
        zone: String = CloudSyncV3SyncEngine.dataZoneName,
        content: String = "payload"
    ) throws -> CKRecord {
        let shard = CloudSyncV3Shard(
            kind: .sessions,
            partition: "aa",
            itemCount: 1,
            payload: Data(content.utf8)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let record = CKRecord(
            recordType: CloudSyncV3SyncEngine.recordType,
            recordID: recordID(shard.recordName, zone: zone)
        )
        record["payload"] = try encoder.encode(shard) as CKRecordValue
        record["recordKind"] = "sessions" as CKRecordValue
        record["formatVersion"] = Int64(CloudSyncV3Manifest.currentFormatVersion) as CKRecordValue
        return record
    }

    private func manifestRecord(legacyTag: String? = nil) throws -> CKRecord {
        let manifest = try CloudSyncV3Manifest.make(
            shards: [],
            rootIndex: nil,
            hasWorkspace: false,
            legacySourceChangeTag: legacyTag
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let record = CKRecord(
            recordType: CloudSyncV3SyncEngine.recordType,
            recordID: recordID(CloudSyncV3Manifest.recordName, zone: CloudSyncV3SyncEngine.controlZoneName)
        )
        record["payload"] = try encoder.encode(manifest) as CKRecordValue
        record["recordKind"] = "manifest" as CKRecordValue
        record["formatVersion"] = Int64(CloudSyncV3Manifest.currentFormatVersion) as CKRecordValue
        return record
    }

    private func serializedState(_ marker: String) throws -> Data {
        let encodedFixture = Data(
            "{\"data\":\"\(Data(marker.utf8).base64EncodedString())\"}".utf8
        )
        let value = try JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: encodedFixture)
        return try CloudSyncV3Journal.encodeEngineState(value)
    }

    @Test func recordArchiveRoundTripsZoneIdentityAndFields() throws {
        let source = CKRecord(recordType: "AevoraSyncV3Record", recordID: recordID("shard-1", zone: "archive-v3"))
        source["payload"] = Data("immutable shard".utf8) as CKRecordValue
        source["recordKind"] = "shard" as CKRecordValue
        source["formatVersion"] = Int64(3) as CKRecordValue

        let stored = try CloudSyncV3SyncEngine.store(source)
        let restored = try CloudSyncV3SyncEngine.materialize(stored)

        #expect(restored.recordID.recordName == source.recordID.recordName)
        #expect(restored.recordID.zoneID.zoneName == "archive-v3")
        #expect(restored.recordID.zoneID.ownerName == CKCurrentUserDefaultName)
        #expect(restored.recordType == source.recordType)
        #expect(restored["payload"] as? Data == Data("immutable shard".utf8))
        #expect(restored["recordKind"] as? String == "shard")
        #expect(restored["formatVersion"] as? Int64 == 3)
    }

    @Test func eachSendBatchUsesItsRequestedRecordScope() throws {
        let first = CKSyncEngine.PendingRecordZoneChange.saveRecord(recordID("a", zone: "zone-a"))
        let second = CKSyncEngine.PendingRecordZoneChange.saveRecord(recordID("b", zone: "zone-b"))
        let third = CKSyncEngine.PendingRecordZoneChange.deleteRecord(recordID("c", zone: "zone-a"))
        let requested = CKSyncEngine.SendChangesOptions.Scope.recordIDs([
            recordID("a", zone: "zone-a"),
            recordID("c", zone: "zone-a")
        ])

        let selected = CloudSyncV3SyncEngine.changes([first, second, third], in: requested)

        #expect(selected.count == 2)
        #expect(selected.contains { if case .saveRecord(let id) = $0 { id.recordName == "a" } else { false } })
        #expect(selected.contains { if case .deleteRecord(let id) = $0 { id.recordName == "c" } else { false } })
        #expect(!selected.contains { if case .saveRecord(let id) = $0 { id.recordName == "b" } else { false } })
    }

    @Test func zoneNotFoundRequeuesZoneAndRecordAndReopensTheDurableGate() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        let outgoing = try shardRecord(content: "pending-after-zone-loss")
        try await adapter.enqueue(outgoing)
        try await journal.markRequiredZonesReady()
        let recovery = CloudSyncV3SyncEngine.zoneNotFoundRecoveryChanges(for: outgoing.recordID)

        #expect(recovery.databaseChanges.count == 1)
        #expect(recovery.recordChanges.count == 1)
        if case .saveZone(let zone) = try #require(recovery.databaseChanges.first) {
            #expect(zone.zoneID == outgoing.recordID.zoneID)
        } else {
            Issue.record("Expected the missing V3 zone to be re-created")
        }
        if case .saveRecord(let recordID) = try #require(recovery.recordChanges.first) {
            #expect(recordID == outgoing.recordID)
        } else {
            Issue.record("Expected the durable record to be retried after zone creation")
        }

        try await adapter.recordFailedSave(outgoing, error: CKError(.zoneNotFound))

        let state = try await journal.recoveryState()
        let identity = try CloudSyncV3Journal.RecordIdentity(recordID: outgoing.recordID)
        #expect(!state.requiredZonesReady)
        #expect(state.outboxIdentities.contains(identity))
    }

    @Test func startupReplayUsesDurablePayloadAndV3ZoneIdentity() throws {
        let first = try CloudSyncV3SyncEngine.store(shardRecord(content: "first"))
        let second = try CloudSyncV3SyncEngine.store(shardRecord(content: "second"))
        let alreadyPending = CKSyncEngine.PendingRecordZoneChange.saveRecord(first.identity.cloudKitRecordID)

        let replay = try CloudSyncV3SyncEngine.pendingChangesToReplay(
            outbox: [
                first.identity.storageKey: first,
                second.identity.storageKey: second
            ],
            existingChanges: [alreadyPending]
        )

        #expect(replay.count == 1)
        guard case .saveRecord(let id) = try #require(replay.first) else {
            Issue.record("Expected a save to be replayed")
            return
        }
        #expect(id.recordName == second.recordName)
        #expect(id.zoneID.zoneName == CloudSyncV3SyncEngine.dataZoneName)
    }

    @Test func fetchedChangesAndCheckpointCommitBeforeCallback() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: url)
        let recorder = ChangeRecorder()
        let adapter = try CloudSyncV3SyncEngine(
            scope: scope,
            journal: journal,
            onReceivedChanges: { await recorder.append($0) }
        )
        let remote = try manifestRecord()
        let checkpoint = try serializedState("checkpoint-a")

        try await adapter.recordFetchedChanges([remote], deletions: [])
        try await adapter.persistCheckpoint(checkpoint, pendingChanges: [])

        let snapshot = try await journal.load()
        let deliveries = await recorder.all()
        #expect(snapshot.engineState == checkpoint)
        #expect(snapshot.inbox.count == 1)
        #expect(deliveries.count == 1)
        #expect(deliveries.first?.inboxIdentityKeys.count == 1)
        #expect(deliveries.first?.inboxDeletionKeys.isEmpty == true)
        #expect(snapshot.inbox.values.first?.identity.zoneName == CloudSyncV3SyncEngine.controlZoneName)
    }

    @Test func cloudSendCheckpointDoesNotAcknowledgeASeparateDomainReceipt() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let recorder = ChangeRecorder()
        let adapter = try CloudSyncV3SyncEngine(
            scope: scope,
            journal: journal,
            onReceivedChanges: { await recorder.append($0) }
        )
        let outgoing = try shardRecord(content: "outgoing")
        try await adapter.enqueue(outgoing)
        let checkpoint = try serializedState("after-send")
        let pending = [CKSyncEngine.PendingRecordZoneChange.saveRecord(outgoing.recordID)]

        try await adapter.persistCheckpoint(checkpoint, pendingChanges: pending)

        let snapshot = try await journal.load()
        let identity = try CloudSyncV3Journal.RecordIdentity(recordID: outgoing.recordID)
        #expect(snapshot.outbox[identity.storageKey] != nil)
        #expect(snapshot.engineState == checkpoint)
        #expect(await recorder.all().isEmpty)
    }

    @Test func sentV3SaveAcknowledgesOutboxAtomicallyWithCheckpoint() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        let outgoing = try shardRecord(content: "saved")
        try await adapter.enqueue(outgoing)
        try await adapter.recordSentChanges([outgoing], failedSaves: [])
        let checkpoint = try serializedState("after-confirmed-save")

        try await adapter.persistCheckpoint(checkpoint, pendingChanges: [])

        let snapshot = try await journal.load()
        #expect(snapshot.outbox.isEmpty)
        #expect(snapshot.engineState == checkpoint)
    }

    @Test func identicalServerRecordAcknowledgesALostResponse() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        let outgoing = try shardRecord(content: "saved")
        try await adapter.enqueue(outgoing)

        try await adapter.recordFailedSave(outgoing, error: CKError(.serverRecordChanged,
            userInfo: [CKRecordChangedErrorServerRecordKey: outgoing]))
        try await adapter.persistCheckpoint(try serializedState("lost-response"), pendingChanges: [])

        #expect(try await journal.load().outbox.isEmpty)
    }

    @Test func divergentManifestConflictRebasesOnlyAfterRefetchAndDoesNotPrematurelyAcknowledge() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        let localManifest = try manifestRecord(legacyTag: "local-revision")
        try await adapter.enqueue(localManifest)
        let serverManifest = try manifestRecord(legacyTag: "server-revision")
        let error = CKError(.serverRecordChanged, userInfo: [CKRecordChangedErrorServerRecordKey: serverManifest])

        try await adapter.recordFailedSave(localManifest, error: error)

        let identity = try CloudSyncV3Journal.RecordIdentity(recordID: localManifest.recordID)
        let conflicted = try #require(await journal.loadOutboxRecord(identity))
        #expect(try CloudSyncV3SyncEngine.materialize(conflicted)["payload"] as? Data
                == localManifest["payload"] as? Data)

        #expect(try await adapter.rebaseConflictedManifest(with: serverManifest))
        let rebased = try #require(await journal.loadOutboxRecord(identity))
        #expect(try CloudSyncV3SyncEngine.materialize(rebased)["payload"] as? Data
                == serverManifest["payload"] as? Data)
        #expect(try await journal.load().outbox.count == 1)

        try await adapter.recordSentChanges([serverManifest], failedSaves: [])
        try await adapter.persistCheckpoint(try serializedState("server-manifest-ack"), pendingChanges: [])
        #expect(try await journal.load().outbox.isEmpty)
    }

    @Test func unrelatedRecordsAndDeletionsNeverEnterV3Inbox() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let recorder = ChangeRecorder()
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal,
            onReceivedChanges: { await recorder.append($0) })
        let unrelated = CKRecord(recordType: "SharedFocusReceipt", recordID: recordID("receipt-1", zone: "_defaultZone"))

        try await adapter.recordFetchedChanges([unrelated], deletions: [recordID("pomodoro.archive.v2", zone: "_defaultZone")])
        try await adapter.persistCheckpoint(try serializedState("filtered"), pendingChanges: [])

        #expect(try await journal.load().inbox.isEmpty)
        #expect(try await journal.load().inboxDeletions.isEmpty)
        #expect(await recorder.all().isEmpty)
    }

    @Test func malformedV3RecordBlocksAdvancingTheEngineCheckpoint() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        let malformed = CKRecord(recordType: CloudSyncV3SyncEngine.recordType,
            recordID: recordID("archive-v3.sessions.bad", zone: CloudSyncV3SyncEngine.dataZoneName))

        await #expect(throws: CloudSyncV3SyncEngine.SyncError.invalidRecordArchive) {
            try await adapter.recordFetchedChanges([malformed], deletions: [])
        }
        await #expect(throws: CloudSyncV3SyncEngine.SyncError.checkpointBlocked) {
            try await adapter.persistCheckpoint(try serializedState("must-not-advance"), pendingChanges: [])
        }
        #expect(try await journal.load().engineState == nil)
    }

    @Test func newerRecordVersionIsReportedAndNotStored() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: directory.appendingPathComponent("journal.json"))
        let adapter = try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        let record = try manifestRecord()
        record["formatVersion"] = Int64(CloudSyncV3Manifest.currentFormatVersion + 1) as CKRecordValue

        await #expect(throws: CloudSyncV3SyncEngine.SyncError.newerFormat) {
            try await adapter.recordFetchedChanges([record], deletions: [])
        }
        #expect(try await journal.load().inbox.isEmpty)
    }

    @Test func privateDatabaseIsRequiredAtConstruction() throws {
        let scope = try CloudSyncV3Journal.Scope(
            containerIdentifier: "iCloud.example.Aevora",
            databaseIdentifier: "shared",
            ownerRecordName: "isolated-owner",
            protocolVersion: 3
        )
        let journal = CloudSyncV3Journal(scope: scope, fileURL: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))

        #expect(throws: CloudSyncV3SyncEngine.SyncError.privateDatabaseRequired) {
            try CloudSyncV3SyncEngine(scope: scope, journal: journal, onReceivedChanges: { _ in })
        }
    }
}
#endif
