import Foundation
import SwiftData

/// V3 adds sidecars. None of the four historical entities changes its storage layout.
enum PomodoroSchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { .init(3, 0, 0) }
    static var models: [any PersistentModel.Type] {
        PomodoroSchemaV2.models + [FocusCategory.self, FocusActivity.self, SessionDetail.self]
    }
}

@Model final class FocusCategory {
    var id: UUID
    var name: String
    var position: Int
    var archivedAt: Date?
    init(id: UUID = UUID(), name: String, position: Int = 0, archivedAt: Date? = nil) {
        self.id = id; self.name = name; self.position = position; self.archivedAt = archivedAt
    }
}

@Model final class FocusActivity {
    var id: UUID
    var name: String
    var categoryID: UUID?
    var position: Int
    var archivedAt: Date?
    var favorite: Bool
    var aliases: [String]
    var lastUsedAt: Date?
    init(id: UUID = UUID(), name: String, categoryID: UUID? = nil, position: Int = 0,
         archivedAt: Date? = nil, favorite: Bool = false, aliases: [String] = [], lastUsedAt: Date? = nil) {
        self.id = id; self.name = name; self.categoryID = categoryID; self.position = position
        self.archivedAt = archivedAt; self.favorite = favorite; self.aliases = aliases; self.lastUsedAt = lastUsedAt
    }
}

/// A private, versioned sidecar, deliberately absent from TimerSurfaceSnapshot.
@Model final class SessionDetail {
    var id: UUID
    var payload: Data
    init(id: UUID, payload: Data) { self.id = id; self.payload = payload }
}

nonisolated struct WorkspaceArchive: Codable, Equatable, Sendable {
    struct Category: Codable, Equatable, Identifiable, Sendable {
        var id: UUID
        var name: String
        var position: Int = 0
        var archivedAt: Date?
    }
    struct Activity: Codable, Equatable, Identifiable, Sendable {
        var id: UUID
        var name: String
        var categoryID: UUID?
        var position: Int = 0
        var archivedAt: Date?
        var favorite = false
        var aliases: [String] = []
        var lastUsedAt: Date?
    }
    struct Detail: Codable, Equatable, Identifiable, Sendable {
        var id: UUID
        var notes = ""
        var categoryID: UUID?
        var categoryName = ""
        var activityID: UUID?
        var activityName = ""
        var profileID: String?
        var profileName: String?
        var originalStartedAt: Date?
        var originalMinutes: Int?
        var calendarState = "notAdded"
        var calendarReference: String?
        // Optional so that details written before the end-of-session review still decode.
        var interruptions: Int?
        var focusRating: Int?
        var finished: Bool?
        var resumeNote: String?
    }
    var version = 1
    var categories: [Category] = []
    var activities: [Activity] = []
    var details: [Detail] = []
    var portablePreferences: [String: Data]?

    func validate(sessionIDs: Set<UUID>) throws {
        func require(_ value: Bool) throws {
            if !value { throw LocalBackup.BackupError.invalid(String(localized: "Données d’organisation invalides.")) }
        }
        try require(version == 1 && categories.count <= 1_000 && activities.count <= 10_000 && details.count <= 110_000)
        try require(Set(categories.map(\.id)).count == categories.count
                    && Set(activities.map(\.id)).count == activities.count && Set(details.map(\.id)).count == details.count)
        try PortablePreferences.validate(portablePreferences ?? [:])
        let categoryIDs = Set(categories.map(\.id))
        let activityIDs = Set(activities.map(\.id))
        for category in categories {
            try require(TitleValidation.isValidArchiveRequired(category.name) && (0...100_000).contains(category.position))
        }
        for activity in activities {
            try require(TitleValidation.isValidArchiveRequired(activity.name)
                        && (activity.categoryID.map(categoryIDs.contains) ?? true)
                        && (0...100_000).contains(activity.position) && activity.aliases.count <= 100
                        && activity.aliases.allSatisfy { TitleValidation.isValidArchiveRequired($0) })
        }
        for detail in details {
            // Details for an active/prepared session are not part of an archive.
            try require(sessionIDs.contains(detail.id) && detail.notes.utf8.count <= 32_768
                        && (detail.categoryID.map(categoryIDs.contains) ?? true)
                        && (detail.activityID.map(activityIDs.contains) ?? true)
                        && TitleValidation.isValidArchiveOptional(detail.categoryName)
                        && TitleValidation.isValidArchiveOptional(detail.activityName)
                        // Accept both historical archive values and the states written by CalendarHistoryService.
                        && ["notAdded", "pending", "added", "failed", "unverifiable",
                            "confirmed", "uncertain", "missing"].contains(detail.calendarState)
                        && (detail.calendarReference?.utf8.count ?? 0) <= 4096
                        && (detail.originalStartedAt?.timeIntervalSince1970.isFinite ?? true)
                        && (detail.originalMinutes.map { (1...100_000).contains($0) } ?? true)
                        && (detail.interruptions.map { (0...999).contains($0) } ?? true)
                        && (detail.focusRating.map { (1...3).contains($0) } ?? true)
                        && (detail.resumeNote?.utf8.count ?? 0) <= 4_096)
        }
    }
}

