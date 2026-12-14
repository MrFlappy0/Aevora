#if !SWIFT_PACKAGE
import CloudKit
import Foundation
import Testing
@testable import Aevora

struct CloudSyncV3JournalTests {
    private struct SimulatedInterruption: Error {}

    private func temporaryDirectory() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CloudSyncV3JournalTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private func scope(
        ownerRecordName: String = "isolated-owner",
        protocolVersion: Int = 3
    ) throws -> CloudSyncV3Journal.Scope {
        try .init(
            containerIdentifier: "iCloud.example.Aevora",
            databaseIdentifier: "private",
            ownerRecordName: ownerRecordName,
            protocolVersion: protocolVersion
        )
    }

    private func record(
        _ name: String,
        payload: String = "payload",
        zoneName: String = CloudSyncV3Journal.RecordIdentity.defaultZoneName
    ) throws -> CloudSyncV3Journal.StoredRecord {
        try .init(recordName: name, recordType: "AevoraWorkspaceV3", payload: Data(payload.utf8), zoneName: zoneName)
    }

    /// Builds a Codable checkpoint fixture without creating CKSyncEngine or contacting CloudKit.
    private func engineState(_ marker: String) throws -> Data {
        let opaqueBytes = Data(marker.utf8).base64EncodedString()
        let encodedFixture = Data("{\"data\":\"\(opaqueBytes)\"}".utf8)
        let serialization = try JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: encodedFixture)
        return try CloudSyncV3Journal.encodeEngineState(serialization)
    }

    @Test func fetchedChangesAndEngineCheckpointSurviveRestartTogether() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: url)
        let checkpoint = try engineState("checkpoint-a")
        let fetched = try record("project-1", payload: "remote-project")

        try await journal.commitFetched(["zone/project-1/change-a": fetched], engineState: checkpoint)

        let reopened = CloudSyncV3Journal(scope: scope, fileURL: url)
        let snapshot = try await reopened.load()
        #expect(snapshot.scope == scope)
        #expect(snapshot.inbox["zone/project-1/change-a"] == fetched)
        #expect(snapshot.engineState == checkpoint)
        #expect(try CloudSyncV3Journal.encodeEngineState(
            CloudSyncV3Journal.decodeEngineState(try #require(snapshot.engineState))
        ) == checkpoint)
    }

    @Test func failedAtomicCommitLeavesPreviousSnapshotAndCommandResumable() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let initial = CloudSyncV3Journal(scope: scope, fileURL: url)
        let command = try record("command-1", payload: "immutable-command")
        let oldCheckpoint = try engineState("old-checkpoint")
        try await initial.enqueue(command)
        try await initial.commitEngineState(oldCheckpoint, pendingRecordNames: [command.recordName])
        let priorBytes = try Data(contentsOf: url)

        let interrupted = CloudSyncV3Journal(
            scope: scope,
            fileURL: url,
            writer: { _, _ in throw SimulatedInterruption() }
        )
        do {
            try await interrupted.commitFetched(
                ["zone/project-2/change-b": try record("project-2", payload: "new")],
                engineState: try engineState("new-checkpoint")
            )
            Issue.record("Expected the injected atomic-write interruption")
        } catch is SimulatedInterruption {
            // The old complete snapshot must remain the only committed version.
        }

        #expect(try Data(contentsOf: url) == priorBytes)
        let resumed = CloudSyncV3Journal(scope: scope, fileURL: url)
        let snapshot = try await resumed.load()
        #expect(snapshot.outbox[command.identity.storageKey] == command)
        #expect(snapshot.inbox.isEmpty)
        #expect(snapshot.engineState == oldCheckpoint)
    }

    @Test func enqueueAndAcknowledgementAreIdempotentAcrossRestart() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let command = try record("command-1", payload: "same-payload")
        let journal = CloudSyncV3Journal(scope: scope, fileURL: url)

        try await journal.enqueue(command)
        let firstBytes = try Data(contentsOf: url)
        try await journal.enqueue(command)
        #expect(try Data(contentsOf: url) == firstBytes)

        let resumed = CloudSyncV3Journal(scope: scope, fileURL: url)
        #expect(try await resumed.load().outbox[command.identity.storageKey] == command)
        try await resumed.acknowledge(command.recordName)
        try await resumed.acknowledge(command.recordName)
        #expect(try await resumed.load().outbox[command.identity.storageKey] == nil)
    }

    @Test func reusingAnOutboxIdentityWithDifferentPayloadFailsClosed() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let journal = CloudSyncV3Journal(scope: try scope(), fileURL: url)
        try await journal.enqueue(try record("command-1", payload: "first"))
        let before = try Data(contentsOf: url)

        do {
            try await journal.enqueue(try record("command-1", payload: "different"))
            Issue.record("Expected an idempotency identity conflict")
        } catch let error as CloudSyncV3Journal.JournalError {
            #expect(error == .identityConflict)
        }

        #expect(try Data(contentsOf: url) == before)
    }

    @Test func accountOrProtocolScopeChangeCannotReuseOrRewriteJournal() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let originalScope = try scope()
        let command = try record("command-1")
        let original = CloudSyncV3Journal(scope: originalScope, fileURL: url)
        try await original.enqueue(command)
        let before = try Data(contentsOf: url)

        for changedScope in [
            try scope(ownerRecordName: "different-owner"),
            try scope(protocolVersion: 4)
        ] {
            let otherScopeJournal = CloudSyncV3Journal(scope: changedScope, fileURL: url)
            do {
                _ = try await otherScopeJournal.load()
                Issue.record("Expected a scope mismatch")
            } catch let error as CloudSyncV3Journal.JournalError {
                #expect(error == .scopeMismatch)
            }
        }

        #expect(try Data(contentsOf: url) == before)
        #expect(try await CloudSyncV3Journal(scope: originalScope, fileURL: url).load().outbox[command.identity.storageKey] == command)
    }

    @Test func corruptSnapshotIsPreservedAndNeverReplacedWithAnEmptyJournal() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let corrupt = Data("{not valid json".utf8)
        try corrupt.write(to: url)
        let journal = CloudSyncV3Journal(scope: try scope(), fileURL: url)

        do {
            _ = try await journal.load()
            Issue.record("Expected corrupt stored data to fail closed")
        } catch let error as CloudSyncV3Journal.JournalError {
            #expect(error == .corruptSnapshot)
        }

        #expect(try Data(contentsOf: url) == corrupt)
    }

    @Test func engineCheckpointCannotAdvancePastMissingOutboxPayload() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let journal = CloudSyncV3Journal(scope: try scope(), fileURL: url)
        let checkpoint = try engineState("checkpoint")

        do {
            try await journal.commitEngineState(checkpoint, pendingRecordNames: ["missing-record"])
            Issue.record("Expected the pending payload check to fail")
        } catch let error as CloudSyncV3Journal.JournalError {
            #expect(error == .pendingPayloadMissing)
        }

        #expect(try await journal.load().engineState == nil)
    }

    @Test func inboxAcknowledgementAndMigrationStagePersistIdempotently() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: url)
        let fetched = try record("finished-session-1", payload: "receipt")
        try await journal.commitFetched(["history/finished-session-1/revision-1": fetched], engineState: nil)
        try await journal.setMigrationStage("verified")
        try await journal.acknowledgeFetched("history/finished-session-1/revision-1")
        try await journal.acknowledgeFetched("history/finished-session-1/revision-1")

        let reopened = CloudSyncV3Journal(scope: scope, fileURL: url)
        let snapshot = try await reopened.load()
        #expect(snapshot.inbox.isEmpty)
        #expect(snapshot.migrationStage == "verified")
    }

    @Test func recordIdentityIncludesZoneAndLargeShardsStayOutsideTheAtomicIndex() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let journal = CloudSyncV3Journal(scope: try scope(), fileURL: url)
        let first = try record("same-name", zoneName: "ArchiveA")
        let second = try record("same-name", zoneName: "ArchiveB")
        let large = try CloudSyncV3Journal.StoredRecord(
            recordName: "shard-700k",
            recordType: "AevoraSyncV3Record",
            payload: Data(repeating: 0x5A, count: 700_000)
        )

        try await journal.enqueue(first)
        try await journal.enqueue(second)
        try await journal.enqueue(large)

        let index = try Data(contentsOf: url)
        #expect(index.count < 100_000)
        #expect(first.identity.storageKey != second.identity.storageKey)
        let reopened = CloudSyncV3Journal(scope: try scope(), fileURL: url)
        let snapshot = try await reopened.load()
        #expect(snapshot.outbox.count == 3)
        #expect(snapshot.outbox[large.identity.storageKey]?.payload.count == 700_000)
    }

    @Test func corruptedRecordBlobFailsClosedAndPreservesBothFiles() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let journal = CloudSyncV3Journal(scope: try scope(), fileURL: url)
        let command = try record("command-1", payload: "immutable-command")
        try await journal.enqueue(command)

        let blobDirectory = directory.appendingPathComponent("journal.json.records", isDirectory: true)
        let blobURL = try #require(FileManager.default.contentsOfDirectory(
            at: blobDirectory,
            includingPropertiesForKeys: nil
        ).first)
        let originalIndex = try Data(contentsOf: url)
        var damagedBlob = try Data(contentsOf: blobURL)
        damagedBlob[damagedBlob.count - 1] ^= 0x01
        try damagedBlob.write(to: blobURL)

        do {
            _ = try await CloudSyncV3Journal(scope: try scope(), fileURL: url).load()
            Issue.record("Expected the damaged payload blob to fail closed")
        } catch let error as CloudSyncV3Journal.JournalError {
            #expect(error == .corruptSnapshot)
        }

        #expect(try Data(contentsOf: url) == originalIndex)
        #expect(try Data(contentsOf: blobURL) == damagedBlob)
    }

    @Test func versionOneInlineJournalLoadsAndPromotesWithoutLosingItsOutbox() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let legacy = Data(
            """
            {"formatVersion":1,"scope":{"containerIdentifier":"iCloud.example.Aevora","databaseIdentifier":"private","ownerRecordName":"isolated-owner","protocolVersion":3},"engineState":null,"inbox":{},"outbox":{"legacy-record":{"recordName":"legacy-record","recordType":"AevoraWorkspaceV3","payload":"cGF5bG9hZA=="}},"migrationStage":"legacy"}
            """.utf8
        )
        try legacy.write(to: url)

        let journal = CloudSyncV3Journal(scope: try scope(), fileURL: url)
        let loaded = try await journal.load()
        let identity = try CloudSyncV3Journal.RecordIdentity(recordName: "legacy-record")
        #expect(loaded.outbox[identity.storageKey]?.payload == Data("payload".utf8))
        #expect(loaded.migrationStage == "legacy")

        try await journal.enqueue(try record("new-record"))
        let promoted = try await CloudSyncV3Journal(scope: try scope(), fileURL: url).load()
        #expect(promoted.formatVersion == 2)
        #expect(promoted.outbox.count == 2)
    }

    @Test func accountScopesUseDifferentJournalFiles() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = try scope(ownerRecordName: "account-one")
        let second = try scope(ownerRecordName: "account-two")

        let firstURL = CloudSyncV3Journal.fileURL(baseDirectory: directory, scope: first)
        let secondURL = CloudSyncV3Journal.fileURL(baseDirectory: directory, scope: second)

        #expect(firstURL != secondURL)
        #expect(firstURL.deletingLastPathComponent() == secondURL.deletingLastPathComponent())
    }

    @Test func requiredZoneCreationAcknowledgmentSurvivesRestart() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: url)

        #expect(try await journal.recoveryState().requiredZonesReady == false)
        try await journal.markRequiredZonesReady()

        let restarted = CloudSyncV3Journal(scope: scope, fileURL: url)
        #expect(try await restarted.recoveryState().requiredZonesReady)
    }

    @Test func targetedOutboxReadDoesNotReadNeighborBlobs() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let journal = CloudSyncV3Journal(scope: scope, fileURL: url)
        let requested = try record("requested", payload: "requested-payload")
        let neighbor = try record("neighbor", payload: "neighbor-payload")
        try await journal.enqueue(contentsOf: [requested, neighbor])

        let index = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let outbox = try #require(index["outbox"] as? [String: Any])
        let neighborReference = try #require(outbox[neighbor.identity.storageKey] as? [String: Any])
        let blobName = try #require(neighborReference["fileName"] as? String)
        let blobURL = directory.appendingPathComponent("journal.json.records", isDirectory: true)
            .appendingPathComponent(blobName)
        var damaged = try Data(contentsOf: blobURL)
        damaged[damaged.count - 1] ^= 0x01
        try damaged.write(to: blobURL)

        let result = try await journal.loadOutboxRecord(requested.identity)
        #expect(result == requested)
        #expect(try Data(contentsOf: blobURL) == damaged)

        do {
            _ = try await journal.load()
            Issue.record("A full load should detect the damaged neighboring blob")
        } catch let error as CloudSyncV3Journal.JournalError {
            #expect(error == .corruptSnapshot)
        }
    }

    @Test func recoveryAndCheckpointMutationDoNotHydrateOutboxBlobs() async throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("journal.json")
        let scope = try scope()
        let initial = CloudSyncV3Journal(scope: scope, fileURL: url)
        let requested = try record("requested", payload: "requested-payload")
        let neighbor = try record("neighbor", payload: "neighbor-payload")
        try await initial.enqueue(contentsOf: [requested, neighbor])

        let index = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let outbox = try #require(index["outbox"] as? [String: Any])
        let reference = try #require(outbox[neighbor.identity.storageKey] as? [String: Any])
        let blobName = try #require(reference["fileName"] as? String)
        let blobURL = directory.appendingPathComponent("journal.json.records", isDirectory: true)
            .appendingPathComponent(blobName)
        var damaged = try Data(contentsOf: blobURL)
        damaged[damaged.count - 1] ^= 0x01
        try damaged.write(to: blobURL)

        let resumed = CloudSyncV3Journal(scope: scope, fileURL: url)
        let recovery = try await resumed.recoveryState()
        #expect(recovery.outboxIdentities.count == 2)
        #expect(try await resumed.loadOutboxRecord(requested.identity) == requested)

        let fetched = try record("fetched", payload: "manifest-payload")
        try await resumed.commitFetched(
            ["save.fetched.revision": fetched],
            engineState: Data("checkpoint".utf8),
            pendingRecordIDs: []
        )

        #expect(try Data(contentsOf: blobURL) == damaged)
        #expect(try await resumed.recoveryState().inboxIdentityKeys == ["save.fetched.revision"])
        do {
            _ = try await resumed.load()
            Issue.record("A full load should detect the damaged neighboring blob")
        } catch let error as CloudSyncV3Journal.JournalError {
            #expect(error == .corruptSnapshot)
        }
        #expect(FileManager.default.fileExists(atPath: url.path))
    }
}
#endif
