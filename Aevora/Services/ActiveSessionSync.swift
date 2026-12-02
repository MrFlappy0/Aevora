import Foundation
import CloudKit
import Observation
#if os(iOS)
import UIKit
#endif

nonisolated protocol ActiveSessionTransporting: Sendable {
    func account() async throws -> String
    func fetch(account: String) async throws -> [ActiveSessionProjection]
    func publish(_ value: ActiveSessionProjection, account: String) async throws
}

/// Separate custom zone: full zone reads avoid a query index and never touch PomodoroArchive.
actor ActiveSessionCloudTransport: ActiveSessionTransporting {
    private let container: CKContainer
    private let zoneID = CKRecordZone.ID(zoneName: "AevoraActiveSessions-v1")
    init(identifier: String) { container = CKContainer(identifier: identifier) }

    func account() async throws -> String {
        guard try await container.accountStatus() == .available else {
            throw ActiveSessionProjection.ProjectionError.unavailable
        }
        return try await container.userRecordID().recordName
    }

    private func confirm(_ expected: String) async throws {
        guard try await account() == expected else { throw ActiveSessionProjection.ProjectionError.accountChanged }
    }

    private func prepare(account: String) async throws {
        try await confirm(account)
        _ = try await container.privateCloudDatabase.save(CKRecordZone(zoneID: zoneID))
    }

    func fetch(account: String) async throws -> [ActiveSessionProjection] {
        try await prepare(account: account)
        var token: CKServerChangeToken?
        var values: [ActiveSessionProjection] = []
        repeat {
            try await confirm(account)
            let page = try await container.privateCloudDatabase.recordZoneChanges(
                inZoneWith: zoneID, since: token, desiredKeys: ["payload"], resultsLimit: 100)
            for (id, result) in page.modificationResultsByID {
                let record = try result.get().record
                guard record.recordType == "AevoraActiveSession",
                      let data = record["payload"] as? Data else {
                    throw ActiveSessionProjection.ProjectionError.invalid
                }
                let value = try ActiveSessionProjection.decode(data)
                guard id.recordName == value.ownerID.uuidString else {
                    throw ActiveSessionProjection.ProjectionError.invalid
                }
                values.append(value)
                guard values.count <= 256 else { throw ActiveSessionProjection.ProjectionError.invalid }
            }
            token = page.changeToken
            if !page.moreComing { return values }
        } while true
    }

    func publish(_ value: ActiveSessionProjection, account: String) async throws {
        guard value.valid else { throw ActiveSessionProjection.ProjectionError.invalid }
        try await prepare(account: account)
        let database = container.privateCloudDatabase
        let id = CKRecord.ID(recordName: value.ownerID.uuidString, zoneID: zoneID)
        var record: CKRecord
        do {
            record = try await database.record(for: id)
            guard let data = record["payload"] as? Data else { throw ActiveSessionProjection.ProjectionError.invalid }
            let previous = try ActiveSessionProjection.decode(data)
            guard previous.ownerID == value.ownerID else { throw ActiveSessionProjection.ProjectionError.invalid }
            if previous.revision == value.revision {
                guard previous == value else { throw ActiveSessionProjection.ProjectionError.invalid }
                return // retry after a lost acknowledgement
            }
            guard previous.revision < value.revision else { throw ActiveSessionProjection.ProjectionError.invalid }
        } catch let error as CKError where error.code == .unknownItem {
            record = CKRecord(recordType: "AevoraActiveSession", recordID: id)
        }
        record["payload"] = try JSONEncoder().encode(value) as CKRecordValue
        try await confirm(account)
        _ = try await database.save(record) // fetched change tag; retry by rereading, never overwrite blindly
    }
}

@Observable @MainActor
final class ActiveSessionSync {
    static let shared = ActiveSessionSync(identifier: CloudSyncService.configuredIdentifier)
    private static let consentKey = "activeSessionSharingEnabled.v1"
    private static let stateKey = "activeSessionPublisher.v1"
    private static let scopeKey = "activeSessionAccount.v1"
    private let defaults: UserDefaults
    private let identifier: String?
    private let automaticallySynchronizes: Bool
    private let transport: (any ActiveSessionTransporting)?
    let ownerID: UUID
    private(set) var isEnabled: Bool
    var isAvailable: Bool { transport != nil }
    private(set) var inbox = RemoteSessionInbox()
    private(set) var failure: String?
    private(set) var lastCheckedAt: Date?
    private var latest: ActiveSessionProjection?
    private var acknowledged: Int64 = 0
    private var generation = UUID()
    private var busy = false
    private var polling: Task<Void, Never>?
    private var accountObservation: Task<Void, Never>?
    private var nextAttempt = Date.distantPast
    private var failures = 0
    private var timer: TimerSessionModel?
    var remoteSessions: [RemoteSessionReceipt] { inbox.visible(excluding: ownerID) }
    var isPollingActive: Bool { polling != nil }

