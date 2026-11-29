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

    /// Opt-in Spotlight indexing of focus profiles and open tasks only. Session history is never indexed.
    static func sync(enabled: Bool, profilesData: Data, modelContext: ModelContext) async {
        #if canImport(CoreSpotlight)
        guard CSSearchableIndex.isIndexingAvailable() else { return }
        let index = CSSearchableIndex.default()
        let domains = [profilesDomain, tasksDomain]
        do {
            try await index.deleteSearchableItems(withDomainIdentifiers: domains)
        } catch {
            return
        }
        guard enabled else { return }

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
            let projectNames = Dictionary(uniqueKeysWithValues: projects.map { ($0.id, $0.name) })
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

        guard !items.isEmpty else { return }
        try? await index.indexSearchableItems(items)
        #endif
    }
}
