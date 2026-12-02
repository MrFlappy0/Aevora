import Foundation
import Observation
import SwiftData
#if canImport(CoreSpotlight)
import CoreSpotlight
import UniformTypeIdentifiers
#endif

enum SpotlightTarget: Equatable {
    case profile(String)
    case task(UUID)

    static let profilePrefix = "aevora.profile."
    static let taskPrefix = "aevora.task."

    init?(uniqueIdentifier: String) {
        if uniqueIdentifier.hasPrefix(Self.profilePrefix) {
            let id = String(uniqueIdentifier.dropFirst(Self.profilePrefix.count))
            guard !id.isEmpty else { return nil }
            self = .profile(id)
        } else if uniqueIdentifier.hasPrefix(Self.taskPrefix) {
            let raw = String(uniqueIdentifier.dropFirst(Self.taskPrefix.count))
            guard let id = UUID(uuidString: raw) else { return nil }
            self = .task(id)
        } else {
            return nil
        }
    }

    #if canImport(CoreSpotlight)
    init?(userActivity: NSUserActivity) {
        guard userActivity.activityType == CSSearchableItemActionType,
              let identifier = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String else {
            return nil
        }
        self.init(uniqueIdentifier: identifier)
    }
    #endif
}

enum SpotlightFailureStage: Sendable {
    case fetch
    case delete
    case index
}

struct SpotlightStageError: Error, Sendable {
    let stage: SpotlightFailureStage
    let underlying: Error
}

enum SpotlightIndexStatus: Equatable, Sendable {
    enum FailureKind: Equatable, Sendable {
        case indexing
        case cleanup
    }

    case idle
    case disabled
    case unavailable
    case syncing
    case indexed(itemCount: Int, updatedAt: Date)
    case failed(kind: FailureKind, detail: String, failedAt: Date)

    var hasFailure: Bool {
        if case .failed = self { return true }
        return false
    }

    func localizedShortStatus(bundle: Bundle = .main, locale: Locale = .current) -> String {
        switch self {
        case .idle, .disabled:
            return String(localized: "Désactivée", bundle: bundle, locale: locale)
        case .unavailable:
            return String(localized: "Indisponible sur cet appareil", bundle: bundle, locale: locale)
        case .syncing:
            return String(localized: "Mise à jour…", bundle: bundle, locale: locale)
        case .indexed(let count, let date):
            let timeText = date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale))
            let summary: String
            if count == 0 {
                summary = String(localized: "Aucun élément à indexer", bundle: bundle, locale: locale)
            } else if count == 1 {
                summary = String(localized: "1 élément indexé", bundle: bundle, locale: locale)
            } else {
                summary = String(localized: "\(count) éléments indexés", bundle: bundle, locale: locale)
            }
            return "\(summary) · \(timeText)"
        case .failed(let kind, _, _):
            switch kind {
            case .indexing:
                return String(localized: "Échec de l’indexation", bundle: bundle, locale: locale)
            case .cleanup:
                return String(localized: "Échec du nettoyage", bundle: bundle, locale: locale)
            }
        }
    }
}

@Observable
@MainActor
final class SpotlightIndexDiagnostics {
    private(set) var status: SpotlightIndexStatus = .idle
    private(set) var lastUpdatedAt: Date?
    private(set) var lastIndexedCount: Int?

    func reset() {
        status = .idle
        lastUpdatedAt = nil
        lastIndexedCount = nil
    }

    fileprivate func markSyncing() {
        status = .syncing
    }

    fileprivate func markDisabled() {
        status = .disabled
        lastIndexedCount = 0
    }

    fileprivate func markUnavailable() {
        status = .unavailable
    }

    fileprivate func markIndexed(itemCount: Int, updatedAt: Date) {
        status = .indexed(itemCount: itemCount, updatedAt: updatedAt)
        lastUpdatedAt = updatedAt
        lastIndexedCount = itemCount
    }

    fileprivate func markFailed(kind: SpotlightIndexStatus.FailureKind, detail: String, failedAt: Date) {
        status = .failed(kind: kind, detail: detail, failedAt: failedAt)
    }
}

@MainActor
enum SpotlightIndexer {
    static let profilesDomain = "com.theonoel.Aevora.profiles"
    static let tasksDomain = "com.theonoel.Aevora.tasks"
    static let diagnostics = SpotlightIndexDiagnostics()

    private static var revision = UUID()
    private static var pendingUpdate: Task<Void, Never>?

    private static var isTestHost: Bool {
        let environment = ProcessInfo.processInfo.environment
        return environment["XCTestConfigurationFilePath"] != nil
            || environment["XCTestBundlePath"] != nil
            || NSClassFromString("XCTestCase") != nil
    }

    /// Serialize replacement so disabling waits for an in-flight upload, then removes it.
    static func replaceIndex(
        enabled: Bool,
        isAvailable: Bool = true,
        now: @escaping () -> Date = { .now },
        delete: @escaping @MainActor () async throws -> Void,
        index: @escaping @MainActor () async throws -> Void
    ) async {
        await replaceIndex(
            enabled: enabled,
            isAvailable: isAvailable,
            now: now,
            delete: delete,
            indexCount: {
                try await index()
                return 0
            }
        )
    }

