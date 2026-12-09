import XCTest

final class AevoraUITests: XCTestCase {
    private var isolatedDirName: String?
    private var isolatedDefaultsSuite: String?

    #if os(macOS)
    @MainActor
    func testSettingsRowMatchesNavigationAndOpensNativeSettings() throws {
        let app = try launchIsolatedApp()
        let show = app.toolbars.buttons["Afficher la barre latérale"].firstMatch
        if show.exists { show.click() }
        let outline = app.outlines.firstMatch
        let labels = ["Concentration", "Tâches", "Historique", "Réglages"].map { outline.staticTexts[$0].firstMatch }
        for label in labels { XCTAssertTrue(label.waitForExistence(timeout: 5)) }
        for label in labels.dropFirst() {
            XCTAssertEqual(label.frame.minX, labels[0].frame.minX, accuracy: 2)
        }
        labels[3].click()
        let profiles = app.descendants(matching: .any)["settings.category.profiles"].firstMatch
        XCTAssertTrue(profiles.waitForExistence(timeout: 5), app.debugDescription)
    }

    @MainActor
    func testHistoryDateSelectionRequiresClickAndSurvivesHover() throws {
        let app = try launchIsolatedApp()
        try enterTaskTitle("Trackpad regression", in: app)
        tapButton(["Démarrer"], in: app)
        XCTAssertTrue(app.buttons["Suspendre"].firstMatch.waitForExistence(timeout: 5))
        tapButton(["Terminer ou abandonner", "Terminer"], in: app)
        tapButton(["Terminer et conserver"], in: app)
        openHistorySessions(in: app)
        let overview = app.radioButtons["Bilan"].firstMatch
        XCTAssertTrue(overview.waitForExistence(timeout: 5))
        overview.click()
        tapButton(["Cette semaine"], in: app)
        let chart = app.descendants(matching: .any).matching(identifier: "history.activityChart").firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 5))
        let selected = app.buttons["history.selectedDay"].firstMatch
        let scroll = app.scrollViews["history.overviewScroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        scroll.scroll(byDeltaX: 0, deltaY: -400)
        XCTAssertFalse(selected.exists, "Le défilement seul ne doit pas sélectionner une date")
        try revealHistoryChart(chart, in: app)
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.25, dy: 0.5)).click()
        XCTAssertTrue(selected.waitForExistence(timeout: 5), app.debugDescription)
        let chosenDate = selected.label
        try revealHistoryChart(chart, in: app)
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).hover()
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.05)).hover()
        XCTAssertEqual(selected.label, chosenDate)
        chart.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.5)).click()
        let changed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in selected.label != chosenDate }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [changed], timeout: 5), .completed)
    }

    @MainActor
    private func revealHistoryChart(_ chart: XCUIElement, in app: XCUIApplication) throws {
        let scroll = app.scrollViews["history.overviewScroll"].firstMatch
        XCTAssertTrue(scroll.waitForExistence(timeout: 5))
        // Coordinate clicks do not automatically reveal offscreen chart content.
        // Keep both the click and hover points inside the actual scroll viewport.
        for _ in 0..<8 {
            let viewport = scroll.frame.insetBy(dx: 8, dy: 12)
            let frame = chart.frame
            let left = CGPoint(x: frame.minX + frame.width * 0.25, y: frame.midY)
            let right = CGPoint(x: frame.minX + frame.width * 0.85, y: frame.midY)
            if chart.isHittable && viewport.contains(left) && viewport.contains(right) { return }
            scroll.scroll(byDeltaX: 0, deltaY: frame.midY > viewport.midY ? -180 : 180)
        }
        XCTFail("Graphique hors du viewport après défilement : \(app.debugDescription)")
        throw NSError(domain: "AevoraUITests.ChartVisibility", code: 1)
    }

    @MainActor
    func testSettingsSidebarButtonHidesAndRestoresNavigation() throws {
        let app = try launchIsolatedApp()
        app.typeKey(",", modifierFlags: .command)
        let settings = app.windows["com_apple_SwiftUI_Settings_window"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 5), app.debugDescription)
        let sidebar = settings.outlines.firstMatch
        let show = settings.toolbars.buttons["Afficher la barre latérale"].firstMatch
        let hide = settings.toolbars.buttons["Masquer la barre latérale"].firstMatch
        if show.exists { show.click() }
        XCTAssertTrue(sidebar.waitForExistence(timeout: 5))
        XCTAssertTrue(settings.descendants(matching: .any)["settings.category.profiles"].firstMatch.exists)
        XCTAssertTrue(hide.waitForExistence(timeout: 5))
        hide.click()
        let hidden = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in !sidebar.exists || !sidebar.isHittable }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [hidden], timeout: 5), .completed)
        XCTAssertTrue(show.waitForExistence(timeout: 5))
        show.click()
        XCTAssertTrue(sidebar.waitForExistence(timeout: 5))
        XCTAssertTrue(sidebar.isHittable)
    }
    #endif

    override func setUpWithError() throws {
        continueAfterFailure = false
        let token = UUID().uuidString
        isolatedDirName = "aevora-uitest-\(token)"
        isolatedDefaultsSuite = "group.com.theonoel.Aevora.uitest.\(token)"
    }

    override func tearDownWithError() throws {
        if let isolatedDefaultsSuite {
            UserDefaults.standard.removePersistentDomain(forName: isolatedDefaultsSuite)
        }
    }

    @MainActor
    private func launchIsolatedApp(failSave: Bool = false) throws -> XCUIApplication {
        let dirName = try XCTUnwrap(isolatedDirName)
        let suite = try XCTUnwrap(isolatedDefaultsSuite)
        let app = XCUIApplication(bundleIdentifier: "com.theonoel.Aevora")
        #if os(macOS)
        app.launchArguments = [
            "-AppleLanguages", "(fr)",
            "-AppleLocale", "fr_FR",
            "-NSQuitAlwaysKeepsWindows", "NO",
            "-ApplePersistenceIgnoreState", "YES"
        ]
        #else
        app.launchArguments = ["-AppleLanguages", "(fr)", "-AppleLocale", "fr_FR"]
        #endif
        // Keep first-run UI tests deterministic without persisting onboarding choices
        // into the developer's standard defaults domain.
        app.launchArguments += [
            "-welcome31.status", "existing",
            "-onboardingGuideDismissed.v1", "YES"
        ]
        var env: [String: String] = [
            "AEVORA_ISOLATED_VALIDATION_DIR": dirName,
            "AEVORA_ISOLATED_DEFAULTS_SUITE": suite
        ]
        if failSave {
            env["AEVORA_FAIL_SAVE_ATTEMPTS"] = "1"
        }
        app.launchEnvironment = env
        app.launch()
        #if os(macOS)
        app.activate()
        _ = app.wait(for: .runningForeground, timeout: 5)
        #endif
        return app
    }

    @MainActor
    private func taskField(in app: XCUIApplication) -> XCUIElement? {
        let candidates = [
            app.textFields["Tâche"].firstMatch,
            app.textViews["Tâche"].firstMatch,
            app.textFields["Sur quoi souhaites-tu avancer ?"].firstMatch,
            app.textViews["Sur quoi souhaites-tu avancer ?"].firstMatch
        ]
        for candidate in candidates where candidate.exists {
            return candidate
        }
        return nil
    }

    @MainActor
    private func enterTaskTitle(_ title: String, in app: XCUIApplication) throws {
        // Wait for the primary Focus surface to finish loading before looking for preparation controls.
        let startButton = app.buttons["Démarrer"].firstMatch
        if !startButton.waitForExistence(timeout: 8) {
            let labels = app.buttons.allElementsBoundByIndex.map(\.label)
            let texts = app.staticTexts.allElementsBoundByIndex.map(\.label)
            XCTFail("Bouton Démarrer introuvable au lancement. Fenêtres=\(app.windows.count) Boutons=\(labels) Textes=\(texts)")
            return
        }

        if let field = taskField(in: app) {
            #if os(macOS)
            app.activate()
            _ = app.wait(for: .runningForeground, timeout: 5)
            field.click()
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
            #else
            field.tap()
            #endif
            field.typeText(title)
            #if !os(macOS)
            let done = app.buttons["Terminé"].firstMatch
            if done.exists && done.isHittable {
                done.tap()
            }
            #endif
            return
        }

        let prepPredicate = NSPredicate(format: "label BEGINSWITH %@", "Préparation")
        let prepButton = app.buttons.matching(prepPredicate).firstMatch
        if !prepButton.waitForExistence(timeout: 5) {
            let labels = app.buttons.allElementsBoundByIndex.map(\.label)
            XCTFail("Champ ou bouton Préparation introuvable. Boutons visibles : \(labels)")
            return
        }
        prepButton.tap()

        var foundField: XCUIElement?
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline && foundField == nil {
            foundField = taskField(in: app)
            if foundField == nil {
                RunLoop.current.run(until: Date().addingTimeInterval(0.1))
            }
        }
        let field = try XCTUnwrap(foundField, "Champ Tâche introuvable dans la feuille Préparation")
        field.tap()
        field.typeText(title)

        let done = app.buttons["Terminé"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        done.tap()
    }

    @MainActor
    private func clickOrTap(_ element: XCUIElement) {
        #if os(macOS)
        element.click()
        #else
        element.tap()
        #endif
    }

    @MainActor
    private func tapButton(_ labels: [String], in app: XCUIApplication, timeout: TimeInterval = 5) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            for label in labels {
                let button = app.buttons[label].firstMatch
                if button.exists && button.isHittable {
                    clickOrTap(button)
                    return
                }
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        let visible = app.buttons.allElementsBoundByIndex.map(\.label)
        let matches = labels.flatMap { label in
            app.buttons.matching(identifier: label).allElementsBoundByIndex.map { button in
                "\(label): enabled=\(button.isEnabled), hittable=\(button.isHittable), frame=\(button.frame)"
            }
        }
        let windows = app.windows.allElementsBoundByIndex.map { String(describing: $0.frame) }
        XCTFail("Aucun bouton activable trouvé parmi \(labels). Candidats : \(matches). Fenêtres : \(windows). Boutons visibles : \(visible)")
    }

    @MainActor
    private func tapHistoryToolbarAction(_ label: String, in app: XCUIApplication) {
        #if os(iOS)
        let deadline = Date().addingTimeInterval(5)
        var openedOverflow = false
        while Date() < deadline {
            let actions = [app.buttons.matching(identifier: label), app.menuItems.matching(identifier: label)]
            if let action = actions.lazy.flatMap(\.allElementsBoundByIndex).first(where: \.isHittable) {
                action.tap()
                return
            }
            if !openedOverflow {
                let navigationOverflow = app.navigationBars.buttons["Plus"].firstMatch
                let overflow = navigationOverflow.exists ? navigationOverflow : app.buttons["Plus"].firstMatch
                if overflow.exists && overflow.isHittable {
                    overflow.tap()
                    openedOverflow = true
                }
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        let visible = app.buttons.allElementsBoundByIndex.map(\.label)
        XCTFail("Action d’historique introuvable : \(label). Menu Plus ouvert : \(openedOverflow). Boutons : \(visible)")
        #else
        tapButton([label], in: app)
        #endif
    }

    @MainActor
    private func openHistorySessions(in app: XCUIApplication) {
        #if os(macOS)
        let sidebarItem = app.outlines.staticTexts["Historique"].firstMatch
        if sidebarItem.waitForExistence(timeout: 3) {
            clickOrTap(sidebarItem)
        } else {
            let textItem = app.staticTexts["Historique"].firstMatch
            if textItem.exists {
                clickOrTap(textItem)
            } else {
                let outlineBtn = app.outlines.buttons["Historique"].firstMatch
                XCTAssertTrue(outlineBtn.waitForExistence(timeout: 5))
                clickOrTap(outlineBtn)
            }
        }
        #else
        let tabBarButton = app.tabBars.buttons["Historique"].firstMatch
        if tabBarButton.exists {
            clickOrTap(tabBarButton)
        } else {
            let navButton = app.buttons["Historique"].firstMatch
            XCTAssertTrue(navButton.waitForExistence(timeout: 5))
            clickOrTap(navButton)
        }
        #endif

        let radio = app.radioButtons["Sessions"].firstMatch
        let sessionsButton = app.buttons["Sessions"].firstMatch
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            if radio.exists && radio.isHittable {
                clickOrTap(radio)
                return
            }
            if sessionsButton.exists && sessionsButton.isHittable {
                clickOrTap(sessionsButton)
                return
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTFail("Onglet Sessions introuvable dans Historique")
    }

    @MainActor
    private func sessionTextMatches(_ title: String, in app: XCUIApplication) -> XCUIElementQuery {
        let predicate = NSPredicate(format: "label == %@ OR value == %@", title, title)
        #if os(macOS)
        let tableMatches = app.tables.staticTexts.matching(predicate)
        if tableMatches.firstMatch.exists {
            return tableMatches
        }
        let outlineMatches = app.outlines.staticTexts.matching(predicate)
        if outlineMatches.firstMatch.exists {
            return outlineMatches
        }
        return app.staticTexts.matching(predicate)
        #else
        return app.staticTexts.matching(predicate)
        #endif
    }

    @MainActor
    private func sessionRowElement(_ title: String, in app: XCUIApplication) -> XCUIElement? {
        let matches = sessionTextMatches(title, in: app)
        guard matches.firstMatch.waitForExistence(timeout: 5) else {
            return nil
        }
        #if os(macOS)
        return matches.allElementsBoundByIndex.last
        #else
        return matches.firstMatch
        #endif
    }

    #if os(iOS)
    @MainActor
    private func openSessionMenu(_ title: String, in app: XCUIApplication) {
        let list = app.collectionViews.firstMatch
        let isSessionMenu = NSPredicate(format: "identifier BEGINSWITH %@", "history.session.actions.")

        // A floating tab accessory can cover a List row even when XCTest reports
        // its menu as hittable. Reveal the row before asking XCTest to tap it.
        for _ in 0..<5 {
            let cell = app.cells.containing(.staticText, identifier: title).firstMatch
            let rowMenu = cell.descendants(matching: .any).matching(isSessionMenu).firstMatch
            let menus = app.descendants(matching: .any).matching(isSessionMenu)
            // The isolated fixture has one session. iPad can briefly reparent its cell during navigation.
            let menu: XCUIElement
            let identifier = rowMenu.exists ? rowMenu.identifier : ""
            if !identifier.isEmpty {
                menu = menus.matching(NSPredicate(format: "identifier == %@", identifier)).firstMatch
            } else if menus.count == 1 {
                menu = menus.firstMatch
            } else {
                menu = app.buttons["Actions"].firstMatch
            }
            let accessoryCommands = ["Commencer la pause", "Suspendre", "Reprendre"]
                .map { app.buttons[$0].firstMatch }
                .filter { $0.exists }
            let covered = menu.exists && (
                accessoryCommands.contains { $0.frame.intersects(menu.frame) }
                || app.tabBars.allElementsBoundByIndex.contains { $0.frame.intersects(menu.frame) }
            )
            if menu.exists && menu.isHittable && !covered {
                menu.tap()
                XCTAssertTrue(
                    app.buttons["Commencer la pause"].firstMatch.exists,
                    "Ouvrir le menu d’une session ne doit pas démarrer la pause"
                )
                return
            }
            guard list.exists else { break }
            list.swipeUp()
        }
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Session menu accessibility hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.lifetime = .keepAlways
        add(screenshot)
        XCTFail("Menu de la session inaccessible après défilement : \(title)")
    }
    #endif

    @MainActor
    func testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow() throws {
        let app = try launchIsolatedApp()
        let taskTitle = "UI Cycle \(UUID().uuidString.prefix(6))"

        try enterTaskTitle(taskTitle, in: app)
        tapButton(["Démarrer"], in: app)
        if !app.buttons["Suspendre"].firstMatch.waitForExistence(timeout: 5) {
            let btns = app.buttons.allElementsBoundByIndex.map(\.label)
            let txts = app.staticTexts.allElementsBoundByIndex.map(\.label)
            XCTFail("Suspendre introuvable après Démarrer. Boutons=\(btns) Textes=\(txts)")
            return
        }

#if os(macOS)
        let inlineNotes = app.textViews["focus.sessionNotes.editor"].firstMatch
        XCTAssertTrue(inlineNotes.waitForExistence(timeout: 5), "La note doit être éditable directement dans le panneau Mac.")
        inlineNotes.click()
        inlineNotes.typeText("Note Mac inline")
        tapButton(["Enregistrer"], in: app)
#endif

        tapButton(["Suspendre"], in: app)
        XCTAssertTrue(app.buttons["Reprendre"].firstMatch.waitForExistence(timeout: 5))

        tapButton(["Reprendre"], in: app)
        XCTAssertTrue(app.buttons["Suspendre"].firstMatch.waitForExistence(timeout: 5))

        tapButton(["Terminer ou abandonner", "Terminer"], in: app)
        tapButton(["Terminer et conserver"], in: app)
        XCTAssertTrue(app.buttons["Commencer la pause"].firstMatch.waitForExistence(timeout: 5))

        openHistorySessions(in: app)
        guard let rowText = sessionRowElement(taskTitle, in: app) else {
            let texts = app.staticTexts.allElementsBoundByIndex.map { "\($0.label)|\(String(describing: $0.value))" }
            XCTFail("La session conservée doit apparaître dans Historique > Sessions. StaticTexts=\(texts)")
            return
        }

        #if os(macOS)
        rowText.rightClick()
        let trashMenu = app.menuItems["Déplacer dans la corbeille"].firstMatch
        XCTAssertTrue(trashMenu.waitForExistence(timeout: 5))
        clickOrTap(trashMenu)
        tapButton(["Déplacer dans la corbeille"], in: app)
        #else
        openSessionMenu(taskTitle, in: app)
        let trashMenu = app.buttons["Déplacer dans la corbeille"].firstMatch
        XCTAssertTrue(trashMenu.waitForExistence(timeout: 5))
        clickOrTap(trashMenu)
        tapButton(["Déplacer dans la corbeille"], in: app)
        #endif

        let goneDeadline = Date().addingTimeInterval(5)
        while sessionTextMatches(taskTitle, in: app).firstMatch.exists && Date() < goneDeadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        XCTAssertFalse(sessionTextMatches(taskTitle, in: app).firstMatch.exists, "La session supprimée ne doit plus figurer dans les sessions actives")

        tapHistoryToolbarAction("Corbeille", in: app)
        guard let trashedText = sessionRowElement(taskTitle, in: app) else {
            XCTFail("La session doit apparaître dans la corbeille")
            return
        }

        #if os(macOS)
        trashedText.rightClick()
        let restoreItem = app.menuItems["Restaurer"].firstMatch
        XCTAssertTrue(restoreItem.waitForExistence(timeout: 5))
        clickOrTap(restoreItem)
        #else
        openSessionMenu(taskTitle, in: app)
        let restoreItem = app.buttons["Restaurer"].firstMatch
        XCTAssertTrue(restoreItem.waitForExistence(timeout: 5))
        clickOrTap(restoreItem)
        #endif

        tapHistoryToolbarAction("Voir l’historique", in: app)
        XCTAssertTrue(sessionTextMatches(taskTitle, in: app).firstMatch.waitForExistence(timeout: 5), "La session restaurée doit réapparaître dans l’historique actif")
    }

    @MainActor
    func testPendingCompletionSaveErrorAndRetryRecovery() throws {
        let app = try launchIsolatedApp(failSave: true)
        let taskTitle = "UI Retry \(UUID().uuidString.prefix(6))"

        try enterTaskTitle(taskTitle, in: app)
        tapButton(["Démarrer"], in: app)
        if !app.buttons["Suspendre"].firstMatch.waitForExistence(timeout: 5) {
            let btns = app.buttons.allElementsBoundByIndex.map(\.label)
            let txts = app.staticTexts.allElementsBoundByIndex.map(\.label)
            XCTFail("Suspendre introuvable après Démarrer. Boutons=\(btns) Textes=\(txts)")
            return
        }

        tapButton(["Terminer ou abandonner", "Terminer"], in: app)
        tapButton(["Terminer et conserver"], in: app)

        let okButton = app.buttons["OK"].firstMatch
        if okButton.waitForExistence(timeout: 5) {
            clickOrTap(okButton)
        }

        let retryButton = app.buttons["Réessayer l’enregistrement"].firstMatch
        XCTAssertTrue(retryButton.waitForExistence(timeout: 5), "Le bouton Réessayer l’enregistrement doit rester visible tant que le save échoue")

        tapButton(["Réessayer l’enregistrement"], in: app)

        XCTAssertTrue(app.buttons["Commencer la pause"].firstMatch.waitForExistence(timeout: 5), "Le minuteur doit passer à la pause prête après réessai réussi")

        openHistorySessions(in: app)
        let matches = sessionTextMatches(taskTitle, in: app)
        XCTAssertTrue(matches.firstMatch.waitForExistence(timeout: 5))
        #if os(macOS)
        let oneSessionCount = app.staticTexts.matching(NSPredicate(format: "label == %@ OR value == %@", "1 session", "1 session")).firstMatch
        XCTAssertTrue(oneSessionCount.waitForExistence(timeout: 5), "Le réessai ne doit jamais créer de doublon")
        #else
        XCTAssertEqual(matches.count, 1, "Le réessai ne doit jamais créer de doublon")
        #endif
    }
}
