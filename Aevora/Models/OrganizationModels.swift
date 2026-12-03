import Foundation
import SwiftData

// The legacy entity is unchanged. V2 adds optional organization in separate entities.
enum PomodoroSchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [PomodoroSession.self] }
}

enum PomodoroSchemaV2: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(2, 0, 0) }
    static var models: [any PersistentModel.Type] {
        [PomodoroSession.self, FocusTask.self, FocusProject.self, SessionOrganization.self]
    }
}

enum PomodoroMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [PomodoroSchemaV1.self, PomodoroSchemaV2.self, PomodoroSchemaV3.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: PomodoroSchemaV1.self, toVersion: PomodoroSchemaV2.self),
         .lightweight(fromVersion: PomodoroSchemaV2.self, toVersion: PomodoroSchemaV3.self)]
    }
}

@Model final class FocusProject {
    var id: UUID
    var name: String

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }
}

@Model final class FocusTask {
    var id: UUID
    var title: String
    var projectID: UUID?
    var estimatedSessions: Int
    var position: Int
    var completedAt: Date?

    init(id: UUID = UUID(), title: String, projectID: UUID? = nil,
         estimatedSessions: Int = 1, position: Int = 0, completedAt: Date? = nil) {
        self.id = id
        self.title = title
        self.projectID = projectID
        self.estimatedSessions = estimatedSessions
        self.position = position
        self.completedAt = completedAt
    }
}

/// Captured at the start. Renaming tasks/projects never rewrites past titles.
@Model final class SessionOrganization {
    var sessionID: UUID
    var taskID: UUID?
    var projectID: UUID?
    var projectName: String
    var deletedAt: Date?

    init(sessionID: UUID, taskID: UUID? = nil, projectID: UUID? = nil,
         projectName: String = "", deletedAt: Date? = nil) {
        self.sessionID = sessionID
        self.taskID = taskID
        self.projectID = projectID
        self.projectName = projectName
        self.deletedAt = deletedAt
    }
}

nonisolated enum FocusAttributionTarget: Codable, Equatable, Sendable {
    case none
    case task(UUID)
    case project(UUID)
}

nonisolated enum FocusStartPreparationError: Error, Equatable, LocalizedError, Sendable {
    case taskMissing
    case projectMissing
    case titleTooLong(actualBytes: Int, maxBytes: Int)

    var errorDescription: String? {
        switch self {
        case .taskMissing:
            String(localized: "Cette tâche n’existe plus ou est terminée. Choisis une autre tâche.")
        case .projectMissing:
            String(localized: "Ce projet a été supprimé. Choisis un autre projet.")
        case .titleTooLong(let actualBytes, let maxBytes):
            TitleValidation.Issue.tooLongUTF8(actualBytes: actualBytes, maxBytes: maxBytes).localizedDescription
        }
    }
}

nonisolated struct SessionOrganizationSnapshot: Codable, Equatable, Sendable {
    let sessionID: UUID
    let taskID: UUID?
    let projectID: UUID?
    let projectName: String
}

nonisolated struct PreparedFocusStart: Equatable, Sendable {
    let sessionID: UUID
    let taskTitle: String
    let attribution: FocusAttributionTarget
    let organization: SessionOrganizationSnapshot?
}

@MainActor enum OrganizationStore {
    private static func validatedOptionalTitle(_ rawValue: String) throws -> String? {
        switch TitleValidation.validateOptional(rawValue) {
        case .success(let normalized):
            return normalized
        case .failure(.tooLongUTF8(let actualBytes, let maxBytes)):
            throw FocusStartPreparationError.titleTooLong(actualBytes: actualBytes, maxBytes: maxBytes)
        case .failure(let issue):
            throw issue
        }
    }

