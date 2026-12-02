import Foundation

/// Public, deliberately minimal protocol. Never contains a title, history or private snapshot.
nonisolated struct ActiveSessionProjection: Codable, Equatable, Sendable {
    enum Phase: String, Codable, Sendable {
        case focus, focusPaused, rest, restPaused, ended
        var running: Bool { self == .focus || self == .rest }
        var paused: Bool { self == .focusPaused || self == .restPaused }
    }
    let version: Int
    let ownerID: UUID
    let device: String
    let sessionID: UUID
    let revision: Int64
    let phase: Phase
    let issuedAt: Date
    let deadline: Date?
    let remaining: Int

    var valid: Bool {
        guard version == 1, revision > 0, revision < Int64.max, ["iPhone", "iPad", "Mac"].contains(device),
              (0...4_102_444_800).contains(issuedAt.timeIntervalSince1970), (0...10800).contains(remaining) else { return false }
        if phase.running {
            guard let deadline, deadline.timeIntervalSince1970.isFinite else { return false }
            let duration = deadline.timeIntervalSince(issuedAt)
            return duration >= 0 && duration <= 10800 && abs(duration - Double(remaining)) <= 2
        }
        return deadline == nil && (phase != .ended || remaining == 0)
    }

    static func decode(_ data: Data) throws -> Self {
        guard data.count <= 4096 else { throw ProjectionError.invalid }
        let value = try JSONDecoder().decode(Self.self, from: data)
        guard value.valid else { throw ProjectionError.invalid }
        return value
    }

    enum ProjectionError: Error { case invalid, accountChanged, unavailable }
}

/// No dependency on TimerRuntime, SwiftData or any command API: the reader cannot finish a timer.
nonisolated struct RemoteSessionReceipt: Equatable, Sendable, Identifiable {
    let projection: ActiveSessionProjection
    let receivedAt: Date
    var id: UUID { projection.ownerID }
    func remaining(at now: Date) -> Int {
        guard projection.phase.running, let deadline = projection.deadline else { return projection.remaining }
        return max(0, min(projection.remaining, Int(ceil(deadline.timeIntervalSince(now)))))
    }
    func uncertain(at now: Date) -> Bool {
        let age = now.timeIntervalSince(projection.issuedAt)
        return age < -30 || age > 120 || now.timeIntervalSince(receivedAt) > 90
            || (projection.phase.running && remaining(at: now) == 0)
    }
    func nextDisplayTransitionDate(after now: Date) -> Date? {
        let minValidIssuedAt = projection.issuedAt.addingTimeInterval(-30)
        if now < minValidIssuedAt {
            return minValidIssuedAt.addingTimeInterval(0.05)
        }
        guard !uncertain(at: now) else { return nil }
        let issuedExpiry = projection.issuedAt.addingTimeInterval(120.05)
        let receivedExpiry = receivedAt.addingTimeInterval(90.05)
        var earliest = min(issuedExpiry, receivedExpiry)
        if projection.phase.running, let deadline = projection.deadline {
            earliest = min(earliest, deadline.addingTimeInterval(0.05))
        }
        return earliest > now ? earliest : nil
    }
}

nonisolated struct RemoteSessionInbox: Sendable {
    private(set) var receipts: [UUID: RemoteSessionReceipt] = [:]
    mutating func receive(_ value: ActiveSessionProjection, at date: Date) throws {
        guard value.valid else { throw ActiveSessionProjection.ProjectionError.invalid }
        if let old = receipts[value.ownerID] {
            // A duplicate is not a new owner confirmation. Tombstones keep their revision watermark.
            if value.revision == old.projection.revision && value != old.projection {
                throw ActiveSessionProjection.ProjectionError.invalid
            }
            guard value.revision > old.projection.revision else { return }
        }
        receipts[value.ownerID] = .init(projection: value, receivedAt: date)
    }
    func visible(excluding owner: UUID) -> [RemoteSessionReceipt] {
        receipts.values.filter { $0.id != owner && $0.projection.phase != .ended }
            .sorted { UUID.isOrderedBefore($0.id, $1.id) }
    }
}
