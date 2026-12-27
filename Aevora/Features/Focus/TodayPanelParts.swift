import SwiftData
import SwiftUI

/// Segmented durations under the dial, as in the mockup.
struct DurationSegments: View {
    @Environment(\.aevoraPalette) private var palette
    let presets: [Int]
    @Binding var minutes: Int

    var body: some View {
        HStack(spacing: 2) {
            ForEach(presets, id: \.self) { value in
                let selected = value == minutes
                Button {
                    minutes = value
                } label: {
                    Text(verbatim: "\(value)")
                        .font(.subheadline.weight(selected ? .semibold : .regular))
                        .monospacedDigit()
                        .frame(minWidth: 52, minHeight: 28)
                        .background(selected ? (palette.isDark ? Color(white: 0.28) : .white) : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(value) min")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(palette.surfaceSecondary, in: Capsule())
    }
}

/// Monthly budgets and the weekly goal at the foot of the timer column.
struct TodayBudgets: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.calendar) private var calendar
    @AppStorage("weeklyFocusGoalMinutes") private var weeklyGoal = 0
    @Query(sort: \FocusProject.name) private var projects: [FocusProject]
    @Query private var sessions: [PomodoroSession]
    @Query private var organization: [SessionOrganization]

    var body: some View {
        let deleted = Set(organization.filter { $0.deletedAt != nil }.map(\.sessionID))
        let projectBySession = Dictionary(organization.map { ($0.sessionID, $0.projectID) }, uniquingKeysWith: { first, _ in first })
        let kept = sessions.filter { $0.sessionID.map { !deleted.contains($0) } ?? true }
        let month = calendar.dateInterval(of: .month, for: .now)
        let week = calendar.dateInterval(of: .weekOfYear, for: .now)
        VStack(spacing: AevoraSpacing.sm) {
            ForEach(projects.filter { PlanStore.shared.budgetHours(for: $0.id) > 0 }.prefix(3)) { project in
                let done = kept.filter { session in
                    month?.contains(session.startedAt) == true
                        && session.sessionID.flatMap { projectBySession[$0] ?? nil } == project.id
                }.reduce(0) { $0 + $1.durationMinutes }
                row(Text(verbatim: project.name), done: done, goal: PlanStore.shared.budgetHours(for: project.id) * 60,
                    color: .aevoraProject(project.id))
            }
            if weeklyGoal > 0 {
                let done = kept.filter { week?.contains($0.startedAt) == true }.reduce(0) { $0 + $1.durationMinutes }
                row(Text("Semaine"), done: done, goal: weeklyGoal, color: palette.identityAccent)
            }
        }
    }

    private func row(_ title: Text, done: Int, goal: Int, color: Color) -> some View {
        VStack(spacing: 5) {
            HStack {
                title
                Spacer(minLength: AevoraSpacing.xs)
                Text(verbatim: "\(FocusHours.text(done)) / \(FocusHours.text(goal))")
                    .monospacedDigit()
                    .foregroundStyle(palette.textSecondary)
            }
            .font(.callout)
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.surfaceSecondary)
                    Capsule().fill(color).frame(width: proxy.size.width * min(1, Double(done) / Double(max(goal, 1))))
                }
            }
            .frame(height: 5)
        }
        .accessibilityElement(children: .combine)
    }
}
