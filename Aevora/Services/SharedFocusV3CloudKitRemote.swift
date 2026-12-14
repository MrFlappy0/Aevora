import CloudKit
import CryptoKit
import Foundation

/// CloudKit Development adapter kept outside the SwiftPM harness. Use the
/// configured Development container only; this code does not deploy or authorize
/// a CloudKit Production schema. All records use type
/// `AevoraSharedFocusV3Record` and fields `kind` (String), `formatVersion`
/// (Int64), and `payload` (Data), in the private `AevoraSharedFocus-v3` zone.
/// Record names are `current`, `command-<UUID>`, `finished-<UUID>`,
/// `calendar-<UUID>`, and `clock-<installation UUID>`.
/// Canonical + receipt (+ terminal archive) commit atomically.
actor SharedFocusV3CloudKitRemote: SharedFocusV3Remote {
    private static let recordType = "AevoraSharedFocusV3Record"
    private static let kindKey = "kind"
    private static let versionKey = "formatVersion"
    private static let payloadKey = "payload"
    private static let maximumCanonicalPayloadBytes = 131_072
    private static let maximumReceiptPayloadBytes = 262_144
    private static let maximumTerminalPayloadBytes = 131_072
    private static let migrationRecordName = "migration-v3-cutover"

    private let scope: SharedFocusV3Scope
    private let installationID: UUID
    private let container: CKContainer
    private let database: CKDatabase
    private let zoneID: CKRecordZone.ID
    private var preparedOwner: String?
    private var subscribedOwner: String?
    private var nextSubscriptionAttempt = Date.distantPast
    private var canonicalRecord: CKRecord?
    private var clockRecord: CKRecord?
    private var activeMigrationMarker: SharedFocusV3MigrationMarker?

    init(scope: SharedFocusV3Scope, installationID: UUID) throws {
        try scope.validate()
        self.scope = scope
        self.installationID = installationID
        container = CKContainer(identifier: scope.containerIdentifier)
        database = container.privateCloudDatabase
        zoneID = CKRecordZone.ID(zoneName: SharedFocusV3Scope.zoneName, ownerName: CKCurrentUserDefaultName)
    }

    func account() async throws -> String {
        do {
            let status = try await container.accountStatus()
            if let failure = CloudKitAccountAvailability.failure(for: status) { throw failure }
            let owner = try await container.userRecordID().recordName
            if let preparedOwner, preparedOwner != owner {
                self.preparedOwner = nil
                canonicalRecord = nil
                clockRecord = nil
                activeMigrationMarker = nil
            }
            return owner
        } catch { throw Self.mapCloudError(error) }
    }

    func activationSnapshot(account: String) async throws -> SharedFocusV3RemoteSnapshot? {
        try await confirm(account)
        let currentID = CKRecord.ID(recordName: "current", zoneID: zoneID)
        let markerID = CKRecord.ID(recordName: Self.migrationRecordName, zoneID: zoneID)
        let records: [CKRecord.ID: CKRecord]
        do { records = try await fetchRecords([currentID, markerID]) }
        catch let error as CKError where error.code == .zoneNotFound {
            try await confirm(account)
            return nil
        } catch { throw Self.mapCloudError(error) }
        let marker = try records[markerID].map(Self.decodeMigrationMarker)
        guard let record = records[currentID] else {
            guard marker == nil, activeMigrationMarker == nil else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            try await confirm(account)
            return nil
        }
        let snapshot = try Self.decodeCurrent(record)
        if let sourceID = snapshot.canonical.sourceV2SnapshotID {
            guard marker?.sourceV2SnapshotID == sourceID else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
        } else if marker != nil || activeMigrationMarker != nil {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        activeMigrationMarker = marker
        canonicalRecord = record
        try await confirm(account)
        return snapshot
    }

    func migrationMarker() -> SharedFocusV3MigrationMarker? { activeMigrationMarker }

    func current(account: String) async throws -> SharedFocusV3RemoteSnapshot? {
        try await prepare(account)
        guard let record = try await record("current") else {
            canonicalRecord = nil
            try await confirm(account)
            return nil
        }
        let snapshot = try Self.decodeCurrent(record)
        canonicalRecord = record
        try await confirm(account)
        return snapshot
    }

    func changes(account: String, since token: CKServerChangeToken?) async throws
        -> (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool) {
        try await prepare(account)
        do {
            let page = try await database.recordZoneChanges(
                inZoneWith: zoneID, since: token, desiredKeys: [Self.kindKey, Self.versionKey, Self.payloadKey],
                resultsLimit: 100
            )
            var completed: [SharedFocusState] = []
            for (id, result) in page.modificationResultsByID where id.recordName.hasPrefix("finished-") {
                let record = try result.get().record
                let state = try Self.decodeTerminal(record)
                guard id.recordName == Self.terminalRecordName(state.id) else {
                    throw SharedFocusV3Error.invalid
                }
                completed.append(state)
            }
            try await confirm(account)
            return (completed, page.changeToken, page.moreComing)
        } catch {
            throw Self.mapCloudError(error)
        }
    }

    func activateMigration(_ stage: SharedFocusV3MigrationStage, account: String) async throws
        -> SharedFocusV3RemoteSnapshot {
        try stage.validate()
        guard stage.mode == .cutoverAuthorized,
              stage.sourceSnapshot.containerIdentifier == scope.containerIdentifier,
              stage.sourceSnapshot.ownerRecordName == scope.ownerRecordName,
              stage.sourceSnapshot.localPendingCommands.isEmpty else {
            throw SharedFocusV3Error.migrationProofRequired
        }
        let snapshot = stage.sourceSnapshot
        let snapshotID = try Self.migrationSnapshotID(snapshot)
        guard stage.operatorProof.noUnrepresentedV2Outboxes,
              stage.operatorProof.reviewedInstallationIDs.count > 0 else {
            throw SharedFocusV3Error.migrationProofRequired
        }
        let sourceState = try Self.migrationState(
            from: snapshot, migrationID: stage.migrationID,
            reviewedInstallationIDs: stage.operatorProof.reviewedInstallationIDs
        )
        try await prepare(account)

        try await verifyLegacyMigrationLease(stage, minimumRemaining: 60, account: account)

        if let current = try await activationSnapshot(account: account) {
            guard current.canonical.sourceV2SnapshotID == snapshotID,
                  current.canonical.state == sourceState else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            return current
        }

        let records = try snapshot.records.compactMap(Self.migrationRecord)
        for start in stride(from: 0, to: records.count, by: 100) {
            let batch = Array(records[start..<min(start + 100, records.count)])
            let existing = try await fetchRecords(batch.map(\.recordID))
            var missing: [CKRecord] = []
            for record in batch {
                guard let prior = existing[record.recordID] else {
                    missing.append(record)
                    continue
                }
                guard Self.hasSamePayload(prior, as: record) else {
                    throw SharedFocusV3Error.migrationSnapshotMismatch
                }
            }
            guard !missing.isEmpty else { continue }
            try await confirm(account)
            do {
                let output = try await database.modifyRecords(
                    saving: missing, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
                )
                for record in missing {
                    guard let saved = output.saveResults[record.recordID] else {
                        throw SharedFocusV3Error.invalid
                    }
                    _ = try saved.get()
                }
            } catch { throw Self.mapCloudError(error) }
            try await confirm(account)
        }

        // The temporary V2 reservation fences old writers while the bounded
        // migration runs. Recheck its change tag and server-side expiry before
        // publishing the V3 canonical cutover marker.
        try await verifyLegacyMigrationLease(stage, minimumRemaining: 5, account: account)

        let canonical = SharedFocusV3Canonical(
            generation: 1, state: sourceState, sourceV2SnapshotID: snapshotID
        )
        do {
            return try await commitMigration(stage, canonical: canonical, snapshotID: snapshotID,
                                             account: account)
        } catch SharedFocusV3Error.conflict {
            guard let winner = try await activationSnapshot(account: account),
                  winner.canonical.sourceV2SnapshotID == snapshotID,
                  winner.canonical.state == sourceState else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            return winner
        }
    }

    func receipt(commandID: UUID, account: String) async throws -> SharedFocusV3Receipt? {
        try await prepare(account)
        guard let record = try await record(Self.commandRecordName(commandID)) else { return nil }
        guard record.recordType == Self.recordType,
              record[Self.kindKey] as? String == "receipt",
              record[Self.versionKey] as? Int64 == Int64(SharedFocusV3Receipt.currentFormatVersion),
              let data = record[Self.payloadKey] as? Data,
              data.count <= Self.maximumReceiptPayloadBytes else {
            throw SharedFocusV3Error.invalid
        }
        let receipt = try Self.decodeReceipt(record, commandID: commandID)
        try await confirm(account)
        return receipt
    }

    func commandContext(commandID: UUID, account: String) async throws -> SharedFocusV3CommandContext {
        try await prepare(account)
        let currentID = CKRecord.ID(recordName: "current", zoneID: zoneID)
        let receiptID = CKRecord.ID(recordName: Self.commandRecordName(commandID), zoneID: zoneID)
        let records = try await fetchRecords([currentID, receiptID])
        let currentRecord = records[currentID]
        canonicalRecord = currentRecord
        let current = try currentRecord.map(Self.decodeCurrent)
        let receipt = try records[receiptID].map { try Self.decodeReceipt($0, commandID: commandID) }
        try await confirm(account)
        return SharedFocusV3CommandContext(current: current, receipt: receipt)
    }

    func reservationContext(account: String) async throws -> SharedFocusV3ReservationContext {
        try await prepare(account)
        async let current = self.current(account: account)
        async let clock = self.serverClock(account: account)
        let (snapshot, sample) = try await (current, clock)
        try await confirm(account)
        return SharedFocusV3ReservationContext(current: snapshot, clock: sample)
    }

    func serverClock(account: String) async throws -> SharedFocusV3ClockSample {
        try await prepare(account)
        let clockName = "clock-" + installationID.uuidString
        var value: CKRecord
        if let clockRecord { value = clockRecord }
        else if let fetched = try await record(clockName) {
            guard fetched.recordType == Self.recordType,
                  fetched[Self.kindKey] as? String == "clock",
                  fetched[Self.versionKey] as? Int64 == Int64(SharedFocusV3Canonical.currentFormatVersion),
                  let payload = fetched[Self.payloadKey] as? Data,
                  payload.count <= 64 else { throw SharedFocusV3Error.invalid }
            value = fetched
        } else {
            value = makeRecord(clockName, kind: "clock")
        }
        value[Self.payloadKey] = Data(UUID().uuidString.utf8) as CKRecordValue
        var started = ProcessInfo.processInfo.systemUptime
        try await confirm(account)
        let saved: CKRecord
        do {
            saved = try await database.save(value)
        } catch let error as CKError where error.code == .serverRecordChanged {
            value = try await record(clockName) ?? makeRecord(clockName, kind: "clock")
            value[Self.payloadKey] = Data(UUID().uuidString.utf8) as CKRecordValue
            started = ProcessInfo.processInfo.systemUptime
            do { saved = try await database.save(value) }
            catch { throw Self.mapCloudError(error) }
        } catch { throw Self.mapCloudError(error) }
        let received = ProcessInfo.processInfo.systemUptime
        clockRecord = saved
        try await confirm(account)
        guard let modificationDate = saved.modificationDate,
              received >= started, received - started <= 10 else {
            throw SharedFocusV3Error.uncertainClock
        }
        let roundTrip = received - started
        let sample = SharedFocusV3ClockSample(
            serverNow: modificationDate.addingTimeInterval(roundTrip / 2),
            receivedUptime: received,
            uncertainty: roundTrip
        )
        try sample.validate()
        return sample
    }

    func claimCalendar(sessionID: UUID, installationID: UUID, account: String) async throws -> Bool {
        try await prepare(account)
        let name = Self.calendarRecordName(sessionID)
        if let existing = try await record(name) {
            let owner = try Self.calendarOwner(from: existing)
            try await confirm(account)
            return owner == installationID
        }
        let claim = makeRecord(name, kind: "calendar")
        claim[Self.payloadKey] = Data(installationID.uuidString.utf8) as CKRecordValue
        try await confirm(account)
        do {
            let output = try await database.modifyRecords(
                saving: [claim], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
            )
            guard let saved = output.saveResults[claim.recordID] else { throw SharedFocusV3Error.invalid }
            _ = try saved.get()
        } catch {
            if Self.isServerRecordChanged(error) {
                guard let winner = try await record(name) else { throw SharedFocusV3Error.conflict }
                let owner = try Self.calendarOwner(from: winner)
                try await confirm(account)
                return owner == installationID
            }
            throw Self.mapCloudError(error)
        }
        try await confirm(account)
        return true
    }

    func compareAndSwap(
        canonical: SharedFocusV3Canonical,
        expectedChangeTag: String?,
        receipt: SharedFocusV3Receipt?,
        account: String
    ) async throws -> SharedFocusV3RemoteSnapshot {
        try canonical.validate()
        if let receipt {
            try receipt.validate()
            guard canonical.state == receipt.state,
                  canonical.generation == receipt.acceptedGeneration,
                  canonical.reservation == nil else { throw SharedFocusV3Error.invalid }
        }
        try await prepare(account)

        var current: CKRecord?
        if canonicalRecord?.recordChangeTag == expectedChangeTag {
            current = canonicalRecord
        } else if expectedChangeTag != nil {
            current = try await record("current")
        }
        guard current?.recordChangeTag == expectedChangeTag else {
            throw SharedFocusV3Error.conflict
        }
        if current == nil { current = makeRecord("current", kind: "canonical") }
        guard let current else { throw SharedFocusV3Error.invalid }
        let canonicalPayload = try JSONEncoder().encode(canonical)
        guard canonicalPayload.count <= Self.maximumCanonicalPayloadBytes else {
            throw SharedFocusV3Error.payloadTooLarge
        }
        Self.setPayload(canonicalPayload, kind: "canonical", on: current)
        var records = [current]

        if let receipt {
            let receiptRecord = makeRecord(Self.commandRecordName(receipt.command.id), kind: "receipt")
            let receiptPayload = try JSONEncoder().encode(receipt)
            guard receiptPayload.count <= Self.maximumReceiptPayloadBytes else {
                throw SharedFocusV3Error.payloadTooLarge
            }
            Self.setPayload(receiptPayload, kind: "receipt", on: receiptRecord)
            records.append(receiptRecord)
        }

        if let state = canonical.state, state.terminal {
            let name = Self.terminalRecordName(state.id)
            if let existing = try await record(name) {
                guard existing.recordType == Self.recordType,
                      existing[Self.kindKey] as? String == "terminal",
                      let payload = existing[Self.payloadKey] as? Data,
                      payload.count <= Self.maximumTerminalPayloadBytes,
                      try SharedFocusState.decode(payload) == state else {
                    throw SharedFocusV3Error.conflict
                }
            } else {
                let terminalRecord = makeRecord(name, kind: "terminal")
                let terminalPayload = try JSONEncoder().encode(state)
                guard terminalPayload.count <= Self.maximumTerminalPayloadBytes else {
                    throw SharedFocusV3Error.payloadTooLarge
                }
                Self.setPayload(terminalPayload, kind: "terminal", on: terminalRecord)
                records.append(terminalRecord)
            }
        }

        try await confirm(account)
        var savedCurrent: CKRecord?
        do {
            let output = try await database.modifyRecords(
                saving: records, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
            )
            for record in records {
                guard let saved = output.saveResults[record.recordID] else { throw SharedFocusV3Error.invalid }
                let value = try saved.get()
                if record.recordID.recordName == "current" { savedCurrent = value }
            }
        } catch { throw Self.mapCloudError(error) }
        try await confirm(account)
        guard let savedCurrent, let changeTag = savedCurrent.recordChangeTag else {
            throw SharedFocusV3Error.invalid
        }
        canonicalRecord = savedCurrent
        return SharedFocusV3RemoteSnapshot(canonical: canonical, changeTag: changeTag)
    }

    private func prepare(_ expectedOwner: String) async throws {
        try await confirm(expectedOwner)
        if preparedOwner != expectedOwner {
            do { _ = try await database.save(CKRecordZone(zoneID: zoneID)) }
            catch { throw Self.mapCloudError(error) }
            try await confirm(expectedOwner)
            preparedOwner = expectedOwner
        }
        guard subscribedOwner != expectedOwner, Date.now >= nextSubscriptionAttempt else { return }
        nextSubscriptionAttempt = Date.now.addingTimeInterval(300)
        do {
            let subscription = CKRecordZoneSubscription(
                zoneID: zoneID, subscriptionID: CloudChangeChannel.sharedFocusV3.rawValue
            )
            let info = CKSubscription.NotificationInfo()
            info.shouldSendContentAvailable = true
            subscription.notificationInfo = info
            _ = try await database.save(subscription)
            try await confirm(expectedOwner)
            subscribedOwner = expectedOwner
        } catch let error as SharedFocusV3Error where error == .accountChanged {
            throw error
        } catch {
            // APNs is only an invalidation hint; foreground polling remains the fallback.
        }
    }

    private func confirm(_ expectedOwner: String) async throws {
        guard try await account() == expectedOwner, expectedOwner == scope.ownerRecordName else {
            preparedOwner = nil
            canonicalRecord = nil
            clockRecord = nil
            activeMigrationMarker = nil
            throw SharedFocusV3Error.accountChanged
        }
    }

    private func fetchRecords(_ ids: [CKRecord.ID]) async throws -> [CKRecord.ID: CKRecord] {
        let results = try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<[CKRecord.ID: Result<CKRecord, Error>], Error>) in
            database.fetch(withRecordIDs: ids,
                desiredKeys: [Self.kindKey, Self.versionKey, Self.payloadKey]) { result in
                    continuation.resume(with: result)
                }
        }
        var records: [CKRecord.ID: CKRecord] = [:]
        for id in ids {
            guard let result = results[id] else { throw SharedFocusV3Error.invalid }
            do { records[id] = try result.get() }
            catch let error as CKError where error.code == .unknownItem { continue }
            catch { throw Self.mapCloudError(error) }
        }
        return records
    }

    private static func decodeCurrent(_ record: CKRecord) throws -> SharedFocusV3RemoteSnapshot {
        guard record.recordID.recordName == "current",
              record.recordType == Self.recordType,
              record[Self.kindKey] as? String == "canonical",
              record[Self.versionKey] as? Int64 == Int64(SharedFocusV3Canonical.currentFormatVersion),
              let data = record[Self.payloadKey] as? Data,
              data.count <= Self.maximumCanonicalPayloadBytes else {
            throw SharedFocusV3Error.invalid
        }
        let canonical = try JSONDecoder().decode(SharedFocusV3Canonical.self, from: data)
        try canonical.validate()
        guard let changeTag = record.recordChangeTag else { throw SharedFocusV3Error.invalid }
        return SharedFocusV3RemoteSnapshot(canonical: canonical, changeTag: changeTag)
    }

    private static func decodeReceipt(_ record: CKRecord, commandID: UUID) throws -> SharedFocusV3Receipt {
        guard record.recordID.recordName == commandRecordName(commandID),
              record.recordType == Self.recordType,
              record[Self.kindKey] as? String == "receipt",
              record[Self.versionKey] as? Int64 == Int64(SharedFocusV3Receipt.currentFormatVersion),
              let data = record[Self.payloadKey] as? Data,
              data.count <= Self.maximumReceiptPayloadBytes else {
            throw SharedFocusV3Error.invalid
        }
        let receipt = try JSONDecoder().decode(SharedFocusV3Receipt.self, from: data)
        try receipt.validate()
        guard receipt.command.id == commandID else { throw SharedFocusV3Error.invalid }
        return receipt
    }

    private static func decodeTerminal(_ record: CKRecord) throws -> SharedFocusState {
        guard record.recordType == Self.recordType,
              record[Self.kindKey] as? String == "terminal",
              record[Self.versionKey] as? Int64 == Int64(SharedFocusV3Canonical.currentFormatVersion),
              let data = record[Self.payloadKey] as? Data,
              data.count <= Self.maximumTerminalPayloadBytes else {
            throw SharedFocusV3Error.invalid
        }
        let state = try JSONDecoder().decode(SharedFocusState.self, from: data)
        try state.validate()
        guard state.terminal,
              record.recordID.recordName == terminalRecordName(state.id) else {
            throw SharedFocusV3Error.invalid
        }
        return state
    }

    private static func decodeMigrationMarker(_ record: CKRecord) throws -> SharedFocusV3MigrationMarker {
        guard record.recordID.recordName == migrationRecordName,
              record.recordType == Self.recordType,
              record[kindKey] as? String == "migration",
              record[versionKey] as? Int64 == Int64(SharedFocusV3MigrationMarker.currentFormatVersion),
              let data = record[payloadKey] as? Data, data.count <= 64 * 1_024 else {
            throw SharedFocusV3Error.invalid
        }
        let marker = try JSONDecoder().decode(SharedFocusV3MigrationMarker.self, from: data)
        try marker.validate()
        return marker
    }

    private func commitMigration(_ stage: SharedFocusV3MigrationStage,
                                 canonical: SharedFocusV3Canonical,
                                 snapshotID: String,
                                 account: String) async throws -> SharedFocusV3RemoteSnapshot {
        let marker = try SharedFocusV3MigrationMarker(stage: stage, sourceV2SnapshotID: snapshotID)
        let canonicalPayload = try JSONEncoder().encode(canonical)
        let markerPayload = try JSONEncoder().encode(marker)
        guard canonicalPayload.count <= Self.maximumCanonicalPayloadBytes,
              markerPayload.count <= 64 * 1_024 else { throw SharedFocusV3Error.payloadTooLarge }
        let canonicalRecord = makeRecord("current", kind: "canonical")
        Self.setPayload(canonicalPayload, kind: "canonical", on: canonicalRecord)
        let markerRecord = makeRecord(Self.migrationRecordName, kind: "migration")
        Self.setPayload(markerPayload, kind: "migration", on: markerRecord)

        try await confirm(account)
        let savedCurrent: CKRecord
        do {
            let output = try await database.modifyRecords(
                saving: [canonicalRecord, markerRecord], deleting: [],
                savePolicy: .ifServerRecordUnchanged, atomically: true
            )
            guard let current = output.saveResults[canonicalRecord.recordID],
                  let savedMarker = output.saveResults[markerRecord.recordID] else {
                throw SharedFocusV3Error.invalid
            }
            savedCurrent = try current.get()
            _ = try savedMarker.get()
        } catch { throw Self.mapCloudError(error) }
        try await confirm(account)
        guard let changeTag = savedCurrent.recordChangeTag else { throw SharedFocusV3Error.invalid }
        self.canonicalRecord = savedCurrent
        activeMigrationMarker = marker
        return SharedFocusV3RemoteSnapshot(canonical: canonical, changeTag: changeTag)
    }

    private static func isServerRecordChanged(_ error: Error) -> Bool {
        guard let error = error as? CKError else { return false }
        if error.code == .serverRecordChanged { return true }
        return CloudKitErrorRetryClassifier.itemErrors(in: error)
            .contains { $0.code == .serverRecordChanged }
    }

    private func record(_ name: String) async throws -> CKRecord? {
        do {
            return try await database.record(for: CKRecord.ID(recordName: name, zoneID: zoneID))
        } catch let error as CKError where error.code == .unknownItem {
            return nil
        } catch {
            throw Self.mapCloudError(error)
        }
    }

    private func makeRecord(_ name: String, kind: String) -> CKRecord {
        let record = CKRecord(
            recordType: Self.recordType,
            recordID: CKRecord.ID(recordName: name, zoneID: zoneID)
        )
        Self.setPayload(Data(), kind: kind, on: record)
        return record
    }

    private static func setPayload(_ payload: Data, kind: String, on record: CKRecord) {
        record[kindKey] = kind as CKRecordValue
        record[versionKey] = Int64(SharedFocusV3Canonical.currentFormatVersion) as CKRecordValue
        record[payloadKey] = payload as CKRecordValue
    }

    private static func calendarOwner(from record: CKRecord) throws -> UUID {
        guard record.recordType == recordType,
              record[kindKey] as? String == "calendar",
              let payload = record[payloadKey] as? Data,
              payload.count == 36,
              let text = String(data: payload, encoding: .utf8),
              let owner = UUID(uuidString: text) else { throw SharedFocusV3Error.invalid }
        return owner
    }

    private static func migrationState(from snapshot: SharedFocusV3V2Snapshot, migrationID: UUID,
                                       reviewedInstallationIDs: Set<UUID>) throws -> SharedFocusState? {
        guard let record = snapshot.records.first(where: { $0.recordName == "current" }),
              let tag = snapshot.currentChangeTag, record.changeTag == tag else {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        let reservation = try JSONDecoder().decode(SharedFocusV3V2ReservationSnapshot.self, from: record.payload)
        try reservation.validate()
        guard reservation.archiveReservation == migrationID,
              let owner = reservation.ownerID, reviewedInstallationIDs.contains(owner),
              reservation.fence != nil, reservation.expiresAt != nil else {
            throw SharedFocusV3Error.reservationActive
        }
        return reservation.state
    }

    private func verifyLegacyMigrationLease(_ stage: SharedFocusV3MigrationStage,
                                            minimumRemaining: TimeInterval,
                                            account: String) async throws {
        guard let expectedTag = stage.sourceSnapshot.currentChangeTag else {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        let legacyZone = CKRecordZone.ID(zoneName: "AevoraSharedFocus-v2", ownerName: CKCurrentUserDefaultName)
        let legacyID = CKRecord.ID(recordName: "current", zoneID: legacyZone)
        let legacyRecord: CKRecord
        do { legacyRecord = try await database.record(for: legacyID) }
        catch { throw Self.mapCloudError(error) }
        guard legacyRecord.recordChangeTag == expectedTag,
              let payload = legacyRecord["payload"] as? Data else {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        let reservation = try JSONDecoder().decode(SharedFocusV3V2ReservationSnapshot.self, from: payload)
        try reservation.validate()
        guard reservation.archiveReservation == stage.migrationID,
              let owner = reservation.ownerID,
              stage.operatorProof.reviewedInstallationIDs.contains(owner),
              let expiresAt = reservation.expiresAt else {
            throw SharedFocusV3Error.reservationActive
        }
        let sample = try await serverClock(account: account)
        let remaining = expiresAt.timeIntervalSince(sample.serverNow) - sample.uncertainty
        guard remaining.isFinite, remaining > minimumRemaining else {
            throw SharedFocusV3Error.retryable(retryAfter: nil)
        }
    }

    private static func migrationRecord(_ source: SharedFocusV3V2Record) throws -> CKRecord? {
        let kind: String
        let payload: Data
        if source.recordName.hasPrefix("finished-") {
            let state = try SharedFocusState.decode(source.payload)
            guard state.terminal,
                  source.recordName == terminalRecordName(state.id) else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            kind = "terminal"
            payload = try JSONEncoder().encode(state)
        } else if source.recordName.hasPrefix("calendar-") {
            let suffix = String(source.recordName.dropFirst("calendar-".count))
            guard let sessionID = UUID(uuidString: suffix),
                  source.recordName == calendarRecordName(sessionID),
                  let owner = String(data: source.payload, encoding: .utf8),
                  UUID(uuidString: owner) != nil else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            kind = "calendar"
            payload = source.payload
        } else if source.recordName.hasPrefix("recommendation-") {
            let command = try JSONDecoder().decode(SharedFocusCommand.self, from: source.payload)
            guard command.action.isRecommendation,
                  source.recordName == "recommendation-" + command.id.uuidString else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            kind = "legacy-recommendation"
            payload = source.payload
        } else {
            return nil
        }
        let record = CKRecord(
            recordType: Self.recordType,
            recordID: CKRecord.ID(recordName: source.recordName, zoneID: CKRecordZone.ID(
                zoneName: SharedFocusV3Scope.zoneName, ownerName: CKCurrentUserDefaultName
            ))
        )
        Self.setPayload(payload, kind: kind, on: record)
        return record
    }

    private static func hasSamePayload(_ lhs: CKRecord, as rhs: CKRecord) -> Bool {
        lhs.recordType == rhs.recordType
            && lhs[kindKey] as? String == rhs[kindKey] as? String
            && lhs[versionKey] as? Int64 == rhs[versionKey] as? Int64
            && lhs[payloadKey] as? Data == rhs[payloadKey] as? Data
    }

    private static func migrationSnapshotID(_ snapshot: SharedFocusV3V2Snapshot) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return Data(SHA256.hash(data: try encoder.encode(snapshot)))
            .map { String(format: "%02x", $0) }.joined()
    }

    private static func mapCloudError(_ error: Error) -> Error {
        if let error = error as? SharedFocusV3Error { return error }
        if let error = error as? CKError {
            if error.code == .serverRecordChanged
                || CloudKitErrorRetryClassifier.itemErrors(in: error).contains(where: { $0.code == .serverRecordChanged }) {
                return SharedFocusV3Error.conflict
            }
            let itemErrors = CloudKitErrorRetryClassifier.itemErrors(in: error)
            let retryable = !itemErrors.isEmpty && itemErrors.allSatisfy {
                switch $0.code {
                case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited,
                     .zoneBusy, .serverResponseLost, .accountTemporarilyUnavailable:
                    true
                default:
                    false
                }
            }
            let directRetryable: Bool = switch error.code {
            case .networkUnavailable, .networkFailure, .serviceUnavailable, .requestRateLimited,
                 .zoneBusy, .serverResponseLost, .accountTemporarilyUnavailable:
                true
            default:
                false
            }
            if directRetryable || (error.code == .partialFailure && retryable) {
                return SharedFocusV3Error.retryable(retryAfter: CloudKitErrorRetryClassifier.retryAfterSeconds(in: error))
            }
        }
        if let error = error as? CloudTransportError {
            switch error {
            case .networkUnavailable:
                return SharedFocusV3Error.retryable(retryAfter: nil)
            case .rateLimited(let retryAfter):
                return SharedFocusV3Error.retryable(retryAfter: retryAfter)
            default:
                break
            }
        }
        return error
    }

    private static func commandRecordName(_ id: UUID) -> String { "command-" + id.uuidString }
    private static func terminalRecordName(_ id: UUID) -> String { "finished-" + id.uuidString }
    private static func calendarRecordName(_ id: UUID) -> String { "calendar-" + id.uuidString }
}
