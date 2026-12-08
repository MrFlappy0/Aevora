#if os(macOS) && !SWIFT_PACKAGE && DEBUG
import SwiftUI
import SwiftData
import Testing
import AppKit
@testable import Aevora

/// Controlled AppKit renders of the actual production view types. These are not
/// screenshots of the menu-bar process and do not certify interactive/macOS behavior.
@Suite @MainActor
struct MacProductionRenderingTests {
    @Test func ergonomicsSettingsAndICloudRenderAtNarrowWidths() throws {
        for symbol in ["timer", "checklist", "clock", "gearshape", "calendar", "calendar.badge.plus",
                       "calendar.badge.clock", "calendar.badge.exclamationmark", "checkmark.circle", "icloud",
                       "icloud.slash", "exclamationmark.icloud", "arrow.triangle.2.circlepath.icloud", "checkmark.icloud"] {
            #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil)
        }
        let suite = "ErgonomicsRendering.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV3.self),
            migrationPlan: PomodoroMigrationPlan.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-ergonomics-renders")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        func render<V: View>(_ view: V, name: String, dark: Bool, width: CGFloat, language: String) throws {
            let path = root.appendingPathComponent(name + ".png").path
            try DesignLabMacRenderer.render(
                view.modelContainer(container).defaultAppStorage(defaults)
                    .environment(\.locale, Locale(identifier: language))
                    .aevoraSceneTheme(appearanceMode: dark ? 2 : 1),
                size: CGSize(width: width, height: 840), dark: dark, outputPath: path)
            Attachment.record(try Data(contentsOf: URL(fileURLWithPath: path)), named: name + ".png")
        }
        for dark in [false, true] {
            try render(SettingsScreen(focusMinutes: .constant(25), breakMinutes: .constant(5),
                appearanceMode: .constant(dark ? 2 : 1), calendarEnabled: .constant(false),
                calendarBreaksEnabled: .constant(false), calendarIncludeSessionNotes: .constant(false),
                selectedCalendarIdentifier: .constant(""),
                calendarManager: CalendarManager(), notificationsEnabled: .constant(false),
                notificationManager: NotificationManager()), name: "settings_\(dark ? "dark_de" : "light_en")",
                dark: dark, width: 720, language: dark ? "de" : "en")
            try render(NavigationStack { CloudSyncScreen(sync: CloudSyncService(defaults: defaults)) }, name: "icloud_\(dark ? "dark" : "light")",
                dark: dark, width: 500, language: "en")
        }
    }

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
            coordinator.appMessage = String(
                localized: "La session est terminée, mais son enregistrement a échoué. Réessaie pour la conserver. ",
                bundle: Bundle.aevoraLocalized(for: Locale(identifier: "fr")),
                locale: Locale(identifier: "fr")
            )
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
        defaults.set(600, forKey: "weeklyFocusGoalMinutes")
        defaults.set("1,7", forKey: "restWeekdays.v1")
        let container = try ModelContainer(for: Schema(versionedSchema: PomodoroSchemaV2.self), configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))

        let projectDesign = FocusProject(name: "Design & recherche")
        let projectArch = FocusProject(name: "Architecture Swift")
        let projectProduct = FocusProject(name: "Produit iOS & Mac")
        let projectWriting = FocusProject(name: "Écriture & veille")
        for proj in [projectDesign, projectArch, projectProduct, projectWriting] {
            container.mainContext.insert(proj)
        }

        let taskFixtures: [(title: String, project: FocusProject?, estimate: Int, completedAt: Date?)] = [
            ("Préparer la présentation de l’équipe", projectDesign, 4, nil),
            ("Étudier les retours et organiser les prochaines étapes", projectProduct, 3, nil),
            ("Recherche approfondie — 集中と創造 ✨", nil, 5, nil),
            ("Finaliser l’ergonomie du workspace macOS, l’inspecteur et la lisibilité AX5 ✨", projectArch, 6, nil),
            ("Auditer la latence SwiftData sur 50 000 sessions", projectArch, 2, Date.now.addingTimeInterval(-86_400)),
            ("Polir les contrastes Light/Dark et la hiérarchie des cartes", projectDesign, 3, Date.now.addingTimeInterval(-172_800)),
            ("Rédiger la synthèse produit trimestrielle", projectWriting, 0, nil),
            ("Relire les localisations DE / ZH-Hans", projectProduct, 2, nil),
        ]
        var insertedTasks: [FocusTask] = []
        for (index, item) in taskFixtures.enumerated() {
            let task = FocusTask(
                title: item.title,
                projectID: item.project?.id,
                estimatedSessions: item.estimate,
                position: index,
                completedAt: item.completedAt
            )
            container.mainContext.insert(task)
            insertedTasks.append(task)
        }
        let inspectedTask = insertedTasks[0]
        defaults.set(inspectedTask.id.uuidString, forKey: "selectedFocusTaskID")

        let calendar = Calendar(identifier: .gregorian)
        let todayStart = calendar.startOfDay(for: .now)
        // Varied daily schedules: today exceeds 120 min goal (140 min), day -2 and day -5 intentionally empty, varied durations & start hours.
        let dailyPlan: [(dayOffset: Int, slots: [(hour: Int, minutes: Int, title: String, project: FocusProject?, task: FocusTask?)])] = [
            (0, [(9, 50, "Préparer la présentation de l’équipe", projectDesign, inspectedTask),
                 (11, 45, "Finaliser l’ergonomie du workspace macOS", projectArch, insertedTasks[3]),
                 (14, 45, "Recherche approfondie — 集中と創造 ✨", projectProduct, insertedTasks[2])]),
            (-1, [(8, 25, "Revue des contrastes et espacements", projectDesign, insertedTasks[5]),
                  (10, 50, "Auditer la latence SwiftData", projectArch, insertedTasks[4]),
                  (16, 30, "Étudier les retours et organiser les prochaines étapes", projectProduct, insertedTasks[1])]),
            // -2 intentionally empty
            (-3, [(9, 60, "Bloc profond · Architecture Swift", projectArch, insertedTasks[3]),
                  (15, 25, "Synthèse des retours macOS", projectWriting, insertedTasks[6])]),
            (-4, [(10, 45, "Préparer la présentation de l’équipe", projectDesign, inspectedTask),
                  (14, 50, "Polir les contrastes Light/Dark", projectDesign, insertedTasks[5]),
                  (20, 20, "Relire les localisations DE / ZH-Hans", projectProduct, insertedTasks[7])]),
            // -5 intentionally empty
            (-6, [(11, 35, "Recherche approfondie — 集中と創造 ✨", nil, insertedTasks[2]),
                  (17, 15, "Revue rapide", projectWriting, nil)]),
            (-8, [(9, 50, "Préparer la présentation de l’équipe", projectDesign, inspectedTask),
                  (13, 40, "Conception du workspace", projectArch, nil)]),
            (-11, [(10, 25, "Tests d’accessibilité", projectProduct, nil),
                   (15, 55, "Atelier Design System", projectDesign, nil)]),
            (-15, [(8, 45, "Analyse des performances", projectArch, insertedTasks[4])]),
            (-22, [(14, 60, "Planification trimestrielle", projectWriting, nil)]),
            (-34, [(11, 50, "Prototypage cadran signature", projectDesign, nil)]),
            (-52, [(16, 35, "Revue Swift Charts", projectProduct, nil)]),
            (-78, [(10, 45, "Architecture de persistance", projectArch, nil)]),
        ]
        for dayEntry in dailyPlan {
            let baseDay = calendar.date(byAdding: .day, value: dayEntry.dayOffset, to: todayStart) ?? todayStart
            for slot in dayEntry.slots {
                let start = calendar.date(bySettingHour: slot.hour, minute: 15, second: 0, of: baseDay) ?? baseDay
                let sessionID = UUID()
                container.mainContext.insert(PomodoroSession(title: slot.title, startedAt: start, durationMinutes: slot.minutes, sessionID: sessionID))
                if slot.project != nil || slot.task != nil {
                    container.mainContext.insert(SessionOrganization(
                        sessionID: sessionID,
                        taskID: slot.task?.id,
                        projectID: slot.project?.id,
                        projectName: slot.project?.name ?? ""
                    ))
                }
            }
        }

        // Add trashed sessions so Trash workspace is verifiable too.
        for trashIndex in 0..<2 {
            let trashID = UUID()
            container.mainContext.insert(PomodoroSession(
                title: trashIndex == 0 ? "Brouillon supprimé par erreur" : "Ancienne session d’essai",
                startedAt: .now.addingTimeInterval(-Double(trashIndex + 1) * 5_400),
                durationMinutes: trashIndex == 0 ? 30 : 15,
                sessionID: trashID
            ))
            container.mainContext.insert(SessionOrganization(
                sessionID: trashID,
                projectID: projectDesign.id,
                projectName: projectDesign.name,
                deletedAt: .now.addingTimeInterval(-600)
            ))
        }

        try container.mainContext.save()
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-phase05-controlled").path
        print("PHASE05_RENDERS=\(root)")
        try FileManager.default.createDirectory(atPath: root, withIntermediateDirectories: true)
        let cycle = TimerCycle(sessionsBeforeLongBreak: 4, longBreakMinutes: 15)

        for dark in [false, true] {
            func render<V: View>(
                _ view: V,
                _ name: String,
                _ size: CGSize,
                locale: String = "fr",
                increasedContrast: Bool = false,
                reduceTransparency: Bool = false
            ) throws {
                let path = "\(root)/\(name)_\(dark ? "dark" : "light").png"
                let base = view.modelContainer(container).defaultAppStorage(defaults)
                    .environment(\.locale, Locale(identifier: locale))
                    .aevoraSceneTheme(appearanceMode: dark ? 2 : 1)
                if increasedContrast || reduceTransparency {
                    try DesignLabMacRenderer.render(
                        base.environment(\.aevoraPalette, AevoraPalette(
                            colorScheme: dark ? .dark : .light,
                            increasedContrast: increasedContrast,
                            reduceTransparency: reduceTransparency
                        )),
                        size: size,
                        dark: dark,
                        outputPath: path
                    )
                } else {
                    try DesignLabMacRenderer.render(base, size: size, dark: dark, outputPath: path)
                }
                Attachment.record(try Data(contentsOf: URL(fileURLWithPath: path)), named: "\(name)_\(dark ? "dark" : "light").png")
                let attributes = try FileManager.default.attributesOfItem(atPath: path)
                #expect((attributes[.size] as? Int ?? 0) > 1_000)
            }

            for (name, width, height) in [("compact", 480.0, 440.0), ("standard", 700.0, 650.0), ("extended", 980.0, 710.0)] {
                for state in [TimerState.ready, .focusing, .focusPaused, .takingBreak, .breakPaused, .breakReady] {
                    let presentation = FocusPresentation(state: state, hasPendingCompletion: false, remainingSeconds: [TimerState.takingBreak, .breakPaused, .breakReady].contains(state) ? 300 : 1500, deadline: nil, focusMinutes: 25, breakMinutes: 5, progress: 0.6, sessionTitle: "Préparer la présentation")
                    try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: presentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_\(name)_\(state.rawValue)", CGSize(width: width, height: height))
                }
            }

            let extendedReadyPresentation = FocusPresentation(state: .ready, hasPendingCompletion: false, remainingSeconds: 1500, deadline: nil, focusMinutes: 25, breakMinutes: 5, progress: 1.0, sessionTitle: "Préparer la présentation de l’équipe")
            try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: extendedReadyPresentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation de l’équipe"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_extended_1180_ready", CGSize(width: 1180, height: 760))

            let extendedActivePresentation = FocusPresentation(state: .focusing, hasPendingCompletion: false, remainingSeconds: 1125, deadline: .now.addingTimeInterval(1125), focusMinutes: 25, breakMinutes: 5, progress: 0.75, sessionTitle: "Préparer la présentation de l’équipe")
            try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: extendedActivePresentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation de l’équipe"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_extended_1180_active", CGSize(width: 1180, height: 760))

            let extendedPausedPresentation = FocusPresentation(state: .focusPaused, hasPendingCompletion: false, remainingSeconds: 980, deadline: nil, focusMinutes: 25, breakMinutes: 5, progress: 0.65, sessionTitle: "Préparer la présentation de l’équipe")
            try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: extendedPausedPresentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation de l’équipe"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_extended_1180_paused", CGSize(width: 1180, height: 760))

            defaults.removeObject(forKey: "selectedFocusTaskID")
            let freeDraftPresentation = FocusPresentation(state: .ready, hasPendingCompletion: false, remainingSeconds: 2700, deadline: nil, focusMinutes: 45, breakMinutes: 5, progress: 1.0, sessionTitle: "Rédiger la note de cadrage sans attribution")
            try render(FocusScreen(focusMinutes: .constant(45), deadline: nil, presentation: freeDraftPresentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Rédiger la note de cadrage sans attribution"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_extended_1180_free_draft", CGSize(width: 1180, height: 760))
            defaults.set(inspectedTask.id.uuidString, forKey: "selectedFocusTaskID")

            for (name, state, pending, accessibility) in [("pending_save", TimerState.breakReady, true, false), ("accessibility", .ready, false, true), ("immersion", .focusing, false, false)] {
                defaults.set(name == "immersion", forKey: "immersionAutomatically")
                let presentation = FocusPresentation(state: state, hasPendingCompletion: pending, remainingSeconds: pending ? 0 : 1500, deadline: nil, focusMinutes: 25, breakMinutes: 5, progress: pending ? 0 : 0.6, sessionTitle: "Préparer la présentation de l’équipe — 集中 ✨")
                try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: presentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation de l’équipe — 集中 ✨"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {})
                    .environment(\.dynamicTypeSize, accessibility ? .accessibility5 : .large), "focus_\(name)", CGSize(width: 900, height: 700))
            }
            defaults.set(false, forKey: "immersionAutomatically")

            try render(
                FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: extendedReadyPresentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Préparer la présentation de l’équipe — 集中 ✨"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {})
                    .environment(\.dynamicTypeSize, .accessibility5),
                "focus_accessibility_opaque",
                CGSize(width: 900, height: 700),
                increasedContrast: true,
                reduceTransparency: true
            )

            try render(TaskQueueScreen(canPrepare: true, onSelect: { _ in }), "tasks", CGSize(width: 980, height: 710))
            try render(HistoryScreen(), "history_overview", CGSize(width: 980, height: 710))
            try render(HistoryScreen(), "history_overview_1180", CGSize(width: 1180, height: 920))
            try render(HistoryScreen(), "history_overview_high_contrast", CGSize(width: 980, height: 710), increasedContrast: true, reduceTransparency: true)
            try render(HistoryScreen(initiallyShowsSessions: true), "history_sessions", CGSize(width: 980, height: 710))
            try render(HistoryScreen(initiallyShowsTrash: true), "history_trash", CGSize(width: 980, height: 710))
            try render(
                TaskWorkspaceInspector(
                    task: inspectedTask,
                    projectName: projectDesign.name,
                    completedSessions: 3,
                    recordedMinutes: 145,
                    canPrepare: true,
                    isPrepared: true,
                    lastSessionDate: .now.addingTimeInterval(-3600),
                    onPrepare: {},
                    onEdit: {},
                    onToggleCompleted: {},
                    onMoveUp: {},
                    onMoveDown: {}
                ),
                "task_inspector",
                CGSize(width: 320, height: 640)
            )
            try render(MacSettingsRoot(), "settings", CGSize(width: 820, height: 620))
            try render(OnboardingGuideView(isDismissedOnHome: false, onDismissFromHome: {}), "onboarding_guide", CGSize(width: 540, height: 620))
            try render(LabMacFocusWorkspace(mode: .extended, state: .ready), "reference_designlab", CGSize(width: 1180, height: 760))

            for (langTag, suffix) in [("de", "de"), ("zh-Hans", "zhHans")] {
                try render(FocusScreen(focusMinutes: .constant(25), deadline: nil, presentation: extendedReadyPresentation, cycle: cycle, completedFocusCount: 1, completion: nil, taskName: .constant("Fokus-Sitzung"), onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}), "focus_ready_\(suffix)", CGSize(width: 980, height: 710), locale: langTag)
                try render(TaskQueueScreen(canPrepare: true, onSelect: { _ in }), "tasks_\(suffix)", CGSize(width: 980, height: 710), locale: langTag)
                try render(HistoryScreen(), "history_overview_\(suffix)", CGSize(width: 980, height: 710), locale: langTag)
                try render(HistoryScreen(initiallyShowsSessions: true), "history_sessions_\(suffix)", CGSize(width: 980, height: 710), locale: langTag)
            }
        }
    }
}
#endif