    /// Serialize replacement while tracking item count and optional diagnostic state without leaking titles.
    static func replaceIndex(
        enabled: Bool,
        isAvailable: Bool = true,
        now: @escaping () -> Date = { .now },
        delete: @escaping @MainActor () async throws -> Void,
        indexCount: @escaping @MainActor () async throws -> Int
    ) async {
        let generation = UUID()
        revision = generation
        let previous = pendingUpdate
        let update = Task {
            await previous?.value
            guard revision == generation else { return }
            guard isAvailable else {
                if enabled {
                    diagnostics.markUnavailable()
                } else {
                    diagnostics.markDisabled()
                }
                return
            }
            diagnostics.markSyncing()
            var stage: SpotlightFailureStage = .delete
            do {
                try await delete()
                guard revision == generation else { return }
                guard enabled else {
                    diagnostics.markDisabled()
                    return
                }
                stage = .index
                let count = try await indexCount()
                guard revision == generation else { return }
                diagnostics.markIndexed(itemCount: count, updatedAt: now())
            } catch let staged as SpotlightStageError {
                guard revision == generation else { return }
                diagnostics.markFailed(
                    kind: enabled ? .indexing : .cleanup,
                    detail: safeFailureDetail(stage: staged.stage, error: staged.underlying),
                    failedAt: now()
                )
            } catch {
                guard revision == generation else { return }
                diagnostics.markFailed(
                    kind: enabled ? .indexing : .cleanup,
                    detail: safeFailureDetail(stage: stage, error: error),
                    failedAt: now()
                )
            }
        }
        pendingUpdate = update
        await update.value
        if revision == generation { pendingUpdate = nil }
    }

    /// Opt-in Spotlight indexing of focus profiles and open tasks only. Session history is never indexed.
    static func sync(
        enabled: Bool,
        profilesData: Data,
        modelContext: ModelContext,
        skipIfAlreadyDisabled: Bool = false
    ) async {
        #if canImport(CoreSpotlight)
        guard !isTestHost else { return }
        let index = CSSearchableIndex.default()
        await sync(
            enabled: enabled,
            profilesData: profilesData,
            modelContext: modelContext,
            skipIfAlreadyDisabled: skipIfAlreadyDisabled,
            isAvailable: CSSearchableIndex.isIndexingAvailable(),
            delete: {
                try await index.deleteSearchableItems(withDomainIdentifiers: [profilesDomain, tasksDomain])
            },
            indexItems: { items in
                if !items.isEmpty {
                    try await index.indexSearchableItems(items)
                }
            }
        )
        #endif
    }

    #if canImport(CoreSpotlight)
    static func sync(
        enabled: Bool,
        profilesData: Data,
        modelContext: ModelContext,
        skipIfAlreadyDisabled: Bool = false,
        isAvailable: Bool,
        now: @escaping () -> Date = { .now },
        delete: @escaping @MainActor () async throws -> Void,
        indexItems: @escaping @MainActor ([CSSearchableItem]) async throws -> Void
    ) async {
        if !enabled && skipIfAlreadyDisabled && diagnostics.status == .disabled && pendingUpdate == nil {
            return
        }
        await replaceIndex(
            enabled: enabled,
            isAvailable: isAvailable,
            now: now,
            delete: delete,
            indexCount: {
                let items: [CSSearchableItem]
                do {
                    items = try searchableItems(profilesData: profilesData, modelContext: modelContext)
                } catch {
                    throw SpotlightStageError(stage: .fetch, underlying: error)
                }
                do {
                    try await indexItems(items)
                } catch {
                    throw SpotlightStageError(stage: .index, underlying: error)
                }
                return items.count
            }
        )
    }

    static func searchableItems(profilesData: Data, modelContext: ModelContext) throws -> [CSSearchableItem] {
        var items: [CSSearchableItem] = []

        for profile in FocusProfile.read(profilesData) {
            let attributes = CSSearchableItemAttributeSet(contentType: .content)
            attributes.title = profile.name
            attributes.contentDescription = String(
                localized: "\(profile.focusMinutes) min de concentration · \(profile.breakMinutes) min de pause"
            )
            attributes.keywords = ["Aevora", profile.name]
            items.append(CSSearchableItem(
                uniqueIdentifier: SpotlightTarget.profilePrefix + profile.id,
                domainIdentifier: profilesDomain,
                attributeSet: attributes
            ))
        }

        let tasks = try modelContext.fetch(FetchDescriptor<FocusTask>())
        let projects = try modelContext.fetch(FetchDescriptor<FocusProject>())
        let projectNames = Dictionary(projects.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        for task in tasks where task.completedAt == nil {
            let attributes = CSSearchableItemAttributeSet(contentType: .content)
            attributes.title = task.title
            if let projectID = task.projectID, let projectName = projectNames[projectID], !projectName.isEmpty {
                attributes.contentDescription = projectName
                attributes.keywords = ["Aevora", task.title, projectName]
            } else {
                attributes.contentDescription = String(localized: "Tâche à préparer dans Aevora")
                attributes.keywords = ["Aevora", task.title]
            }
            items.append(CSSearchableItem(
                uniqueIdentifier: SpotlightTarget.taskPrefix + task.id.uuidString,
                domainIdentifier: tasksDomain,
                attributeSet: attributes
            ))
        }

        return items
    }
    #endif

    /// Diagnostic message uses only generic stage copy and error domain/code so private titles never leak.
    static func safeFailureDetail(stage: SpotlightFailureStage, error: Error) -> String {
        let nsError = error as NSError
        let prefix: String
        switch stage {
        case .fetch:
            prefix = String(localized: "Impossible de lire les tâches locales.")
        case .delete:
            prefix = String(localized: "Impossible de supprimer l’index Spotlight.")
        case .index:
            prefix = String(localized: "Impossible de mettre à jour l’index Spotlight.")
        }
        return "\(prefix) (\(nsError.domain) \(nsError.code))"
    }
}
