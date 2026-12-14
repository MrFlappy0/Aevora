import Foundation
import CloudKit

/// Not enabled by merely constructing it. Private custom zone v2 is isolated from v1 readers.
/// Each instance belongs to one installation; callers serialize their durable command outbox.
nonisolated protocol SharedFocusTransporting: Sendable {
    var containerIdentifier: String { get }
    func account() async throws -> String
    func fetch(account: String, resampleClock: Bool) async throws -> SharedFocusCloudStore.Receipt
    func send(_ command: SharedFocusCommand, account: String) async throws -> SharedFocusCloudStore.Receipt
    func start(id: UUID, device: String, title: String, minutes: Int, commandID: UUID,
               expected: SharedFocusState?, detail: WorkspaceArchive.Detail?,
               organization: SessionOrganizationSnapshot?, plan: SharedFocusPlan?, prepared: Bool, account: String) async throws -> SharedFocusCloudStore.Receipt
    func changes(account: String, since token: CKServerChangeToken?) async throws
        -> (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool)
    func reserveArchive(id: UUID, account: String) async throws -> SharedFocusCloudStore.ArchiveLease
    func releaseArchive(id: UUID, fence: UUID, account: String) async throws
}

nonisolated protocol SharedFocusCalendarClaiming: Sendable {
    var containerIdentifier: String { get }
    func account() async throws -> String
    func claimCalendar(id: UUID, account: String) async throws -> Bool
}

