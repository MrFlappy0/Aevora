import Foundation

/// Three-way merge. Deletions use SessionOrganization.deletedAt, never absence.
nonisolated enum CloudMerge {
    struct ConflictDetail: Equatable, Identifiable, Sendable {
        let id: String
        let title: String
        let localSummary: String
        let remoteSummary: String
    }

    struct Result: Sendable {
        let archive: LocalBackup
        let conflicts: [String]
        let conflictDetails: [ConflictDetail]
    }

    private static func preferenceSummary(_ data: Data, key: String) -> String? {
        if key == "focusMinutes", let minutes = try? PortablePreferences.decoded(data, key: key) as? Int {
            return "\(minutes) min"
        }
        return nil
    }

    static func prepare(_ value: LocalBackup) -> LocalBackup {
        var copy = value
        var ids = Set<UUID>()
        ids.reserveCapacity(copy.sessions.count)
        for session in copy.sessions {
            ids.insert(session.id)
        }
        copy.organization = copy.organization.filter { ids.contains($0.sessionID) }
        // Preferences and the active timer are strictly device-local.
        copy.preferences = .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                 dailyGoalMinutes: 0, autoStartBreak: false,
                                 autoStartFocus: false, immersionAutomatically: false)
        return copy
    }

    static func merge(local: LocalBackup, remote: LocalBackup, baseline: LocalBackup?,
                      preferRemote: Bool? = nil, choices: [String: Bool] = [:]) throws -> Result {
        try local.validate()
        try remote.validate()
        var conflicts: [String] = []
        var conflictDetails: [ConflictDetail] = []
        func combine<T: Equatable>(_ ours: [T], _ theirs: [T], _ ancestor: [T],
                                   id: (T) -> UUID, title: (T) -> String,
                                   summary: (T) -> String) -> [T] {
            var a = [UUID: T](minimumCapacity: ours.count)
            for item in ours {
                let key = id(item)
                if a[key] == nil { a[key] = item }
            }
            var b = [UUID: T](minimumCapacity: theirs.count)
            for item in theirs {
                let key = id(item)
                if b[key] == nil { b[key] = item }
            }
            var base = [UUID: T](minimumCapacity: ancestor.count)
            for item in ancestor {
                let key = id(item)
                if base[key] == nil { base[key] = item }
            }
            var keys = [UUID]()
            keys.reserveCapacity(a.count + b.count)
            keys.append(contentsOf: a.keys)
            for key in b.keys where a[key] == nil {
                keys.append(key)
            }
            keys.sort(by: UUID.isOrderedBefore)

            var merged = [T]()
            merged.reserveCapacity(keys.count)
            for key in keys {
                guard let ours = a[key] else {
                    if let theirs = b[key] { merged.append(theirs) }
                    continue
                }
                guard let theirs = b[key] else {
                    merged.append(ours)
                    continue
                }
                if ours == theirs {
                    merged.append(ours)
                    continue
                }
                let ancestorValue = base[key]
                if ancestorValue == ours {
                    merged.append(theirs)
                    continue
                }
                if ancestorValue == theirs {
                    merged.append(ours)
                    continue
                }
                let itemTitle = title(ours)
                let conflictID = itemTitle + ":" + key.uuidString
                // An explicit per-item choice settles the conflict; true keeps the iCloud value.
                if let takeRemote = choices[conflictID] {
                    merged.append(takeRemote ? theirs : ours)
                    continue
                }
                conflicts.append(itemTitle)
                conflictDetails.append(ConflictDetail(
                    id: conflictID,
                    title: itemTitle,
                    localSummary: summary(ours),
                    remoteSummary: summary(theirs)
                ))
                merged.append(preferRemote == true ? theirs : ours)
            }
            return merged
        }
        let sessions = combine(
            local.sessions, remote.sessions, baseline?.sessions ?? [],
            id: { $0.id },
            title: { String(localized: "Session : \($0.title)") },
            summary: { "\($0.title) · \($0.minutes) min · \($0.startedAt.formatted(date: .abbreviated, time: .shortened))" }
        )
        let tasks = combine(
            local.tasks, remote.tasks, baseline?.tasks ?? [],
            id: { $0.id },
            title: { String(localized: "Tâche : \($0.title)") },
            summary: { task in
                let base = "\(task.title) · \(task.estimatedSessions) ses."
                return task.completedAt != nil ? "\(base) · \(String(localized: "Terminée"))" : base
            }
        )
        let projects = combine(
            local.projects, remote.projects, baseline?.projects ?? [],
            id: { $0.id },
            title: { String(localized: "Projet : \($0.name)") },
            summary: { $0.name }
        )
        var cachedTitles: [UUID: String]?
        func sessionTitle(for sessionID: UUID) -> String? {
            if cachedTitles == nil {
                var built = [UUID: String](minimumCapacity: sessions.count)
                for session in sessions where built[session.id] == nil {
                    built[session.id] = session.title
                }
                cachedTitles = built
            }
            return cachedTitles?[sessionID]
        }
        let entries = combine(
            local.organization, remote.organization, baseline?.organization ?? [],
            id: { $0.sessionID },
            title: { String(localized: "Attribution / corbeille : \(sessionTitle(for: $0.sessionID) ?? String(localized: "Session"))") },
            summary: { entry in
                let project = entry.projectName.isEmpty ? String(localized: "Sans projet") : entry.projectName
                let state = entry.deletedAt != nil ? String(localized: "Dans la corbeille") : String(localized: "Active")
                return "\(project) · \(state)"
            }
        )
        var portable = local.workspace?.portablePreferences ?? [:]
        for (key, theirs) in remote.workspace?.portablePreferences ?? [:] {
            if let ours = portable[key], ours != theirs {
                let base = baseline?.workspace?.portablePreferences?[key]
                if ours != base && theirs != base, let takeRemote = choices["preference:" + key] {
                    if takeRemote { portable[key] = theirs }
                } else if ours != base && theirs != base {
                    let label = key == "focusMinutes"
                        ? String(localized: "Durée de concentration")
                        : String(localized: "Préférence") + " : " + key
                    conflicts.append(label)
                    conflictDetails.append(.init(id: "preference:" + key, title: label,
                                                 localSummary: preferenceSummary(ours, key: key) ?? String(localized: "Version locale"),
                                                 remoteSummary: preferenceSummary(theirs, key: key) ?? String(localized: "Version iCloud")))
                    if preferRemote == true { portable[key] = theirs }
                } else if ours == base { portable[key] = theirs }
            } else { portable[key] = theirs }
        }
        let workspace: WorkspaceArchive? = local.workspace == nil && remote.workspace == nil ? nil : WorkspaceArchive(
            categories: combine(local.workspace?.categories ?? [], remote.workspace?.categories ?? [], baseline?.workspace?.categories ?? [],
                                id: { $0.id }, title: { $0.name }, summary: { $0.name }),
            activities: combine(local.workspace?.activities ?? [], remote.workspace?.activities ?? [], baseline?.workspace?.activities ?? [],
                                id: { $0.id }, title: { $0.name }, summary: { $0.name }),
            details: combine(local.workspace?.details ?? [], remote.workspace?.details ?? [], baseline?.workspace?.details ?? [],
                             id: { $0.id }, title: { String(localized: "Session : \(sessionTitle(for: $0.id) ?? String(localized: "Session"))") },
                             summary: { $0.activityName + " · " + String($0.notes.prefix(160)) }), portablePreferences: portable)
        let archive = prepare(LocalBackup(sessions: sessions, tasks: tasks, projects: projects,
                                          organization: entries, preferences: local.preferences, workspace: workspace))
        try archive.validate()
        return Result(archive: archive, conflicts: conflicts, conflictDetails: conflictDetails)
    }
}
