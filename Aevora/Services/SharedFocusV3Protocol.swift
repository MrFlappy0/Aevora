import Foundation

/// Shared Focus V3 records are additive. Their state payload deliberately keeps
/// the validated V2 reducer model until a separately reviewed migration changes it.
nonisolated enum SharedFocusV3Error: Error, Equatable, Sendable {
    case invalid
    case unavailable
    case accountChanged
    case conflict
    case staleSession
    case staleCommand
    case notApplicable
    case commandIdentityConflict
    case reservationActive
    case uncertainClock
    case journalCorrupt
    case migrationProofRequired
    case migrationSnapshotMismatch
    case scopeMismatch
    case pendingCommand
    case receiptMissing
    case operationInProgress
    case retryDeferred
    case retryable(retryAfter: TimeInterval?)
    case reviewCapacityExceeded
    case payloadTooLarge
}

nonisolated struct SharedFocusV3Scope: Codable, Equatable, Sendable {
    static let protocolVersion = 3
    static let privateDatabaseIdentifier = "private"
    static let zoneName = "AevoraSharedFocus-v3"

    let containerIdentifier: String
    let ownerRecordName: String
    let databaseIdentifier: String
    let protocolVersion: Int

    init(containerIdentifier: String, ownerRecordName: String) throws {
        self.containerIdentifier = containerIdentifier
        self.ownerRecordName = ownerRecordName
        databaseIdentifier = Self.privateDatabaseIdentifier
        protocolVersion = Self.protocolVersion
        try validate()
    }

    func validate() throws {
        guard protocolVersion == Self.protocolVersion,
              databaseIdentifier == Self.privateDatabaseIdentifier,
              Self.isValid(containerIdentifier, maximumBytes: 255),
              Self.isValid(ownerRecordName, maximumBytes: 255) else {
            throw SharedFocusV3Error.invalid
        }
    }

    var fileComponent: String {
        Data("\(containerIdentifier)\u{0}\(databaseIdentifier)\u{0}\(ownerRecordName)".utf8)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func isValid(_ value: String, maximumBytes: Int) -> Bool {
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && value.utf8.count <= maximumBytes
            && !value.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
    }
}

nonisolated struct SharedFocusV3ClockSample: Codable, Equatable, Sendable {
    let serverNow: Date
    let receivedUptime: TimeInterval
    let uncertainty: TimeInterval

    func validate() throws {
        guard serverNow.timeIntervalSince1970.isFinite,
              receivedUptime.isFinite, receivedUptime >= 0,
              uncertainty.isFinite, (0...10).contains(uncertainty) else {
            throw SharedFocusV3Error.uncertainClock
        }
    }

    func isLeaseValid(expiresAt: Date, uptime: TimeInterval) -> Bool {
        guard uptime.isFinite, receivedUptime.isFinite, uptime >= receivedUptime,
              uncertainty.isFinite, uncertainty >= 0,
              expiresAt.timeIntervalSince1970.isFinite else { return false }
        let conservativeNow = serverNow.addingTimeInterval(uptime - receivedUptime - uncertainty)
        return conservativeNow < expiresAt
    }
}

nonisolated struct SharedFocusV3Start: Codable, Equatable, Sendable {
    let commandID: UUID
    let sessionID: UUID
    let expectedSessionID: UUID?
    /// Expected V2 canonical state's revision; zero means no state exists.
    let expectedRevision: Int64
    let originID: UUID
    let device: String
    let title: String
    let minutes: Int
    let detail: WorkspaceArchive.Detail?
    let organization: SessionOrganizationSnapshot?
    let plan: SharedFocusPlan?
    let prepared: Bool

    func validate() throws {
        guard expectedRevision >= 0,
              ["iPhone", "iPad", "Mac"].contains(device),
              (1...180).contains(minutes),
              TitleValidation.isValidArchiveRequired(title) else {
            throw SharedFocusV3Error.invalid
        }
        if let detail { guard detail.id == sessionID else { throw SharedFocusV3Error.invalid } }
        if let organization { guard organization.sessionID == sessionID else { throw SharedFocusV3Error.invalid } }
        try plan?.validate()
    }
}

/// The immutable request carried by the V3 durable outbox. Command and session
/// UUIDs, expected V2 state revision, and reducer inputs are retained verbatim.
nonisolated struct SharedFocusV3Command: Codable, Equatable, Sendable {
    enum Operation: Codable, Equatable, Sendable {
        case start(SharedFocusV3Start)
        case apply(SharedFocusCommand)
    }

    static let currentFormatVersion = 3
    let formatVersion: Int
    let id: UUID
    let sessionID: UUID
    let expectedRevision: Int64
    let expectedSessionID: UUID?
    let operation: Operation

    init(start: SharedFocusV3Start) {
        formatVersion = Self.currentFormatVersion
        id = start.commandID
        sessionID = start.sessionID
        expectedRevision = start.expectedRevision
        expectedSessionID = start.expectedSessionID
        operation = .start(start)
    }

    init(command: SharedFocusCommand, expectedSessionID: UUID? = nil) {
        formatVersion = Self.currentFormatVersion
        id = command.id
        sessionID = command.sessionID
        expectedRevision = command.expectedRevision
        self.expectedSessionID = expectedSessionID
        operation = .apply(command)
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion, expectedRevision >= 0 else {
            throw SharedFocusV3Error.invalid
        }
        switch operation {
        case .start(let start):
            try start.validate()
            guard start.commandID == id, start.sessionID == sessionID,
                  start.expectedRevision == expectedRevision,
                  start.expectedSessionID == expectedSessionID else {
                throw SharedFocusV3Error.invalid
            }
        case .apply(let command):
            guard command.id == id, command.sessionID == sessionID,
                  command.expectedRevision == expectedRevision else {
                throw SharedFocusV3Error.invalid
            }
        }
    }
}

/// V3 outer envelope; `state.version` intentionally remains 2 so the existing
/// reducer, session identities, and migration decoder are preserved unchanged.
nonisolated struct SharedFocusV3Canonical: Codable, Equatable, Sendable {
    static let currentFormatVersion = 3

    let formatVersion: Int
    var generation: Int64
    var state: SharedFocusState?
    var reservation: SharedFocusV3Reservation?
    var sourceV2SnapshotID: String?

    init(generation: Int64 = 0, state: SharedFocusState? = nil,
         reservation: SharedFocusV3Reservation? = nil, sourceV2SnapshotID: String? = nil) {
        formatVersion = Self.currentFormatVersion
        self.generation = generation
        self.state = state
        self.reservation = reservation
        self.sourceV2SnapshotID = sourceV2SnapshotID
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion,
              generation >= 0, generation < Int64.max,
              sourceV2SnapshotID.map({ !$0.isEmpty && $0.utf8.count <= 128 }) ?? true else {
            throw SharedFocusV3Error.invalid
        }
        try state?.validate()
        if let reservation {
            try reservation.validate()
            guard reservation.state == state else { throw SharedFocusV3Error.invalid }
        }
    }
}

nonisolated struct SharedFocusV3Receipt: Codable, Equatable, Sendable {
    static let currentFormatVersion = 3

    let formatVersion: Int
    let command: SharedFocusV3Command
    let acceptedGeneration: Int64
    let acceptedAt: Date
    let state: SharedFocusState

    init(command: SharedFocusV3Command, acceptedGeneration: Int64,
         acceptedAt: Date, state: SharedFocusState) {
        formatVersion = Self.currentFormatVersion
        self.command = command
        self.acceptedGeneration = acceptedGeneration
        self.acceptedAt = acceptedAt
        self.state = state
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion, acceptedGeneration > 0,
              acceptedAt.timeIntervalSince1970.isFinite,
              state.id == command.sessionID else { throw SharedFocusV3Error.invalid }
        try command.validate()
        try state.validate()
    }
}

nonisolated struct SharedFocusV3Reservation: Codable, Equatable, Sendable {
    static let currentFormatVersion = 3
    static let leaseDuration: TimeInterval = 10 * 60

    let formatVersion: Int
    let id: UUID
    let ownerID: UUID
    let fence: UUID
    let expiresAt: Date
    let state: SharedFocusState?

    init(id: UUID, ownerID: UUID, fence: UUID, expiresAt: Date, state: SharedFocusState?) {
        formatVersion = Self.currentFormatVersion
        self.id = id
        self.ownerID = ownerID
        self.fence = fence
        self.expiresAt = expiresAt
        self.state = state
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion,
              expiresAt.timeIntervalSince1970.isFinite else { throw SharedFocusV3Error.invalid }
        try state?.validate()
    }

    func isExpired(at sample: SharedFocusV3ClockSample, uptime: TimeInterval) -> Bool {
        !sample.isLeaseValid(expiresAt: expiresAt, uptime: uptime)
    }
}

nonisolated struct SharedFocusV3V2Record: Codable, Equatable, Sendable {
    let recordName: String
    let recordType: String
    let changeTag: String?
    let payload: Data
}

/// Read-only wire view of the V2 reservation wrapper. This keeps the migration
/// validator available to the SwiftPM harness without importing the CloudKit
/// transport that owns the app's nested V2 type.
nonisolated struct SharedFocusV3V2ReservationSnapshot: Decodable, Equatable, Sendable {
    let formatVersion: Int
    let archiveReservation: UUID
    let ownerID: UUID?
    let fence: UUID?
    let expiresAt: Date?
    let state: SharedFocusState

    private enum CodingKeys: String, CodingKey {
        case formatVersion, archiveReservation, ownerID, fence, expiresAt, state
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        formatVersion = try values.decodeIfPresent(Int.self, forKey: .formatVersion) ?? 1
        archiveReservation = try values.decode(UUID.self, forKey: .archiveReservation)
        ownerID = try values.decodeIfPresent(UUID.self, forKey: .ownerID)
        fence = try values.decodeIfPresent(UUID.self, forKey: .fence)
        expiresAt = try values.decodeIfPresent(Date.self, forKey: .expiresAt)
        state = try values.decode(SharedFocusState.self, forKey: .state)
    }

    func validate() throws {
        guard (1...2).contains(formatVersion),
              expiresAt.map({ $0.timeIntervalSince1970.isFinite }) ?? true else {
            throw SharedFocusV3Error.invalid
        }
        if formatVersion == 2 {
            guard ownerID != nil, fence != nil, expiresAt != nil else {
                throw SharedFocusV3Error.invalid
            }
        }
        try state.validate()
    }
}

/// The V2 local outbox's exact Codable shape. Migration validates metadata
/// against the opaque bytes but retains those bytes unchanged for replay.
nonisolated struct SharedFocusV3V2PendingPayload: Decodable, Sendable {
    let command: SharedFocusCommand
    let title: String?
    let minutes: Int?
    let expected: SharedFocusState?
    let detail: WorkspaceArchive.Detail?
    let organization: SessionOrganizationSnapshot?
    let plan: SharedFocusPlan?
    let prepared: Bool?
}

nonisolated struct SharedFocusV3V2PendingCommand: Codable, Equatable, Sendable {
    let installationID: UUID
    let commandID: UUID
    let sessionID: UUID
    let expectedRevision: Int64
    /// Exact encoded V2 `Pending` payload. Kept opaque so migration cannot rebase or
    /// reconstruct a command from a lossy projection.
    let payload: Data
}

/// Caller-supplied, already validated V2 source snapshot. It never writes to V2.
nonisolated struct SharedFocusV3V2Snapshot: Codable, Equatable, Sendable {
    static let sourceFormatVersion = 2
    static let maximumRecordPayloadBytes = 131_072
    static let maximumSnapshotBytes = 64 * 1_048_576

    let sourceFormatVersion: Int
    let containerIdentifier: String
    let ownerRecordName: String
    let currentChangeTag: String?
    let records: [SharedFocusV3V2Record]
    let localPendingCommands: [SharedFocusV3V2PendingCommand]

    init(containerIdentifier: String, ownerRecordName: String, currentChangeTag: String?,
         records: [SharedFocusV3V2Record], localPendingCommands: [SharedFocusV3V2PendingCommand]) throws {
        sourceFormatVersion = Self.sourceFormatVersion
        self.containerIdentifier = containerIdentifier
        self.ownerRecordName = ownerRecordName
        self.currentChangeTag = currentChangeTag
        self.records = records.sorted { $0.recordName < $1.recordName }
        self.localPendingCommands = localPendingCommands.sorted {
            if $0.installationID.uuidString != $1.installationID.uuidString {
                return $0.installationID.uuidString < $1.installationID.uuidString
            }
            return $0.commandID.uuidString < $1.commandID.uuidString
        }
        try validate()
    }

    func validate() throws {
        guard sourceFormatVersion == Self.sourceFormatVersion,
              Self.valid(containerIdentifier), Self.valid(ownerRecordName),
              Set(records.map(\.recordName)).count == records.count,
              Set(localPendingCommands.map(\.commandID)).count == localPendingCommands.count else {
            throw SharedFocusV3Error.invalid
        }
        guard records.allSatisfy({ record in
            Self.valid(record.recordName) && Self.valid(record.recordType)
                && (record.changeTag.map { Self.valid($0) } ?? true)
                && !record.payload.isEmpty && record.payload.count <= Self.maximumRecordPayloadBytes
        }), localPendingCommands.allSatisfy({ pending in
            pending.expectedRevision >= 0 && !pending.payload.isEmpty
                && pending.payload.count <= Self.maximumRecordPayloadBytes
        }) else { throw SharedFocusV3Error.invalid }
        if let current = records.first(where: { $0.recordName == "current" }) {
            guard current.recordType == "AevoraActiveSession",
                  current.changeTag == currentChangeTag else { throw SharedFocusV3Error.invalid }
            guard let object = try JSONSerialization.jsonObject(with: current.payload) as? [String: Any] else {
                throw SharedFocusV3Error.invalid
            }
            if object["archiveReservation"] != nil {
                let reservation = try JSONDecoder().decode(
                    SharedFocusV3V2ReservationSnapshot.self, from: current.payload
                )
                try reservation.validate()
            } else {
                try SharedFocusState.decode(current.payload).validate()
            }
        } else if currentChangeTag != nil {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        for record in records where record.recordName.hasPrefix("finished-") {
            guard record.recordType == "AevoraActiveSession" else { throw SharedFocusV3Error.invalid }
            let state = try SharedFocusState.decode(record.payload)
            guard state.terminal,
                  record.recordName == "finished-" + state.id.uuidString else {
                throw SharedFocusV3Error.invalid
            }
        }
        for record in records where record.recordName.hasPrefix("recommendation-") {
            guard record.recordType == "AevoraActiveSession" else { throw SharedFocusV3Error.invalid }
            let command = try JSONDecoder().decode(SharedFocusCommand.self, from: record.payload)
            guard command.action.isRecommendation,
                  record.recordName == "recommendation-" + command.id.uuidString else {
                throw SharedFocusV3Error.invalid
            }
        }
        for record in records where record.recordName.hasPrefix("calendar-") {
            guard record.recordType == "AevoraActiveSession" else { throw SharedFocusV3Error.invalid }
            let sessionID = String(record.recordName.dropFirst("calendar-".count))
            guard let owner = String(data: record.payload, encoding: .utf8), UUID(uuidString: owner) != nil,
                  UUID(uuidString: sessionID).map({ record.recordName == "calendar-" + $0.uuidString }) == true else {
                throw SharedFocusV3Error.invalid
            }
        }
        for pending in localPendingCommands {
            let payload = try JSONDecoder().decode(SharedFocusV3V2PendingPayload.self, from: pending.payload)
            try payload.command.validateV2MigrationCommand()
            guard payload.command.id == pending.commandID,
                  payload.command.sessionID == pending.sessionID,
                  payload.command.expectedRevision == pending.expectedRevision else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            try payload.plan?.validate()
            guard payload.detail.map({ $0.id == pending.sessionID }) ?? true,
                  payload.organization.map({ $0.sessionID == pending.sessionID }) ?? true,
                  payload.title.map({ TitleValidation.isValidArchiveRequired($0) }) ?? true,
                  payload.minutes.map({ (1...180).contains($0) }) ?? true else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            if payload.title != nil || payload.minutes != nil || payload.expected != nil {
                guard payload.command.action == .resume,
                      payload.title != nil, payload.minutes != nil,
                      payload.expected?.terminal ?? true else {
                    throw SharedFocusV3Error.migrationSnapshotMismatch
                }
                try payload.expected?.validate()
                guard payload.command.expectedRevision == (payload.expected?.revision ?? 0) else {
                    throw SharedFocusV3Error.migrationSnapshotMismatch
                }
                if let plan = payload.plan, let minutes = payload.minutes {
                    guard plan.duration == minutes else { throw SharedFocusV3Error.migrationSnapshotMismatch }
                }
            }
        }
        let encodedSize = try JSONEncoder().encode(self).count
        guard encodedSize <= Self.maximumSnapshotBytes else { throw SharedFocusV3Error.invalid }
    }

    private static func valid(_ value: String) -> Bool {
        !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && value.utf8.count <= 512
            && !value.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains)
    }

}

nonisolated private extension SharedFocusCommand {
    func validateV2MigrationCommand() throws {
        guard expectedRevision >= 0,
              detail.map({ $0.id == sessionID }) ?? true,
              minutes.map({ (1...180).contains($0) }) ?? true else {
            throw SharedFocusV3Error.invalid
        }
    }
}

/// External inventory evidence is mandatory. The V3 code never infers that an
/// offline V2 installation has no command merely because CloudKit is quiet.
nonisolated struct SharedFocusV3OperatorProof: Codable, Equatable, Sendable {
    let evidenceReference: String
    let reviewedInstallationIDs: Set<UUID>
    let capturedPendingCommandIDs: Set<UUID>
    let sourceCurrentChangeTag: String?
    let noUnrepresentedV2Outboxes: Bool

    func validate(for snapshot: SharedFocusV3V2Snapshot) throws {
        try snapshot.validate()
        guard !evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              evidenceReference.utf8.count <= 512,
              !reviewedInstallationIDs.isEmpty,
              noUnrepresentedV2Outboxes,
              sourceCurrentChangeTag == snapshot.currentChangeTag,
              snapshot.localPendingCommands.allSatisfy({ pending in
                  reviewedInstallationIDs.contains(pending.installationID)
                      && capturedPendingCommandIDs.contains(pending.commandID)
              }) else { throw SharedFocusV3Error.migrationProofRequired }
    }
}

nonisolated struct SharedFocusV3MigrationStage: Codable, Equatable, Sendable {
    enum Mode: String, Codable, Sendable { case shadowOnly, cutoverAuthorized }

    let migrationID: UUID
    let sourceSnapshot: SharedFocusV3V2Snapshot
    let operatorProof: SharedFocusV3OperatorProof
    let mode: Mode

    init(migrationID: UUID, sourceSnapshot: SharedFocusV3V2Snapshot,
         operatorProof: SharedFocusV3OperatorProof, mode: Mode = .shadowOnly) throws {
        try operatorProof.validate(for: sourceSnapshot)
        self.migrationID = migrationID
        self.sourceSnapshot = sourceSnapshot
        self.operatorProof = operatorProof
        self.mode = mode
    }

    func validate() throws {
        try operatorProof.validate(for: sourceSnapshot)
        guard mode == .shadowOnly || mode == .cutoverAuthorized else { throw SharedFocusV3Error.invalid }
    }
}

/// Explicit user/operator attestation required before the one-time V2 to V3
/// cutover. The V3 code never infers device inventory from CloudKit activity.
nonisolated struct SharedFocusV3MigrationAuthorization: Equatable, Sendable {
    let evidenceReference: String
    let reviewedInstallationIDs: Set<UUID>
    let noUnrepresentedV2Outboxes: Bool

    func validate(localInstallationID: UUID) throws {
        guard !evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              evidenceReference.utf8.count <= 512,
              reviewedInstallationIDs.contains(localInstallationID),
              noUnrepresentedV2Outboxes else {
            throw SharedFocusV3Error.migrationProofRequired
        }
    }
}

/// Pure recovery rule for a V2 migration intent. A matching pair resumes even
/// after the old lease deadline because the same V2 record is still fenced; an
/// orphaned nonexpiring reservation remains resumable without its claim fence.
nonisolated enum SharedFocusV3MigrationRecovery {
    static let fencePrefix = "v3-cutover:"

    static func intentID(
        reservationID: UUID?, ownerID: UUID?, expiresAt: Date?,
        fenceValue: String?, reviewedInstallationIDs: Set<UUID>
    ) throws -> UUID? {
        let fenceID: UUID?
        if let fenceValue, fenceValue.hasPrefix(fencePrefix) {
            guard let id = UUID(uuidString: String(fenceValue.dropFirst(fencePrefix.count))) else {
                throw SharedFocusV3Error.invalid
            }
            fenceID = id
        } else {
            fenceID = nil
        }
        guard let reservationID else { return nil }
        let isPinned = expiresAt == .distantFuture
        guard fenceID == reservationID || isPinned else { return nil }
        guard let ownerID, reviewedInstallationIDs.contains(ownerID) else {
            throw SharedFocusV3Error.migrationProofRequired
        }
        return reservationID
    }
}

/// Durable cutover marker. New installations can distinguish a not-yet-migrated
/// account from a damaged V3 canonical record and fail closed in the latter case.
nonisolated struct SharedFocusV3MigrationMarker: Codable, Equatable, Sendable {
    static let currentFormatVersion = 3

    let formatVersion: Int
    let migrationID: UUID
    let sourceV2SnapshotID: String
    let sourceCurrentChangeTag: String
    let evidenceReference: String
    let reviewedInstallationIDs: [UUID]
    let noUnrepresentedV2Outboxes: Bool

    init(stage: SharedFocusV3MigrationStage, sourceV2SnapshotID: String) throws {
        try stage.validate()
        guard stage.mode == .cutoverAuthorized,
              stage.operatorProof.noUnrepresentedV2Outboxes,
              let currentTag = stage.sourceSnapshot.currentChangeTag else {
            throw SharedFocusV3Error.migrationProofRequired
        }
        formatVersion = Self.currentFormatVersion
        migrationID = stage.migrationID
        self.sourceV2SnapshotID = sourceV2SnapshotID
        sourceCurrentChangeTag = currentTag
        evidenceReference = stage.operatorProof.evidenceReference
        reviewedInstallationIDs = stage.operatorProof.reviewedInstallationIDs.sorted {
            $0.uuidString < $1.uuidString
        }
        noUnrepresentedV2Outboxes = true
        try validate()
    }

    func validate() throws {
        guard formatVersion == Self.currentFormatVersion,
              !sourceV2SnapshotID.isEmpty, sourceV2SnapshotID.utf8.count <= 128,
              !sourceCurrentChangeTag.isEmpty, sourceCurrentChangeTag.utf8.count <= 512,
              !evidenceReference.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              evidenceReference.utf8.count <= 512,
              !reviewedInstallationIDs.isEmpty,
              Set(reviewedInstallationIDs).count == reviewedInstallationIDs.count,
              noUnrepresentedV2Outboxes else {
            throw SharedFocusV3Error.migrationProofRequired
        }
    }
}
