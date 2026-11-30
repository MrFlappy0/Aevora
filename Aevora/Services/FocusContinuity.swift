import Foundation

/// Persists the active Apple Focus Filter selection without mutating an active timer interval.
nonisolated struct FocusFilterState: Codable, Equatable, Sendable {
    static let storageKey = "activeFocusFilter.v1"
    static let didChangeNotification = Notification.Name("com.theonoel.Aevora.focusFilterDidChange")

    var profileID: String?
    var projectID: UUID?

    var isActive: Bool { profileID != nil || projectID != nil }

    init(profileID: String? = nil, projectID: UUID? = nil) {
        let trimmed = profileID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.profileID = trimmed.isEmpty ? nil : String(trimmed.prefix(64))
        self.projectID = projectID
    }

    static func read(_ data: Data) -> FocusFilterState {
        guard !data.isEmpty,
              let decoded = try? JSONDecoder().decode(FocusFilterState.self, from: data) else {
            return FocusFilterState()
        }
        return FocusFilterState(profileID: decoded.profileID, projectID: decoded.projectID)
    }

    func encoded() -> Data {
        (try? JSONEncoder().encode(self)) ?? Data()
    }

    static func load(from defaults: UserDefaults = .standard) -> FocusFilterState {
        read(defaults.data(forKey: storageKey) ?? Data())
    }

    static func store(_ state: FocusFilterState, in defaults: UserDefaults = .standard) {
        defaults.set(state.encoded(), forKey: storageKey)
    }
}

/// Minimal Handoff context for preparation or screen continuity.
/// Never carries timer ownership or private history entries.
nonisolated struct FocusHandoffPayload: Equatable, Sendable {
    static let activityType = "com.theonoel.Aevora.focus-context"
    static let defaultMaxAge: TimeInterval = 3600

    let tab: Int
    let focusMinutes: Int?
    let profileID: String?
    let taskID: UUID?
    let projectID: UUID?
    let updatedAt: Date

    var route: AppRoute {
        AppRoute(handoffTab: tab)
    }

    init(
        tab: Int = 0,
        focusMinutes: Int? = nil,
        profileID: String? = nil,
        taskID: UUID? = nil,
        projectID: UUID? = nil,
        updatedAt: Date = .now
    ) {
        self.tab = AppRoute(handoffTab: tab).rawValue
        if let focusMinutes, (1...180).contains(focusMinutes) {
            self.focusMinutes = focusMinutes
        } else {
            self.focusMinutes = nil
        }
        let trimmed = profileID?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.profileID = trimmed.isEmpty ? nil : String(trimmed.prefix(64))
        self.taskID = taskID
        self.projectID = projectID
        self.updatedAt = updatedAt
    }

    init(
        route: AppRoute,
        focusMinutes: Int? = nil,
        profileID: String? = nil,
        taskID: UUID? = nil,
        projectID: UUID? = nil,
        updatedAt: Date = .now
    ) {
        self.init(
            tab: route == .tasks ? AppRoute.tasks.rawValue : AppRoute.focus.rawValue,
            focusMinutes: focusMinutes,
            profileID: profileID,
            taskID: taskID,
            projectID: projectID,
            updatedAt: updatedAt
        )
    }

    func userInfo() -> [AnyHashable: Any] {
        var info: [AnyHashable: Any] = [
            "v": 1,
            "tab": tab,
            "updatedAt": updatedAt.timeIntervalSince1970
        ]
        if let focusMinutes { info["focusMinutes"] = focusMinutes }
        if let profileID { info["profileID"] = profileID }
        if let taskID { info["taskID"] = taskID.uuidString }
        if let projectID { info["projectID"] = projectID.uuidString }
        return info
    }

    init?(userInfo: [AnyHashable: Any]?, now: Date = .now, maxAge: TimeInterval = defaultMaxAge) {
        guard let userInfo,
              let version = userInfo["v"] as? Int, version == 1,
              let rawTimestamp = userInfo["updatedAt"] as? Double,
              rawTimestamp.isFinite else {
            return nil
        }
        let updatedAt = Date(timeIntervalSince1970: rawTimestamp)
        let age = now.timeIntervalSince(updatedAt)
        guard age >= -300, age <= maxAge else { return nil }

        let rawTab = userInfo["tab"] as? Int ?? 0
        let tab = rawTab == 3 ? 3 : 0

        let minutes: Int?
        if let rawMinutes = userInfo["focusMinutes"] as? Int {
            guard (1...180).contains(rawMinutes) else { return nil }
            minutes = rawMinutes
        } else {
            minutes = nil
        }

        let profileID: String?
        if let rawProfile = userInfo["profileID"] as? String {
            let trimmed = rawProfile.trimmingCharacters(in: .whitespacesAndNewlines)
            profileID = trimmed.isEmpty ? nil : String(trimmed.prefix(64))
        } else {
            profileID = nil
        }

        let taskID: UUID?
        if let rawTask = userInfo["taskID"] as? String {
            guard let parsed = UUID(uuidString: rawTask) else { return nil }
            taskID = parsed
        } else {
            taskID = nil
        }

        let projectID: UUID?
        if let rawProject = userInfo["projectID"] as? String {
            guard let parsed = UUID(uuidString: rawProject) else { return nil }
            projectID = parsed
        } else {
            projectID = nil
        }

        self.tab = tab
        self.focusMinutes = minutes
        self.profileID = profileID
        self.taskID = taskID
        self.projectID = projectID
        self.updatedAt = updatedAt
    }
}
