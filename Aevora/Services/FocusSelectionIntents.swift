import AppIntents
import Foundation
import SwiftData

enum FocusIntentError: Error, Equatable, CustomLocalizedStringResourceConvertible {
    case storageUnavailable, profileMissing, taskMissing, projectMissing, timerBusy, staleSurface
    case titleTooLong(actualBytes: Int, maxBytes: Int)
    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .storageUnavailable: "Ouvre Aevora pour réessayer l’ouverture du stockage local."
        case .profileMissing: "Ce profil a été supprimé. Choisis un autre profil."
        case .taskMissing: "Cette tâche n’existe plus ou est terminée. Choisis une autre tâche."
        case .projectMissing: "Ce projet a été supprimé. Choisis un autre projet."
        case .timerBusy: "Un intervalle est déjà en cours ou attend son enregistrement. Termine-le avant de démarrer une autre concentration."
        case .staleSurface: "La session a changé. Vérifie son état avant de réessayer."
        case .titleTooLong(let actualBytes, let maxBytes):
            "Ce texte est trop long (\(actualBytes) octets UTF-8 sur \(maxBytes) maximum)."
        }
    }
}

struct FocusProfileEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Profil de concentration")
    static let defaultQuery = FocusProfileQuery()
    let id: String
    @Property(title: "Nom") var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    init(profile: FocusProfile) { id = profile.id; name = profile.name }
}

struct FocusProfileQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [FocusProfileEntity] {
        await MainActor.run {
            FocusProfile.read(UserDefaults.standard.data(forKey: "focusProfiles.v1") ?? Data())
                .filter { identifiers.contains($0.id) }.map(FocusProfileEntity.init)
        }
    }
    func suggestedEntities() async throws -> [FocusProfileEntity] {
        await MainActor.run {
            Array(FocusProfile.read(UserDefaults.standard.data(forKey: "focusProfiles.v1") ?? Data()).prefix(30)).map(FocusProfileEntity.init)
        }
    }
    func entities(matching string: String) async throws -> [FocusProfileEntity] {
        await MainActor.run {
            FocusProfile.read(UserDefaults.standard.data(forKey: "focusProfiles.v1") ?? Data())
                .filter { $0.name.localizedStandardContains(string) }.map(FocusProfileEntity.init)
        }
    }
}

struct FocusTaskEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Tâche de concentration")
    static let defaultQuery = FocusTaskQuery()
    let id: UUID
    @Property(title: "Titre") var title: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(title)") }
    init(id: UUID, title: String) { self.id = id; self.title = title }
}

struct FocusTaskQuery: EntityStringQuery {
    @MainActor private func tasks() throws -> [FocusTask] {
        guard let container = AppPersistence.shared.container else { throw FocusIntentError.storageUnavailable }
        return try container.mainContext.fetch(FetchDescriptor<FocusTask>(predicate: #Predicate { $0.completedAt == nil },
                                                                         sortBy: [SortDescriptor(\.position)]))
    }
    func entities(for identifiers: [UUID]) async throws -> [FocusTaskEntity] {
        try await MainActor.run {
            try tasks().filter { identifiers.contains($0.id) }.map { .init(id: $0.id, title: $0.title) }
        }
    }
    func suggestedEntities() async throws -> [FocusTaskEntity] {
        try await MainActor.run { try tasks().prefix(30).map { .init(id: $0.id, title: $0.title) } }
    }
    func entities(matching string: String) async throws -> [FocusTaskEntity] {
        try await MainActor.run {
            try tasks().filter { $0.title.localizedStandardContains(string) }.prefix(30).map { .init(id: $0.id, title: $0.title) }
        }
    }
}

@MainActor enum FocusSelectionCommands {
    @discardableResult
    static func start(
        profileID: String?,
        taskID: UUID?,
        projectID: UUID? = nil,
        commandID: String? = nil,
        container: ModelContainer? = nil,
        coordinator: CalendarCoordinator? = nil,
        defaults: UserDefaults = .standard,
        save: ((ModelContext) throws -> Void)? = nil
    ) throws -> FocusCommandOutcome {
        guard let container = container ?? AppPersistence.shared.container else { throw FocusIntentError.storageUnavailable }
        let coordinator = coordinator ?? CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        coordinator.runtime?.process()

        let profile: FocusProfile?
        if let profileID {
            guard let stored = FocusProfile.read(defaults.data(forKey: "focusProfiles.v1") ?? Data())
                .first(where: { $0.id == profileID }) else { throw FocusIntentError.profileMissing }
            profile = stored
        } else { profile = nil }

        let target: FocusAttributionTarget
        if let taskID {
            if let projectID {
                var projectDescriptor = FetchDescriptor<FocusProject>(predicate: #Predicate { $0.id == projectID })
                projectDescriptor.fetchLimit = 1
                guard try !container.mainContext.fetch(projectDescriptor).isEmpty else {
                    throw FocusIntentError.projectMissing
                }
            }
            target = .task(taskID)
        } else if let projectID {
            target = .project(projectID)
        } else {
            target = .none
        }

        let outcome: FocusCommandOutcome
        do {
            outcome = try coordinator.execute(
                .startFocus(
                    attribution: target,
                    fallbackTitle: "",
                    focusDuration: profile?.focusMinutes,
                    breakDuration: profile?.breakMinutes
                ),
                context: FocusCommandContext(commandID: commandID),
                in: container.mainContext,
                save: save
            )
        } catch let error as FocusStartPreparationError {
            switch error {
            case .taskMissing: throw FocusIntentError.taskMissing
            case .projectMissing: throw FocusIntentError.projectMissing
            case .titleTooLong(let actualBytes, let maxBytes):
                throw FocusIntentError.titleTooLong(actualBytes: actualBytes, maxBytes: maxBytes)
            }
        }

        switch outcome {
        case .executed, .queued:
            break
        case .rejected(.duplicateCommand):
            return outcome
        case .rejected(.pendingCompletion), .rejected(.notApplicable):
            throw FocusIntentError.timerBusy
        case .rejected, .failed:
            throw FocusIntentError.timerBusy
        }

        if let profile {
            defaults.set(profile.breakMinutes, forKey: "breakMinutes")
            defaults.set(profile.focusMinutes, forKey: "focusMinutes")
        }
        switch target {
        case .task(let id):
            defaults.set(id.uuidString, forKey: "selectedFocusTaskID")
        case .project, .none:
            defaults.removeObject(forKey: "selectedFocusTaskID")
        }
        coordinator.focusRequest = UUID()
        return outcome
    }
}

struct StartProfileFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Démarrer un profil de concentration"
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }
    @Parameter(title: "Profil") var profile: FocusProfileEntity
    static var parameterSummary: some ParameterSummary { Summary("Se concentrer avec \(\.$profile)") }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await FocusSelectionCommands.start(profileID: profile.id, taskID: nil)
        if case .queued = outcome { return .result(dialog: "Commande en attente de confirmation iCloud") }
        return .result(dialog: "Commande reçue. Consultez Aevora pour son état.")
    }
}

