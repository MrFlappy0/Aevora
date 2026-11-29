import Foundation
import SwiftData

nonisolated struct LocalBackup: Codable, Equatable, Sendable {
    struct Session: Codable, Equatable, Identifiable, Sendable {
        let id: UUID
        var title: String
        var startedAt: Date
        var minutes: Int
    }
    struct TaskRecord: Codable, Equatable, Identifiable, Sendable {
        let id: UUID
        var title: String
        var projectID: UUID?
        var estimatedSessions: Int
        var position: Int
        var completedAt: Date?
    }
    struct Project: Codable, Equatable, Identifiable, Sendable {
        let id: UUID
        var name: String
    }
    struct Organization: Codable, Equatable, Sendable {
        let sessionID: UUID
        var taskID: UUID?
        var projectID: UUID?
        var projectName: String
        var deletedAt: Date?
    }
    struct Preferences: Codable, Equatable, Sendable {
        var focusMinutes: Int
        var breakMinutes: Int
        var appearanceMode: Int
        var dailyGoalMinutes: Int
        var autoStartBreak: Bool
        var autoStartFocus: Bool
        var immersionAutomatically: Bool
    }

    var formatVersion = 1
    var sessions: [Session]
    var tasks: [TaskRecord]
    var projects: [Project]
    var organization: [Organization]
    var preferences: Preferences

    enum BackupError: LocalizedError {
        case invalid(String)
        var errorDescription: String? {
            switch self { case .invalid(let reason): String(localized: "Sauvegarde refusée : \(reason)") }
        }
    }

    func validate() throws {
        func require(_ condition: Bool, _ reason: String) throws {
            if !condition { throw BackupError.invalid(reason) }
        }
        try require(formatVersion == 1, String(localized: "version non prise en charge."))
        try require(sessions.count <= 100_000 && tasks.count <= 10_000 && projects.count <= 1_000 && organization.count <= 110_000,
                    String(localized: "trop d’éléments."))
        try require(Set(sessions.map(\.id)).count == sessions.count && Set(tasks.map(\.id)).count == tasks.count
                    && Set(projects.map(\.id)).count == projects.count
                    && Set(organization.map(\.sessionID)).count == organization.count, String(localized: "identités en double."))
        func validTitle(_ value: String) -> Bool {
            !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && value.utf8.count <= 32_768
        }
        let projectIDs = Set(projects.map(\.id))
        let taskIDs = Set(tasks.map(\.id))
        try require(sessions.allSatisfy { validTitle($0.title) && (1...100_000).contains($0.minutes)
            && $0.startedAt.timeIntervalSince1970.isFinite }, String(localized: "session invalide."))
        try require(projects.allSatisfy { validTitle($0.name) }, String(localized: "projet invalide."))
        try require(tasks.allSatisfy { validTitle($0.title) && (1...999).contains($0.estimatedSessions)
            && (0...100_000).contains($0.position) && ($0.projectID.map { projectIDs.contains($0) } ?? true) },
                    String(localized: "tâche ou projet associé invalide."))
        try require(organization.allSatisfy {
            ($0.taskID.map { taskIDs.contains($0) } ?? true)
                && ($0.projectID.map { projectIDs.contains($0) } ?? true)
                && $0.projectName.utf8.count <= 32_768
        }, String(localized: "attribution invalide."))
        try require((1...180).contains(preferences.focusMinutes) && (1...30).contains(preferences.breakMinutes)
                    && (0...2).contains(preferences.appearanceMode) && (0...720).contains(preferences.dailyGoalMinutes),
                    String(localized: "préférences invalides."))
    }

    static func decode(_ data: Data) throws -> Self {
        guard data.count <= 20_000_000 else { throw BackupError.invalid(String(localized: "fichier supérieur à 20 Mo.")) }
        let value = try JSONDecoder().decode(Self.self, from: data)
        try value.validate()
        return value
    }

    func encoded() throws -> Data {
        try validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(self)
        guard data.count <= 20_000_000 else { throw BackupError.invalid(String(localized: "fichier supérieur à 20 Mo.")) }
        return data
    }
}