    static func prepareFocusStart(
        target: FocusAttributionTarget,
        fallbackTitle: String,
        sessionID: UUID = UUID(),
        in context: ModelContext
    ) throws -> PreparedFocusStart {
        let defaultTitle = String(localized: "Session de concentration")
        switch target {
        case .none:
            let normalizedFallback = try validatedOptionalTitle(fallbackTitle)
            return PreparedFocusStart(
                sessionID: sessionID,
                taskTitle: normalizedFallback ?? defaultTitle,
                attribution: .none,
                organization: nil
            )
        case .task(let taskID):
            var descriptor = FetchDescriptor<FocusTask>(predicate: #Predicate { $0.id == taskID })
            descriptor.fetchLimit = 1
            guard let task = try context.fetch(descriptor).first, task.completedAt == nil else {
                throw FocusStartPreparationError.taskMissing
            }
            let normalizedTaskTitle = try validatedOptionalTitle(task.title)
            let project: FocusProject?
            if let projectID = task.projectID {
                var projectDescriptor = FetchDescriptor<FocusProject>(predicate: #Predicate { $0.id == projectID })
                projectDescriptor.fetchLimit = 1
                project = try context.fetch(projectDescriptor).first
            } else {
                project = nil
            }
            let normalizedProjectName = try validatedOptionalTitle(project?.name ?? "")
            return PreparedFocusStart(
                sessionID: sessionID,
                taskTitle: normalizedTaskTitle ?? defaultTitle,
                attribution: .task(task.id),
                organization: SessionOrganizationSnapshot(
                    sessionID: sessionID,
                    taskID: task.id,
                    projectID: project?.id,
                    projectName: normalizedProjectName ?? ""
                )
            )
        case .project(let projectID):
            var projectDescriptor = FetchDescriptor<FocusProject>(predicate: #Predicate { $0.id == projectID })
            projectDescriptor.fetchLimit = 1
            guard let project = try context.fetch(projectDescriptor).first else {
                throw FocusStartPreparationError.projectMissing
            }
            let normalizedProjectName = try validatedOptionalTitle(project.name)
            let normalizedFallback = try validatedOptionalTitle(fallbackTitle)
            let resolvedTitle = normalizedFallback ?? normalizedProjectName ?? defaultTitle
            return PreparedFocusStart(
                sessionID: sessionID,
                taskTitle: resolvedTitle,
                attribution: .project(project.id),
                organization: SessionOrganizationSnapshot(
                    sessionID: sessionID,
                    taskID: nil,
                    projectID: project.id,
                    projectName: normalizedProjectName ?? ""
                )
            )
        }
    }

    static func capture(
        _ snapshot: SessionOrganizationSnapshot,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        let sessionID = snapshot.sessionID
        var descriptor = FetchDescriptor<SessionOrganization>(
            predicate: #Predicate { $0.sessionID == sessionID }
        )
        descriptor.fetchLimit = 1
        guard try context.fetch(descriptor).isEmpty else { return }
        let entry = SessionOrganization(
            sessionID: snapshot.sessionID,
            taskID: snapshot.taskID,
            projectID: snapshot.projectID,
            projectName: snapshot.projectName
        )
        context.insert(entry)
        do {
            try save(context)
        } catch {
            context.delete(entry)
            throw error
        }
    }

    static func capture(
        sessionID: UUID,
        task: FocusTask,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        let project: FocusProject?
        if let projectID = task.projectID {
            var projectDescriptor = FetchDescriptor<FocusProject>(predicate: #Predicate { $0.id == projectID })
            projectDescriptor.fetchLimit = 1
            project = try context.fetch(projectDescriptor).first
        } else {
            project = nil
        }
        try capture(
            SessionOrganizationSnapshot(
                sessionID: sessionID,
                taskID: task.id,
                projectID: project?.id,
                projectName: project?.name ?? ""
            ),
            in: context,
            save: save
        )
    }

    @discardableResult
    static func prepareAndCaptureFocusStart(
        target: FocusAttributionTarget,
        fallbackTitle: String,
        sessionID: UUID = UUID(),
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> PreparedFocusStart {
        let prepared = try prepareFocusStart(
            target: target,
            fallbackTitle: fallbackTitle,
            sessionID: sessionID,
            in: context
        )
        if let organization = prepared.organization {
            try capture(organization, in: context, save: save)
        }
        return prepared
    }

    /// Removes unreferenced pre-start attribution rows left behind if the process died before timer activation.
    static func pruneUnactivatedPreparations(
        protectedSessionIDs: Set<UUID>,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        guard !entries.isEmpty else { return }
        let sessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        let savedIDs = Set(sessions.compactMap(\.sessionID))
        var deletedEntries: [SessionOrganization] = []
        for entry in entries where entry.deletedAt == nil
            && !savedIDs.contains(entry.sessionID)
            && !protectedSessionIDs.contains(entry.sessionID) {
            context.delete(entry)
            deletedEntries.append(entry)
        }
        guard !deletedEntries.isEmpty else { return }
        do {
            try save(context)
        } catch {
            for entry in deletedEntries { context.insert(entry) }
            throw error
        }
    }

    static func metadata(for session: PomodoroSession, in context: ModelContext) throws -> SessionOrganization {
        // Legacy sessions acquire an identity only when edited, deleted or backed up.
        if session.sessionID == nil { session.sessionID = UUID() }
        guard let id = session.sessionID else { throw LocalBackup.BackupError.invalid(String(localized: "titre ou identité manquante.")) }
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        if let entry = entries.first(where: { $0.sessionID == id }) { return entry }
        let entry = SessionOrganization(sessionID: id)
        context.insert(entry)
        return entry
    }

    static func setDeleted(_ deleted: Bool, session: PomodoroSession, in context: ModelContext,
                           now: Date = .now, save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        let oldID = session.sessionID
        let hadEntry = try context.fetch(FetchDescriptor<SessionOrganization>()).contains { $0.sessionID == oldID }
        let entry = try metadata(for: session, in: context)
        let previous = entry.deletedAt
        entry.deletedAt = deleted ? now : nil
        do { try save(context) } catch {
            entry.deletedAt = previous
            if !hadEntry { context.delete(entry) }
            session.sessionID = oldID
            throw error
        }
    }

    @discardableResult
    static func saveTask(
        _ task: FocusTask? = nil,
        title: String,
        projectID: UUID?,
        estimatedSessions: Int,
        position: Int,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> FocusTask {
        let validatedTitle = try TitleValidation.validateRequired(title).get()
        let clampedEstimate = min(max(estimatedSessions, 0), 999)
        let item = task ?? FocusTask(title: validatedTitle, projectID: projectID,
                                     estimatedSessions: clampedEstimate, position: position)
        let previous = (item.title, item.projectID, item.estimatedSessions)
        item.title = validatedTitle
        item.projectID = projectID
        item.estimatedSessions = clampedEstimate
        if task == nil { context.insert(item) }
        do {
            try save(context)
            return item
        } catch {
            if task == nil {
                context.delete(item)
            } else {
                item.title = previous.0
                item.projectID = previous.1
                item.estimatedSessions = previous.2
            }
            throw error
        }
    }

    @discardableResult
    static func saveProject(
        _ project: FocusProject? = nil,
        name: String,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> FocusProject {
        let validatedName = try TitleValidation.validateRequired(name).get()
        let item = project ?? FocusProject(name: validatedName)
        let previous = item.name
        item.name = validatedName
        if project == nil { context.insert(item) }
        do {
            try save(context)
            return item
        } catch {
            if project == nil {
                context.delete(item)
            } else {
                item.name = previous
            }
            throw error
        }
    }

    static func correctHistory(_ title: String, projectChoice: String, session: PomodoroSession,
                               in context: ModelContext,
                               save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        if projectChoice == "keep" { try correctTitle(title, session: session, in: context, save: save); return }
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let project = projects.first { $0.id.uuidString == projectChoice }
        if let projectName = project?.name {
            _ = try TitleValidation.validateOptional(projectName).get()
        }
        let oldID = session.sessionID
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        let existing = entries.first { $0.sessionID == session.sessionID }
        let entry = try metadata(for: session, in: context)
        let oldProject = (entry.projectID, entry.projectName)
        entry.projectID = project?.id
        entry.projectName = project?.name ?? ""
        do { try correctTitle(title, session: session, in: context, save: save) } catch {
            entry.projectID = oldProject.0; entry.projectName = oldProject.1
            if existing == nil { context.delete(entry) }
            session.sessionID = oldID
            throw error
        }
    }

    static func correctTitle(_ title: String, session: PomodoroSession, in context: ModelContext,
                             save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        let validatedTitle: String
        switch TitleValidation.validateRequired(title) {
        case .success(let normalized):
            validatedTitle = normalized
        case .failure(.empty):
            throw LocalBackup.BackupError.invalid(String(localized: "titre ou identité manquante."))
        case .failure(let issue):
            throw issue
        }
        let old = session.title
        session.title = validatedTitle
        do { try save(context) } catch { session.title = old; throw error }
    }
}
