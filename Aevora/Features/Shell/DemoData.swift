import SwiftData
import SwiftUI

#if DEBUG

/// Sample content to compare screens with the mockup. Only ever written to an isolated validation store.
@MainActor enum DemoData {
    static func seedIfRequested(_ context: ModelContext) {
        let env = ProcessInfo.processInfo.environment
        guard env["AEVORA_DEMO_DATA"] == "1",
              !(env["AEVORA_ISOLATED_VALIDATION_DIR"] ?? "").isEmpty,
              !(env["AEVORA_ISOLATED_DEFAULTS_SUITE"] ?? "").isEmpty,
              (try? context.fetchCount(FetchDescriptor<FocusProject>())) == 0 else { return }
        // Fixed identifiers so the demo shows the mockup colours: blue, purple, teal.
        func demoID(_ last: String) -> UUID { UUID(uuidString: "00000000-0000-0000-0000-0000000000\(last)") ?? UUID() }
        let launch = FocusProject(id: demoID("06"), name: "Launch")
        let research = FocusProject(id: demoID("07"), name: "Research")
        let admin = FocusProject(id: demoID("08"), name: "Admin")
        [launch, research, admin].forEach { context.insert($0) }
        let tasks: [(String, FocusProject, Int)] = [("Draft the announcement", launch, 4), ("Review weekly insights", research, 2),
                                                    ("Plan next sprint", admin, 1), ("Reply to beta feedback", launch, 1)]
        for (index, item) in tasks.enumerated() {
            context.insert(FocusTask(title: item.0, projectID: item.1.id, estimatedSessions: item.2, position: index))
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let titles = [("Launch brief", launch), ("Interview notes", research), ("Inbox", admin)]
        for day in 0..<40 where day % 6 != 5 {
            for slot in 0..<(1 + (day * 7) % 3) {
                let id = UUID()
                let item = titles[(day + slot) % 3]
                guard let base = calendar.date(byAdding: .day, value: -day, to: today) else { continue }
                let start = base.addingTimeInterval(Double(9 + slot * 2) * 3600)
                if start > .now { continue }
                context.insert(PomodoroSession(title: item.0, startedAt: start, durationMinutes: [25, 45, 50][(day + slot) % 3], sessionID: id))
                context.insert(SessionOrganization(sessionID: id, projectID: item.1.id, projectName: item.1.name))
            }
        }
        try? context.save()
        PlanStore.shared.setBudgetHours(24, for: launch.id)
        PlanStore.shared.setBudgetHours(16, for: research.id)
        PlanStore.shared.save(PlanBlock(start: today.addingTimeInterval(16 * 3600), minutes: 50, title: "Research reading", projectID: research.id))
        PlanStore.shared.save(PlanBlock(start: today.addingTimeInterval(17.5 * 3600), minutes: 25, title: "Launch brief", projectID: launch.id))
        PlanStore.appDefaults.set("25,45,60,90", forKey: "focusDurationPresets.v1")
        PlanStore.appDefaults.set(120, forKey: "dailyFocusGoalMinutes")
        PlanStore.appDefaults.set(720, forKey: "weeklyFocusGoalMinutes")
    }
}
#endif

struct DemoSeed: ViewModifier {
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        #if DEBUG
        content.task { DemoData.seedIfRequested(context) }
        #else
        content
        #endif
    }
}
