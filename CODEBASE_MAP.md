# Carte du code Aevora

Générée par `python3 scripts/generate-codebase-map.py`. Cette carte liste des chemins présents dans le checkout; les sources et documents référencés font autorité.

## Cibles et modules

- Cible Xcode : `Aevora`
- Cible Xcode : `AevoraTests`
- Cible Xcode : `AevoraUITests`
- Cible Xcode : `AevoraWidgets`
- Harness SwiftPM : `Package.swift` (module `AevoraCore`).

## Entrées et surfaces

- `Aevora/AevoraApp.swift`
- `Aevora/ContentView.swift`
- `AevoraWidgets/AevoraDesignTokens.swift`
- `AevoraWidgets/AevoraLiveActivity.swift`
- `AevoraWidgets/AevoraWidgets.swift`
- `AevoraWidgets/AevoraWidgetsBundle.swift`
- `AevoraWidgets/TimerSurfaceSnapshot.swift`
- `Aevora/Features/Focus/FocusScreen.swift`
- `Aevora/Features/Focus/MacFocusControls.swift`
- `Aevora/Features/Focus/SharedFocusViews.swift`
- `Aevora/Features/Focus/TaskQueueScreen.swift`
- `Aevora/Features/History/HistoryProjectSummary.swift`
- `Aevora/Features/History/HistoryScreen.swift`
- `Aevora/Features/History/HistorySummary.swift`
- `Aevora/Features/Settings/SettingsScreen.swift`

## Services, modèles, migrations et tests

- `Aevora/Services/CalendarCoordinator.swift`
- `Aevora/Services/CalendarHistoryService.swift`
- `Aevora/Services/CalendarManager.swift`
- `Aevora/Services/CloudChangeNotifications.swift`
- `Aevora/Services/CloudMerge.swift`
- `Aevora/Services/CloudSyncService.swift`
- `Aevora/Services/FocusCommands.swift`
- `Aevora/Services/FocusContinuity.swift`
- `Aevora/Services/FocusLaunchRequest.swift`
- `Aevora/Services/FocusPresentation.swift`
- `Aevora/Services/FocusSelectionIntents.swift`
- `Aevora/Services/LocalBackup.swift`
- `Aevora/Services/NotificationManager.swift`
- `Aevora/Services/NotificationTone.swift`
- `Aevora/Services/SharedFocusCloudStore.swift`
- `Aevora/Services/SharedFocusController.swift`
- `Aevora/Services/SharedFocusProtocol.swift`
- `Aevora/Services/TimerRuntime.swift`
- `Aevora/Models/PomodoroSession.swift`
- `AevoraTests/CalendarResilienceTests.swift`
- `AevoraTests/CloudSyncServiceTests.swift`
- `AevoraTests/SharedFocusControllerTests.swift`
- `AevoraTests/SharedFocusProtocolTests.swift`
- `AevoraTests/TimerSessionTests.swift`
- `AevoraTests/TimerSurfaceTests.swift`
- `AevoraTests/WorkspaceMigrationTests.swift`

### Repères de continuité et d’intégrité

- `Aevora/Features/Focus/FocusScreen.swift`
- `Aevora/Features/Focus/MacFocusControls.swift`
- `Aevora/Features/Focus/MenuTimerView.swift`
- `Aevora/Features/Focus/SharedFocusViews.swift`
- `Aevora/Features/Focus/TimerSessionModel.swift`
- `Aevora/Features/History/CalendarSessionPanel.swift`
- `Aevora/Features/Settings/BackupScreen.swift`
- `Aevora/Features/Settings/CloudSyncScreen.swift`
- `Aevora/Services/CalendarCoordinator.swift`
- `Aevora/Services/CalendarHistoryService.swift`
- `Aevora/Services/CalendarManager.swift`
- `Aevora/Services/CloudSyncService.swift`
- `Aevora/Services/FocusCommands.swift`
- `Aevora/Services/FocusContinuity.swift`
- `Aevora/Services/FocusLaunchRequest.swift`
- `Aevora/Services/FocusPresentation.swift`
- `Aevora/Services/FocusSelectionIntents.swift`
- `Aevora/Services/LocalBackup.swift`
- `Aevora/Services/SharedFocusCloudStore.swift`
- `Aevora/Services/SharedFocusController.swift`
- `Aevora/Services/SharedFocusProtocol.swift`
- `Aevora/Services/TimerRuntime.swift`

## Site et outillage

- `ci_scripts/ci_post_clone.sh`
- `scripts/generate-codebase-map.py`
- `scripts/release-testflight.sh`
- `scripts/test-cloud-test-configuration.py`
- `scripts/validate-agent-skills.py`
- `scripts/validate-static.py`
- `scripts/validate.sh`
- `website/.nojekyll`
- `website/assets/device-continuity.svg`
- `website/assets/focus-dial.svg`
- `website/assets/focus-iphone.jpg`
- `website/assets/focus-mac.jpg`
- `website/assets/history-mac.jpg`
- `website/assets/icon.png`
- `website/assets/session-context.svg`
- `website/assets/site.css`
- `website/assets/site.js`
- `website/assets/tasks-ipad.jpg`
- `website/index.html`
- `website/privacy.html`
- `website/support.html`

## Documents de contrat

- `AGENTS.md`
- `ACTIVE_SESSION_PROTOCOL.md`
- `CURRENT_STATE.md`
- `DESIGN_SYSTEM.md`
- `ICLOUD_PRODUCTION.md`
- `LOCAL_DEVELOPMENT.md`
- `PROJECT_CONTEXT.md`
- `RELEASE_WORKFLOW.md`
- `ROADMAP.md`
- `VALIDATION.md`
