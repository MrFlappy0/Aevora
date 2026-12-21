import Foundation
import SwiftData

nonisolated extension UUID {
    /// Zero-allocation big-endian byte ordering matching uppercase `uuidString` lexicographical order.
    static func isOrderedBefore(_ lhs: UUID, _ rhs: UUID) -> Bool {
        let a = lhs.uuid
        let b = rhs.uuid
        let aHigh = (UInt64(a.0) << 56) | (UInt64(a.1) << 48) | (UInt64(a.2) << 40) | (UInt64(a.3) << 32)
            | (UInt64(a.4) << 24) | (UInt64(a.5) << 16) | (UInt64(a.6) << 8) | UInt64(a.7)
        let bHigh = (UInt64(b.0) << 56) | (UInt64(b.1) << 48) | (UInt64(b.2) << 40) | (UInt64(b.3) << 32)
            | (UInt64(b.4) << 24) | (UInt64(b.5) << 16) | (UInt64(b.6) << 8) | UInt64(b.7)
        if aHigh != bHigh { return aHigh < bHigh }
        let aLow = (UInt64(a.8) << 56) | (UInt64(a.9) << 48) | (UInt64(a.10) << 40) | (UInt64(a.11) << 32)
            | (UInt64(a.12) << 24) | (UInt64(a.13) << 16) | (UInt64(a.14) << 8) | UInt64(a.15)
        let bLow = (UInt64(b.8) << 56) | (UInt64(b.9) << 48) | (UInt64(b.10) << 40) | (UInt64(b.11) << 32)
            | (UInt64(b.12) << 24) | (UInt64(b.13) << 16) | (UInt64(b.14) << 8) | UInt64(b.15)
        return aLow < bLow
    }
}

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
    var workspace: WorkspaceArchive?

    init(sessions: [Session], tasks: [TaskRecord], projects: [Project], organization: [Organization],
         preferences: Preferences, workspace: WorkspaceArchive? = nil) {
        self.formatVersion = workspace == nil ? 1 : 2
        self.sessions = sessions; self.tasks = tasks; self.projects = projects
        self.organization = organization; self.preferences = preferences; self.workspace = workspace
    }

    enum BackupError: LocalizedError {
        case invalid(String)
        var errorDescription: String? {
            switch self { case .invalid(let reason): String(localized: "Sauvegarde refusée : \(reason)") }
        }
    }

    func validate() throws {
        func require(_ condition: Bool, _ reason: @autoclosure () -> String) throws {
            if !condition { throw BackupError.invalid(reason()) }
        }
        try require((formatVersion == 1 || formatVersion == 2) && (formatVersion != 1 || workspace == nil), String(localized: "version non prise en charge."))
        try require(sessions.count <= 100_000 && tasks.count <= 10_000 && projects.count <= 1_000 && organization.count <= 110_000,
                    String(localized: "trop d’éléments."))
        let duplicateMessage = String(localized: "identités en double.")
        var sessionIDs = Set<UUID>()
        sessionIDs.reserveCapacity(sessions.count)
        for session in sessions {
            guard sessionIDs.insert(session.id).inserted else { throw BackupError.invalid(duplicateMessage) }
        }
        var taskIDs = Set<UUID>()
        taskIDs.reserveCapacity(tasks.count)
        for task in tasks {
            guard taskIDs.insert(task.id).inserted else { throw BackupError.invalid(duplicateMessage) }
        }
        var projectIDs = Set<UUID>()
        projectIDs.reserveCapacity(projects.count)
        for project in projects {
            guard projectIDs.insert(project.id).inserted else { throw BackupError.invalid(duplicateMessage) }
        }
        var entryIDs = Set<UUID>()
        entryIDs.reserveCapacity(organization.count)
        for entry in organization {
            guard entryIDs.insert(entry.sessionID).inserted else { throw BackupError.invalid(duplicateMessage) }
        }
        func validTitle(_ value: String) -> Bool {
            TitleValidation.isValidArchiveRequired(value)
        }
        try require(sessions.allSatisfy { validTitle($0.title) && (1...100_000).contains($0.minutes)
            && $0.startedAt.timeIntervalSince1970.isFinite }, String(localized: "session invalide."))
        try require(projects.allSatisfy { validTitle($0.name) }, String(localized: "projet invalide."))
        try require(tasks.allSatisfy { validTitle($0.title) && (0...999).contains($0.estimatedSessions)
            && (0...100_000).contains($0.position) && ($0.projectID.map { projectIDs.contains($0) } ?? true) },
                    String(localized: "tâche ou projet associé invalide."))
        try require(organization.allSatisfy {
            ($0.taskID.map { taskIDs.contains($0) } ?? true)
                && ($0.projectID.map { projectIDs.contains($0) } ?? true)
                && TitleValidation.isValidArchiveOptional($0.projectName)
        }, String(localized: "attribution invalide."))
        try workspace?.validate(sessionIDs: sessionIDs)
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

    /// Compact JSON for the CloudKit asset. The Codable keys and value formats are
    /// unchanged; existing clients can decode it while the user export stays readable.
    func encodedCloudArchive() throws -> Data {
        try validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(self)
        guard data.count <= 20_000_000 else { throw BackupError.invalid(String(localized: "fichier supérieur à 20 Mo.")) }
        return data
    }
}

