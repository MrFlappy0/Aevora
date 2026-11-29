import SwiftData
import Foundation

@Model
final class PomodoroSession {
    var title: String
    var startedAt: Date
    var durationMinutes: Int
    var sessionID: UUID?

    init(title: String, startedAt: Date, durationMinutes: Int, sessionID: UUID? = nil) {
        self.title = title
        self.startedAt = startedAt
        self.durationMinutes = durationMinutes
        self.sessionID = sessionID
    }
}
