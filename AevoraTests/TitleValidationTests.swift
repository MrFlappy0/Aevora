import Foundation
import SwiftData
import Testing
#if SWIFT_PACKAGE
@testable import AevoraCore
#else
@testable import Aevora
#endif

@Suite
@MainActor
struct TitleValidationTests {
    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Schema(versionedSchema: PomodoroSchemaV2.self),
            migrationPlan: PomodoroMigrationPlan.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        )
    }

    @Test func utf8BoundariesHandleASCIIAccentsCJKAndEmojiWithoutTruncation() throws {
        let exactASCII = String(repeating: "a", count: TitleValidation.maxUTF8Bytes)
        #expect(try TitleValidation.validateRequired("  \(exactASCII)\n\t").get() == exactASCII)
        #expect(try TitleValidation.validateOptional(exactASCII).get() == exactASCII)

        let overASCII = exactASCII + "b"
        #expect(
            TitleValidation.validateRequired(overASCII)
                == .failure(.tooLongUTF8(actualBytes: 32_769, maxBytes: 32_768))
        )

        // 16,384 × "é" (2 UTF-8 bytes each) = 32,768 bytes
        let exactAccents = String(repeating: "é", count: 16_384)
        #expect(exactAccents.utf8.count == 32_768)
        #expect(try TitleValidation.validateRequired(exactAccents).get() == exactAccents)

        let boundaryTwoByte = String(repeating: "a", count: 32_767) + "é"
        #expect(boundaryTwoByte.utf8.count == 32_769)
        #expect(
            TitleValidation.validateOptional(boundaryTwoByte)
                == .failure(.tooLongUTF8(actualBytes: 32_769, maxBytes: 32_768))
        )

        // 10,922 × "集" (3 UTF-8 bytes each = 32,766) + "aa" = 32,768 bytes
        let exactCJK = String(repeating: "集", count: 10_922) + "aa"
        #expect(exactCJK.utf8.count == 32_768)
        #expect(try TitleValidation.validateRequired(exactCJK).get() == exactCJK)
        #expect(
            TitleValidation.validateRequired(exactCJK + "a")
                == .failure(.tooLongUTF8(actualBytes: 32_769, maxBytes: 32_768))
        )

        // 8,192 × "🔥" (4 UTF-8 bytes each) = 32,768 bytes
        let exactEmoji = String(repeating: "🔥", count: 8_192)
        #expect(exactEmoji.utf8.count == 32_768)
        #expect(try TitleValidation.validateRequired(exactEmoji).get() == exactEmoji)

        let overEmoji = exactEmoji + "🔥"
        #expect(
            TitleValidation.validateRequired(overEmoji)
                == .failure(.tooLongUTF8(actualBytes: 32_772, maxBytes: 32_768))
        )

        #expect(TitleValidation.validateRequired(" \n\t ") == .failure(.empty))
        #expect(try TitleValidation.validateOptional(" \n\t ").get() == nil)

        let massivePaste = String(repeating: "z", count: 100_000)
        #expect(
            TitleValidation.validateRequired(massivePaste)
                == .failure(.tooLongUTF8(actualBytes: 100_000, maxBytes: 32_768))
        )
    }

    @Test func profileValidationEnforcesCharactersAndUTF8BytesAndPreservesPins() throws {
        let emojiProfile = FocusProfile(
            id: "emoji",
            name: String(repeating: "🔥", count: 60),
            focusMinutes: 25,
            breakMinutes: 5
        )
        #expect(emojiProfile.isValid)
        let copy = emojiProfile.duplicate()
        #expect(copy.isValid)
        #expect(copy.name.count <= TitleValidation.maxProfileCharacters)

        let tooManyCharacters = FocusProfile(
            id: "long",
            name: String(repeating: "a", count: 61),
            focusMinutes: 25,
            breakMinutes: 5
        )
        #expect(
            tooManyCharacters.nameValidationIssue
                == .tooLongCharacters(actualCharacters: 61, maxCharacters: 60)
        )
        #expect(!tooManyCharacters.isValid)

        #expect(
            TitleValidation.validateProfileName("🔥🔥🔥", maxCharacters: 60, maxBytes: 10)
                == .failure(.tooLongUTF8(actualBytes: 12, maxBytes: 10))
        )

        let legacyLongPin = String(repeating: "x", count: 33_000)
        let pins = [legacyLongPin, "Lecture"]
        #expect(TaskSuggestions.readPins(try JSONEncoder().encode(pins)) == pins)
        #expect(TaskSuggestions.uniqueTitles([legacyLongPin]) == [legacyLongPin])
        #expect(throws: TitleValidation.Issue.tooLongUTF8(actualBytes: 32_769, maxBytes: 32_768)) {
            _ = try TaskSuggestions.togglePin(String(repeating: "a", count: 32_769), in: ["Lecture"])
        }
        // Unpinning a legacy oversized pin remains possible.
        #expect(try TaskSuggestions.togglePin(legacyLongPin, in: pins) == ["Lecture"])
    }

    @Test func organizationStoreValidatesSavesAndPreservesLegacyOversizedRecords() throws {
        let container = try makeContainer()
        let context = container.mainContext

        let maxProjectName = String(repeating: "é", count: 16_384)
        let project = try OrganizationStore.saveProject(name: "  \(maxProjectName)  ", in: context)
        #expect(project.name == maxProjectName)

        let overTitle = String(repeating: "a", count: 32_769)
        #expect(throws: TitleValidation.Issue.tooLongUTF8(actualBytes: 32_769, maxBytes: 32_768)) {
            _ = try OrganizationStore.saveProject(project, name: overTitle, in: context)
        }
        #expect(project.name == maxProjectName)

        #expect(throws: TitleValidation.Issue.tooLongUTF8(actualBytes: 100_000, maxBytes: 32_768)) {
            _ = try OrganizationStore.saveTask(
                title: String(repeating: "x", count: 100_000),
                projectID: project.id,
                estimatedSessions: 2,
                position: 0,
                in: context
            )
        }
        #expect(try context.fetchCount(FetchDescriptor<FocusTask>()) == 0)

        let validTask = try OrganizationStore.saveTask(
            title: "  Tâche valide 🔥  ",
            projectID: project.id,
            estimatedSessions: 3,
            position: 0,
            in: context
        )
        #expect(validTask.title == "Tâche valide 🔥")

        // Legacy oversized records remain readable verbatim and can be edited down.
        let legacyOversizedTitle = String(repeating: "l", count: 35_000)
        let legacyTask = FocusTask(title: legacyOversizedTitle, position: 1)
        let legacySession = PomodoroSession(title: legacyOversizedTitle, startedAt: .now, durationMinutes: 25)
        context.insert(legacyTask)
        context.insert(legacySession)
        try context.save()

        #expect(legacyTask.title.utf8.count == 35_000)
        #expect(legacySession.title.utf8.count == 35_000)

        #expect(throws: FocusStartPreparationError.titleTooLong(actualBytes: 35_000, maxBytes: 32_768)) {
            _ = try OrganizationStore.prepareFocusStart(
                target: .task(legacyTask.id),
                fallbackTitle: "",
                in: context
            )
        }
        #expect(throws: FocusStartPreparationError.titleTooLong(actualBytes: 32_769, maxBytes: 32_768)) {
            _ = try OrganizationStore.prepareFocusStart(
                target: .none,
                fallbackTitle: overTitle,
                in: context
            )
        }

        try OrganizationStore.saveTask(
            legacyTask,
            title: "Tâche raccourcie",
            projectID: project.id,
            estimatedSessions: 1,
            position: 1,
            in: context
        )
        #expect(legacyTask.title == "Tâche raccourcie")

        #expect(throws: TitleValidation.Issue.tooLongUTF8(actualBytes: 32_769, maxBytes: 32_768)) {
            try OrganizationStore.correctTitle(overTitle, session: legacySession, in: context)
        }
        #expect(legacySession.title == legacyOversizedTitle)

        try OrganizationStore.correctHistory(
            "Session corrigée",
            projectChoice: project.id.uuidString,
            session: legacySession,
            in: context
        )
        #expect(legacySession.title == "Session corrigée")
    }

    @Test func localBackupArchiveValidatesUTF8BoundaryWithoutTruncation() throws {
        let exactTitle = String(repeating: "🔥", count: 8_192)
        let projectID = UUID()
        let taskID = UUID()
        let sessionID = UUID()
        let backup = LocalBackup(
            sessions: [.init(id: sessionID, title: exactTitle, startedAt: Date(timeIntervalSince1970: 1_000), minutes: 25)],
            tasks: [.init(id: taskID, title: exactTitle, projectID: projectID, estimatedSessions: 2, position: 0, completedAt: nil)],
            projects: [.init(id: projectID, name: exactTitle)],
            organization: [.init(sessionID: sessionID, taskID: taskID, projectID: projectID, projectName: exactTitle, deletedAt: nil)],
            preferences: .init(
                focusMinutes: 25,
                breakMinutes: 5,
                appearanceMode: 0,
                dailyGoalMinutes: 0,
                autoStartBreak: false,
                autoStartFocus: false,
                immersionAutomatically: false
            )
        )
        let data = try backup.encoded()
        let decoded = try LocalBackup.decode(data)
        #expect(decoded == backup)

        var invalidTaskBackup = backup
        invalidTaskBackup.tasks[0].title = exactTitle + "a"
        #expect(throws: LocalBackup.BackupError.self) {
            _ = try invalidTaskBackup.encoded()
        }

        var invalidOrgBackup = backup
        invalidOrgBackup.organization[0].projectName = String(repeating: "a", count: 32_769)
        let rawInvalid = try JSONEncoder().encode(invalidOrgBackup)
        #expect(throws: LocalBackup.BackupError.self) {
            _ = try LocalBackup.decode(rawInvalid)
        }
    }

    #if !SWIFT_PACKAGE
    @Test func intentAndCoordinatorRejectOversizedTitlesWithoutStartingOrLosingDraft() throws {
        let suite = "TitleValidationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let container = try makeContainer()
        let context = container.mainContext
        let timer = TimerSessionModel(defaults: defaults)
        let coordinator = CalendarCoordinator(timerSession: timer, defaults: defaults, publishesSurfaces: false)
        coordinator.configureRuntime(container: container)

        let oversizedPaste = String(repeating: "a", count: 100_000)
        #expect(throws: FocusIntentError.self) {
            _ = try AevoraCommands.execute(
                .start,
                minutes: 25,
                title: oversizedPaste,
                container: container,
                coordinator: coordinator
            )
        }
        #expect(timer.state == .ready)
        #expect(timer.sessionID == nil)

        // Legacy oversized task cannot start via Selection Intent without leaving an orphan row.
        let legacyTask = FocusTask(title: String(repeating: "t", count: 32_769), position: 0)
        context.insert(legacyTask)
        try context.save()

        #expect(throws: FocusIntentError.self) {
            _ = try FocusSelectionCommands.start(
                profileID: nil,
                taskID: legacyTask.id,
                container: container,
                coordinator: coordinator,
                defaults: defaults
            )
        }
        #expect(timer.state == .ready)
        #expect(try context.fetchCount(FetchDescriptor<SessionOrganization>()) == 0)

        // Free-text draft in AppSceneCoordinator is preserved when over limit, then starts once shortened.
        let scene = AppSceneCoordinator(
            notificationManager: NotificationManager(),
            calendarCoordinator: coordinator,
            defaults: defaults
        )
        scene.updateDraftTaskTitle(oversizedPaste)
        scene.toggleTimer(in: context)
        #expect(timer.state == .ready)
        #expect(scene.taskName == oversizedPaste)
        #expect(coordinator.appMessage != nil)

        let boundaryTitle = String(repeating: "é", count: 16_384)
        scene.updateDraftTaskTitle("  \(boundaryTitle)  ")
        scene.toggleTimer(in: context)
        #expect(timer.state == .focusing)
        #expect(timer.sessionTitle == boundaryTitle)
        #expect(scene.taskName == boundaryTitle)
    }

    @Test(arguments: ["fr", "en", "vi", "es", "nl", "de", "zh-Hans", "pt-BR", "ja", "ko"])
    func validationErrorMessagesResolveInAllLanguages(_ language: String) {
        let locale = Locale(identifier: language)
        let empty = String(localized: "Le titre ne peut pas être vide.", locale: locale)
        let utf8 = String(localized: "Ce texte est trop long (\(32_769) octets UTF-8 sur \(32_768) maximum).", locale: locale)
        let chars = String(localized: "Ce nom est trop long (\(61) caractères sur \(60) maximum).", locale: locale)
        #expect(!empty.isEmpty)
        #expect(utf8.contains("32") && !utf8.contains("%"))
        #expect(chars.contains("61") && chars.contains("60") && !chars.contains("%"))
        if language != "fr" {
            #expect(empty != "Le titre ne peut pas être vide.")
        }
    }
    #endif
}
