#if os(iOS) && !SWIFT_PACKAGE && DEBUG
import SwiftUI
import SwiftData
import Testing
import UIKit
@testable import Aevora

/// Controlled UIKit renders, using production views and isolated synthetic data.
/// These attachments are layout evidence, not interactive or physical-device tests.
@Suite @MainActor
struct iPhoneProductionRenderingTests {
    @Test func productionLayoutsRenderWithIsolatedFixtures() async throws {
        let suite = "Phase06Rendering.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(25, forKey: "focusMinutes")
        defaults.set(5, forKey: "breakMinutes")
        defaults.set(120, forKey: "dailyFocusGoalMinutes")
        defaults.set(420, forKey: "weeklyFocusGoalMinutes")
        let container = try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV2.self),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let projectWriting = FocusProject(name: "Recherche et création")
        let projectProduct = FocusProject(name: "Architecture produit")
        let projectReading = FocusProject(name: "Lecture critique")
        for project in [projectWriting, projectProduct, projectReading] {
            container.mainContext.insert(project)
        }

        let primaryTask = FocusTask(
            title: "Préparer une semaine sereine — 深度工作 ✨",
            projectID: projectWriting.id,
            estimatedSessions: 4
        )
        primaryTask.position = 0
        let longTask = FocusTask(
            title: "Finaliser l’audit typographique, la hiérarchie tactile et les graphiques Swift Charts sur grand format",
            projectID: projectProduct.id,
            estimatedSessions: 6
        )
        longTask.position = 1
        let unestimatedTask = FocusTask(
            title: "Relecture des notes d’entretien 🎧",
            projectID: projectReading.id,
            estimatedSessions: 0
        )
        unestimatedTask.position = 2
        let unassignedTask = FocusTask(
            title: "Trier les idées rapides sans projet",
            projectID: nil,
            estimatedSessions: 2
        )
        unassignedTask.position = 3
        let completedTask = FocusTask(
            title: "Exporter le bilan trimestriel ✅",
            projectID: projectProduct.id,
            estimatedSessions: 3,
            position: 4,
            completedAt: .now
        )
        for task in [primaryTask, longTask, unestimatedTask, unassignedTask, completedTask] {
            container.mainContext.insert(task)
        }

        let calendar = Calendar.current
        let sampleProjects = [projectWriting, projectProduct, projectReading]
        let sampleTasks = [primaryTask, longTask, unestimatedTask, unassignedTask]
        for offset in 0..<220 where offset % 4 != 0 {
            let baseDate = calendar.date(byAdding: .day, value: -offset, to: .now) ?? .now
            let date = calendar.date(bySettingHour: 9 + (offset % 10), minute: (offset * 13) % 60, second: 0, of: baseDate) ?? baseDate
            let chosenProject = sampleProjects[offset % sampleProjects.count]
            let chosenTask = sampleTasks[offset % sampleTasks.count]
            let title = offset % 3 == 0 ? "Écriture du chapitre" : (offset % 3 == 1 ? "Revue d’architecture SwiftUI" : "Notes de synthèse ✨")
            let session = PomodoroSession(
                title: title,
                startedAt: date,
                durationMinutes: [25, 45, 50, 90][offset % 4],
                sessionID: UUID()
            )
            container.mainContext.insert(session)
            container.mainContext.insert(
                SessionOrganization(
                    sessionID: try #require(session.sessionID),
                    taskID: chosenTask.id,
                    projectID: chosenProject.id,
                    projectName: chosenProject.name
                )
            )
        }
        try container.mainContext.save()

        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-phase06-controlled")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        print("PHASE06_RENDERS=\(root.path)")

