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
        container.mainContext.insert(FocusProject(name: "Aevora"))
        container.mainContext.insert(FocusTask(title: "Préparer une journée de travail sereine"))
        try container.mainContext.save()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-phase04-controlled").path
        print("PHASE04_RENDERS=\(root)")
        try FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
        for dark in [false, true] {
            let mode = dark ? "dark" : "light"
            defaults.removeObject(forKey: "pomodoro.activeTimer.v1")
            let timer = TimerSessionModel(defaults: defaults)
            let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
            let draft = FocusPreparationDraft(title: "Préparer une journée de travail sereine", minutes: 25)
            func render<V: View>(_ view: V, name: String, height: CGFloat = 600, width: CGFloat = 348) throws {
                let path = "\(root)/\(name)_\(mode).png"
                try DesignLabMacRenderer.render(
                    view.foregroundStyle(AevoraPalette(colorScheme: dark ? .dark : .light).textPrimary)
                        .background(AevoraPalette(colorScheme: dark ? .dark : .light).surfacePrimary)
                        .modelContainer(container).defaultAppStorage(defaults)
                        .aevoraSceneTheme(appearanceMode: dark ? 2 : 1),
                    size: CGSize(width: width, height: height), dark: dark, outputPath: path
                )
                Attachment.record(try Data(contentsOf: URL(fileURLWithPath: path)), named: "\(name)_\(mode).png")
                let attributes = try FileManager.default.attributesOfItem(atPath: path)
                #expect((attributes[.size] as? Int ?? 0) > 1_000)
            }
            try render(LabMenuBarCommandCenter(state: .ready), name: "reference_designlab_menu", height: 600)
            try render(LabMiniPlayerView(expanded: true, state: .focusPaused), name: "reference_designlab_mini", height: 390, width: 346)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft)), name: "menu_ready")
            for language in ["de", "zh-Hans"] {
                try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft))
                    .environment(\.locale, Locale(identifier: language)), name: "menu_ready_\(language)")
                try render(MenuPreparationView(draft: .constant(draft), initialSection: .profiles)
                    .environment(\.locale, Locale(identifier: language)).padding(16), name: "profiles_\(language)", height: 450)
            }
            for (section, name) in [(MenuPreparationView.Section.duration, "duration"), (.profiles, "profiles"), (.tasks, "tasks")] {
                try render(MenuPreparationView(draft: .constant(draft), initialSection: section).padding(16),
                           name: name, height: 450)
            }
            let start = Date.now
            #expect(try coordinator.execute(try draft.startCommand(profiles: [], breakMinutes: 5),
                                        context: .init(now: start), in: container.mainContext).didExecute)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft)), name: "menu_active")
            _ = try coordinator.execute(.pause, in: container.mainContext)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft)), name: "menu_paused")
            let presentation = FocusPresentation(session: timer, focusMinutes: 25, breakMinutes: 5)
            try render(MacFocusControls(coordinator: coordinator, presentation: presentation, draft: draft,
                                       confirmation: FocusSurfaceConfirmation(timer: timer)).padding(16),
                       name: "confirmation", height: 280)
            defaults.set(false, forKey: "miniTimerExpanded.v1")
            try render(MiniTimerView(coordinator: coordinator), name: "mini_compact", height: 210, width: 286)
            defaults.set(true, forKey: "miniTimerExpanded.v1")
            try render(MiniTimerView(coordinator: coordinator), name: "mini_expanded", height: 390, width: 346)
            _ = timer.finishFocusEarly(at: start.addingTimeInterval(61), breakMinutes: 5)
            coordinator.appMessage = String(localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. ") + "Validation isolée : espace disque indisponible."
            let pending = FocusPresentation(session: timer, focusMinutes: 25, breakMinutes: 5)
            #expect(pending.primaryAction == .retrySave)
            #expect(!pending.canExtendByFiveMinutes && !pending.canPrepareTaskOrProfile)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft)), name: "menu_pending")
            try render(MiniTimerView(coordinator: coordinator), name: "mini_pending", height: 550, width: 346)
            try render(MiniTimerView(coordinator: coordinator)
                .environment(\.aevoraPalette, AevoraPalette(colorScheme: dark ? .dark : .light,
                                                          increasedContrast: true, reduceTransparency: true)), name: "mini_pending_opaque", height: 550, width: 346)
            if let id = timer.pendingCompletion?.id { _ = timer.acknowledgeCompletion(id: id) }
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft)), name: "menu_break")
            #expect(try coordinator.execute(.resume, in: container.mainContext).didExecute)
            try render(MenuTimerView(coordinator: coordinator, draft: .constant(draft)), name: "menu_break_active")
        }
    }
}
#endif