    private var shouldPoll: Bool {
        guard timer != nil, transport != nil else { return false }
        if isEnabled { return true }
        return latest?.phase == .ended
            && latest?.revision != acknowledged
            && defaults.string(forKey: Self.scopeKey) != nil
    }

    init(defaults: UserDefaults = .standard, identifier: String?, transport: (any ActiveSessionTransporting)? = nil, automaticallySynchronizes: Bool = true) {
        self.defaults = defaults
        self.automaticallySynchronizes = automaticallySynchronizes
        self.identifier = identifier
        self.transport = transport ?? identifier.map { ActiveSessionCloudTransport(identifier: $0) }
        let storedID = defaults.string(forKey: "activeSessionDeviceID.v1").flatMap(UUID.init(uuidString:))
        ownerID = storedID ?? UUID()
        defaults.set(ownerID.uuidString, forKey: "activeSessionDeviceID.v1")
        isEnabled = defaults.bool(forKey: Self.consentKey) && self.transport != nil
        if let data = defaults.data(forKey: Self.stateKey),
           let value = try? ActiveSessionProjection.decode(data), value.ownerID == ownerID { latest = value }
    }

    func configure(timer: TimerSessionModel) {
        guard self.timer == nil else { return }
        self.timer = timer
        capture(timer)
        reconcilePolling()
        accountObservation = Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .CKAccountChanged) {
                guard !Task.isCancelled else { return }
                self?.invalidateAccount()
            }
        }
    }

    private func reconcilePolling() {
        guard automaticallySynchronizes else {
            polling?.cancel()
            polling = nil
            return
        }
        if shouldPoll {
            guard polling == nil else { return }
            polling = Task { [weak self] in
                while !Task.isCancelled {
                    guard let self, self.shouldPoll else { break }
                    await self.synchronize()
                    guard !Task.isCancelled, self.shouldPoll else { break }
                    let delay = min(300.0, max(30.0, self.nextAttempt.timeIntervalSinceNow))
                    do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                }
                self?.polling = nil
            }
        } else {
            polling?.cancel()
            polling = nil
        }
    }

    func setEnabled(_ enabled: Bool) {
        generation = UUID()
        isEnabled = enabled && isAvailable
        defaults.set(isEnabled, forKey: Self.consentKey)
        inbox = RemoteSessionInbox()
        failure = nil
        lastCheckedAt = nil
        failures = 0
        nextAttempt = .distantPast
        if isEnabled {
            // A fresh explicit consent may bind to a new account; old outbox is never reused there.
            defaults.removeObject(forKey: Self.scopeKey)
            if let timer { capture(timer) }
        } else if let latest, latest.phase != .ended {
            store(.init(version: 1, ownerID: ownerID, device: latest.device, sessionID: latest.sessionID,
                        revision: latest.revision + 1, phase: .ended, issuedAt: .now, deadline: nil, remaining: 0))
        }
        reconcilePolling()
        if automaticallySynchronizes, shouldPoll { Task { await synchronize() } }
    }

    func invalidateAccount() {
        generation = UUID()
        isEnabled = false
        defaults.set(false, forKey: Self.consentKey)
        defaults.removeObject(forKey: Self.scopeKey)
        defaults.removeObject(forKey: Self.stateKey)
        latest = nil
        acknowledged = 0
        inbox = RemoteSessionInbox()
        lastCheckedAt = nil
        failure = String(localized: "Compte iCloud modifié. Réactive le partage pour ce compte.")
        reconcilePolling()
    }

    /// Called by the runtime's existing transition publisher, never installs another callback.
    func capture(_ timer: TimerSessionModel, now: Date = .now) {
        let phase: ActiveSessionProjection.Phase
        switch timer.state {
        case .focusing: phase = .focus
        case .focusPaused: phase = .focusPaused
        case .takingBreak: phase = .rest
        case .breakPaused: phase = .restPaused
        case .ready, .breakReady: phase = .ended
        }
        // The engine has no break sessionID. Keep its public identity outside the private snapshot,
        // including across opt-out/re-enable during the same local break.
        let breakKey = "activeSessionBreakIdentity.v1"
        var breakID: UUID?
        if phase == .rest || phase == .restPaused {
            breakID = defaults.string(forKey: breakKey).flatMap(UUID.init(uuidString:)) ?? UUID()
            defaults.set(breakID?.uuidString, forKey: breakKey)
        } else {
            defaults.removeObject(forKey: breakKey)
        }
        guard isEnabled else { return }
        let deadline = phase.running ? timer.deadline : nil
        let remaining = phase == .ended ? 0 : deadline.map { max(0, Int(ceil($0.timeIntervalSince(now)))) } ?? timer.remainingSeconds
        if let old = latest, old.phase == phase, old.deadline == deadline,
           (phase.running || old.remaining == remaining),
           (phase == .ended || phase == .rest || phase == .restPaused || old.sessionID == timer.sessionID) { return }
        if phase == .ended && latest == nil { return }
        let sessionID: UUID
        if phase == .focus || phase == .focusPaused {
            guard let id = timer.sessionID else { return }
            sessionID = id
        } else if phase == .rest || phase == .restPaused {
            guard let breakID else { return }
            sessionID = breakID
        } else { sessionID = latest?.sessionID ?? UUID() }
        #if os(iOS)
        let device = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        #else
        let device = "Mac"
        #endif
        let value = ActiveSessionProjection(version: 1, ownerID: ownerID, device: device, sessionID: sessionID,
                                            revision: max(Int64(defaults.integer(forKey: "activeSessionRevision.v1")), latest?.revision ?? 0) + 1, phase: phase, issuedAt: now,
                                            deadline: deadline, remaining: remaining)
        guard value.valid else { return }
        store(value)
        if automaticallySynchronizes { Task { await synchronize() } }
    }

    private func store(_ value: ActiveSessionProjection) {
        latest = value
        defaults.set(value.revision, forKey: "activeSessionRevision.v1")
        defaults.set(try? JSONEncoder().encode(value), forKey: Self.stateKey)
    }

    func synchronize(now: Date = .now) async {
        guard !busy, now >= nextAttempt, let transport,
              isEnabled || (latest?.phase == .ended && latest?.revision != acknowledged) else { return }
        // Disabled clients only retry a previously scoped opt-out tombstone.
        if !isEnabled && defaults.string(forKey: Self.scopeKey) == nil { return }
        busy = true
        defer {
            busy = false
            reconcilePolling()
        }
        let token = generation
        do {
            let account = try await transport.account()
            guard token == generation else { return }
            let scope = (identifier ?? "test") + ":" + account
            if let previous = defaults.string(forKey: Self.scopeKey), previous != scope {
                invalidateAccount()
                return
            }
            defaults.set(scope, forKey: Self.scopeKey)
            if let sending = latest, sending.revision != acknowledged {
                try await transport.publish(sending, account: account)
                guard token == generation else { return }
                acknowledged = sending.revision
            }
            if isEnabled {
                let values = try await transport.fetch(account: account)
                guard token == generation else { return }
                guard try await transport.account() == account else { invalidateAccount(); return }
                guard token == generation else { return }
                var received = inbox
                for value in values { try received.receive(value, at: .now) }
                inbox = received
                lastCheckedAt = .now
            }
            failure = nil
            failures = 0
            nextAttempt = .distantPast
        } catch {
            guard token == generation else { return }
            if let error = error as? ActiveSessionProjection.ProjectionError, case .accountChanged = error {
                invalidateAccount()
                return
            }
            failures += 1
            let delay = max((error as? CKError)?.retryAfterSeconds ?? 0,
                            min(600, 30 * pow(2, Double(min(failures - 1, 5)))))
            nextAttempt = now.addingTimeInterval(delay)
            failure = String(localized: "Projection iCloud indisponible. Dernières informations potentiellement périmées.")
        }
        // If a transition happened during an awaited upload, flush the newer durable value.
        if token == generation, failure == nil, let latest, latest.revision != acknowledged {
            if automaticallySynchronizes { Task { await synchronize() } }
        }
    }
}
