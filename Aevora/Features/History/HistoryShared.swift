import SwiftUI
import SwiftData

/// System colors only, derived from the project name so they stay stable across launches.
enum HistoryProjectColor {
    static func color(for name: String?) -> Color {
        guard let name, !name.isEmpty else { return .gray }
        let colors: [Color] = [.blue, .purple, .teal, .pink, .green, .indigo]
        // `hashValue` is seeded per process: use a deterministic hash instead.
        let hash = name.unicodeScalars.reduce(UInt64(5381)) { ($0 &* 33) &+ UInt64($1.value) }
        return colors[Int(hash % UInt64(colors.count))]
    }
}

/// One pass over the organization entries: metadata by session, and the active/binned split.
@MainActor
struct HistoryLookup {
    let metadata: [UUID: SessionOrganization]
    let active: [PomodoroSession]
    let trashed: [PomodoroSession]

    init(sessions: [PomodoroSession], organization: [SessionOrganization]) {
        var metadata: [UUID: SessionOrganization] = [:]
        metadata.reserveCapacity(organization.count)
        var deleted: Set<UUID> = []
        for entry in organization {
            let sessionID = entry.sessionID
            if metadata[sessionID] == nil { metadata[sessionID] = entry }
            if entry.deletedAt != nil { deleted.insert(sessionID) }
        }
        self.metadata = metadata
        if deleted.isEmpty {
            active = sessions
            trashed = []
        } else {
            active = sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
            trashed = sessions.filter { $0.sessionID.map { deleted.contains($0) } ?? false }
        }
    }

    func projectKey(_ session: PomodoroSession) -> String {
        session.sessionID.flatMap { metadata[$0]?.projectID?.uuidString } ?? "none"
    }

    func projectName(_ session: PomodoroSession) -> String? {
        session.sessionID.flatMap { metadata[$0]?.projectName }
    }
}

/// Keeps "today" correct across midnight, time zone changes and reactivation.
private struct HistoryDayRefresh: ViewModifier {
    @Binding var reference: Date
    @Environment(\.calendar) private var calendar
    @Environment(\.scenePhase) private var scenePhase

    private struct Key: Equatable {
        let dayStart: Date
        let timeZoneIdentifier: String
    }

    func body(content: Content) -> some View {
        content
            .onAppear { reference = .now }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { reference = .now }
            }
            .task(id: Key(dayStart: calendar.startOfDay(for: reference), timeZoneIdentifier: calendar.timeZone.identifier)) {
                let dayStart = calendar.startOfDay(for: reference)
                guard let nextMidnight = calendar.date(byAdding: .day, value: 1, to: dayStart) else { return }
                try? await Task.sleep(for: .seconds(max(1.0, nextMidnight.timeIntervalSinceNow + 0.5)))
                guard !Task.isCancelled else { return }
                reference = .now
            }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSSystemTimeZoneDidChange) {
                    reference = .now
                }
            }
            .task {
                for await _ in NotificationCenter.default.notifications(named: .NSCalendarDayChanged) {
                    reference = .now
                }
            }
    }
}

extension View {
    func historyDayRefresh(_ reference: Binding<Date>) -> some View {
        modifier(HistoryDayRefresh(reference: reference))
    }
}
