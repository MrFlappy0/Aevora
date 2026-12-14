import CloudKit
import Foundation

/// Keeps the existing V2 authority until a V3 canonical cutover record exists.
/// Once a reviewed migration publishes that record, V2 is sealed and all new
/// operations and Calendar claims use the V3 journal and protocol. Legacy
/// records remain readable for recovery.
actor SharedFocusV3TransportAdapter: SharedFocusTransporting, SharedFocusCalendarClaiming {
    private struct Components {
        let account: String
        let remote: SharedFocusV3CloudKitRemote
        let store: SharedFocusV3Store
    }

    private struct ActiveRoute {
        let components: Components
        let discoveredSnapshot: SharedFocusV3RemoteSnapshot?
    }

    nonisolated let containerIdentifier: String
    private let installationID: UUID
    private let legacy: SharedFocusCloudStore
    private var components: Components?
    private var activatedAccount: String?
    private var sealedMigrationID: UUID?
    private var recoveredMigrationID: UUID?
    private var migrationInProgress = false
    private var activeRouteOperations = 0

    init(identifier: String, ownerID: UUID) {
        containerIdentifier = identifier
        installationID = ownerID
        legacy = SharedFocusCloudStore(identifier: identifier, ownerID: ownerID)
    }

    nonisolated static func installationID(defaults: UserDefaults) -> UUID {
        if let stored = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:)) {
            return stored
        }
        let created = UUID()
        defaults.set(created.uuidString, forKey: "activeSessionDeviceID.v1")
        return created
    }

    func account() async throws -> String {
        try await legacy.account()
    }

    func migrationIsComplete() async throws -> Bool {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        let account = try await legacy.account()
        let value = try await components(for: account)
        guard try await value.remote.activationSnapshot(account: account) != nil else { return false }
        activatedAccount = account
        try await sealLegacyMigrationFenceIfNeeded(value, account: account)
        await startRecoveryIfNeeded(value)
        return true
    }

    func fetch(account: String, resampleClock: Bool) async throws -> SharedFocusCloudStore.Receipt {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                return try await legacy.fetch(account: account, resampleClock: resampleClock)
            }
            let current: SharedFocusV3RemoteSnapshot?
            if let discovered = route.discoveredSnapshot { current = discovered }
            else { current = try await route.components.store.fetchCurrent() }
            guard let snapshot = current else {
                throw SharedFocusV3Error.unavailable
            }
            let clock = try await route.components.store.clockSample(force: resampleClock)
            return Self.receipt(snapshot, clock: clock)
        } catch { throw Self.map(error) }
    }

    func send(_ command: SharedFocusCommand, account: String) async throws -> SharedFocusCloudStore.Receipt {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                return try await legacy.send(command, account: account)
            }
            let receipt = try await route.components.store.submit(SharedFocusV3Command(command: command))
            return try await Self.receipt(receipt, from: route.components.store)
        } catch { throw Self.map(error) }
    }

    func start(id: UUID, device: String, title: String, minutes: Int, commandID: UUID,
               expected: SharedFocusState?, detail: WorkspaceArchive.Detail?,
               organization: SessionOrganizationSnapshot?, plan: SharedFocusPlan?, prepared: Bool,
               account: String) async throws -> SharedFocusCloudStore.Receipt {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                return try await legacy.start(id: id, device: device, title: title, minutes: minutes,
                    commandID: commandID, expected: expected, detail: detail, organization: organization,
                    plan: plan, prepared: prepared, account: account)
            }
            let start = SharedFocusV3Start(
                commandID: commandID, sessionID: id,
                expectedSessionID: expected?.id, expectedRevision: expected?.revision ?? 0,
                originID: installationID, device: device, title: title, minutes: minutes,
                detail: detail, organization: organization, plan: plan, prepared: prepared
            )
            let receipt = try await route.components.store.submit(SharedFocusV3Command(start: start))
            return try await Self.receipt(receipt, from: route.components.store)
        } catch { throw Self.map(error) }
    }

    func changes(account: String, since token: CKServerChangeToken?) async throws
        -> (completed: [SharedFocusState], token: CKServerChangeToken?, more: Bool) {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                return try await legacy.changes(account: account, since: token)
            }
            return try await route.components.remote.changes(account: account, since: token)
        } catch { throw Self.map(error) }
    }

    func reserveArchive(id: UUID, account: String) async throws -> SharedFocusCloudStore.ArchiveLease {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                return try await legacy.reserveArchive(id: id, account: account)
            }
            let reservation = try await route.components.store.reserveArchive(id: id)
            let clock = try await route.components.store.clockSample()
            return SharedFocusCloudStore.ArchiveLease(
                fence: reservation.fence, expiresAt: reservation.expiresAt,
                serverNow: clock.serverNow, receivedUptime: clock.receivedUptime,
                uncertainty: clock.uncertainty
            )
        } catch { throw Self.map(error) }
    }

    func releaseArchive(id: UUID, fence: UUID, account: String) async throws {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                try await legacy.releaseArchive(id: id, fence: fence, account: account)
                return
            }
            try await route.components.store.releaseArchive(id: id, fence: fence)
        } catch { throw Self.map(error) }
    }

    func claimCalendar(id: UUID, account: String) async throws -> Bool {
        try beginRouteOperation()
        defer { activeRouteOperations -= 1 }
        do {
            guard let route = try await activeComponents(account: account) else {
                return try await legacy.claimCalendar(id: id, account: account)
            }
            return try await route.components.store.claimCalendar(sessionID: id)
        } catch { throw Self.map(error) }
    }

    private func activeComponents(account: String) async throws -> ActiveRoute? {
        let value = try await components(for: account)
        if activatedAccount == account {
            try await sealLegacyMigrationFenceIfNeeded(value, account: account)
            await startRecoveryIfNeeded(value)
            return ActiveRoute(components: value, discoveredSnapshot: nil)
        }
        guard let snapshot = try await value.remote.activationSnapshot(account: account) else { return nil }
        activatedAccount = account
        try await sealLegacyMigrationFenceIfNeeded(value, account: account)
        await startRecoveryIfNeeded(value)
        return ActiveRoute(components: value, discoveredSnapshot: snapshot)
    }

    /// Performs the V2 cutover only after the caller has reviewed device inventory.
    /// A durable same-zone V2 fence blocks legacy writers while V3 imports records.
    func activateMigration(authorization: SharedFocusV3MigrationAuthorization) async throws
        -> SharedFocusV3RemoteSnapshot {
        guard !migrationInProgress, activeRouteOperations == 0 else {
            throw SharedFocusV3Error.operationInProgress
        }
        try authorization.validate(localInstallationID: installationID)
        migrationInProgress = true
        defer { migrationInProgress = false }

        let account = try await legacy.account()
        let value = try await components(for: account)
        if let current = try await value.remote.activationSnapshot(account: account) {
            activatedAccount = account
            try await sealLegacyMigrationFenceIfNeeded(value, account: account)
            await startRecoveryIfNeeded(value)
            return current
        }

        let migrationID = try await legacy.pendingV3MigrationID(
            account: account, reviewedInstallationIDs: authorization.reviewedInstallationIDs
        ) ?? UUID()
        let lease = try await legacy.reserveV3Migration(
            id: migrationID, reviewedInstallationIDs: authorization.reviewedInstallationIDs, account: account
        )
        do {
            guard lease.isValid(at: ProcessInfo.processInfo.systemUptime) else {
                throw SharedFocusV3Error.uncertainClock
            }
            let snapshot = try await legacy.v3MigrationSnapshot(account: account)
            guard snapshot.localPendingCommands.isEmpty,
                  let current = snapshot.records.first(where: { $0.recordName == "current" }),
                  let payload = try? JSONDecoder().decode(SharedFocusV3V2ReservationSnapshot.self, from: current.payload),
                  payload.archiveReservation == migrationID,
                  payload.ownerID.map(authorization.reviewedInstallationIDs.contains) == true,
                  payload.fence == lease.fence else {
                throw SharedFocusV3Error.migrationSnapshotMismatch
            }
            let proof = SharedFocusV3OperatorProof(
                evidenceReference: authorization.evidenceReference,
                reviewedInstallationIDs: authorization.reviewedInstallationIDs,
                capturedPendingCommandIDs: [],
                sourceCurrentChangeTag: snapshot.currentChangeTag,
                noUnrepresentedV2Outboxes: authorization.noUnrepresentedV2Outboxes
            )
            let stage = try SharedFocusV3MigrationStage(
                migrationID: migrationID, sourceSnapshot: snapshot,
                operatorProof: proof, mode: .cutoverAuthorized
            )
            let activated = try await value.store.activateMigration(stage)
            activatedAccount = account
            try await sealLegacyMigrationFenceIfNeeded(value, account: account)
            await startRecoveryIfNeeded(value)
            return activated
        } catch {
            do {
                if let current = try await value.remote.activationSnapshot(account: account) {
                    guard await value.remote.migrationMarker()?.migrationID == migrationID else {
                        throw SharedFocusV3Error.migrationSnapshotMismatch
                    }
                    activatedAccount = account
                    try await sealLegacyMigrationFenceIfNeeded(value, account: account)
                    await startRecoveryIfNeeded(value)
                    return current
                }
            } catch {
                // A failed read leaves the commit outcome unknown. Keep the V2
                // reservation until its server expiry instead of risking split authority.
                throw Self.map(error)
            }
            do {
                try await legacy.abortV3Migration(
                    id: migrationID, reviewedInstallationIDs: authorization.reviewedInstallationIDs,
                    account: account
                )
            } catch let cleanupError {
                throw Self.map(cleanupError)
            }
            throw Self.map(error)
        }
    }

    private func beginRouteOperation() throws {
        guard !migrationInProgress else { throw CloudTransportError.networkUnavailable }
        activeRouteOperations += 1
    }

    private func components(for account: String) async throws -> Components {
        if let components, components.account == account { return components }
        activatedAccount = nil
        sealedMigrationID = nil
        recoveredMigrationID = nil
        let scope = try SharedFocusV3Scope(
            containerIdentifier: containerIdentifier, ownerRecordName: account
        )
        let remote = try SharedFocusV3CloudKitRemote(scope: scope, installationID: installationID)
        let base = URL.applicationSupportDirectory.appending(path: "Aevora", directoryHint: .isDirectory)
        let journal = try SharedFocusV3Journal(
            scope: scope, fileURL: SharedFocusV3Journal.fileURL(baseDirectory: base, scope: scope)
        )
        let store = try SharedFocusV3Store(
            scope: scope, installationID: installationID, remote: remote, journal: journal
        )
        let value = Components(account: account, remote: remote, store: store)
        components = value
        return value
    }

    private func sealLegacyMigrationFenceIfNeeded(_ value: Components, account: String) async throws {
        guard let marker = await value.remote.migrationMarker(),
              sealedMigrationID != marker.migrationID else { return }
        try await legacy.sealV3Migration(
            id: marker.migrationID,
            reviewedInstallationIDs: Set(marker.reviewedInstallationIDs),
            account: account
        )
        sealedMigrationID = marker.migrationID
    }

    private func startRecoveryIfNeeded(_ value: Components) async {
        guard let marker = await value.remote.migrationMarker(),
              recoveredMigrationID != marker.migrationID else { return }
        guard await value.store.startRecovery() else { return }
        recoveredMigrationID = marker.migrationID
    }

    private static func receipt(_ receipt: SharedFocusV3Receipt, from store: SharedFocusV3Store) async throws
        -> SharedFocusCloudStore.Receipt {
        let clock = try await store.clockSample()
        return Self.receipt(
            SharedFocusV3RemoteSnapshot(canonical: SharedFocusV3Canonical(
                generation: receipt.acceptedGeneration, state: receipt.state
            ), changeTag: "receipt"), clock: clock
        )
    }

    private static func receipt(_ snapshot: SharedFocusV3RemoteSnapshot,
                                clock: SharedFocusV3ClockSample) -> SharedFocusCloudStore.Receipt {
        SharedFocusCloudStore.Receipt(
            state: snapshot.canonical.state, serverNow: clock.serverNow,
            receivedUptime: clock.receivedUptime, uncertainty: clock.uncertainty,
            archiveReservationActive: snapshot.canonical.reservation != nil
        )
    }

    private nonisolated static func map(_ error: Error) -> Error {
        guard let error = error as? SharedFocusV3Error else { return error }
        switch error {
        case .invalid, .payloadTooLarge, .journalCorrupt, .reviewCapacityExceeded,
             .migrationSnapshotMismatch, .migrationProofRequired:
            return SharedFocusError.invalid
        case .accountChanged, .scopeMismatch:
            return SharedFocusError.accountChanged
        case .conflict, .reservationActive:
            return SharedFocusError.conflict
        case .staleSession:
            return SharedFocusError.staleSession
        case .staleCommand:
            return SharedFocusError.staleCommand
        case .notApplicable:
            return SharedFocusError.notApplicable
        case .uncertainClock:
            return SharedFocusError.uncertainClock
        case .retryable(let retryAfter):
            return retryAfter.map { CloudTransportError.rateLimited(retryAfterSeconds: $0) }
                ?? CloudTransportError.networkUnavailable
        case .unavailable, .retryDeferred, .pendingCommand, .receiptMissing, .operationInProgress:
            return CloudTransportError.networkUnavailable
        case .commandIdentityConflict:
            return SharedFocusError.staleCommand
        }
    }
}
