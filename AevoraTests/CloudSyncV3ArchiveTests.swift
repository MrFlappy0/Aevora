import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

struct CloudSyncV3ArchiveTests {
    @Test func fetchBatchPlannerUsesTheRemainingCombinedPayloadBudget() throws {
        #expect(try CloudSyncV3FetchBatchPlanner.maximumBatchCount(
            totalPayloadBudget: 256_000_000, previouslyFetchedPayloadBytes: 0,
            maximumRecordPayloadBytes: 1_000_000, upperBound: 64
        ) == 64)
        #expect(try CloudSyncV3FetchBatchPlanner.maximumBatchCount(
            totalPayloadBudget: 256_000_000, previouslyFetchedPayloadBytes: 192_000_000,
            maximumRecordPayloadBytes: 1_000_000, upperBound: 64
        ) == 64)
        #expect(try CloudSyncV3FetchBatchPlanner.maximumBatchCount(
            totalPayloadBudget: 16_000_000, previouslyFetchedPayloadBytes: 0,
            maximumRecordPayloadBytes: 100_000, upperBound: 64
        ) == 16)
        #expect(try CloudSyncV3FetchBatchPlanner.maximumBatchCount(
            totalPayloadBudget: 16_000_000, previouslyFetchedPayloadBytes: 15_500_000,
            maximumRecordPayloadBytes: 100_000, upperBound: 64
        ) == 1)
        #expect(throws: CloudSyncV3ArchiveError.snapshotTooLarge(bytes: 10)) {
            try CloudSyncV3FetchBatchPlanner.maximumBatchCount(
                totalPayloadBudget: 9, previouslyFetchedPayloadBytes: 10,
                maximumRecordPayloadBytes: 100_000, upperBound: 64
            )
        }
    }

    @Test func reusedShardPayloadsCountAgainstTheSnapshotMemoryBudget() throws {
        let snapshot = try CloudSyncV3ArchiveCodec.encode(archive())
        let reuse = CloudSyncV3SnapshotReuse(snapshot)
        let names = snapshot.shards.map(\.recordName)
        let expectedBytes = snapshot.shards.reduce(0) { $0 + $1.payload.count }

        #expect(try reuse.cachedShardPayloadBytes(in: names) == expectedBytes)
        #expect(try reuse.cachedShardPayloadBytes(in: ["archive-v3.sessions.cd.missing"]) == 0)
        #expect(throws: CloudSyncV3ArchiveError.incompleteSnapshot) {
            try reuse.cachedShardPayloadBytes(in: [names[0], names[0]])
        }
    }

    private let sessionID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
    private let taskID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
    private let projectID = UUID(uuidString: "00000000-0000-0000-0000-000000000003")!
    private let categoryID = UUID(uuidString: "00000000-0000-0000-0000-000000000004")!
    private let activityID = UUID(uuidString: "00000000-0000-0000-0000-000000000005")!

    private func archive(sessionTitle: String = "Session") throws -> LocalBackup {
        let startedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let preferences = LocalBackup.Preferences(focusMinutes: 45, breakMinutes: 8, appearanceMode: 1,
                                                  dailyGoalMinutes: 120, autoStartBreak: false,
                                                  autoStartFocus: false, immersionAutomatically: false)
        let portable = try PropertyListSerialization.data(
            fromPropertyList: ["focusMinutes": 40], format: .binary, options: 0
        )
        let workspace = WorkspaceArchive(
            categories: [.init(id: categoryID, name: "Cours", position: 2)],
            activities: [.init(id: activityID, name: "Lecture", categoryID: categoryID, position: 1)],
            details: [.init(id: sessionID, notes: "Contexte privé", categoryID: categoryID,
                            categoryName: "Cours", activityID: activityID, activityName: "Lecture",
                            originalStartedAt: startedAt, originalMinutes: 45,
                            calendarState: "confirmed", calendarReference: "event-123")],
            portablePreferences: ["focusMinutes": portable]
        )
        return LocalBackup(
            sessions: [.init(id: sessionID, title: sessionTitle, startedAt: startedAt, minutes: 45)],
            tasks: [.init(id: taskID, title: "Lire", projectID: projectID, estimatedSessions: 2, position: 1)],
            projects: [.init(id: projectID, name: "Études")],
            organization: [.init(sessionID: sessionID, taskID: taskID, projectID: projectID, projectName: "Études")],
            preferences: preferences,
            workspace: workspace
        )
    }

    @Test func roundTripsEveryPortableDomainAndCalendarReference() throws {
        let source = try archive()
        let snapshot = try CloudSyncV3ArchiveCodec.encode(source)
        let restored = try CloudSyncV3ArchiveCodec.decode(manifest: snapshot.manifest,
                                                          indices: snapshot.indices, shards: snapshot.shards)

        #expect(snapshot.manifest.formatVersion == 3)
        #expect(restored.sessions == source.sessions)
        #expect(restored.tasks == source.tasks)
        #expect(restored.projects == source.projects)
        #expect(restored.organization == source.organization)
        #expect(restored.workspace?.categories == source.workspace?.categories)
        #expect(restored.workspace?.activities == source.workspace?.activities)
        #expect(restored.workspace?.details == source.workspace?.details)
        #expect(restored.workspace?.portablePreferences == source.workspace?.portablePreferences)
        #expect(restored.workspace?.details.first?.calendarReference == "event-123")
        #expect(restored.preferences.focusMinutes == 25)
    }

    @Test func unchangedArchiveProducesNoCloudWrites() throws {
        let first = try CloudSyncV3ArchiveCodec.encode(archive())
        let second = try CloudSyncV3ArchiveCodec.encode(archive())

        #expect(first == second)
        #expect(try second.changedRecords(comparedTo: first).isEmpty)
    }

    @Test func cutoverProofIsCommittedInTheManifestAndRemainsStableAcrossEdits() throws {
        let proof = CloudSyncV3CutoverProof(
            evidenceReference: "Revue appareils 2026-12-13",
            reviewedInstallationIDs: [
                UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
                UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
            ],
            allInstallationsUpdated: true,
            noUnrepresentedLegacyWrites: true
        )
        let first = try CloudSyncV3ArchiveCodec.encode(archive(), cutoverProof: proof)
        let source = try archive()
        let edited = try CloudSyncV3ArchiveCodec.encode(
            archive(sessionTitle: "Session modifiée"), cutoverProof: proof
        )
        let restored = try CloudSyncV3ArchiveCodec.decode(
            manifest: first.manifest, indices: first.indices, shards: first.shards
        )

        #expect(first.manifest.cutoverProof == proof)
        #expect(first.manifest.legacySourceChangeTag == nil)
        #expect(edited.manifest.cutoverProof == proof)
        #expect(try edited.changedRecords(comparedTo: first).contains { $0.kind == .manifest })
        #expect(restored.sessions == source.sessions)
    }

    @Test func cutoverProofRejectsMissingDeviceOrPendingWriteAttestation() throws {
        let incomplete = CloudSyncV3CutoverProof(
            evidenceReference: "Revue appareils",
            reviewedInstallationIDs: [],
            allInstallationsUpdated: true,
            noUnrepresentedLegacyWrites: false
        )

        #expect(throws: CloudSyncV3ArchiveError.invalidManifest) {
            try CloudSyncV3ArchiveCodec.encode(archive(), cutoverProof: incomplete)
        }
    }

    @Test func identicalDefaultZoneSnapshotStillPublishesEveryRecordIntoDedicatedZones() throws {
        let legacyDefaultZoneSnapshot = try CloudSyncV3ArchiveCodec.encode(archive())
        let sameContent = try CloudSyncV3ArchiveCodec.encode(archive())

        #expect(sameContent == legacyDefaultZoneSnapshot)
        #expect(try sameContent.changedRecords(comparedTo: legacyDefaultZoneSnapshot).isEmpty)
        let dedicatedZoneMigrationWrites = try sameContent.changedRecords(comparedTo: nil)
        #expect(dedicatedZoneMigrationWrites.count == sameContent.shards.count + sameContent.indices.count + 1)
        #expect(dedicatedZoneMigrationWrites.last?.kind == .manifest)
    }

    @Test func oneSessionEditChangesItsShardAndBoundedIndexPath() throws {
        let first = try CloudSyncV3ArchiveCodec.encode(archive())
        let second = try CloudSyncV3ArchiveCodec.encode(archive(sessionTitle: "Session modifiée"))
        let writes = try second.changedRecords(comparedTo: first)

        #expect(writes.filter { $0.kind == .shard }.count == 1)
        #expect(writes.filter { $0.kind == .index }.count < 10)
        #expect(writes.last?.kind == .manifest)
        #expect(writes.allSatisfy { $0.payload.count <= CloudSyncV3Shard.maximumPayloadBytes })
        #expect(writes.contains { $0.recordName.hasPrefix("archive-v3.sessions.00.") })
    }

    @Test func oneSessionEditFetchesOnlyNewContentAddressedRecords() throws {
        // Model the durable archive baseline surviving a cold process restart
        // while the transport's in-memory snapshot cache is empty.
        let persistedBaseline = try CloudSyncV3ArchiveCodec.encodeLocalBaseline(archive())
        let cachedArchive = try CloudSyncV3ArchiveCodec.decodeLocalBaseline(persistedBaseline)
        let previous = try CloudSyncV3ArchiveCodec.encode(cachedArchive)
        let updated = try CloudSyncV3ArchiveCodec.encode(archive(sessionTitle: "Session modifiée"))
        let reuse = CloudSyncV3SnapshotReuse(previous)
        let writes = try updated.changedRecords(comparedTo: previous)
        let expectedNewIndexes = Set(writes.filter { $0.kind == .index }.map(\.recordName))
        let expectedNewShards = Set(writes.filter { $0.kind == .shard }.map(\.recordName))
        let indexesToFetch = Set(reuse.missingIndexRecordNames(in: updated.indices.map(\.recordName)))
        let shardsToFetch = Set(reuse.missingShardRecordNames(in: updated.shards.map(\.recordName)))

        #expect(indexesToFetch == expectedNewIndexes)
        #expect(shardsToFetch == expectedNewShards)
        #expect(shardsToFetch.count == 1)
        #expect(reuse.index(named: try #require(previous.indices.first?.recordName)) != nil)
        #expect(reuse.shard(named: try #require(previous.shards.first?.recordName)) != nil)
    }

    @Test func indexRejectsOverlongCloudRecordNamesBeforeTransport() {
        let digest = Data(repeating: 0xaa, count: 32)
        let digestHex = String(repeating: "aa", count: 32)
        let partition = String(repeating: "a", count: 280)
        let entry = CloudSyncV3Index.Entry(
            kind: .shard,
            recordName: "archive-v3.sessions.\(partition).\(digestHex)",
            digest: digest,
            itemCount: 1,
            shardKind: .sessions,
            partition: partition,
            indexLevel: nil
        )

        #expect(throws: CloudSyncV3ArchiveError.self) {
            try CloudSyncV3Index.make(level: 0, bucketPrefix: "root", entries: [entry])
        }
    }

    @Test func incompleteSnapshotIsRejectedBeforeDecode() throws {
        let snapshot = try CloudSyncV3ArchiveCodec.encode(archive())
        let incomplete = Array(snapshot.shards.dropFirst())

        #expect(throws: CloudSyncV3ArchiveError.incompleteSnapshot) {
            try CloudSyncV3ArchiveCodec.decode(manifest: snapshot.manifest,
                                               indices: snapshot.indices, shards: incomplete)
        }
    }

    @Test func manifestRejectsChangedShardPayload() throws {
        let snapshot = try CloudSyncV3ArchiveCodec.encode(archive())
        let original = try #require(snapshot.shards.first)
        let changed = CloudSyncV3Shard(kind: original.kind, partition: original.partition,
                                       itemCount: original.itemCount, payload: original.payload + Data([0]))
        let shards = snapshot.shards.map { $0.recordName == original.recordName ? changed : $0 }

        #expect(throws: CloudSyncV3ArchiveError.incompleteSnapshot) {
            try CloudSyncV3ArchiveCodec.decode(manifest: snapshot.manifest,
                                               indices: snapshot.indices, shards: shards)
        }
    }

    @Test func failedGenerationDoesNotReplaceAnyPublishedRecord() throws {
        let first = try CloudSyncV3ArchiveCodec.encode(archive())
        let second = try CloudSyncV3ArchiveCodec.encode(archive(sessionTitle: "Nouvelle version"))
        let firstRecords = try first.changedRecords(comparedTo: nil)
        let secondRecords = try second.changedRecords(comparedTo: first)
        let firstNames = Set(firstRecords.map(\.recordName))

        #expect(secondRecords.allSatisfy { !firstNames.contains($0.recordName) || $0.kind == .manifest })
        #expect(first.shards.first?.recordName != second.shards.first(where: { $0.kind == .sessions })?.recordName)
        #expect(try CloudSyncV3ArchiveCodec.decode(manifest: first.manifest,
                                                    indices: first.indices, shards: first.shards).sessions.first?.title == "Session")
    }

    @Test func workspaceRecordsCannotHideBehindManifestFlag() throws {
        let snapshot = try CloudSyncV3ArchiveCodec.encode(archive())
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(snapshot.manifest)) as? [String: Any])
        object["hasWorkspace"] = false
        let inconsistent = try JSONDecoder().decode(CloudSyncV3Manifest.self,
            from: JSONSerialization.data(withJSONObject: object))

        #expect(throws: CloudSyncV3ArchiveError.invalidManifest) { try inconsistent.validate() }
    }

    @Test func shardSizeIsBoundedBeforeUpload() throws {
        let shard = CloudSyncV3Shard(kind: .sessions, partition: "00", itemCount: 1,
                                     payload: Data(repeating: 0, count: CloudSyncV3Shard.maximumPayloadBytes + 1))

        #expect(throws: CloudSyncV3ArchiveError.self) { try shard.validate() }
    }

    @Test func maximumShardFitsTheSerializedTransportRecordLimit() throws {
        let shard = CloudSyncV3Shard(kind: .sessions, partition: "00", itemCount: 1,
                                     payload: Data(repeating: 0, count: CloudSyncV3Shard.maximumPayloadBytes))
        let encoded = try JSONEncoder().encode(shard)

        #expect(encoded.count <= CloudSyncV3Shard.maximumEncodedRecordPayloadBytes)
    }

    @Test func largeV3BaselineRoundTripsWithoutChangingBackupExportLimit() throws {
        let sessions = (0..<650).map { offset in
            LocalBackup.Session(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", offset + 1))!,
                                title: "Session", startedAt: Date(timeIntervalSince1970: 1_800_000_000), minutes: 45)
        }
        let details = sessions.map { session in
            WorkspaceArchive.Detail(id: session.id, notes: String(repeating: "x", count: 32_768))
        }
        let source = LocalBackup(
            sessions: sessions, tasks: [], projects: [], organization: [],
            preferences: .init(focusMinutes: 45, breakMinutes: 8, appearanceMode: 1,
                               dailyGoalMinutes: 120, autoStartBreak: false,
                               autoStartFocus: false, immersionAutomatically: false),
            workspace: WorkspaceArchive(details: details)
        )

        let baseline = try CloudSyncV3ArchiveCodec.encodeLocalBaseline(source)
        #expect(baseline.count > 20_000_000)
        #expect(try CloudSyncV3ArchiveCodec.decodeLocalBaseline(baseline) == CloudMerge.prepare(source))
        #expect(throws: LocalBackup.BackupError.self) { try source.encodedCloudArchive() }
    }

    @Test func oversizedUUIDPartitionSplitsWithoutInferringDeletionFromAbsence() throws {
        let startedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let manySessions = (0..<10_000).map { index in
            LocalBackup.Session(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012x", index))!,
                                title: "Session", startedAt: startedAt, minutes: 25)
        }
        let preferences = LocalBackup.Preferences(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                                  dailyGoalMinutes: 0, autoStartBreak: false,
                                                  autoStartFocus: false, immersionAutomatically: false)
        let large = LocalBackup(sessions: manySessions, tasks: [], projects: [], organization: [], preferences: preferences)
        let first = try CloudSyncV3ArchiveCodec.encode(large)

        #expect(first.shards.filter { $0.kind == .sessions }.count > 1)
        #expect(first.shards.allSatisfy { $0.payload.count <= CloudSyncV3Shard.maximumPayloadBytes })
        #expect(try CloudSyncV3ArchiveCodec.decode(manifest: first.manifest,
                                                   indices: first.indices, shards: first.shards).sessions.count == 10_000)

        let small = LocalBackup(sessions: [manySessions[0]], tasks: [], projects: [], organization: [], preferences: preferences)
        let second = try CloudSyncV3ArchiveCodec.encode(small)
        let writes = try second.changedRecords(comparedTo: first)
        #expect(writes.allSatisfy { $0.kind != .shard || !$0.recordName.contains("tombstone") })
        #expect(second.manifest.kindCounts.first(where: { $0.kind == .sessions })?.count == 1)
    }

    @Test func hundredThousandSessionsRoundTripWithinRecordLimits() throws {
        let startedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let sessions = (0..<100_000).map { index in
            LocalBackup.Session(id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012x", index))!,
                                title: "Session", startedAt: startedAt, minutes: 25)
        }
        let preferences = LocalBackup.Preferences(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                                  dailyGoalMinutes: 0, autoStartBreak: false,
                                                  autoStartFocus: false, immersionAutomatically: false)
        let archive = LocalBackup(sessions: sessions, tasks: [], projects: [], organization: [], preferences: preferences)
        let snapshot = try CloudSyncV3ArchiveCodec.encode(archive)

        #expect(snapshot.shards.allSatisfy { $0.payload.count <= CloudSyncV3Shard.maximumPayloadBytes })
        #expect(snapshot.shards.count + snapshot.indices.count < CloudSyncV3Index.maximumRecordsPerSnapshot)
        #expect(try CloudSyncV3ArchiveCodec.decode(manifest: snapshot.manifest, indices: snapshot.indices,
                                                   shards: snapshot.shards).sessions.count == 100_000)
    }
}