actor SharedFocusCloudStore: SharedFocusTransporting, SharedFocusCalendarClaiming {
    struct ArchiveLease: Sendable, Equatable {
        let fence: UUID
        let expiresAt: Date
        let serverNow: Date
        let receivedUptime: TimeInterval
        let uncertainty: TimeInterval

        func isValid(at uptime: TimeInterval) -> Bool {
            guard uptime.isFinite, receivedUptime.isFinite, uptime >= receivedUptime,
                  uncertainty.isFinite, uncertainty >= 0 else { return false }
            let conservativeServerNow = serverNow.addingTimeInterval(uptime - receivedUptime - uncertainty)
            return conservativeServerNow < expiresAt
        }
    }

    struct ArchiveReservation: Codable, Equatable {
        static let currentFormatVersion = 2
        static let leaseDuration: TimeInterval = 10 * 60
        static let legacyLeaseDuration: TimeInterval = 10 * 60

        let formatVersion: Int
        let archiveReservation: UUID
        let ownerID: UUID?
        let fence: UUID?
        let expiresAt: Date?
        let state: SharedFocusState

        init(archiveReservation: UUID, ownerID: UUID, fence: UUID, expiresAt: Date, state: SharedFocusState) {
            formatVersion = Self.currentFormatVersion
            self.archiveReservation = archiveReservation
            self.ownerID = ownerID
            self.fence = fence
            self.expiresAt = expiresAt
            self.state = state
        }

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

        var isSupported: Bool { (1...Self.currentFormatVersion).contains(formatVersion) }

        func sealedForV3Cutover() throws -> ArchiveReservation {
            guard isSupported, let ownerID, let fence else { throw SharedFocusError.invalid }
            try state.validate()
            return ArchiveReservation(
                archiveReservation: archiveReservation, ownerID: ownerID, fence: fence,
                expiresAt: .distantFuture, state: state
            )
        }

        func isExpired(serverNow: Date, uncertainty: TimeInterval, recordModifiedAt: Date?) -> Bool {
            guard serverNow.timeIntervalSinceReferenceDate.isFinite,
                  uncertainty.isFinite, uncertainty >= 0 else { return false }
            let expiration = expiresAt ?? recordModifiedAt?.addingTimeInterval(Self.legacyLeaseDuration)
            guard let expiration, expiration.timeIntervalSinceReferenceDate.isFinite else { return false }
            return serverNow.addingTimeInterval(-uncertainty) >= expiration
        }
    }

    struct Receipt: Sendable {
        let state: SharedFocusState?
        let serverNow: Date
        let receivedUptime: TimeInterval
        let uncertainty: TimeInterval
        var historical = false
        var archiveReservationActive = false

        var estimatedServerNow: Date {
            serverNow.addingTimeInterval(max(0, ProcessInfo.processInfo.systemUptime - receivedUptime))
        }
    }

    nonisolated let containerIdentifier: String
    private let container: CKContainer
    private let ownerID: UUID
    private let zoneID = CKRecordZone.ID(zoneName: "AevoraSharedFocus-v2")
    private let calendarClaimFenceName = "v3-cutover-fence"
    private var subscribedAccount: String?
    private var nextSubscriptionAttempt = Date.distantPast
    private var preparedAccount: String?
    private var clock: (server: Date, uptime: TimeInterval, uncertainty: TimeInterval)?

    init(identifier: String, ownerID: UUID) {
        containerIdentifier = identifier
        container = CKContainer(identifier: identifier); self.ownerID = ownerID
    }

    func account() async throws -> String {
        let status = try await container.accountStatus()
        if let failure = CloudKitAccountAvailability.failure(for: status) { throw failure }
        return try await container.userRecordID().recordName
    }

    private func confirm(_ expected: String) async throws {
        guard try await account() == expected else {
            preparedAccount = nil; clock = nil
            throw SharedFocusError.accountChanged
        }
    }

    private func prepare(_ account: String) async throws {
        try await confirm(account)
        if preparedAccount != account {
            _ = try await container.privateCloudDatabase.save(CKRecordZone(zoneID: zoneID))
            try await confirm(account)
            preparedAccount = account; clock = nil
        }
        if subscribedAccount != account, Date.now >= nextSubscriptionAttempt {
            nextSubscriptionAttempt = .now.addingTimeInterval(300)
            do {
                let subscription = CKRecordZoneSubscription(zoneID: zoneID,
                    subscriptionID: CloudChangeChannel.sharedFocus.rawValue)
                let info = CKSubscription.NotificationInfo()
                info.shouldSendContentAvailable = true
                subscription.notificationInfo = info
                _ = try await container.privateCloudDatabase.save(subscription)
                try await confirm(account)
                subscribedAccount = account
            } catch { /* The durable command journal and polling do not depend on APNs. */ }
        }
    }

    private func record(_ name: String) async throws -> CKRecord? {
        do { return try await container.privateCloudDatabase.record(for: .init(recordName: name, zoneID: zoneID)) }
        catch let error as CKError where error.code == .unknownItem { return nil }
    }

    private func reserveWrite(_ record: CKRecord, payload: Data, account: String) async throws {
        record["payload"] = payload as CKRecordValue
        try await confirm(account)
        do {
            let result = try await container.privateCloudDatabase.modifyRecords(
                saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
            guard let saved = result.saveResults[record.recordID] else { throw SharedFocusError.invalid }
            _ = try saved.get()
        } catch let error as CKError where error.code == .serverRecordChanged {
            throw SharedFocusError.conflict
        }
        try await confirm(account)
    }

    func reserveArchive(id: UUID, account: String) async throws -> ArchiveLease {
        try await reserveArchive(id: id, account: account, requiresTerminal: true)
    }

    /// Returns an unfinished migration ID only when the V2 reservation and the
    /// calendar fence identify the same operation. The caller first confirms
    /// that no V3 marker exists, so an unmatched fence is safe to clean up.
    func pendingV3MigrationID(account: String, reviewedInstallationIDs: Set<UUID>) async throws -> UUID? {
        try await prepare(account)
        let current = try await record("current")
        let reservation: ArchiveReservation?
        if let current {
            guard current.recordType == "AevoraActiveSession",
                  let payload = current["payload"] as? Data else { throw SharedFocusError.invalid }
            if let decoded = try? JSONDecoder().decode(ArchiveReservation.self, from: payload) {
                guard decoded.isSupported else { throw SharedFocusError.invalid }
                reservation = decoded
            } else {
                try SharedFocusState.decode(payload).validate()
                reservation = nil
            }
        } else {
            reservation = nil
        }
        let migrationFence = try await record(calendarClaimFenceName)
        let fenceValue = (migrationFence?["payload"] as? Data).flatMap { String(data: $0, encoding: .utf8) }
        let fencedID: UUID?
        if let fenceValue, fenceValue.hasPrefix("v3-cutover:") {
            guard let id = UUID(uuidString: String(fenceValue.dropFirst("v3-cutover:".count))) else {
                throw SharedFocusError.invalid
            }
            fencedID = id
        } else {
            fencedID = nil
        }

        let intentID = try SharedFocusV3MigrationRecovery.intentID(
            reservationID: reservation?.archiveReservation, ownerID: reservation?.ownerID,
            expiresAt: reservation?.expiresAt, fenceValue: fenceValue,
            reviewedInstallationIDs: reviewedInstallationIDs
        )
        if let fencedID, fencedID != intentID {
            try await releaseV3MigrationFence(id: fencedID, account: account)
        }
        return intentID
    }

    /// Migration-only reservation. The V2 current record and Calendar claim
    /// fence are pinned in one same-zone atomic save before any V3 marker exists.
    /// The nonexpiring reservation makes interrupted migrations discoverable and
    /// resumable; ordinary V2 clients fail closed until migration or abort.
    func reserveV3Migration(id: UUID, reviewedInstallationIDs: Set<UUID>, account: String) async throws -> ArchiveLease {
        try await prepare(account)
        for _ in 0..<8 {
            let existingCurrent = try await record("current")
            let current = existingCurrent ?? CKRecord(
                recordType: "AevoraActiveSession",
                recordID: .init(recordName: "current", zoneID: zoneID)
            )
            guard current.recordType == "AevoraActiveSession" else { throw SharedFocusError.invalid }
            let state: SharedFocusState
            var reservationOwner = ownerID
            var reservationFence = UUID()
            if let existingCurrent {
                guard let payload = existingCurrent["payload"] as? Data else { throw SharedFocusError.invalid }
                if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: payload) {
                    guard reservation.isSupported else { throw SharedFocusError.invalid }
                    if reservation.archiveReservation == id {
                        guard let owner = reservation.ownerID,
                              reviewedInstallationIDs.contains(owner),
                              let fence = reservation.fence else {
                            throw SharedFocusError.conflict
                        }
                        state = reservation.state
                        reservationOwner = owner
                        reservationFence = fence
                    } else {
                        let sample = try await serverClock(account: account, force: true)
                        guard reservation.isExpired(serverNow: sample.0, uncertainty: sample.2,
                                                    recordModifiedAt: current.modificationDate) else {
                            throw SharedFocusError.conflict
                        }
                        state = reservation.state
                    }
                } else {
                    state = try SharedFocusState.decode(payload)
                    try state.validate()
                }
            } else {
                let epoch = Date(timeIntervalSince1970: 0)
                state = SharedFocusState(id: id, originID: ownerID, originDevice: "Mac", title: "Aevora",
                                         startedAt: epoch, phase: .abandoned, remainingSeconds: 0, completedAt: epoch)
            }

            let migrationFence = try await record(calendarClaimFenceName) ?? CKRecord(
                recordType: "AevoraActiveSession",
                recordID: .init(recordName: calendarClaimFenceName, zoneID: zoneID)
            )
            guard migrationFence.recordType == "AevoraActiveSession" else { throw SharedFocusError.invalid }
            if let payload = migrationFence["payload"] as? Data,
               let existing = String(data: payload, encoding: .utf8), existing.hasPrefix("v3-cutover:") {
                guard existing == "v3-cutover:" + id.uuidString else { throw SharedFocusError.conflict }
            }

            let provisional = ArchiveReservation(
                archiveReservation: id, ownerID: reservationOwner, fence: reservationFence,
                expiresAt: .distantFuture, state: state
            )
            let sealed = try provisional.sealedForV3Cutover()
            current["payload"] = try JSONEncoder().encode(sealed) as CKRecordValue
            migrationFence["payload"] = Data(("v3-cutover:" + id.uuidString).utf8) as CKRecordValue
            try await confirm(account)
            do {
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: [current, migrationFence], deleting: [],
                    savePolicy: .ifServerRecordUnchanged, atomically: true
                )
                guard let savedCurrent = result.saveResults[current.recordID],
                      let savedFence = result.saveResults[migrationFence.recordID] else {
                    throw SharedFocusError.invalid
                }
                _ = try savedCurrent.get()
                _ = try savedFence.get()
                try await confirm(account)
                let sample = try await serverClock(account: account, force: true)
                return ArchiveLease(
                    fence: reservationFence, expiresAt: .distantFuture, serverNow: sample.0,
                    receivedUptime: sample.1, uncertainty: sample.2
                )
            } catch let error as CKError where error.code == .serverRecordChanged {
                continue
            }
        }
        throw SharedFocusError.conflict
    }

    private func reserveArchive(id: UUID, account: String, requiresTerminal: Bool) async throws -> ArchiveLease {
        try await prepare(account)
        let current = try await record("current")
        let state: SharedFocusState
        if let current {
            guard let data = current["payload"] as? Data else { throw SharedFocusError.invalid }
            if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: data) {
                guard reservation.isSupported else { throw SharedFocusError.invalid }
                if reservation.archiveReservation == id, reservation.ownerID == ownerID,
                   let fence = reservation.fence, reservation.expiresAt != nil {
                    // Same-ID replay is idempotent only while its original lease remains live.
                    let sample = try await serverClock(account: account, force: true)
                    if !reservation.isExpired(serverNow: sample.0, uncertainty: sample.2,
                                              recordModifiedAt: current.modificationDate),
                       let expiresAt = reservation.expiresAt {
                        return ArchiveLease(fence: fence, expiresAt: expiresAt, serverNow: sample.0,
                                            receivedUptime: sample.1, uncertainty: sample.2)
                    }
                    state = reservation.state
                } else if reservation.archiveReservation == id, reservation.ownerID == nil {
                    // A legacy lease has no server expiry; wait out its modification-date lease before fencing it.
                    let sample = try await serverClock(account: account, force: true)
                    guard reservation.isExpired(serverNow: sample.0, uncertainty: sample.2,
                                                recordModifiedAt: current.modificationDate) else {
                        throw SharedFocusError.conflict
                    }
                    let fence = UUID()
                    let expiresAt = sample.0.addingTimeInterval(ArchiveReservation.leaseDuration + sample.2)
                    let upgraded = ArchiveReservation(archiveReservation: id, ownerID: ownerID, fence: fence,
                        expiresAt: expiresAt, state: reservation.state)
                    try await reserveWrite(current, payload: JSONEncoder().encode(upgraded), account: account)
                    return ArchiveLease(fence: fence, expiresAt: expiresAt, serverNow: sample.0,
                                        receivedUptime: sample.1, uncertainty: sample.2)
                } else {
                    let sample = try await serverClock(account: account, force: true)
                    guard reservation.isExpired(serverNow: sample.0, uncertainty: sample.2,
                                                recordModifiedAt: current.modificationDate) else {
                        throw SharedFocusError.conflict
                    }
                    state = reservation.state
                }
            } else {
                state = try SharedFocusState.decode(data)
                if requiresTerminal, !state.terminal { throw SharedFocusError.notApplicable }
            }
        } else {
            // A valid idle marker lets older clients read the canonical record after release.
            let epoch = Date(timeIntervalSince1970: 0)
            state = SharedFocusState(id: id, originID: ownerID, originDevice: "Mac", title: "Aevora",
                                     startedAt: epoch, phase: .abandoned, remainingSeconds: 0, completedAt: epoch)
        }
        let canonical = current ?? CKRecord(recordType: "AevoraActiveSession",
                                           recordID: .init(recordName: "current", zoneID: zoneID))
        // The reservation deliberately has no top-level session fields. Older writers fail closed.
        let sample = try await serverClock(account: account, force: true)
        let fence = UUID()
        let expiresAt = sample.0.addingTimeInterval(ArchiveReservation.leaseDuration + sample.2)
        let reservation = ArchiveReservation(archiveReservation: id, ownerID: ownerID, fence: fence,
            expiresAt: expiresAt, state: state)
        let payload = try JSONEncoder().encode(reservation)
        try await reserveWrite(canonical, payload: payload, account: account)
        return ArchiveLease(fence: fence, expiresAt: expiresAt, serverNow: sample.0,
                            receivedUptime: sample.1, uncertainty: sample.2)
    }

    func releaseArchive(id: UUID, fence: UUID, account: String) async throws {
        try await prepare(account)
        guard let canonical = try await record("current"),
              let data = canonical["payload"] as? Data,
              let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: data),
              reservation.isSupported,
              reservation.archiveReservation == id,
              reservation.ownerID == ownerID,
              reservation.fence == fence else { return }
        try reservation.state.validate()
        try await reserveWrite(canonical, payload: JSONEncoder().encode(reservation.state), account: account)
    }

    /// Abort cleanup before the V3 marker is committed. Never use after cutover:
    /// the live V2 record becomes the compatibility fence for older clients.
    func abortV3Migration(id: UUID, reviewedInstallationIDs: Set<UUID>, account: String) async throws {
        try await prepare(account)
        for _ in 0..<8 {
            var saves: [CKRecord] = []
            if let canonical = try await record("current") {
                guard let data = canonical["payload"] as? Data else { throw SharedFocusError.invalid }
                if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: data) {
                    guard reservation.isSupported else { throw SharedFocusError.invalid }
                    if reservation.archiveReservation == id {
                        guard let owner = reservation.ownerID, reviewedInstallationIDs.contains(owner) else {
                            throw SharedFocusError.conflict
                        }
                        try reservation.state.validate()
                        canonical["payload"] = try JSONEncoder().encode(reservation.state) as CKRecordValue
                        saves.append(canonical)
                    }
                } else {
                    try SharedFocusState.decode(data).validate()
                }
            }
            if let fence = try await record(calendarClaimFenceName),
               let data = fence["payload"] as? Data,
               String(data: data, encoding: .utf8) == "v3-cutover:" + id.uuidString {
                fence["payload"] = Data(UUID().uuidString.utf8) as CKRecordValue
                saves.append(fence)
            }
            guard !saves.isEmpty else { return }
            try await confirm(account)
            do {
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: saves, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
                )
                for record in saves {
                    guard let saved = result.saveResults[record.recordID] else { throw SharedFocusError.invalid }
                    _ = try saved.get()
                }
                try await confirm(account)
                return
            } catch let error as CKError where error.code == .serverRecordChanged {
                continue
            }
        }
        throw SharedFocusError.conflict
    }

    /// Confirms or repairs the same-zone V2 fence after V3 is authoritative.
    /// New migrations pin both V2 records atomically before publishing the marker.
    func sealV3Migration(id: UUID, reviewedInstallationIDs: Set<UUID>, account: String) async throws {
        try await prepare(account)
        for _ in 0..<8 {
            guard let canonical = try await record("current"),
                  let data = canonical["payload"] as? Data,
                  let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: data),
                  reservation.isSupported,
                  reservation.archiveReservation == id,
                  let owner = reservation.ownerID,
                  reviewedInstallationIDs.contains(owner),
                  reservation.fence != nil else {
                throw SharedFocusError.conflict
            }
            let migrationFence = try await record(calendarClaimFenceName) ?? CKRecord(
                recordType: "AevoraActiveSession",
                recordID: .init(recordName: calendarClaimFenceName, zoneID: zoneID)
            )
            guard migrationFence.recordType == "AevoraActiveSession" else { throw SharedFocusError.invalid }
            if let payload = migrationFence["payload"] as? Data,
               let existing = String(data: payload, encoding: .utf8), existing.hasPrefix("v3-cutover:") {
                guard existing == "v3-cutover:" + id.uuidString else { throw SharedFocusError.conflict }
            }
            if reservation.expiresAt == .distantFuture,
               (migrationFence["payload"] as? Data) == Data(("v3-cutover:" + id.uuidString).utf8) {
                try await confirm(account)
                return
            }
            canonical["payload"] = try JSONEncoder().encode(reservation.sealedForV3Cutover()) as CKRecordValue
            migrationFence["payload"] = Data(("v3-cutover:" + id.uuidString).utf8) as CKRecordValue
            try await confirm(account)
            do {
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: [canonical, migrationFence], deleting: [],
                    savePolicy: .ifServerRecordUnchanged, atomically: true
                )
                guard let savedCurrent = result.saveResults[canonical.recordID],
                      let savedFence = result.saveResults[migrationFence.recordID] else {
                    throw SharedFocusError.invalid
                }
                _ = try savedCurrent.get()
                _ = try savedFence.get()
                try await confirm(account)
                return
            } catch let error as CKError where error.code == .serverRecordChanged {
                continue
            }
        }
        throw SharedFocusError.conflict
    }

    /// A nonce write samples CloudKit modificationDate, avoiding trust in Date.now on either device.
    /// No command is applied if the round trip is too uncertain. A foreground resume must force a new sample.
    private func serverClock(account: String, force: Bool) async throws -> (Date, TimeInterval, TimeInterval) {
        let uptime = ProcessInfo.processInfo.systemUptime
        if !force, let clock, uptime >= clock.uptime, uptime - clock.uptime < 60 {
            return (clock.server.addingTimeInterval(uptime - clock.uptime), uptime, clock.uncertainty)
        }
        try await confirm(account)
        let name = "clock-" + ownerID.uuidString
        let value = try await record(name) ?? CKRecord(recordType: "AevoraActiveSession",
                                                       recordID: .init(recordName: name, zoneID: zoneID))
        value["payload"] = Data(UUID().uuidString.utf8) as CKRecordValue
        let start = ProcessInfo.processInfo.systemUptime
        let saved = try await container.privateCloudDatabase.save(value)
        let received = ProcessInfo.processInfo.systemUptime
        try await confirm(account)
        guard let date = saved.modificationDate, received >= start, received - start <= 10 else {
            throw SharedFocusError.uncertainClock
        }
        let uncertainty = received - start
        // modificationDate occurred between request and response. Use a midpoint estimate, expose its bound.
        let estimate = date.addingTimeInterval(uncertainty / 2)
        clock = (estimate, received, uncertainty)
        return (estimate, received, uncertainty)
    }

    func fetch(account: String, resampleClock: Bool = false) async throws -> Receipt {
        try await prepare(account)
        let canonical = try await record("current")
        let sample = try await serverClock(account: account, force: resampleClock)
        let projection = try canonical.map { record -> (state: SharedFocusState, archiveReservationActive: Bool) in
            guard let payload = record["payload"] as? Data else { throw SharedFocusError.invalid }
            if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: payload) {
                guard reservation.isSupported else { throw SharedFocusError.invalid }
                return (reservation.state, true)
            }
            return (try SharedFocusState.decode(payload), false)
        }
        try await confirm(account)
        return Receipt(state: projection?.state, serverNow: sample.0, receivedUptime: sample.1,
                       uncertainty: sample.2, archiveReservationActive: projection?.archiveReservationActive ?? false)
    }

    /// expected is the exact previously observed state, including identity and revision.
    /// Never retries by rebasing a command onto a newer revision.
    func send(_ command: SharedFocusCommand, account: String) async throws -> Receipt {
        try await prepare(account)
        if command.action.isRecommendation,
           let receipt = try await record("recommendation-" + command.id.uuidString) {
            guard let data = receipt["payload"] as? Data,
                  try JSONDecoder().decode(SharedFocusCommand.self, from: data) == command else {
                throw SharedFocusError.conflict
            }
            return try await fetch(account: account)
        }
        guard let canonical = try await record("current"), let payload = canonical["payload"] as? Data else {
            throw SharedFocusError.staleSession
        }
        if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: payload) {
            guard reservation.isSupported else { throw SharedFocusError.invalid }
            throw SharedFocusError.conflict
        }
        let current = try SharedFocusState.decode(payload)
        guard current.id == command.sessionID else {
            if let receipt = try await finishedReceipt(id: command.sessionID, commandID: command.id, account: account) { return receipt }
            throw SharedFocusError.staleSession
        }
        let sample = try await serverClock(account: account, force: true)
        if command.action == .removeFive, !current.acceptedCommandIDs.contains(command.id),
           current.remaining(at: sample.0) <= 300 + Int(ceil(sample.2)) {
            throw SharedFocusError.uncertainClock
        }
        let next = try current.applying(command, serverNow: sample.0)
        if next != current {
            try await persist(next, canonical: canonical, account: account,
                              recommendation: command.action.isRecommendation ? command : nil)
        }
        try await confirm(account)
        return Receipt(state: next, serverNow: sample.0, receivedUptime: sample.1, uncertainty: sample.2)
    }

    func start(id: UUID, device: String, title: String, minutes: Int, commandID: UUID,
               expected: SharedFocusState?, detail: WorkspaceArchive.Detail?, organization: SessionOrganizationSnapshot? = nil, plan: SharedFocusPlan? = nil, prepared: Bool = false, account: String) async throws -> Receipt {
        try await prepare(account)
        let canonical = try await record("current")
        let current = try canonical.map { value -> SharedFocusState in
            guard let data = value["payload"] as? Data else { throw SharedFocusError.invalid }
            if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: data) {
                guard reservation.isSupported else { throw SharedFocusError.invalid }
                throw SharedFocusError.conflict
            }
            return try SharedFocusState.decode(data)
        }
        if current?.id == id, current?.acceptedCommandIDs.contains(commandID) == true {
            return try await fetch(account: account)
        }
        if current?.id != id,
           let receipt = try await finishedReceipt(id: id, commandID: commandID, account: account) { return receipt }
        guard current == expected, current?.terminal != false else { throw SharedFocusError.conflict }
        let sample = try await serverClock(account: account, force: true)
        let state = try SharedFocusState.start(id: id, originID: ownerID, device: device, title: title,
                                               minutes: minutes, commandID: commandID, serverNow: sample.0,
                                               detail: detail, organization: organization, plan: plan,
                                               prepared: prepared, previous: current)
        let value = canonical ?? CKRecord(recordType: "AevoraActiveSession",
                                          recordID: .init(recordName: "current", zoneID: zoneID))
        try await persist(state, canonical: value, account: account)
        return Receipt(state: state, serverNow: sample.0, receivedUptime: sample.1, uncertainty: sample.2)
    }

    /// One installation owns EventKit creation for an identity. An uncertain claim is never stolen.
    func claimCalendar(id: UUID, account: String) async throws -> Bool {
        try await prepare(account)
        let name = "calendar-" + id.uuidString
        if let existing = try await record(name) {
            guard let data = existing["payload"] as? Data,
                  let owner = String(data: data, encoding: .utf8) else { throw SharedFocusError.invalid }
            try await confirm(account)
            return owner == ownerID.uuidString
        }
        if let current = try await record("current") {
            guard let payload = current["payload"] as? Data else { throw SharedFocusError.invalid }
            if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: payload) {
                guard reservation.isSupported else { throw SharedFocusError.invalid }
                let sample = try await serverClock(account: account, force: false)
                guard reservation.isExpired(serverNow: sample.0, uncertainty: sample.2,
                                            recordModifiedAt: current.modificationDate) else {
                    throw SharedFocusError.conflict
                }
            } else {
                try SharedFocusState.decode(payload).validate()
            }
        }
        return try await saveCalendarClaimWithFence(recordName: name, account: account)
    }

    private func releaseV3MigrationFence(id: UUID, account: String) async throws {
        guard let fence = try await record(calendarClaimFenceName),
              fence.recordType == "AevoraActiveSession",
              let data = fence["payload"] as? Data,
              String(data: data, encoding: .utf8) == "v3-cutover:" + id.uuidString else { return }
        fence["payload"] = Data(UUID().uuidString.utf8) as CKRecordValue
        try await confirm(account)
        do {
            let result = try await container.privateCloudDatabase.modifyRecords(
                saving: [fence], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
            )
            guard let saved = result.saveResults[fence.recordID] else { throw SharedFocusError.invalid }
            _ = try saved.get()
        } catch let error as CKError where error.code == .serverRecordChanged {
            guard let latest = try await record(calendarClaimFenceName),
                  let latestData = latest["payload"] as? Data,
                  String(data: latestData, encoding: .utf8) != "v3-cutover:" + id.uuidString else { return }
            throw SharedFocusError.conflict
        }
        try await confirm(account)
    }

    private func saveCalendarClaimWithFence(recordName: String, account: String) async throws -> Bool {
        for _ in 0..<8 {
            let fence = try await record(calendarClaimFenceName) ?? CKRecord(
                recordType: "AevoraActiveSession",
                recordID: .init(recordName: calendarClaimFenceName, zoneID: zoneID)
            )
            guard fence.recordType == "AevoraActiveSession" else { throw SharedFocusError.invalid }
            if let payload = fence["payload"] as? Data,
               let current = String(data: payload, encoding: .utf8), current.hasPrefix("v3-cutover:") {
                throw SharedFocusError.conflict
            }
            fence["payload"] = Data(UUID().uuidString.utf8) as CKRecordValue
            let claim = CKRecord(
                recordType: "AevoraActiveSession",
                recordID: .init(recordName: recordName, zoneID: zoneID)
            )
            claim["payload"] = Data(ownerID.uuidString.utf8) as CKRecordValue
            try await confirm(account)
            do {
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: [fence, claim], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true
                )
                guard let savedFence = result.saveResults[fence.recordID],
                      let savedClaim = result.saveResults[claim.recordID] else {
                    throw SharedFocusError.invalid
                }
                _ = try savedFence.get()
                _ = try savedClaim.get()
                try await confirm(account)
                return true
            } catch let error as CKError where error.code == .serverRecordChanged {
                if let existing = try await record(recordName) {
                    guard let payload = existing["payload"] as? Data,
                          let owner = String(data: payload, encoding: .utf8) else {
                        throw SharedFocusError.invalid
                    }
                    try await confirm(account)
                    return owner == ownerID.uuidString
                }
            }
        }
        throw SharedFocusError.conflict
    }

    private func finishedReceipt(id: UUID, commandID: UUID, account: String) async throws -> Receipt? {
        guard let record = try await record("finished-" + id.uuidString),
              let payload = record["payload"] as? Data else { return nil }
        let state = try SharedFocusState.decode(payload)
        guard state.id == id, state.terminal else { throw SharedFocusError.invalid }
        guard state.acceptedCommandIDs.contains(commandID) else { return nil }
        let sample = try await serverClock(account: account, force: false)
        try await confirm(account)
        return Receipt(state: state, serverNow: sample.0, receivedUptime: sample.1, uncertainty: sample.2, historical: true)
    }

    private func persist(_ state: SharedFocusState, canonical: CKRecord, account: String,
                         recommendation: SharedFocusCommand? = nil) async throws {
        try state.validate()
        let payload = try JSONEncoder().encode(state)
        guard payload.count <= 131_072 else { throw SharedFocusError.invalid }
        canonical["payload"] = payload as CKRecordValue
        var records = [canonical]
        if let recommendation {
            let receipt = CKRecord(recordType: "AevoraActiveSession",
                                  recordID: .init(recordName: "recommendation-" + recommendation.id.uuidString, zoneID: zoneID))
            receipt["payload"] = try JSONEncoder().encode(recommendation) as CKRecordValue
            records.append(receipt)
        } else if state.terminal {
            // Completion survives a later session replacing "current", including a client crash after commit.
            let name = "finished-" + state.id.uuidString
            if let existing = try await record(name) {
                guard let existingPayload = existing["payload"] as? Data,
                      try SharedFocusState.decode(existingPayload) == state else { throw SharedFocusError.conflict }
            } else {
                let completion = CKRecord(recordType: "AevoraActiveSession",
                                          recordID: .init(recordName: name, zoneID: zoneID))
                completion["payload"] = payload as CKRecordValue
                records.append(completion)
            }
        }
        try await confirm(account)
        do {
            let result = try await container.privateCloudDatabase.modifyRecords(
                saving: records, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
            for record in records {
                guard let saved = result.saveResults[record.recordID] else { throw SharedFocusError.invalid }
                _ = try saved.get()
            }
        } catch let error as CKError where error.code == .serverRecordChanged {
            throw SharedFocusError.conflict
        }
        try await confirm(account)
    }

    /// Cursor is intentionally returned only after the entire page is validated.
    func changes(account: String, since token: CKServerChangeToken?) async throws
        -> (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool) {
        try await prepare(account)
        let page = try await container.privateCloudDatabase.recordZoneChanges(
            inZoneWith: zoneID, since: token, desiredKeys: ["payload"], resultsLimit: 100)
        var completed: [SharedFocusState] = []
        for (id, result) in page.modificationResultsByID where id.recordName.hasPrefix("finished-") {
            let record = try result.get().record
            guard let payload = record["payload"] as? Data else { throw SharedFocusError.invalid }
            let state = try SharedFocusState.decode(payload)
            guard state.terminal, id.recordName == "finished-" + state.id.uuidString else { throw SharedFocusError.invalid }
            completed.append(state)
        }
        try await confirm(account)
        return (completed, page.changeToken, page.moreComing)
    }

    /// Read-only, bounded inventory used only by the explicit V2 to V3 migration.
    /// It never creates or mutates a zone and rechecks the canonical change tag.
    func v3MigrationSnapshot(account: String,
                             localPendingCommands: [SharedFocusV3V2PendingCommand] = []) async throws
        -> SharedFocusV3V2Snapshot {
        try await confirm(account)
        var records: [String: SharedFocusV3V2Record] = [:]
        var token: CKServerChangeToken?
        var more = true
        while more {
            do {
                let page = try await container.privateCloudDatabase.recordZoneChanges(
                    inZoneWith: zoneID, since: token, desiredKeys: ["payload"], resultsLimit: 100
                )
                for (id, result) in page.modificationResultsByID {
                    guard Self.isMigrationRecordName(id.recordName) else { continue }
                    let record = try result.get().record
                    guard let payload = record["payload"] as? Data else { throw SharedFocusError.invalid }
                    records[id.recordName] = SharedFocusV3V2Record(
                        recordName: id.recordName, recordType: record.recordType,
                        changeTag: record.recordChangeTag, payload: payload
                    )
                }
                token = page.changeToken
                more = page.moreComing
                try await confirm(account)
            } catch let error as CKError where error.code == .zoneNotFound {
                let empty = try SharedFocusV3V2Snapshot(
                    containerIdentifier: containerIdentifier, ownerRecordName: account,
                    currentChangeTag: nil, records: [], localPendingCommands: localPendingCommands
                )
                try await confirm(account)
                return empty
            }
        }

        let current: CKRecord?
        do { current = try await record("current") }
        catch let error as CKError where error.code == .zoneNotFound { current = nil }
        try await confirm(account)
        if let current {
            guard let payload = current["payload"] as? Data,
                  records["current"]?.changeTag == current.recordChangeTag else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            records["current"] = SharedFocusV3V2Record(
                recordName: "current", recordType: current.recordType,
                changeTag: current.recordChangeTag, payload: payload
            )
        } else if records["current"] != nil {
            throw SharedFocusV3Error.migrationSnapshotMismatch
        }
        return try SharedFocusV3V2Snapshot(
            containerIdentifier: containerIdentifier,
            ownerRecordName: account,
            currentChangeTag: current?.recordChangeTag,
            records: Array(records.values),
            localPendingCommands: localPendingCommands
        )
    }

    private nonisolated static func isMigrationRecordName(_ name: String) -> Bool {
        name == "current" || name.hasPrefix("finished-")
            || name.hasPrefix("recommendation-") || name.hasPrefix("calendar-")
    }
}
