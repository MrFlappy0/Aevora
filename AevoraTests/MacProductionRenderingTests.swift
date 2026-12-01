#if os(macOS) && !SWIFT_PACKAGE && DEBUG
import SwiftUI
import SwiftData
import Testing
@testable import Aevora

/// Controlled AppKit renders of the actual production view types. These are not
/// screenshots of the menu-bar process and do not certify interactive/macOS behavior.
@Suite @MainActor
struct MacProductionRenderingTests {
    @Test func productionSurfacesRenderUsingOnlyIsolatedFixtures() throws {
        let suite = "Phase04Rendering.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(25, forKey: "focusMinutes")
        defaults.set(5, forKey: "breakMinutes")
        defaults.set(120, forKey: "dailyFocusGoalMinutes")
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self),
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let aevoraProject = FocusProject(name: "Aevora")
        let researchProject = FocusProject(name: "Recherche produit")
        container.mainContext.insert(aevoraProject)
        container.mainContext.insert(researchProject)
        container.mainContext.insert(FocusTask(title: "Préparer une journée de travail sereine", projectID: aevoraProject.id, position: 0))
        container.mainContext.insert(FocusTask(title: "Affiner le Mini Player horizontal", projectID: aevoraProject.id, position: 1))
        container.mainContext.insert(FocusTask(title: "Synthèse des retours macOS", projectID: researchProject.id, position: 2))
        container.mainContext.insert(PomodoroSession(title: "Revue de l’architecture macOS", startedAt: .now.addingTimeInterval(-7200), durationMinutes: 50))
        container.mainContext.insert(PomodoroSession(title: "Polissage des surfaces de menu", startedAt: .now.addingTimeInterval(-3600), durationMinutes: 25))
        try container.mainContext.save()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-phase04-controlled").path
        print("PHASE04_RENDERS=\(root)")
        try FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            defaults.removeObject(forKey: "pomodoro.activeTimer.v1")
            defaults.set(try JSONEncoder().encode(["Préparer une journée de travail sereine"]), forKey: "pinnedFocusTasks.v1")
            let timer = TimerSessionModel(defaults: defaults)
            let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
            let draft = FocusPreparationDraft(
                title: "Préparer une journée de travail sereine",
                projectID: aevoraProject.id,
                profileID: "deep-work",
                minutes: 50
            )
            func render<V: View>(
                _ view: V,
                name: String,
                height: CGFloat = 600,
                width: CGFloat = 348,
                in targetContainer: ModelContainer = container
            ) throws {
                let path = "\(root)/\(name)_\(mode).png"
                try DesignLabMacRenderer.render(
                    view.foregroundStyle(AevoraPalette(colorScheme: dark ? .dark : .light).textPrimary)
                        .background(AevoraPalette(colorScheme: dark ? .dark : .light).surfacePrimary)
                        .modelContainer(targetContainer).defaultAppStorage(defaults)
                        .aevoraSceneTheme(appearanceMode: dark ? 2 : 1),
                    size: CGSize(width: width, height: height), dark: dark, outputPath: path
                )
                Attachment.record(try Data(contentsOf: URL(fileURLWithPath: path)), named: "\(name)_\(mode).png")
                let attributes = try FileManager.default.attributesOfItem(atPath: path)
                #expect((attributes[.size] as? Int ?? 0) > 1_000)
            }
            try render(LabMenuBarCommandCenter(state: .ready), name: "reference_designlab_menu", height: 600)
            try render(LabMiniPlayerView(expanded: false, state: .focusing), name: "reference_designlab_mini_compact", height: 96, width: 300)
            try render(LabMiniPlayerView(expanded: true, state: .focusPaused), name: "reference_designlab_mini", height: 390, width: 346)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                .environment(\.locale, Locale(identifier: "fr")), name: "menu_ready")
            for language in ["fr", "de", "zh-Hans"] {
                try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                    .environment(\.locale, Locale(identifier: language)), name: "menu_ready_\(language)")
                try render(MenuPreparationView(draft: .constant(draft), initialSection: .profiles)
                    .environment(\.locale, Locale(identifier: language)).padding(16), name: "profiles_\(language)", height: 450)
            }
            for (section, name) in [(MenuPreparationView.Section.duration, "duration"), (.profiles, "profiles"), (.tasks, "tasks")] {
                try render(MenuPreparationView(draft: .constant(draft), initialSection: section)
                    .environment(\.locale, Locale(identifier: "fr")).padding(16),
                           name: name, height: 450)
            }
            let start = Date.now
            #expect(try coordinator.execute(try draft.startCommand(profiles: FocusProfile.defaults, breakMinutes: 10),
                                        context: .init(now: start), in: container.mainContext).didExecute)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                .environment(\.locale, Locale(identifier: "fr")), name: "menu_active")
            _ = try coordinator.execute(.pause, in: container.mainContext)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                .environment(\.locale, Locale(identifier: "fr")), name: "menu_paused")
            let presentation = FocusPresentation(session: timer, focusMinutes: 25, breakMinutes: 5)
            try render(MacFocusControls(coordinator: coordinator, presentation: presentation, draft: draft,
                                       confirmation: FocusSurfaceConfirmation(timer: timer))
                .environment(\.locale, Locale(identifier: "fr")).padding(16),
                       name: "confirmation", height: 280)
            defaults.set(false, forKey: "miniTimerExpanded.v1")
            try render(MiniTimerView(coordinator: coordinator)
                .environment(\.locale, Locale(identifier: "fr")), name: "mini_compact", height: 96, width: 300)
            try render(MiniTimerView(coordinator: coordinator)
                .environment(\.locale, Locale(identifier: "fr"))
                .environment(\.dynamicTypeSize, .accessibility3), name: "mini_compact_ax5", height: 390, width: 346)
            defaults.set(true, forKey: "miniTimerExpanded.v1")
            try render(MiniTimerView(coordinator: coordinator)
                .environment(\.locale, Locale(identifier: "fr")), name: "mini_expanded", height: 390, width: 346)
            _ = timer.finishFocusEarly(at: start.addingTimeInterval(61), breakMinutes: 5)
            coordinator.appMessage = String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. ", locale: Locale(identifier: "fr"))
                + "Validation isolée : espace disque indisponible."
            let pending = FocusPresentation(session: timer, focusMinutes: 25, breakMinutes: 5)
            #expect(pending.primaryAction == .retrySave)
            #expect(!pending.canExtendByFiveMinutes && !pending.canPrepareTaskOrProfile)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                .environment(\.locale, Locale(identifier: "fr")), name: "menu_pending")
            try render(MiniTimerView(coordinator: coordinator)
                .environment(\.locale, Locale(identifier: "fr")), name: "mini_pending", height: 550, width: 346)
            try render(MiniTimerView(coordinator: coordinator)
                .environment(\.locale, Locale(identifier: "fr"))
                .environment(\.aevoraPalette, AevoraPalette(colorScheme: dark ? .dark : .light,
                                                          increasedContrast: true, reduceTransparency: true)),
                       name: "mini_pending_opaque", height: 550, width: 346)
            if let id = timer.pendingCompletion?.id { _ = timer.acknowledgeCompletion(id: id) }
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                .environment(\.locale, Locale(identifier: "fr")), name: "menu_break")
            #expect(try coordinator.execute(.resume, in: container.mainContext).didExecute)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                .environment(\.locale, Locale(identifier: "fr")), name: "menu_break_active")

            // Daily summary 7 edge-case renders
            let calendar = Calendar(identifier: .gregorian)
            let todayAnchor = calendar.startOfDay(for: Date()).addingTimeInterval(12 * 3600)
            func makeSummaryContainer(_ entries: [(String, Date, Int)]) throws -> ModelContainer {
                let c = try ModelContainer(
                    for: Schema(versionedSchema: PomodoroSchemaV2.self),
                    configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
                )
                for (title, date, mins) in entries {
                    c.mainContext.insert(PomodoroSession(title: title, startedAt: date, durationMinutes: mins))
                }
                try c.mainContext.save()
                return c
            }
            let summaryScenarios: [(String, [(String, Date, Int)], Date)] = [
                ("summary_0_empty", [], todayAnchor),
                ("summary_1_partial", [
                    ("Revue architecture", todayAnchor.addingTimeInterval(-3600), 30),
                    ("Tests unitaires", todayAnchor.addingTimeInterval(-1800), 25),
                ], todayAnchor),
                ("summary_2_reached", [
                    ("Bloc profond matin", todayAnchor.addingTimeInterval(-7200), 50),
                    ("Revue interface macOS", todayAnchor.addingTimeInterval(-3600), 45),
                    ("Corrections finales", todayAnchor.addingTimeInterval(-1200), 25),
                ], todayAnchor),
                ("summary_3_exceeded", [
                    ("Bloc 1", todayAnchor.addingTimeInterval(-10800), 50),
                    ("Bloc 2", todayAnchor.addingTimeInterval(-7200), 50),
                    ("Bloc 3", todayAnchor.addingTimeInterval(-3600), 40),
                    ("Bloc 4", todayAnchor.addingTimeInterval(-1200), 25),
                ], todayAnchor),
                ("summary_4_multiple", (0..<6).map { i in
                    ("Session \(i + 1)", todayAnchor.addingTimeInterval(Double(-i * 1800)), 25)
                }, todayAnchor),
                ("summary_6_day_rollover", [
                    ("Session tardive avant minuit", calendar.startOfDay(for: Date()).addingTimeInterval(-60), 45),
                ], calendar.startOfDay(for: Date()).addingTimeInterval(60)),
            ]
            for (name, rows, refDate) in summaryScenarios {
                let sc = try makeSummaryContainer(rows)
                try render(
                    MenuDailySummary(referenceDate: refDate, onOpenHistory: {})
                        .environment(\.locale, Locale(identifier: "fr"))
                        .padding(16),
                    name: name,
                    height: 92,
                    width: 348,
                    in: sc
                )
            }
            _ = try coordinator.execute(.abandonAndReset(), in: container.mainContext)
            let longDraft = FocusPreparationDraft(
                title: "Finaliser la revue indépendante du Mini Player horizontal, des séparateurs fins et de l’accessibilité VoiceOver",
                minutes: 50
            )
            #expect(try coordinator.execute(try longDraft.startCommand(profiles: [], breakMinutes: 10),
                                        context: .init(now: .now), in: container.mainContext).didExecute)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(longDraft))
                .environment(\.locale, Locale(identifier: "fr")), name: "summary_5_long_title")
        }
    }
}

