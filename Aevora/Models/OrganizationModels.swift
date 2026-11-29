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
    static var schemas: [any VersionedSchema.Type] { [PomodoroSchemaV1.self, PomodoroSchemaV2.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: PomodoroSchemaV1.self, toVersion: PomodoroSchemaV2.self)]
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

@MainActor enum OrganizationStore {
    static func capture(sessionID: UUID, task: FocusTask, in context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<SessionOrganization>())
        guard !existing.contains(where: { $0.sessionID == sessionID }) else { return }
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let entry = SessionOrganization(sessionID: sessionID, taskID: task.id, projectID: task.projectID,
                                        projectName: projects.first { $0.id == task.projectID }?.name ?? "")
        context.insert(entry)
        do { try context.save() } catch { context.delete(entry); throw error }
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

    static func correctHistory(_ title: String, projectChoice: String, session: PomodoroSession,
                               in context: ModelContext,
                               save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        if projectChoice == "keep" { try correctTitle(title, session: session, in: context, save: save); return }
        let oldID = session.sessionID
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        let existing = entries.first { $0.sessionID == session.sessionID }
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let entry = try metadata(for: session, in: context)
        let oldProject = (entry.projectID, entry.projectName)
        let project = projects.first { $0.id.uuidString == projectChoice }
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
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { throw LocalBackup.BackupError.invalid(String(localized: "titre ou identité manquante.")) }
        let old = session.title
        session.title = title
        do { try save(context) } catch { session.title = old; throw error }
    }
}