@MainActor enum BackupStore {
    enum ConflictPolicy: String, CaseIterable, Identifiable, Sendable {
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

    struct Conflict: Identifiable, Sendable {
        let id: String
        let title: String
    }

    struct Preview: Sendable {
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
        var sessionSnapshots = [LocalBackup.Session]()
        sessionSnapshots.reserveCapacity(sessions.count)
        for session in sessions {
            if let id = session.sessionID {
                sessionSnapshots.append(.init(id: id, title: session.title, startedAt: session.startedAt, minutes: session.durationMinutes))
            }
        }
        sessionSnapshots.sort { UUID.isOrderedBefore($0.id, $1.id) }

        var taskSnapshots = [LocalBackup.TaskRecord]()
        taskSnapshots.reserveCapacity(tasks.count)
        for task in tasks {
            taskSnapshots.append(.init(id: task.id, title: task.title, projectID: task.projectID,
                                       estimatedSessions: task.estimatedSessions, position: task.position, completedAt: task.completedAt))
        }
        taskSnapshots.sort { UUID.isOrderedBefore($0.id, $1.id) }

        var projectSnapshots = [LocalBackup.Project]()
        projectSnapshots.reserveCapacity(projects.count)
        for project in projects {
            projectSnapshots.append(.init(id: project.id, name: project.name))
        }
        projectSnapshots.sort { UUID.isOrderedBefore($0.id, $1.id) }

        var orgSnapshots = [LocalBackup.Organization]()
        orgSnapshots.reserveCapacity(entries.count)
        for entry in entries {
            orgSnapshots.append(.init(sessionID: entry.sessionID, taskID: entry.taskID, projectID: entry.projectID,
                                      projectName: entry.projectName, deletedAt: entry.deletedAt))
        }
        orgSnapshots.sort { UUID.isOrderedBefore($0.sessionID, $1.sessionID) }

        return LocalBackup(
            sessions: sessionSnapshots,
            tasks: taskSnapshots,
            projects: projectSnapshots,
            organization: orgSnapshots,
            preferences: .init(focusMinutes: defaults.object(forKey: "focusMinutes") as? Int ?? 25,
                               breakMinutes: defaults.object(forKey: "breakMinutes") as? Int ?? 5,
                               appearanceMode: defaults.integer(forKey: "appearanceMode"),
                               dailyGoalMinutes: defaults.integer(forKey: "dailyFocusGoalMinutes"),
                               autoStartBreak: defaults.bool(forKey: "autoStartBreak"),
                               autoStartFocus: defaults.bool(forKey: "autoStartFocus"),
                               immersionAutomatically: defaults.bool(forKey: "immersionAutomatically")),
            workspace: try WorkspaceStore.snapshot(in: context, sessionIDs: Set(sessionSnapshots.map(\.id)), defaults: defaults))
    }

