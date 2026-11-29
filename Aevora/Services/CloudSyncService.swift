import Foundation
import CloudKit
import Observation
import SwiftData

nonisolated protocol CloudArchiveTransporting: Sendable {
    func owner() async throws -> String
    func fetch() async throws -> LocalBackup?
    func upload(_ archive: LocalBackup) async throws
}

actor CloudArchiveTransport: CloudArchiveTransporting {
    private let container: CKContainer
    private var record: CKRecord?
    private let recordID = CKRecord.ID(recordName: "pomodoro.organization.v1")

    init(identifier: String) { container = CKContainer(identifier: identifier) }

    func owner() async throws -> String {
        guard try await container.accountStatus() == .available else {
            throw LocalBackup.BackupError.invalid(String(localized: "connecte un compte iCloud dans les réglages système."))
        }
        return try await container.userRecordID().recordName
    }

    func fetch() async throws -> LocalBackup? {
        do {
            let value = try await container.privateCloudDatabase.record(for: recordID)
            record = value
            guard let asset = value["archive"] as? CKAsset, let url = asset.fileURL else {
                throw LocalBackup.BackupError.invalid(String(localized: "archive iCloud incomplète."))
            }
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= 20_000_000 else { throw LocalBackup.BackupError.invalid(String(localized: "archive iCloud trop volumineuse.")) }
            return try LocalBackup.decode(Data(contentsOf: url))
        } catch let error as CKError where error.code == .unknownItem {
            record = nil
            return nil
        }
    }

    func upload(_ archive: LocalBackup) async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".json")
        try archive.encoded().write(to: url, options: .atomic)
        defer { try? FileManager.default.removeItem(at: url) }
        let value = record ?? CKRecord(recordType: "PomodoroArchive", recordID: recordID)
        value["archive"] = CKAsset(fileURL: url)
        value["formatVersion"] = 1 as CKRecordValue
        // save uses the fetched record's change tag: concurrent writes fail, never overwrite.
        record = try await container.privateCloudDatabase.save(value)
    }
}

@Observable @MainActor
final class CloudSyncService {
    static let shared = CloudSyncService()
    static var configuredIdentifier: String? {
        guard TimerSurfaceSnapshot.sharedStorageAvailable,
              let value = Bundle.main.object(forInfoDictionaryKey: "AevoraCloudContainerIdentifier") as? String,
              value.hasPrefix("iCloud."), !value.contains("placeholder") else { return nil }
        return value
    }

    private(set) var status = String(localized: "Synchronisation désactivée")
    private(set) var conflicts: [String] = []
    private(set) var isSyncing = false
    private var container: ModelContainer?
    private var transport: (any CloudArchiveTransporting)?
    private var polling: Task<Void, Never>?
    private let defaults: UserDefaults
    private let identifier: String?
    private let canApplyArchive: @MainActor () -> Bool
    private let baselineURL: URL
    private var revision = UUID()
    private var reviewedLocal: LocalBackup?
    private var reviewedRemote: LocalBackup?

    init(defaults: UserDefaults = .standard, identifier: String? = nil,
         transport: (any CloudArchiveTransporting)? = nil, baselineURL: URL? = nil,
         canApplyArchive: @escaping @MainActor () -> Bool = {
             let timer = CalendarCoordinator.shared.timerSession
             return timer.state == .ready && timer.pendingCompletion == nil
         }) {
        self.defaults = defaults
        self.identifier = identifier ?? Self.configuredIdentifier
        self.transport = transport
        self.baselineURL = baselineURL ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Pomodoro/CloudBaseline-v1.json")
        self.canApplyArchive = canApplyArchive
    }

    private func readBaseline() -> LocalBackup? {
        guard let data = try? Data(contentsOf: baselineURL) else { return nil }
        return try? LocalBackup.decode(data)
    }

