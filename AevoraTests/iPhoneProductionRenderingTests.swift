#if os(iOS) && !SWIFT_PACKAGE && DEBUG
import SwiftUI
import SwiftData
import Testing
import UIKit
import Vision
@testable import Aevora

/// Controlled UIKit renders, using production views and isolated synthetic data.
/// These attachments are layout evidence, not interactive or physical-device tests.
@Suite(.serialized) @MainActor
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
            let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
            let window = UIWindow(windowScene: scene)
            window.frame = CGRect(origin: .zero, size: size)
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

        // Phase 07: representative iPad states, not a Cartesian product of every variant.
        let padPortrait = CGSize(width: 1032, height: 1360)
        let padPortrait11 = CGSize(width: 834, height: 1210)
        let padLandscape = CGSize(width: 1210, height: 834)
        try await render(focus(.ready), name: "pad-focus-ready-portrait-11", size: padPortrait11)
        for (name, state) in [("ready", TimerState.ready), ("active", .focusing),
                              ("suspended", .focusPaused), ("recovery-ready", .breakReady),
                              ("recovery", .takingBreak), ("recovery-suspended", .breakPaused)] {
            try await render(focus(state), name: "pad-focus-\(name)", size: padPortrait)
        }
        try await render(focus(.focusing, pending: true), name: "pad-focus-pending-save-dark", size: padLandscape, dark: true)
        defaults.set(true, forKey: "immersionAutomatically")
        try await render(focus(.focusing), name: "pad-focus-immersion-dark", size: padLandscape, dark: true)
        defaults.set(false, forKey: "immersionAutomatically")
        for (name, type) in [("ax3", DynamicTypeSize.accessibility3), ("ax4", .accessibility4), ("ax5", .accessibility5)] {
            try await render(focus(.ready, readyTitle: "Eine konzentrierte Arbeitsphase — 深度工作"),
                name: "pad-focus-\(name)-de-dark", size: CGSize(width: 834, height: 1210),
                dark: true, language: "de", type: type)
        }
        try await render(TaskQueueScreen(canPrepare: true, onSelect: { _ in }), name: "pad-tasks-populated", size: padLandscape)
        try await render(HistoryScreen(), name: "pad-history-overview", size: padLandscape)
        try await render(HistoryScreen(initiallyShowsSessions: true), name: "pad-history-sessions-dark", size: padPortrait, dark: true)
        try await render(settingsView, name: "pad-settings-dark", size: padPortrait, dark: true)
        try await render(OnboardingGuideView(isDismissedOnHome: false, onDismissFromHome: {}, onOpenSettings: {}), name: "controlled-onboarding-guide-light")
        try await render(OnboardingGuideView(isDismissedOnHome: false, onDismissFromHome: {}, onOpenSettings: {}), name: "controlled-onboarding-guide-dark", dark: true)
        try await render(OnboardingGuideView(isDismissedOnHome: false, onDismissFromHome: {}, onOpenSettings: {}), name: "pad-onboarding-guide-dark", size: padPortrait, dark: true)
        try await render(LabPadAdaptiveView(domain: .focus, sessionState: .ready), name: "reference-pad-designlab-wide", size: padLandscape)
        try await render(LabPadAdaptiveView(domain: .focus, sessionState: .ready), name: "reference-pad-designlab-compact", size: CGSize(width: 400, height: 700))

    }

    @Test func inlinePreparationRetainsItsTextInputAcrossWindowWidths() async throws {
        let suite = "Phase07FocusContinuity.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let container = try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV2.self),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        var title = "Brouillon iPad — été 深度工作"
        let screen = FocusScreen(
            focusMinutes: .constant(25), deadline: nil,
            presentation: FocusPresentation(state: .ready, hasPendingCompletion: false,
                remainingSeconds: 1500, deadline: nil, focusMinutes: 25, breakMinutes: 5,
                progress: 0, sessionTitle: ""),
            cycle: nil, completedFocusCount: 0, completion: nil,
            taskName: Binding(get: { title }, set: { title = $0 }),
            onStartPause: {}, onReset: {}, onNewFocus: {}, onSelectProfile: { _ in }, onOpenSettings: {}
        )
        .modelContainer(container).defaultAppStorage(defaults)
        let host = UIHostingController(rootView: screen)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 1032, height: 1000)
        window.rootViewController = host
        host.view.frame = window.bounds
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        host.view.layoutIfNeeded()
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(250))
        func textInput(in view: UIView) -> UIView? {
            if let field = view as? UITextField, field.text == title { return field }
            if let field = view as? UITextView, field.text == title { return field }
            return view.subviews.lazy.compactMap { textInput(in: $0) }.first
        }
        let input = try #require(textInput(in: host.view))
        #expect(input.becomeFirstResponder())
        try await Task.sleep(for: .milliseconds(150))
        for width in [640.0, 375.0, 1032.0] {
            window.frame = CGRect(x: 0, y: 0, width: width, height: 900)
            host.view.frame = window.bounds
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(250))
            #expect(input.isFirstResponder)
            #expect(textInput(in: host.view) === input)
            #expect(title == "Brouillon iPad — été 深度工作")
        }
        input.resignFirstResponder()
    }

    @Test(.enabled { await MainActor.run { UIDevice.current.userInterfaceIdiom == .pad } })
    func ipadImmersionStageAndSplitSettingsAdaptWithoutRegression() async throws {
        let suite = "Phase07PadRegression.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: "immersionAutomatically")
        let container = try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV2.self),
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
        let deadline = Date.now.addingTimeInterval(900)
        let immersedFocus = FocusScreen(
            focusMinutes: .constant(25),
            deadline: deadline,
            presentation: FocusPresentation(
                state: .focusing,
                hasPendingCompletion: false,
                remainingSeconds: 900,
                deadline: deadline,
                focusMinutes: 25,
                breakMinutes: 5,
                progress: 0.4,
                sessionTitle: "Revue iPadOS"
            ),
            cycle: nil,
            completedFocusCount: 0,
            completion: nil,
            taskName: .constant("Revue iPadOS"),
            onStartPause: {},
            onReset: {},
            onNewFocus: {},
            onSelectProfile: { _ in },
            onOpenSettings: {}
        )
        .modelContainer(container)
        .defaultAppStorage(defaults)
        .environment(\.locale, Locale(identifier: "fr"))

        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        func ocrText(for controller: UIViewController, size: CGSize) async throws -> String {
            window.frame = CGRect(origin: .zero, size: size)
            window.rootViewController = controller
            controller.view.frame = window.bounds
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(250))
            controller.view.layoutIfNeeded()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 2
            let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                controller.view.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true)
            }
            let cgImage = try #require(image.cgImage)
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["fr-FR"]
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            return (request.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: " | ")
        }

        let focusHost = UIHostingController(rootView: immersedFocus)
        let immersedTexts = try await ocrText(for: focusHost, size: CGSize(width: 1210, height: 834))
        #expect(immersedTexts.contains("Quitter"))
        #expect(immersedTexts.contains("Suspendre"))
        #expect(immersedTexts.contains("Terminer"))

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
        .modelContainer(container)
        .defaultAppStorage(defaults)
        .environment(\.locale, Locale(identifier: "fr"))

        let settingsHost = UIHostingController(rootView: settingsView)
        let wideSettingsTexts = try await ocrText(for: settingsHost, size: CGSize(width: 1032, height: 1360))
        #expect(wideSettingsTexts.contains("Minuteur et cycles"))
        #expect(wideSettingsTexts.contains("Cycles personnalisés"))
        #expect(wideSettingsTexts.contains("Personnalisation"))

        let compactSettingsTexts = try await ocrText(for: settingsHost, size: CGSize(width: 390, height: 844))
        #expect(compactSettingsTexts.contains("À ton rythme."))
        window.isHidden = true
    }

    @Test func phase08RemoteSessionRepresentativeRenders() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("aevora-phase08-controlled")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        print("PHASE08_RENDERS=\(root.path)")

        let now = Date.now
        let runningReceipt = RemoteSessionReceipt(
            projection: ActiveSessionProjection(
                version: 1,
                ownerID: UUID(),
                device: "Mac",
                sessionID: UUID(),
                revision: 4,
                phase: .focus,
                issuedAt: now.addingTimeInterval(-45),
                deadline: now.addingTimeInterval(1155),
                remaining: 1155
            ),
            receivedAt: now.addingTimeInterval(-10)
        )
        let uncertainPausedReceipt = RemoteSessionReceipt(
            projection: ActiveSessionProjection(
                version: 1,
                ownerID: UUID(),
                device: "iPad",
                sessionID: UUID(),
                revision: 2,
                phase: .restPaused,
                issuedAt: now.addingTimeInterval(-720),
                deadline: nil,
                remaining: 240
            ),
            receivedAt: now.addingTimeInterval(-600)
        )

        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }

        func renderAndOCR(
            _ view: some View,
            name: String,
            size: CGSize,
            dark: Bool
        ) async throws -> String {
            let content = view
                .environment(\.locale, Locale(identifier: "fr"))
                .environment(\.aevoraPalette, AevoraPalette(colorScheme: dark ? .dark : .light))
                .aevoraSceneTheme(appearanceMode: dark ? 2 : 1)
            let controller = UIHostingController(rootView: content)
            controller.overrideUserInterfaceStyle = dark ? .dark : .light
            window.frame = CGRect(origin: .zero, size: size)
            window.rootViewController = controller
            controller.view.frame = window.bounds
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(200))
            controller.view.layoutIfNeeded()
            let format = UIGraphicsImageRendererFormat()
            format.scale = 3
            let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                controller.view.drawHierarchy(in: CGRect(origin: .zero, size: size), afterScreenUpdates: true)
            }
            let data = try #require(image.pngData())
            try data.write(to: root.appendingPathComponent(name + ".png"))
            Attachment.record(data, named: name + ".png")

            let cgImage = try #require(image.cgImage)
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["fr-FR"]
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            return (request.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: " | ")
        }

        let lightCard = ScrollView {
            RemoteSessionView(
                enabled: true,
                sessions: [runningReceipt],
                failure: nil,
                localActive: false,
                lastCheckedAt: now
            )
            .padding()
        }
        let lightOCR = try await renderAndOCR(
            lightCard,
            name: "phase08-remote-session-light",
            size: CGSize(width: 402, height: 420),
            dark: false
        )
        #expect(lightOCR.contains("Session sur un autre appareil"))
        #expect(lightOCR.contains("Lecture seule"))
        #expect(lightOCR.contains("Mac"))
        #expect(lightOCR.contains("Détails de réception"))

        let multiDarkCard = ScrollView {
            RemoteSessionView(
                enabled: true,
                sessions: [runningReceipt, uncertainPausedReceipt],
                failure: nil,
                localActive: true,
                lastCheckedAt: now
            )
            .padding()
        }
        let darkOCR = try await renderAndOCR(
            multiDarkCard,
            name: "phase08-remote-session-multi-dark",
            size: CGSize(width: 402, height: 640),
            dark: true
        )
        #expect(darkOCR.contains("Sessions indépendantes en cours"))
        #expect(darkOCR.contains("Information ancienne ou horloge décalée"))
        #expect(darkOCR.contains("iPad"))
    }
}
#endif
