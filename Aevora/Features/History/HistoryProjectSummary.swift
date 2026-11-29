import Foundation

@MainActor
struct HistoryProjectSummary: Identifiable {
    let id: String
    let name: String
    let count: Int
    let minutes: Int

    static func summaries(sessions: [PomodoroSession], organization: [SessionOrganization]) -> [Self] {
        let metadata = Dictionary(organization.map { ($0.sessionID, $0) }, uniquingKeysWith: { first, _ in first })
        var totals: [String: (name: String, count: Int, minutes: Int)] = [:]
        for session in sessions {
            let entry = session.sessionID.flatMap { metadata[$0] }
            guard entry?.deletedAt == nil else { continue }
            let key = entry?.projectID?.uuidString ?? "none"
            let name = entry.flatMap { $0.projectName.isEmpty ? nil : $0.projectName } ?? String(localized: "Sans projet")
            let previous = totals[key] ?? (name, 0, 0)
            totals[key] = (previous.name, previous.count + 1, previous.minutes + session.durationMinutes)
        }
        return totals.map { Self(id: $0.key, name: $0.value.name, count: $0.value.count, minutes: $0.value.minutes) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
