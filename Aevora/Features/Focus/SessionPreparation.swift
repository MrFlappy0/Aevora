import Foundation

nonisolated struct FocusProfile: Codable, Identifiable, Equatable, Sendable {
    let id: String
    var name: String
    var focusMinutes: Int
    var breakMinutes: Int

    func duplicate() -> Self {
        let suffix = String(localized: "copie")
        let maxBase = max(0, TitleValidation.maxProfileCharacters - 1 - suffix.count)
        let base = TitleValidation.normalize(name)
        let candidate = base.isEmpty ? suffix : "\(String(base.prefix(maxBase))) \(suffix)"
        return .init(id: UUID().uuidString, name: candidate,
                     focusMinutes: focusMinutes, breakMinutes: breakMinutes)
    }

    // Keep historical identities valid for shortcuts, widgets and preferred selections.
    // read(_:) returns saved profiles verbatim; recommendations never overwrite them.
    static let defaults: [Self] = [
        .init(id: "quick-focus", name: String(localized: "Démarrage rapide"), focusMinutes: 20, breakMinutes: 5),
        .init(id: "reading", name: String(localized: "Pomodoro classique"), focusMinutes: 25, breakMinutes: 5),
        .init(id: "deep-work", name: String(localized: "Concentration approfondie"), focusMinutes: 60, breakMinutes: 10),
        .init(id: "revision", name: String(localized: "Travail de fond"), focusMinutes: 90, breakMinutes: 20)
    ]

    var symbolName: String {
        switch id {
        case "quick-focus": "bolt"
        case "reading": "timer"
        case "deep-work": "book.closed"
        case "revision": "square.stack"
        default: "slider.horizontal.3"
        }
    }

    func recommendationDescription(locale: Locale, storedData: Data) -> String? {
        guard storedData.isEmpty || Self.defaults.first(where: { $0.id == id })?.name == name else { return nil }
        let bundle = Bundle.aevoraLocalized(for: locale)
        switch id {
        case "quick-focus": return String(localized: "Mise en route et petites tâches.", bundle: bundle, locale: locale)
        case "reading": return String(localized: "Révisions, exercices et apprentissage.", bundle: bundle, locale: locale)
        case "deep-work": return String(localized: "Lecture, rédaction et travail soutenu.", bundle: bundle, locale: locale)
        case "revision": return String(localized: "Projets et longues périodes de concentration.", bundle: bundle, locale: locale)
        default: return nil
        }
    }

    var nameValidationIssue: TitleValidation.Issue? {
        if case .failure(let issue) = TitleValidation.validateProfileName(name) {
            return issue
        }
        return nil
    }

    var isValid: Bool {
        nameValidationIssue == nil
            && (1...180).contains(focusMinutes) && (1...30).contains(breakMinutes)
    }

    static func read(_ data: Data) -> [Self] {
        guard !data.isEmpty, let profiles = try? JSONDecoder().decode([Self].self, from: data),
              profiles.allSatisfy({ $0.isValid && !$0.id.isEmpty }),
              Set(profiles.map(\.id)).count == profiles.count else { return defaults }
        return profiles
    }

    func localizedName(locale: Locale, storedData: Data) -> String {
        let matchesBuiltInDefault = storedData.isEmpty
            || Self.defaults.first(where: { $0.id == id })?.name == name
        guard matchesBuiltInDefault else { return name }
        let bundle = Bundle.aevoraLocalized(for: locale)
        switch id {
        case "quick-focus":
            return String(localized: "Démarrage rapide", bundle: bundle, locale: locale)
        case "reading":
            return String(localized: "Pomodoro classique", bundle: bundle, locale: locale)
        case "deep-work":
            return String(localized: "Concentration approfondie", bundle: bundle, locale: locale)
        case "revision":
            return String(localized: "Travail de fond", bundle: bundle, locale: locale)
        default:
            return name
        }
    }
}

nonisolated enum TaskSuggestions {
    static func titleKey(_ title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "fr_FR"))
    }

    static func contains(_ title: String, in titles: [String]) -> Bool {
        let key = titleKey(title)
        return titles.contains { titleKey($0) == key }
    }

    static func togglePin(_ title: String, in pins: [String]) throws -> [String] {
        let value = TitleValidation.normalize(title)
        guard !value.isEmpty else { throw TitleValidation.Issue.empty }
        if contains(value, in: pins) {
            let key = titleKey(value)
            return pins.filter { titleKey($0) != key }
        }
        let validated = try TitleValidation.validateRequired(value).get()
        return uniqueTitles([validated] + pins, limit: 20)
    }

    static func togglingPin(_ title: String, in pins: [String]) -> [String] {
        (try? togglePin(title, in: pins)) ?? pins
    }

    static func uniqueTitles(_ titles: [String], limit: Int = 8) -> [String] {
        guard limit > 0 else { return [] }
        var seen = Set<String>()
        var results: [String] = []
        for title in titles {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(titleKey(trimmed)).inserted else { continue }
            results.append(trimmed)
            if results.count == limit { break }
        }
        return results
    }

    static func readPins(_ data: Data) -> [String] {
        guard let titles = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return uniqueTitles(titles, limit: 20)
    }
}


