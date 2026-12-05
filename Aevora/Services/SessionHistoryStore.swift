import Foundation
import SwiftData

/// Persists a completed interval once, before the timer acknowledges it.
@MainActor
enum SessionHistoryStore {
    static func session(id sessionID: UUID, in context: ModelContext) throws -> PomodoroSession? {
        var descriptor = FetchDescriptor<PomodoroSession>(
            predicate: #Predicate { $0.sessionID == sessionID }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    static func saveIfNeeded(
        _ completed: CompletedFocusInterval,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        let sessionID = completed.id
        guard try session(id: sessionID, in: context) == nil else { return }

        let session = PomodoroSession(
            title: completed.title,
            startedAt: completed.startedAt,
            durationMinutes: completed.durationMinutes,
            sessionID: sessionID
        )
        context.insert(session)
        do {
            try save(context)
        } catch {
            context.delete(session)
            throw error
        }
    }
}