    private func writeBaseline(_ archive: LocalBackup) throws {
        try FileManager.default.createDirectory(at: baselineURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try archive.encoded().write(to: baselineURL, options: .atomic)
        defaults.removeObject(forKey: "cloudSyncBaseline.v1")
    }

    var isEnabled: Bool { isAvailable && defaults.bool(forKey: "cloudSyncEnabled.v1") }
    var isAvailable: Bool { identifier != nil }

    func configure(container: ModelContainer) {
        guard self.container == nil else { return }
        self.container = container
        if transport == nil, let identifier { transport = CloudArchiveTransport(identifier: identifier) }
        if isEnabled && isAvailable { beginPolling() }
    }

    func setEnabled(_ enabled: Bool) {
        revision = UUID()
        defaults.set(enabled && isAvailable, forKey: "cloudSyncEnabled.v1")
        polling?.cancel(); polling = nil
        conflicts = []
        reviewedLocal = nil; reviewedRemote = nil
        status = enabled && isAvailable ? String(localized: "Synchronisation en attente") : String(localized: "Synchronisation désactivée ; données locales conservées")
        if isEnabled { beginPolling() }
    }

    private func beginPolling() {
        guard polling == nil else { return }
        polling = Task { [weak self] in
            while !Task.isCancelled {
                await self?.synchronize()
                do { try await Task.sleep(for: .seconds(60)) } catch { return }
            }
        }
    }

    private func localArchive(_ container: ModelContainer) throws -> LocalBackup {
        CloudMerge.prepare(try BackupStore.snapshot(in: ModelContext(container)))
    }

    func synchronize(preferRemote: Bool? = nil) async {
        guard isEnabled, !isSyncing, let transport, let container,
              conflicts.isEmpty || preferRemote != nil else { return }
        guard canApplyArchive() else {
            status = String(localized: "Synchronisation en attente de la fin de l’intervalle. Les données restent locales.")
            return
        }
        isSyncing = true
        defer { isSyncing = false }
        let generation = revision
        do {
            let owner = (identifier ?? "") + ":" + (try await transport.owner())
            guard generation == revision && isEnabled else { return }
            if let previousOwner = defaults.string(forKey: "cloudSyncOwner.v1"), previousOwner != owner {
                setEnabled(false)
                defaults.removeObject(forKey: "cloudSyncBaseline.v1")
                try? FileManager.default.removeItem(at: baselineURL)
                defaults.removeObject(forKey: "cloudSyncOwner.v1")
                status = String(localized: "Le compte iCloud a changé. Les données locales sont conservées. Réactive explicitement pour fusionner avec ce compte.")
                return
            }
            defaults.set(owner, forKey: "cloudSyncOwner.v1")
            let remote = try await transport.fetch()
            guard generation == revision && isEnabled else { return }
            // A focus or pause can start in another window while CloudKit is awaiting a response.
            guard canApplyArchive() else {
                status = String(localized: "Synchronisation en attente de la fin de l’intervalle. Les données restent locales.")
                return
            }
            let local = try localArchive(container)
            let baseline = readBaseline()
            var resolution = preferRemote
            if resolution != nil && (reviewedLocal != local || reviewedRemote != remote) {
                resolution = nil
                conflicts = []
                status = String(localized: "Les données ont changé. Vérifie les conflits actualisés puis confirme à nouveau.")
            }
            let merged: LocalBackup
            if let remote {
                let result = try CloudMerge.merge(local: local, remote: remote, baseline: baseline, preferRemote: resolution)
                if !result.conflicts.isEmpty && resolution == nil {
                    reviewedLocal = local; reviewedRemote = remote
                    conflicts = result.conflicts
                    status = String(localized: "Choisis comment résoudre les conflits avant toute synchronisation.")
                    return
                }
                merged = result.archive
            } else { merged = local }
            // Polling still fetches remote changes, but an identical archive needs no upload.
            if merged != remote { try await transport.upload(merged) }
            guard generation == revision && isEnabled else { return }
            guard canApplyArchive() else {
                status = String(localized: "Synchronisation en attente de la fin de l’intervalle. Les données restent locales.")
                return
            }
            // A disk edit during upload must survive; retry with a fresh three-way comparison.
            guard try localArchive(container) == local else {
                status = String(localized: "Des données locales ont changé pendant l’envoi. Nouvelle tentative au prochain passage.")
                return
            }
            // The local active interval and its attribution never leave the device.
            let completedIDs = Set(local.sessions.map(\.id))
            let active = try ModelContext(container).fetch(FetchDescriptor<SessionOrganization>())
                .filter { entry in !completedIDs.contains(entry.sessionID) }
            var applied = merged
            applied.organization += active.map { .init(sessionID: $0.sessionID, taskID: $0.taskID,
                                                       projectID: $0.projectID, projectName: $0.projectName, deletedAt: $0.deletedAt) }
            if merged != local { try BackupStore.apply(applied, container: container, preferences: false) }
            if merged != baseline { try writeBaseline(merged) }
            reviewedLocal = nil; reviewedRemote = nil
            conflicts = []
            status = String(localized: "Synchronisé à ") + Date.now.formatted(date: .omitted, time: .shortened)
        } catch {
            guard generation == revision && isEnabled else { return }
            status = String(localized: "Synchronisation en attente : ") + error.localizedDescription + String(localized: " Les données restent locales ; réessai automatique.")
        }
    }
}
