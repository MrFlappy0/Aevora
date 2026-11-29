import Foundation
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

@MainActor
enum SpotlightIndexer {
    static let profilesDomain = "com.theonoel.Aevora.profiles"
    static let tasksDomain = "com.theonoel.Aevora.tasks"

    private static var revision = UUID()
    private static var pendingUpdate: Task<Void, Never>?

    /// Serialize replacement so disabling waits for an in-flight upload, then removes it.
    static func replaceIndex(enabled: Bool,
                             delete: @escaping @MainActor () async throws -> Void,
                             index: @escaping @MainActor () async throws -> Void) async {
        let generation = UUID()
        revision = generation
        let previous = pendingUpdate
        let update = Task {
            await previous?.value
            guard revision == generation else { return }
            do {
                try await delete()
                guard revision == generation, enabled else { return }
                try await index()
            } catch {
                // Spotlight is optional; a later refresh retries without affecting local data.
            }
        }
        pendingUpdate = update
        await update.value
        if revision == generation { pendingUpdate = nil }
    }

    /// Opt-in Spotlight indexing of focus profiles and open tasks only. Session history is never indexed.
    static func sync(enabled: Bool, profilesData: Data, modelContext: ModelContext) async {
        #if canImport(CoreSpotlight)
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let index = CSSearchableIndex.default()
        await replaceIndex(enabled: enabled, delete: {
            try await index.deleteSearchableItems(withDomainIdentifiers: [profilesDomain, tasksDomain])
        }, index: {
            let items = searchableItems(profilesData: profilesData, modelContext: modelContext)
            if !items.isEmpty { try await index.indexSearchableItems(items) }
        })
        #endif
    }

    #if canImport(CoreSpotlight)
    private static func searchableItems(profilesData: Data, modelContext: ModelContext) -> [CSSearchableItem] {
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

        if let tasks = try? modelContext.fetch(FetchDescriptor<FocusTask>()) {
            let projects = (try? modelContext.fetch(FetchDescriptor<FocusProject>())) ?? []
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
        }

        return items
    }
    #endif
}