    nonisolated static func preview(imported: LocalBackup, local: LocalBackup) -> Preview {
        var additions = 0
        var duplicates = 0
        var conflicts: [Conflict] = []
        func compare<T: Equatable>(
            _ incoming: [T],
            _ existing: [T],
            id: (T) -> UUID,
            conflictTitle: (T) -> String
        ) {
            var lookup = [UUID: T](minimumCapacity: existing.count)
            for item in existing {
                let key = id(item)
                if lookup[key] == nil { lookup[key] = item }
            }
            for record in incoming {
                let key = id(record)
                if let previous = lookup[key] {
                    if previous == record {
                        duplicates += 1
                    } else {
                        let title = conflictTitle(record)
                        conflicts.append(Conflict(id: title + key.uuidString, title: title))
                    }
                } else {
                    additions += 1
                }
            }
        }
        compare(imported.sessions, local.sessions, id: { $0.id }) {
            String(localized: "Session : \($0.title)")
        }
        compare(imported.tasks, local.tasks, id: { $0.id }) {
            String(localized: "Tâche : \($0.title)")
        }
        compare(imported.projects, local.projects, id: { $0.id }) {
            String(localized: "Projet : \($0.name)")
        }
        var cachedSessionTitles: [UUID: String]?
        compare(imported.organization, local.organization, id: { $0.sessionID }) { entry in
            if cachedSessionTitles == nil {
                var titles = [UUID: String](minimumCapacity: local.sessions.count + imported.sessions.count)
                for item in local.sessions { titles[item.id] = item.title }
                for item in imported.sessions { titles[item.id] = item.title }
                cachedSessionTitles = titles
            }
            let sessionTitle = cachedSessionTitles?[entry.sessionID] ?? String(localized: "Session en préparation")
            return String(localized: "Attribution ou corbeille : \(sessionTitle)")
        }
        compare(imported.workspace?.categories ?? [], local.workspace?.categories ?? [], id: { $0.id }) { $0.name }
        compare(imported.workspace?.activities ?? [], local.workspace?.activities ?? [], id: { $0.id }) { $0.name }
        compare(imported.workspace?.details ?? [], local.workspace?.details ?? [], id: { $0.id }) { _ in String(localized: "Notes et contexte") }
        return Preview(additions: additions, duplicates: duplicates, conflicts: conflicts)
    }

    nonisolated static func merged(imported: LocalBackup, local: LocalBackup, policy: ConflictPolicy,
                                   includePreferences: Bool) throws -> LocalBackup {
        try imported.validate()
        func merge<T>(_ existing: [T], _ incoming: [T], id: (T) -> UUID) -> [T] {
            var values = [UUID: T](minimumCapacity: existing.count + incoming.count)
            for item in existing {
                let key = id(item)
                if values[key] == nil { values[key] = item }
            }
            for item in incoming {
                let key = id(item)
                if values[key] == nil || policy == .useImported { values[key] = item }
            }
            let sortedKeys = values.keys.sorted(by: UUID.isOrderedBefore)
            var result = [T]()
            result.reserveCapacity(sortedKeys.count)
            for key in sortedKeys {
                if let value = values[key] { result.append(value) }
            }
            return result
        }
        let workspace: WorkspaceArchive? = local.workspace == nil && imported.workspace == nil ? nil : WorkspaceArchive(
            categories: merge(local.workspace?.categories ?? [], imported.workspace?.categories ?? [], id: { $0.id }),
            activities: merge(local.workspace?.activities ?? [], imported.workspace?.activities ?? [], id: { $0.id }),
            details: merge(local.workspace?.details ?? [], imported.workspace?.details ?? [], id: { $0.id }),
            portablePreferences: includePreferences
                ? (local.workspace?.portablePreferences ?? [:]).merging(imported.workspace?.portablePreferences ?? [:]) { policy == .useImported ? $1 : $0 }
                : local.workspace?.portablePreferences)
        return LocalBackup(sessions: merge(local.sessions, imported.sessions, id: { $0.id }),
                           tasks: merge(local.tasks, imported.tasks, id: { $0.id }),
                           projects: merge(local.projects, imported.projects, id: { $0.id }),
                           organization: merge(local.organization, imported.organization, id: { $0.sessionID }),
                           preferences: includePreferences ? imported.preferences : local.preferences, workspace: workspace)
    }

    /// Used for a merge and its explicit undo, in an isolated context, with one disk commit.
    static func apply(_ backup: LocalBackup, container: ModelContainer, defaults: UserDefaults = .standard,
                      preferences: Bool, removeAbsent: Bool = false, portablePreferences: Bool = false,
                      protectedSessionIDs: Set<UUID> = []) throws {
        try backup.validate()
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let sessions = try context.fetch(FetchDescriptor<PomodoroSession>())
        let tasks = try context.fetch(FetchDescriptor<FocusTask>())
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())

        var sessionLookup = [UUID: PomodoroSession](minimumCapacity: sessions.count)
        for item in sessions {
            if let id = item.sessionID, sessionLookup[id] == nil { sessionLookup[id] = item }
        }
        var taskLookup = [UUID: FocusTask](minimumCapacity: tasks.count)
        for item in tasks where taskLookup[item.id] == nil { taskLookup[item.id] = item }
        var projectLookup = [UUID: FocusProject](minimumCapacity: projects.count)
        for item in projects where projectLookup[item.id] == nil { projectLookup[item.id] = item }
        var entryLookup = [UUID: SessionOrganization](minimumCapacity: entries.count)
        for item in entries where entryLookup[item.sessionID] == nil { entryLookup[item.sessionID] = item }