@MainActor enum WorkspaceStore {
    static func supported(in context: ModelContext) -> Bool {
        context.container.schema.entities.contains { $0.name == "SessionDetail" }
    }

    static func detail(_ id: UUID, in context: ModelContext) throws -> WorkspaceArchive.Detail {
        guard supported(in: context) else { return .init(id: id) }
        let query = FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == id })
        guard let stored = try context.fetch(query).first else { return .init(id: id) }
        let value = try JSONDecoder().decode(WorkspaceArchive.Detail.self, from: stored.payload)
        guard value.id == id else { throw LocalBackup.BackupError.invalid(String(localized: "Identité invalide.")) }
        return value
    }

    /// Does not save: callers include this change in their existing transaction.
    static func stage(_ detail: WorkspaceArchive.Detail, in context: ModelContext) throws {
        guard supported(in: context), detail.notes.utf8.count <= 32_768 else {
            throw LocalBackup.BackupError.invalid(String(localized: "Note limitée à 32 768 octets UTF-8."))
        }
        let id = detail.id
        let query = FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == id })
        let payload = try JSONEncoder().encode(detail)
        if let stored = try context.fetch(query).first { stored.payload = payload }
        else { context.insert(SessionDetail(id: id, payload: payload)) }
    }

    static func snapshot(in context: ModelContext, sessionIDs: Set<UUID>, defaults: UserDefaults) throws -> WorkspaceArchive? {
        guard supported(in: context) else { return nil }
        let categories = try context.fetch(FetchDescriptor<FocusCategory>()).map {
            WorkspaceArchive.Category(id: $0.id, name: $0.name, position: $0.position, archivedAt: $0.archivedAt)
        }.sorted { UUID.isOrderedBefore($0.id, $1.id) }
        let activities = try context.fetch(FetchDescriptor<FocusActivity>()).map {
            WorkspaceArchive.Activity(id: $0.id, name: $0.name, categoryID: $0.categoryID, position: $0.position,
                                      archivedAt: $0.archivedAt, favorite: $0.favorite, aliases: $0.aliases, lastUsedAt: $0.lastUsedAt)
        }.sorted { UUID.isOrderedBefore($0.id, $1.id) }
        let details = try context.fetch(FetchDescriptor<SessionDetail>()).filter { sessionIDs.contains($0.id) }.map {
            try JSONDecoder().decode(WorkspaceArchive.Detail.self, from: $0.payload)
        }.sorted { UUID.isOrderedBefore($0.id, $1.id) }
        let archive = WorkspaceArchive(categories: categories, activities: activities, details: details,
                                       portablePreferences: try PortablePreferences.snapshot(defaults))
        try archive.validate(sessionIDs: sessionIDs)
        return archive
    }

    static func stage(_ archive: WorkspaceArchive, in context: ModelContext, removeAbsent: Bool) throws {
        guard supported(in: context) else {
            if !archive.categories.isEmpty || !archive.activities.isEmpty || !archive.details.isEmpty {
                throw LocalBackup.BackupError.invalid(String(localized: "Stockage à mettre à jour."))
            }
            return
        }
        let categories = try context.fetch(FetchDescriptor<FocusCategory>())
        let activities = try context.fetch(FetchDescriptor<FocusActivity>())
        let details = try context.fetch(FetchDescriptor<SessionDetail>())
        for value in archive.categories {
            let item = categories.first { $0.id == value.id } ?? FocusCategory(id: value.id, name: value.name)
            if item.modelContext == nil { context.insert(item) }
            item.name = value.name; item.position = value.position; item.archivedAt = value.archivedAt
        }
        for value in archive.activities {
            let item = activities.first { $0.id == value.id } ?? FocusActivity(id: value.id, name: value.name)
            if item.modelContext == nil { context.insert(item) }
            item.name = value.name; item.categoryID = value.categoryID; item.position = value.position
            item.archivedAt = value.archivedAt; item.favorite = value.favorite; item.aliases = value.aliases
            item.lastUsedAt = value.lastUsedAt
        }
        for value in archive.details { try stage(value, in: context) }
        if removeAbsent {
            let categoryIDs = Set(archive.categories.map(\.id))
            let activityIDs = Set(archive.activities.map(\.id))
            let detailIDs = Set(archive.details.map(\.id))
            for item in categories where !categoryIDs.contains(item.id) { context.delete(item) }
            for item in activities where !activityIDs.contains(item.id) { context.delete(item) }
            for item in details where !detailIDs.contains(item.id) { context.delete(item) }
        }
    }

    static func capturePreparation(id: UUID, title: String, in context: ModelContext,
                                   defaults: UserDefaults, now: Date,
                                   save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        guard supported(in: context) else { return }
        var detail = WorkspaceArchive.Detail(id: id)
        detail.notes = defaults.string(forKey: "focusPreparationNote.v1") ?? ""
        var selected: FocusActivity?
        var previousAliases: [String] = []
        var previousUse: Date?
        if let activityID = defaults.string(forKey: "selectedFocusActivityID.v1").flatMap(UUID.init(uuidString:)) {
            let activities = try context.fetch(FetchDescriptor<FocusActivity>())
            guard let activity = activities.first(where: { $0.id == activityID && $0.archivedAt == nil }) else {
                throw LocalBackup.BackupError.invalid(String(localized: "Activité indisponible."))
            }
            selected = activity; previousAliases = activity.aliases; previousUse = activity.lastUsedAt
            detail.activityID = activity.id; detail.activityName = activity.name
            if let categoryID = activity.categoryID,
               let category = try context.fetch(FetchDescriptor<FocusCategory>()).first(where: { $0.id == categoryID }) {
                detail.categoryID = category.id; detail.categoryName = category.name
            }
        }
        if !detail.notes.isEmpty || detail.activityID != nil {
            let detailID = id
            let detailQuery = FetchDescriptor<SessionDetail>(predicate: #Predicate { $0.id == detailID })
            let priorDetail = try context.fetch(detailQuery).first
            let priorPayload = priorDetail?.payload
            do {
                if let selected {
                    selected.lastUsedAt = now
                    let normalized = TitleValidation.normalize(title)
                    if !normalized.isEmpty && TaskSuggestions.titleKey(normalized) != TaskSuggestions.titleKey(selected.name) {
                        selected.aliases = TaskSuggestions.uniqueTitles(selected.aliases + [normalized], limit: 100)
                    }
                }
                try stage(detail, in: context); try save(context)
            }
            catch {
                selected?.aliases = previousAliases; selected?.lastUsedAt = previousUse
                if let priorDetail, let priorPayload {
                    // A retry can target an existing session sidecar. Restore its exact bytes
                    // so a later context save cannot persist this failed preparation.
                    priorDetail.payload = priorPayload
                } else if let created = try? context.fetch(detailQuery).first {
                    context.delete(created)
                }
                throw error
            }
        }
    }

    static func suggestions(_ query: String, activities: [FocusActivity]) -> [FocusActivity] {
        let key = TaskSuggestions.titleKey(query)
        return activities.filter { activity in
            activity.archivedAt == nil && (key.isEmpty || TaskSuggestions.titleKey(activity.name).contains(key)
                || activity.aliases.contains { TaskSuggestions.titleKey($0).contains(key) })
        }.sorted {
            if $0.favorite != $1.favorite { return $0.favorite }
            if $0.lastUsedAt != $1.lastUsedAt { return ($0.lastUsedAt ?? .distantPast) > ($1.lastUsedAt ?? .distantPast) }
            if $0.position != $1.position { return $0.position < $1.position }
            return $0.id.uuidString < $1.id.uuidString
        }
    }

    static func editHistory(session: PomodoroSession, title: String, date: Date, minutes: Int,
                            taskID: UUID?, projectID: UUID?, detail: WorkspaceArchive.Detail,
                            in context: ModelContext, now: Date = .now,
                            expectedDetail: WorkspaceArchive.Detail? = nil,
                            save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        let title = try TitleValidation.validateRequired(title).get()
        guard (1...100_000).contains(minutes), date.timeIntervalSince1970.isFinite, date <= now,
              detail.notes.utf8.count <= 32_768 else {
            throw LocalBackup.BackupError.invalid(String(localized: "Date, durée ou note invalide."))
        }
        guard supported(in: context) else {
            throw LocalBackup.BackupError.invalid(String(localized: "Stockage à mettre à jour."))
        }
        let categories = try context.fetch(FetchDescriptor<FocusCategory>())
        let activities = try context.fetch(FetchDescriptor<FocusActivity>())
        guard detail.categoryID == nil || categories.contains(where: { $0.id == detail.categoryID }),
              detail.activityID == nil || activities.contains(where: { $0.id == detail.activityID }) else {
            throw LocalBackup.BackupError.invalid(String(localized: "Attribution invalide."))
        }
        let projects = try context.fetch(FetchDescriptor<FocusProject>())
        let tasks = try context.fetch(FetchDescriptor<FocusTask>())
        guard projectID == nil || projects.contains(where: { $0.id == projectID }),
              taskID == nil || tasks.contains(where: { $0.id == taskID }) else {
            throw LocalBackup.BackupError.invalid(String(localized: "Attribution invalide."))
        }
        if let expectedDetail, let id = session.sessionID,
           try self.detail(id, in: context) != expectedDetail {
            throw LocalBackup.BackupError.invalid(String(localized: "La session a changé. Ferme l’éditeur et réessaie."))
        }
        // Keep a complete rollback image; a failed disk save never discards the editor draft.
        let old = (session.title, session.startedAt, session.durationMinutes, session.sessionID)
        let entries = try context.fetch(FetchDescriptor<SessionOrganization>())
        let priorEntry = entries.first { $0.sessionID == session.sessionID }
        let entry = try OrganizationStore.metadata(for: session, in: context)
        let oldAttribution = (entry.taskID, entry.projectID, entry.projectName)
        let id = entry.sessionID
        var updated = detail
        updated.id = id
        if updated.originalStartedAt == nil { updated.originalStartedAt = old.1 }
        if updated.originalMinutes == nil { updated.originalMinutes = old.2 }
        let stored = try context.fetch(FetchDescriptor<SessionDetail>()).first { $0.id == id }
        let oldPayload = stored?.payload
        do {
            session.title = title; session.startedAt = date; session.durationMinutes = minutes
            entry.taskID = taskID; entry.projectID = projectID
            entry.projectName = projects.first { $0.id == projectID }?.name ?? ""
            try stage(updated, in: context)
            try save(context)
        } catch {
            session.title = old.0; session.startedAt = old.1; session.durationMinutes = old.2; session.sessionID = old.3
            entry.taskID = oldAttribution.0; entry.projectID = oldAttribution.1; entry.projectName = oldAttribution.2
            if priorEntry == nil { context.delete(entry) }
            if let stored, let oldPayload { stored.payload = oldPayload }
            else if let created = try? context.fetch(FetchDescriptor<SessionDetail>()).first(where: { $0.id == id }) {
                context.delete(created)
            }
            throw error
        }
    }
}