extension MacProductionRenderingTests {
    @Test func phase05WorkspaceRendersWithSyntheticData() throws {
        let suite = "Phase05Rendering.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(25, forKey: "focusMinutes")
        defaults.set(5, forKey: "breakMinutes")
        defaults.set(120, forKey: "dailyFocusGoalMinutes")
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let project = FocusProject(name: "Design & recherche")
        container.mainContext.insert(project)
        for (index, title) in ["Préparer la présentation de l’équipe", "Étudier les retours et organiser les prochaines étapes", "Recherche approfondie — 集中と創造 ✨"].enumerated() {
            container.mainContext.insert(FocusTask(title: title, projectID: index == 2 ? nil : project.id, estimatedSessions: index + 2, position: index))
        }
        for index in 0..<90 {
            let id = UUID()
            container.mainContext.insert(PomodoroSession(title: index % 2 == 0 ? "Recherche produit" : "Conception du workspace", startedAt: .now.addingTimeInterval(-Double(index) * 28800), durationMinutes: index % 3 == 0 ? 50 : 25, sessionID: id))
            container.mainContext.insert(SessionOrganization(sessionID: id, projectID: project.id, projectName: project.name))
        }
        try container.mainContext.save()
        let inspectedTask = try #require(container.mainContext.fetch(FetchDescriptor<FocusTask>()).first)
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-phase05-controlled").path
        print("PHASE05_RENDERS=\(root)")
        for dark in [false, true] {
            func render<V: View>(_ view: V, _ name: String, _ size: CGSize) throws {
                let path = "\(root)/\(name)_\(dark ? "dark" : "light").png"
                try DesignLabMacRenderer.render(view.modelContainer(container).defaultAppStorage(defaults)
                    .environment(\.locale, Locale(identifier: "fr"))
                    .aevoraSceneTheme(appearanceMode: dark ? 2 : 1), size: size, dark: dark, outputPath: path)
                Attachment.record(try Data(contentsOf: URL(fileURLWithPath: path)), named: "\(name).png")
            }
            for (name, width, height) in [("compact", 480.0, 440.0), ("standard", 700.0, 650.0), ("extended", 980.0, 710.0)] {
                for state in [TimerState.ready, .focusing, .focusPaused, .takingBreak, .breakPaused, .breakReady] {
                    let presentation = FocusPresentation(state: state, hasPendingCompletion: false, remainingSeconds: [TimerState.takingBreak, .breakPaused, .breakReady].contains(state) ? 300 : 1500, deadline: nil, focusMinutes: 25, breakMinutes: 5, progress: 0.6, sessionTitle: "Préparer la présentation")
                    try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: presentation, cycle: nil, completedFocusCount: 0, completion: nil, taskName: .constant("Préparer la présentation"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_\(name)_\(state.rawValue)", CGSize(width: width, height: height))
                }
            }
            for (name, state, pending, accessibility) in [("pending_save", TimerState.breakReady, true, false), ("accessibility", .ready, false, true), ("immersion", .focusing, false, false)] {
                defaults.set(name == "immersion", forKey: "immersionAutomatically")
                let presentation = FocusPresentation(state: state, hasPendingCompletion: pending, remainingSeconds: pending ? 0 : 1500, deadline: nil, focusMinutes: 25, breakMinutes: 5, progress: pending ? 0 : 0.6, sessionTitle: "Préparer la présentation de l’équipe — 集中 ✨")
                try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: presentation, cycle: nil, completedFocusCount: 0, completion: nil, taskName: .constant("Préparer la présentation de l’équipe — 集中 ✨"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {})
                    .environment(\.dynamicTypeSize, accessibility ? .accessibility5 : .large), "focus_\(name)", CGSize(width: 900, height: 700))
            }
            defaults.set(false, forKey: "immersionAutomatically")
            try render(TaskQueueScreen(canPrepare: true, onSelect: { _ in }), "tasks", CGSize(width: 980, height: 710))
            try render(HistoryScreen(), "history_overview", CGSize(width: 980, height: 710))
            try render(HistoryScreen(initiallyShowsSessions: true), "history_sessions", CGSize(width: 980, height: 710))
            try render(TaskWorkspaceInspector(task: inspectedTask, projectName: project.name, completedSessions: 0, recordedMinutes: 0, canPrepare: true, onPrepare: {}, onEdit: {}, onToggleCompleted: {}), "task_inspector", CGSize(width: 320, height: 600))
            try render(MacSettingsRoot(), "settings", CGSize(width: 820, height: 620))
            try render(LabMacFocusWorkspace(mode: .extended, state: .ready), "reference_designlab", CGSize(width: 1180, height: 760))
        }
    }
}
#endif