struct StartTaskFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Se concentrer sur une tâche"
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }
    @Parameter(title: "Tâche") var task: FocusTaskEntity
    @Parameter(title: "Profil") var profile: FocusProfileEntity?
    static var parameterSummary: some ParameterSummary { Summary("Se concentrer sur \(\.$task)") { \.$profile } }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await FocusSelectionCommands.start(profileID: profile?.id, taskID: task.id)
        if case .queued = outcome { return .result(dialog: "Commande en attente de confirmation iCloud") }
        return .result(dialog: "Commande reçue. Consultez Aevora pour son état.")
    }
}

struct FocusProjectEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Projet")
    static let defaultQuery = FocusProjectQuery()
    let id: UUID
    @Property(title: "Nom") var name: String
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
    init(id: UUID, name: String) { self.id = id; self.name = name }
}

struct FocusProjectQuery: EntityStringQuery {
    @MainActor private func projects() throws -> [FocusProject] {
        guard let container = AppPersistence.shared.container else { throw FocusIntentError.storageUnavailable }
        return try container.mainContext.fetch(FetchDescriptor<FocusProject>(sortBy: [SortDescriptor(\.name)]))
    }
    func entities(for identifiers: [UUID]) async throws -> [FocusProjectEntity] {
        try await MainActor.run {
            try projects().filter { identifiers.contains($0.id) }.map { .init(id: $0.id, name: $0.name) }
        }
    }
    func suggestedEntities() async throws -> [FocusProjectEntity] {
        try await MainActor.run { try projects().prefix(30).map { .init(id: $0.id, name: $0.name) } }
    }
    func entities(matching string: String) async throws -> [FocusProjectEntity] {
        try await MainActor.run {
            try projects().filter { $0.name.localizedStandardContains(string) }.prefix(30).map { .init(id: $0.id, name: $0.name) }
        }
    }
}

struct StartProjectFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Se concentrer sur un projet"
    static var supportedModes: IntentModes { .foreground }
    static var allowedExecutionTargets: IntentExecutionTargets { .main }
    @Parameter(title: "Projet") var project: FocusProjectEntity
    @Parameter(title: "Profil") var profile: FocusProfileEntity?
    static var parameterSummary: some ParameterSummary { Summary("Se concentrer sur \(\.$project)") { \.$profile } }
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let outcome = try await FocusSelectionCommands.start(profileID: profile?.id, taskID: nil, projectID: project.id)
        if case .queued = outcome { return .result(dialog: "Commande en attente de confirmation iCloud") }
        return .result(dialog: "Commande reçue. Consultez Aevora pour son état.")
    }
}

struct AevoraFocusFilterIntent: SetFocusFilterIntent {
    static let title: LocalizedStringResource = "Filtre de concentration Aevora"
    static let description: IntentDescription? = IntentDescription(
        "Prépare un profil et filtre un projet dans Aevora lorsque ce mode de concentration est actif, sans démarrer le minuteur automatiquement."
    )

    @Parameter(title: "Profil")
    var profile: FocusProfileEntity?

    @Parameter(title: "Projet")
    var project: FocusProjectEntity?

    var displayRepresentation: DisplayRepresentation {
        if let profile, let project {
            return DisplayRepresentation(title: "\(profile.name)", subtitle: "\(project.name)")
        }
        if let profile {
            return DisplayRepresentation(title: "\(profile.name)")
        }
        if let project {
            return DisplayRepresentation(title: "\(project.name)")
        }
        return DisplayRepresentation(title: "Aucun filtre Aevora")
    }

    func perform() async throws -> some IntentResult {
        let state = FocusFilterState(profileID: profile?.id, projectID: project?.id)
        await MainActor.run {
            FocusFilterState.store(state)
            NotificationCenter.default.post(name: FocusFilterState.didChangeNotification, object: nil)
        }
        return .result()
    }
}
