import Foundation

/// Three-way merge. Deletions use SessionOrganization.deletedAt, never absence.
nonisolated enum CloudMerge {
    struct Result: Sendable {
        let archive: LocalBackup
        let conflicts: [String]
    }

    static func prepare(_ value: LocalBackup) -> LocalBackup {
        var copy = value
        let ids = Set(copy.sessions.map(\.id))
        copy.organization = copy.organization.filter { ids.contains($0.sessionID) }
        // Preferences and the active timer are strictly device-local.
        copy.preferences = .init(focusMinutes: 25, breakMinutes: 5, appearanceMode: 0,
                                 dailyGoalMinutes: 0, autoStartBreak: false,
                                 autoStartFocus: false, immersionAutomatically: false)
        return copy
    }

    static func merge(local: LocalBackup, remote: LocalBackup, baseline: LocalBackup?,
                      preferRemote: Bool? = nil) throws -> Result {
        try local.validate()
        try remote.validate()
        var conflicts: [String] = []
        func combine<T: Equatable>(_ ours: [T], _ theirs: [T], _ ancestor: [T],
                                   id: (T) -> UUID, title: (T) -> String) -> [T] {
            let a = Dictionary(ours.map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
            let b = Dictionary(theirs.map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
            let base = Dictionary(ancestor.map { (id($0), $0) }, uniquingKeysWith: { first, _ in first })
            return Set(a.keys).union(b.keys).sorted { $0.uuidString < $1.uuidString }.compactMap { key in
                guard let ours = a[key] else { return b[key] }
                guard let theirs = b[key] else { return ours }
                if ours == theirs { return ours }
                if base[key] == ours { return theirs }
                if base[key] == theirs { return ours }
                conflicts.append(title(ours))
                return preferRemote == true ? theirs : ours
            }
        }
        let sessions = combine(local.sessions, remote.sessions, baseline?.sessions ?? [], id: { $0.id }, title: { String(localized: "Session : \($0.title)") })
        let tasks = combine(local.tasks, remote.tasks, baseline?.tasks ?? [], id: { $0.id }, title: { String(localized: "Tâche : \($0.title)") })
        let projects = combine(local.projects, remote.projects, baseline?.projects ?? [], id: { $0.id }, title: { String(localized: "Projet : \($0.name)") })
        let titles = Dictionary(sessions.map { ($0.id, $0.title) }, uniquingKeysWith: { first, _ in first })
        let entries = combine(local.organization, remote.organization, baseline?.organization ?? [],
                              id: { $0.sessionID }, title: { String(localized: "Attribution / corbeille : \(titles[$0.sessionID] ?? String(localized: "Session"))") })
        let archive = prepare(LocalBackup(sessions: sessions, tasks: tasks, projects: projects,
                                          organization: entries, preferences: local.preferences))
        try archive.validate()
        return Result(archive: archive, conflicts: conflicts)
    }
}