@MainActor enum BackupStore {
    enum ConflictPolicy: String, CaseIterable, Identifiable {
        case keepLocal = "Conserver la version locale"
        case useImported = "Utiliser la version importée"
        var id: Self { self }
        var title: String {
            switch self {
            case .keepLocal: String(localized: "Conserver la version locale")
            case .useImported: String(localized: "Utiliser la version importée")
            }
        }
    }

    struct Conflict: Identifiable {
        let id: String
        let title: String
    }

    struct Preview {
        let additions: Int
        let duplicates: Int
        let conflicts: [Conflict]
    }

    static func snapshot(in context: ModelContext, defaults: UserDefaults = .standard) throws -> LocalBackup {
        let sessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        // Assign stable IDs once, including to sessions from the first app release.
        let missing = sessions.filter { $0.sessionID == nil }
        for session in missing { session.sessionID = UUID() }
        do { if !missing.isEmpty { try context.save() } } catch {
            for session in missing { session.sessionID = nil }
            throw error
        }
        let tasks = try context.fetch(FetchDescriptor<FocusTask>())
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        return LocalBackup(
            sessions: sessions.compactMap { session in
                session.sessionID.map { .init(id: $0, title: session.title, startedAt: session.startedAt, minutes: session.durationMinutes) }
            }.sorted { $0.id.uuidString < $1.id.uuidString },
            tasks: tasks.map { .init(id: $0.id, title: $0.title, projectID: $0.projectID,
                                     estimatedSessions: $0.estimatedSessions, position: $0.position, completedAt: $0.completedAt) }
                .sorted { $0.id.uuidString < $1.id.uuidString },
            projects: projects.map { .init(id: $0.id, name: $0.name) }.sorted { $0.id.uuidString < $1.id.uuidString },
            organization: entries.map { .init(sessionID: $0.sessionID, taskID: $0.taskID, projectID: $0.projectID,
                                               projectName: $0.projectName, deletedAt: $0.deletedAt) }
                .sorted { $0.sessionID.uuidString < $1.sessionID.uuidString },
            preferences: .init(focusMinutes: defaults.object(forKey: "focusMinutes") as? Int ?? 25,
                               breakMinutes: defaults.object(forKey: "breakMinutes") as? Int ?? 5,
                               appearanceMode: defaults.integer(forKey: "appearanceMode"),
                               dailyGoalMinutes: defaults.integer(forKey: "dailyFocusGoalMinutes"),
                               autoStartBreak: defaults.bool(forKey: "autoStartBreak"),
                               autoStartFocus: defaults.bool(forKey: "autoStartFocus"),
                               immersionAutomatically: defaults.bool(forKey: "immersionAutomatically")))
    }

    static func preview(imported: LocalBackup, local: LocalBackup) -> Preview {
        var additions = 0
        var duplicates = 0
        var conflicts: [Conflict] = []
        func compare<T: Equatable>(_ incoming: [(UUID, String, T)], _ existing: [(UUID, T)]) {
            let lookup = Dictionary(existing, uniquingKeysWith: { first, _ in first })
            for (id, title, record) in incoming {
                if let previous = lookup[id] {
                    if previous == record { duplicates += 1 } else { conflicts.append(Conflict(id: title + id.uuidString, title: title)) }
                } else { additions += 1 }
            }
        }
        compare(imported.sessions.map { ($0.id, String(localized: "Session : \($0.title)"), $0) }, local.sessions.map { ($0.id, $0) })
        compare(imported.tasks.map { ($0.id, String(localized: "Tâche : \($0.title)"), $0) }, local.tasks.map { ($0.id, $0) })
        compare(imported.projects.map { ($0.id, String(localized: "Projet : \($0.name)"), $0) }, local.projects.map { ($0.id, $0) })
        let sessionTitles = Dictionary((local.sessions + imported.sessions).map { ($0.id, $0.title) }, uniquingKeysWith: { _, imported in imported })
        compare(imported.organization.map { ($0.sessionID, String(localized: "Attribution ou corbeille : \(sessionTitles[$0.sessionID] ?? String(localized: "Session en préparation"))"), $0) },
                local.organization.map { ($0.sessionID, $0) })
        return Preview(additions: additions, duplicates: duplicates, conflicts: conflicts)
    }

