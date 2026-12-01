#if os(macOS)
import SwiftUI
import SwiftData

struct MenuDailySummary: View {
    let onOpenHistory: () -> Void
    @State private var date = Date()
    @State private var visible = true

    var body: some View {
        Group {
            if visible {
                MenuDayQuery(date: date, onOpenHistory: onOpenHistory)
                    .id(Calendar.current.startOfDay(for: date))
            }
        }
        .onAppear { date = .now; visible = true }
        .onDisappear { visible = false }
        .task(id: visible ? date : nil) {
            guard visible else { return }
            while !Task.isCancelled {
                let now = Date()
                guard let end = Calendar.current.dateInterval(of: .day, for: now)?.end else { return }
                do { try await Task.sleep(for: .seconds(max(1, end.timeIntervalSince(now)))) }
                catch { return }
                date = .now
            }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSNotification.Name.NSSystemTimeZoneDidChange) {
                date = .now
            }
        }
        .task {
            for await _ in NotificationCenter.default.notifications(named: NSNotification.Name.NSSystemClockDidChange) {
                date = .now
            }
        }
    }
}

private struct MenuDayQuery: View {
    @Environment(\.aevoraPalette) private var palette
    @AppStorage("dailyFocusGoalMinutes") private var goal = 0
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]
    let date: Date
    let onOpenHistory: () -> Void

    init(date: Date, onOpenHistory: @escaping () -> Void) {
        self.date = date
        self.onOpenHistory = onOpenHistory
        let interval = Calendar.current.dateInterval(of: .day, for: date)
        let start = interval?.start ?? date
        let end = interval?.end ?? date
        _sessions = Query(filter: #Predicate<PomodoroSession> { $0.startedAt >= start && $0.startedAt < end })
        _organization = Query(filter: #Predicate<SessionOrganization> { $0.deletedAt != nil })
    }

    var body: some View {
        let deleted = Set(organization.map(\.sessionID))
        let visible = sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
        let summary = HistorySummary(sessions: visible, date: date)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aujourd’hui").font(.caption.weight(.semibold))
                Spacer()
                Button("Historique", action: onOpenHistory).font(.caption)
            }
            HStack(alignment: .firstTextBaseline) {
                Text("\(summary.minutes) min").font(.subheadline.monospacedDigit())
                Spacer()
                Text("\(summary.count) sessions").font(.caption).foregroundStyle(palette.textSecondary)
            }
            if goal > 0 {
                AevoraProgressTrack(progress: Double(summary.minutes) / Double(goal), role: .focus, height: 3)
                Text("\(summary.minutes) / \(goal) min")
                    .font(.caption2.monospacedDigit()).foregroundStyle(palette.textSecondary)
                    .accessibilityLabel("Objectif quotidien")
            }
        }
        .foregroundStyle(palette.textPrimary)
    }
}
#endif
