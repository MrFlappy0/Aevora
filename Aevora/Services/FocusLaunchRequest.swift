import Foundation

/// Explicit surface commands target an existing focus; they never start an interval.
nonisolated struct FocusSurfaceCommand: Equatable, Sendable {
    enum Action: String, Equatable, Sendable {
        case pause, resume
    }

    let action: Action
    let sessionID: UUID
    let deadline: Date?
    let remainingSeconds: Int?
    let commandID: String?

    init?(url: URL) {
        guard url.scheme == "aevora", url.host == "focus",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let items = components.queryItems ?? []
        guard Set(items.map(\.name)).count == items.count,
              let rawAction = items.first(where: { $0.name == "action" })?.value,
              let action = Action(rawValue: rawAction),
              let rawID = items.first(where: { $0.name == "interval" })?.value,
              let sessionID = UUID(uuidString: rawID) else { return nil }
        self.action = action
        self.sessionID = sessionID
        deadline = items.first(where: { $0.name == "deadline" })?.value
            .flatMap(Double.init).flatMap { $0.isFinite ? Date(timeIntervalSince1970: $0) : nil }
        remainingSeconds = items.first(where: { $0.name == "remaining" })?.value.flatMap(Int.init)
        let rawCommand = items.first(where: { $0.name == "command" })?.value?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        commandID = rawCommand.flatMap { $0.isEmpty ? nil : $0 }
    }
}

nonisolated struct FocusLaunchRequest: Equatable {
    let minutes: Int
    let profileID: String?

    init?(url: URL) {
        guard ["aevora", "pomodoro"].contains(url.scheme ?? ""), url.host == "start",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let values = components.queryItems ?? []
        let rawMinutes = values.first { $0.name == "minutes" }?.value ?? "25"
        guard let minutes = Int(rawMinutes), (1...180).contains(minutes) else { return nil }
        self.minutes = minutes
        profileID = values.first { $0.name == "profile" }?.value
    }
}