        for item in backup.sessions where !protectedSessionIDs.contains(item.id) {
            if let model = sessionLookup[item.id] {
                if model.title != item.title { model.title = item.title }
                if model.startedAt != item.startedAt { model.startedAt = item.startedAt }
                if model.durationMinutes != item.minutes { model.durationMinutes = item.minutes }
            } else {
                context.insert(PomodoroSession(title: item.title, startedAt: item.startedAt, durationMinutes: item.minutes, sessionID: item.id))
            }
        }
        for item in backup.projects {
            if let model = projectLookup[item.id] {
                if model.name != item.name { model.name = item.name }
            } else {
                context.insert(FocusProject(id: item.id, name: item.name))
            }
        }
        for item in backup.tasks {
            if let model = taskLookup[item.id] {
                if model.title != item.title { model.title = item.title }
                if model.projectID != item.projectID { model.projectID = item.projectID }
                if model.estimatedSessions != item.estimatedSessions { model.estimatedSessions = item.estimatedSessions }
                if model.position != item.position { model.position = item.position }
                if model.completedAt != item.completedAt { model.completedAt = item.completedAt }
            } else {
                context.insert(FocusTask(id: item.id, title: item.title, projectID: item.projectID,
                                         estimatedSessions: item.estimatedSessions, position: item.position, completedAt: item.completedAt))
            }
        }
        for item in backup.organization where !protectedSessionIDs.contains(item.sessionID) {
            if let model = entryLookup[item.sessionID] {
                if model.taskID != item.taskID { model.taskID = item.taskID }
                if model.projectID != item.projectID { model.projectID = item.projectID }
                if model.projectName != item.projectName { model.projectName = item.projectName }
                if model.deletedAt != item.deletedAt { model.deletedAt = item.deletedAt }
            } else {
                context.insert(SessionOrganization(sessionID: item.sessionID, taskID: item.taskID, projectID: item.projectID,
                                                   projectName: item.projectName, deletedAt: item.deletedAt))
            }
        }
        if removeAbsent {
            var sessionIDs = Set<UUID>()
            sessionIDs.reserveCapacity(backup.sessions.count)
            for item in backup.sessions { sessionIDs.insert(item.id) }
            var taskIDs = Set<UUID>()
            taskIDs.reserveCapacity(backup.tasks.count)
            for item in backup.tasks { taskIDs.insert(item.id) }
            var projectIDs = Set<UUID>()
            projectIDs.reserveCapacity(backup.projects.count)
            for item in backup.projects { projectIDs.insert(item.id) }
            var entryIDs = Set<UUID>()
            entryIDs.reserveCapacity(backup.organization.count)
            for item in backup.organization { entryIDs.insert(item.sessionID) }

            for item in sessions where item.sessionID.map({ !sessionIDs.contains($0) && !protectedSessionIDs.contains($0) }) == true { context.delete(item) }
            for item in tasks where !taskIDs.contains(item.id) { context.delete(item) }
            for item in projects where !projectIDs.contains(item.id) { context.delete(item) }
            for item in entries where !entryIDs.contains(item.sessionID) && !protectedSessionIDs.contains(item.sessionID) { context.delete(item) }
        }
        if var workspace = backup.workspace {
            workspace.details.removeAll { protectedSessionIDs.contains($0.id) }
            if !removeAbsent && !preferences {
                let existingDetailIDs = Set(try context.fetch(FetchDescriptor<SessionDetail>()).map(\.id))
                for index in workspace.details.indices {
                    guard existingDetailIDs.contains(workspace.details[index].id) else { continue }
                    let existing = try WorkspaceStore.detail(workspace.details[index].id, in: context)
                    workspace.details[index].calendarState = existing.calendarState
                    workspace.details[index].calendarReference = existing.calendarReference
                }
            }
            try WorkspaceStore.stage(workspace, in: context, removeAbsent: removeAbsent)
        }
        try context.save()
        if preferences || portablePreferences {
            try PortablePreferences.apply(backup.workspace?.portablePreferences ?? [:], to: defaults)
        }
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

    /// Applies a merge and returns the persisted state used to guard its explicit undo.
    static func applyAndSnapshot(_ backup: LocalBackup, container: ModelContainer,
                                 defaults: UserDefaults = .standard, preferences: Bool,
                                 removeAbsent: Bool = false, portablePreferences: Bool = false,
                                 protectedSessionIDs: Set<UUID> = []) throws -> LocalBackup {
        try apply(backup, container: container, defaults: defaults, preferences: preferences,
                  removeAbsent: removeAbsent, portablePreferences: portablePreferences,
                  protectedSessionIDs: protectedSessionIDs)
        return try snapshot(in: ModelContext(container), defaults: defaults)
    }
}
