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

actor SharedFocusCloudStore: SharedFocusTransporting {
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

        var estimatedServerNow: Date {
            serverNow.addingTimeInterval(max(0, ProcessInfo.processInfo.systemUptime - receivedUptime))
        }
    }

    nonisolated let containerIdentifier: String
    private let container: CKContainer
    private let ownerID: UUID
    private let zoneID = CKRecordZone.ID(zoneName: "AevoraSharedFocus-v2")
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
                guard state.terminal else { throw SharedFocusError.notApplicable }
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
        let state = try canonical.map { record -> SharedFocusState in
            guard let payload = record["payload"] as? Data else { throw SharedFocusError.invalid }
            if let reservation = try? JSONDecoder().decode(ArchiveReservation.self, from: payload) {
                guard reservation.isSupported else { throw SharedFocusError.invalid }
                return reservation.state
            }
            return try SharedFocusState.decode(payload)
        }
        try await confirm(account)
        return Receipt(state: state, serverNow: sample.0, receivedUptime: sample.1, uncertainty: sample.2)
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
        let claim = CKRecord(recordType: "AevoraActiveSession", recordID: .init(recordName: name, zoneID: zoneID))
        claim["payload"] = Data(ownerID.uuidString.utf8) as CKRecordValue
        try await confirm(account)
        do {
            let result = try await container.privateCloudDatabase.modifyRecords(saving: [claim], deleting: [],
                savePolicy: .ifServerRecordUnchanged, atomically: true)
            guard let saved = result.saveResults[claim.recordID] else { throw SharedFocusError.invalid }
            _ = try saved.get()
        } catch let error as CKError where error.code == .serverRecordChanged {
            return false
        }
        try await confirm(account)
        return true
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
}