    static func merged(imported: LocalBackup, local: LocalBackup, policy: ConflictPolicy,
                       includePreferences: Bool) throws -> LocalBackup {
        try imported.validate()
        func merge<T>(_ existing: [T], _ incoming: [T], id: (T) -> UUID) -> [T] {
            var values = Dictionary(existing.map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
            for item in incoming where values[id(item)] == nil || policy == .useImported { values[id(item)] = item }
            return values.sorted { $0.key.uuidString < $1.key.uuidString }.map(\.value)
        }
        return LocalBackup(sessions: merge(local.sessions, imported.sessions, id: { $0.id }),
                           tasks: merge(local.tasks, imported.tasks, id: { $0.id }),
                           projects: merge(local.projects, imported.projects, id: { $0.id }),
                           organization: merge(local.organization, imported.organization, id: { $0.sessionID }),
                           preferences: includePreferences ? imported.preferences : local.preferences)
    }

    /// Used for a merge and its explicit undo, in an isolated context, with one disk commit.
    static func apply(_ backup: LocalBackup, container: ModelContainer, defaults: UserDefaults = .standard,
                      preferences: Bool, removeAbsent: Bool = false) throws {
        try backup.validate()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let sessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        let tasks = try context.fetch(FetchDescriptor<FocusTask>())
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        let sessionLookup = Dictionary(sessions.compactMap { item in item.sessionID.map { ($0, item) } }, uniquingKeysWith: { first, _ in first })
        let taskLookup = Dictionary(tasks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let projectLookup = Dictionary(projects.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let entryLookup = Dictionary(entries.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        for item in backup.sessions {
            let model = sessionLookup[item.id] ?? PomodoroSession(title: item.title, startedAt: item.startedAt, durationMinutes: item.minutes, sessionID: item.id)
            if sessionLookup[item.id] == nil { context.insert(model) }
            model.title = item.title; model.startedAt = item.startedAt; model.durationMinutes = item.minutes
        }
        for item in backup.projects {
            let model = projectLookup[item.id] ?? FocusProject(id: item.id, name: item.name)
            if projectLookup[item.id] == nil { context.insert(model) }
            model.name = item.name
        }
        for item in backup.tasks {
            let model = taskLookup[item.id] ?? FocusTask(id: item.id, title: item.title)
            if taskLookup[item.id] == nil { context.insert(model) }
            model.title = item.title; model.projectID = item.projectID
            model.estimatedSessions = item.estimatedSessions; model.position = item.position; model.completedAt = item.completedAt
        }
        for item in backup.organization {
            let model = entryLookup[item.sessionID] ?? SessionOrganization(sessionID: item.sessionID)
            if entryLookup[item.sessionID] == nil { context.insert(model) }
            model.taskID = item.taskID; model.projectID = item.projectID
            model.projectName = item.projectName; model.deletedAt = item.deletedAt
        }
        if removeAbsent {
            let sessionIDs = Set(backup.sessions.map(\.id))
            let taskIDs = Set(backup.tasks.map(\.id))
            let projectIDs = Set(backup.projects.map(\.id))
            let entryIDs = Set(backup.organization.map(\.sessionID))
            for item in sessions where item.sessionID.map({ !sessionIDs.contains($0) }) == true { context.delete(item) }
            for item in tasks where !taskIDs.contains(item.id) { context.delete(item) }
            for item in projects where !projectIDs.contains(item.id) { context.delete(item) }
            for item in entries where !entryIDs.contains(item.sessionID) { context.delete(item) }
        }
        try context.save()
        if preferences {
            let prefs = backup.preferences
            defaults.set(prefs.focusMinutes, forKey: "focusMinutes")
            defaults.set(prefs.breakMinutes, forKey: "breakMinutes")
            defaults.set(prefs.appearanceMode, forKey: "appearanceMode")
            defaults.set(prefs.dailyGoalMinutes, forKey: "dailyFocusGoalMinutes")
            defaults.set(prefs.autoStartBreak, forKey: "autoStartBreak")
            defaults.set(prefs.autoStartFocus, forKey: "autoStartFocus")
            defaults.set(prefs.immersionAutomatically, forKey: "immersionAutomatically")
        }
    }
}