        func render<V: View>(
            _ view: V,
            name: String,
            size: CGSize = CGSize(width: 402, height: 874),
            dark: Bool = false,
            language: String = "fr",
            type: DynamicTypeSize = .large,
            opaque: Bool = false,
            contrast: Bool = false
        ) async throws {
            let content = view.modelContainer(container).defaultAppStorage(defaults)
                .environment(\.locale, Locale(identifier: language))
                .environment(\.dynamicTypeSize, type)
                .environment(\.aevoraPalette, AevoraPalette(
                    colorScheme: dark ? .dark : .light,
                    increasedContrast: contrast,
                    reduceTransparency: opaque
                ))
                .aevoraSceneTheme(appearanceMode: dark ? 2 : 1)
            let controller = UIHostingController(rootView: content)
            controller.overrideUserInterfaceStyle = dark ? .dark : .light
            let window = UIWindow(frame: CGRect(origin: .zero, size: size))
            window.rootViewController = controller
            window.isHidden = false
            controller.view.frame = window.bounds
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(160))
            controller.view.layoutIfNeeded()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            let image = renderer.image { _ in
                controller.view.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true)
            }
            window.isHidden = true
            let data = try #require(image.pngData())
            #expect(image.size == size)
            #expect(data.count > 1_000)
            let url = root.appendingPathComponent(name + ".png")
            try data.write(to: url)
            Attachment.record(data, named: name + ".png")
        }

        let sampleCompletion = CompletedFocusInterval(
            id: UUID(),
            startedAt: .now.addingTimeInterval(-1500),
            completedAt: .now,
            durationMinutes: 25,
            calendarEventIdentifier: nil,
            title: "Écriture du chapitre"
        )

        func focus(_ state: TimerState, pending: Bool = false, readyTitle: String = "") -> some View {
            let running = state == .focusing || state == .takingBreak
            return FocusScreen(
                focusMinutes: .constant(25),
                deadline: running ? .now.addingTimeInterval(1125) : nil,
                presentation: FocusPresentation(
                    state: state,
                    hasPendingCompletion: pending,
                    remainingSeconds: 1125,
                    deadline: running ? .now.addingTimeInterval(1125) : nil,
                    focusMinutes: 25,
                    breakMinutes: 5,
                    progress: 0.25,
                    sessionTitle: state == .ready ? readyTitle : "Écriture du chapitre"
                ),
                cycle: nil,
                completedFocusCount: 0,
                completion: state.isBreak && !pending ? sampleCompletion : nil,
                taskName: .constant(state == .ready ? readyTitle : "Écriture du chapitre"),
                onStartPause: {},
                onReset: {},
                onNewFocus: {},
                onSelectProfile: { _ in },
                onOpenSettings: {}
            )
        }

        let settingsView = SettingsScreen(
            focusMinutes: .constant(25),
            breakMinutes: .constant(5),
            appearanceMode: .constant(0),
            calendarEnabled: .constant(false),
            calendarBreaksEnabled: .constant(true),
            selectedCalendarIdentifier: .constant(""),
            calendarManager: CalendarManager(),
            notificationsEnabled: .constant(false),
            notificationManager: NotificationManager.shared
        )

        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            for (name, state) in [
                ("ready", TimerState.ready),
                ("active", .focusing),
                ("paused", .focusPaused),
                ("recovery-ready", .breakReady),
                ("recovery-active", .takingBreak),
                ("recovery-paused", .breakPaused)
            ] {
                try await render(focus(state), name: "controlled-focus-\(name)-\(mode)", dark: dark)
            }
            defaults.set(true, forKey: "immersionAutomatically")
            try await render(focus(.focusing), name: "controlled-focus-immersed-\(mode)", dark: dark)
            defaults.set(false, forKey: "immersionAutomatically")
            defaults.set(primaryTask.id.uuidString, forKey: "selectedFocusTaskID")
            try await render(
                focus(.ready, readyTitle: primaryTask.title),
                name: "controlled-focus-ready-context-\(mode)",
                dark: dark
            )
            defaults.set("", forKey: "selectedFocusTaskID")

            try await render(focus(.breakReady, pending: true), name: "controlled-focus-save-error-\(mode)", dark: dark)
            try await render(TaskQueueScreen(canPrepare: true, onSelect: { _ in }), name: "controlled-tasks-\(mode)", dark: dark)
            try await render(HistoryScreen(), name: "controlled-history-overview-\(mode)", dark: dark)
            try await render(HistoryScreen(initiallyShowsSessions: true), name: "controlled-history-sessions-\(mode)", dark: dark)
            try await render(settingsView, name: "controlled-settings-\(mode)", dark: dark)
            try await render(
                TaskWorkspaceInspector(
                    task: primaryTask,
                    projectName: projectWriting.name,
                    completedSessions: 3,
                    recordedMinutes: 135,
                    canPrepare: true,
                    onPrepare: {},
                    onEdit: {},
                    onToggleCompleted: {}
                ),
                name: "controlled-task-detail-\(mode)",
                dark: dark
            )
            try await render(LabPhoneFocusScreen(state: .ready), name: "reference-designlab-focus-ready-\(mode)", dark: dark)
        }

        for (name, size) in [
            ("small", CGSize(width: 375, height: 667)),
            ("17e", CGSize(width: 390, height: 844)),
            ("large", CGSize(width: 440, height: 956)),
            ("landscape", CGSize(width: 874, height: 402))
        ] {
            try await render(focus(.ready), name: "controlled-focus-ready-\(name)", size: size)
            try await render(focus(.focusing), name: "controlled-focus-active-\(name)", size: size)
            try await render(focus(.breakReady), name: "controlled-focus-recovery-ready-\(name)", size: size)
        }
        try await render(
            focus(.ready, readyTitle: "Préparer et finaliser l’audit ergonomique complet sur iPhone avec titre exceptionnellement long pour vérifier le défilement conditionnel"),
            name: "controlled-focus-ready-long-title",
            size: CGSize(width: 375, height: 667)
        )

        for (name, type) in [
            ("ax3", DynamicTypeSize.accessibility3),
            ("ax4", .accessibility4),
            ("ax5", .accessibility5)
        ] {
            for language in ["fr", "de", "zh-Hans"] {
                try await render(focus(.ready), name: "controlled-focus-ready-\(name)-\(language)", language: language, type: type)
                try await render(
                    TaskQueueScreen(canPrepare: true, onSelect: { _ in }),
                    name: "controlled-tasks-\(name)-\(language)",
                    language: language,
                    type: type
                )
            }
        }

        for language in ["fr", "de", "zh-Hans"] {
            try await render(
                HistoryScreen(),
                name: "controlled-history-overview-\(language)",
                language: language
            )
            try await render(
                settingsView,
                name: "controlled-settings-ax5-\(language)",
                dark: language == "de",
                language: language,
                type: .accessibility5
            )
        }

        try await render(focus(.focusPaused), name: "controlled-palette-opaque-increased-contrast", opaque: true, contrast: true)
    }
}
#endif