@MainActor
enum TimerPreferences {
    static func migrateAutoStart(in defaults: UserDefaults = .standard) {
        let legacy = defaults.bool(forKey: "autoStartIntervals")
        for key in ["autoStartBreak", "autoStartFocus"] where defaults.object(forKey: key) == nil {
            defaults.set(legacy, forKey: key)
        }
    }
}

nonisolated enum DurationPresets {
    static let defaultValue = "20,30,60,90"

    static func parse(_ value: String) -> [Int]? {
        let parts = value.split(separator: ",", omittingEmptySubsequences: false)
        guard (1...8).contains(parts.count) else { return nil }
        let minutes = parts.compactMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard minutes.count == parts.count, minutes.allSatisfy({ (1...180).contains($0) }),
              Set(minutes).count == minutes.count else { return nil }
        return minutes
    }

    static func read(_ value: String) -> [Int] {
        parse(value) ?? [20, 30, 60, 90]
    }
}

/// A surface owns only a preparation draft. Profile identities are resolved again at
/// the explicit start, so editing/deleting a profile elsewhere never starts stale settings.
nonisolated struct FocusPreparationDraft: Equatable {
    var title = ""
    var taskID: UUID?
    var projectID: UUID?
    var profileID: String?
    var minutes = 25

    init(
        title: String = "",
        taskID: UUID? = nil,
        projectID: UUID? = nil,
        profileID: String? = nil,
        minutes: Int = 25
    ) {
        self.title = title
        self.taskID = taskID
        self.projectID = projectID
        self.profileID = profileID
        self.minutes = minutes
    }

    var hasPreparationOverride: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || taskID != nil
            || projectID != nil
            || profileID != nil
    }

    mutating func reset(minutes: Int) {
        title = ""
        taskID = nil
        projectID = nil
        profileID = nil
        self.minutes = minutes
    }

    func startCommand(profiles: [FocusProfile], breakMinutes: Int) throws -> FocusCommand {
        let profile: FocusProfile?
        if let profileID {
            guard let value = profiles.first(where: { $0.id == profileID && $0.isValid }) else {
                throw PreparationIssue.profileUnavailable
            }
            profile = value
        } else {
            profile = nil
        }
        _ = try TitleValidation.validateOptional(title).get()
        let attribution: FocusAttributionTarget = if let taskID {
            .task(taskID)
        } else if let projectID {
            .project(projectID)
        } else {
            .none
        }
        return .startFocus(
            attribution: attribution,
            fallbackTitle: title,
            focusDuration: profile?.focusMinutes ?? minutes,
            breakDuration: profile?.breakMinutes ?? breakMinutes
        )
    }

    enum PreparationIssue: LocalizedError {
        case profileUnavailable
        var errorDescription: String? {
            String(localized: "Ce profil n’existe plus. Choisis un autre profil dans Aevora.")
        }
    }
}

/// Captures a transition, rather than a live toggle, for delayed confirmation buttons.
nonisolated struct FocusSurfaceConfirmation {
    let generation: UInt64
    let state: TimerState
    let sessionID: UUID?
    let commandID: String

    @MainActor init(timer: TimerSessionModel) {
        generation = timer.transitionGeneration
        state = timer.state
        sessionID = timer.sessionID
        commandID = UUID().uuidString
    }

    func context(now: Date = .now) -> FocusCommandContext {
        FocusCommandContext(commandID: commandID, expectedState: state,
                            expectedSessionID: sessionID, expectedGeneration: generation, now: now)
    }
}

/// Presentation-only filtering; it never changes queue order or captured attribution.
nonisolated struct TaskWorkspaceFilter {
    var query: String = ""
    var projectID: UUID?
    var onlyUnassigned = false
    var status = 0

    static func validProjectID(_ selectedID: UUID?, availableProjectIDs: [UUID]) -> UUID? {
        guard let selectedID, availableProjectIDs.contains(selectedID) else { return nil }
        return selectedID
    }

    func matches(title: String, projectName: String?, taskProjectID: UUID?, completed: Bool) -> Bool {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return (status == 2 || (status == 0 ? !completed : completed))
            && (projectID == nil || taskProjectID == projectID)
            && (!onlyUnassigned || taskProjectID == nil)
            && (search.isEmpty || title.localizedStandardContains(search)
                || projectName?.localizedStandardContains(search) == true)
    }
}

nonisolated enum TaskWorkspaceContentState: Equatable {
    case emptyQueue
    case filteredEmpty
    case results(pending: Bool, finished: Bool)

    static func resolve(totalTaskCount: Int, visiblePendingCount: Int, visibleFinishedCount: Int) -> Self {
        guard totalTaskCount > 0 else { return .emptyQueue }
        let showsPending = visiblePendingCount > 0
        let showsFinished = visibleFinishedCount > 0
        guard showsPending || showsFinished else { return .filteredEmpty }
        return .results(pending: showsPending, finished: showsFinished)
    }

    var showsPending: Bool {
        guard case .results(let pending, _) = self else { return false }
        return pending
    }

    var showsFinished: Bool {
        guard case .results(_, let finished) = self else { return false }
        return finished
    }
}
