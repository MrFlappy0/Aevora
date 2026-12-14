# Carte du code Aevora

Générée par `python3 scripts/generate-codebase-map.py`. Cette carte facilite la navigation; confirmez toute responsabilité ou relation dans les fichiers sources et tests avant de modifier le comportement.

## Fraîcheur et provenance

- Générée en UTC : `2026-12-13T11:17:01+00:00`.
- Checkout : branche `codex/aevora-3.5`, commit `482fb34f32ee`, arbre de travail modifié (état des fichiers suivis au moment du scan).
- Empreinte SHA-256 des entrées cartographiées : `a3a5ea9e6a3d92467f3ba8dd147552b223abb1241edf7e01764b7685e0f1d25b` (hors `CODEBASE_MAP.md`, donc vérifiable après commit).
- Provenance : noms de cibles et groupes synchronisés depuis `Aevora.xcodeproj/project.pbxproj`; modules, symboles et chemins depuis les fichiers présents; liens SwiftPM déclarés depuis `Package.swift`.

## Cibles et modules

- Cible Xcode : `Aevora`
- Cible Xcode : `AevoraTests`
- Cible Xcode : `AevoraUITests`
- Cible Xcode : `AevoraWidgets`
- Cible SwiftPM : `AevoraCore`
- Cible de tests SwiftPM : `AevoraTests`
- Groupes synchronisés Xcode : `Aevora/`, `AevoraWidgets/`, `AevoraTests/`, `AevoraUITests/` (déclarés dans le projet; vérifier les exceptions et réglages par cible avant d’en déduire une compilation).

## Entrées, état et navigation

- `Aevora/AevoraApp.swift`
- `Aevora/ContentView.swift`
- `Aevora/Services/AppSceneCoordinator.swift`
- `Aevora/Services/FocusPresentation.swift`

## Services, continuité et synchronisation

- `Aevora/Services/CalendarCoordinator.swift`
- `Aevora/Services/CalendarHistoryService.swift`
- `Aevora/Services/CalendarManager.swift`
- `Aevora/Services/CloudChangeNotifications.swift`
- `Aevora/Services/CloudMerge.swift`
- `Aevora/Services/CloudSyncService.swift`
- `Aevora/Services/CloudSyncV3Archive.swift`
- `Aevora/Services/CloudSyncV3Journal.swift`
- `Aevora/Services/CloudSyncV3SyncEngine.swift`
- `Aevora/Services/CloudSyncV3Transport.swift`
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
- `Aevora/Services/SharedFocusV3CloudKitRemote.swift`
- `Aevora/Services/SharedFocusV3Journal.swift`
- `Aevora/Services/SharedFocusV3Protocol.swift`
- `Aevora/Services/SharedFocusV3Store.swift`
- `Aevora/Services/SharedFocusV3TransportAdapter.swift`
- `Aevora/Services/TimerRuntime.swift`
- `Aevora/Services/TimerSurfaceSnapshot.swift`
- `Aevora/Services/TimerSurfaces.swift`

### Déclarations d’acteurs repérées

- `CloudLegacyArchiveReader` — `Aevora/Services/CloudSyncService.swift`
- `CloudSyncV3Journal` — `Aevora/Services/CloudSyncV3Journal.swift`
- `CloudSyncV3SyncEngine` — `Aevora/Services/CloudSyncV3SyncEngine.swift`
- `CloudSyncV3Transport` — `Aevora/Services/CloudSyncV3Transport.swift`
- `SharedFocusCloudStore` — `Aevora/Services/SharedFocusCloudStore.swift`
- `SharedFocusV3CloudKitRemote` — `Aevora/Services/SharedFocusV3CloudKitRemote.swift`
- `SharedFocusV3Journal` — `Aevora/Services/SharedFocusV3Journal.swift`
- `SharedFocusV3Store` — `Aevora/Services/SharedFocusV3Store.swift`
- `SharedFocusV3TransportAdapter` — `Aevora/Services/SharedFocusV3TransportAdapter.swift`

## Modèles et persistance

- `Aevora/Models/OrganizationModels.swift`
- `Aevora/Models/PomodoroSession.swift`
- `Aevora/Models/WorkspaceModels.swift`

### Modèles SwiftData et migrations repérés

- `FocusActivity` — `Aevora/Models/WorkspaceModels.swift`
- `FocusCategory` — `Aevora/Models/WorkspaceModels.swift`
- `FocusProject` — `Aevora/Models/OrganizationModels.swift`
- `FocusTask` — `Aevora/Models/OrganizationModels.swift`
- `PomodoroSession` — `Aevora/Models/PomodoroSession.swift`
- `SessionDetail` — `Aevora/Models/WorkspaceModels.swift`
- `SessionOrganization` — `Aevora/Models/OrganizationModels.swift`
- `PomodoroMigrationPlan` — `Aevora/Models/OrganizationModels.swift`

## Fonctionnalités, interface et identité visuelle

- `Aevora/Features/Focus/ActivitySuggestionsView.swift`
- `Aevora/Features/Focus/BreakRecommendationScreen.swift`
- `Aevora/Features/Focus/DurationDial.swift`
- `Aevora/Features/Focus/FocusScreen.swift`
- `Aevora/Features/Focus/MacFocusControls.swift`
- `Aevora/Features/Focus/MenuDailySummary.swift`
- `Aevora/Features/Focus/MenuPreparationView.swift`
- `Aevora/Features/Focus/MenuTimerView.swift`
- `Aevora/Features/Focus/MiniWindowAttachment.swift`
- `Aevora/Features/Focus/SessionPreparation.swift`
- `Aevora/Features/Focus/SessionPreparationViews.swift`
- `Aevora/Features/Focus/SharedFocusViews.swift`
- `Aevora/Features/Focus/TaskQueueScreen.swift`
- `Aevora/Features/Focus/TimerSessionModel.swift`
- `Aevora/Features/Focus/WorkspaceScreen.swift`
- `Aevora/Features/History/CalendarSessionPanel.swift`
- `Aevora/Features/History/HistoryProjectSummary.swift`
- `Aevora/Features/History/HistoryScreen.swift`
- `Aevora/Features/History/HistorySummary.swift`
- `Aevora/Features/History/SessionRecordedDetails.swift`
- `Aevora/Features/History/WeeklyReviewScreen.swift`
- `Aevora/Features/Settings/BackupScreen.swift`
- `Aevora/Features/Settings/CloudSyncScreen.swift`
- `Aevora/Features/Settings/OnboardingGuideView.swift`
- `Aevora/Features/Settings/SettingsScreen.swift`
- `Aevora/Features/Settings/WelcomeExperience.swift`
- `Aevora/DesignLab/DesignLabDial.swift`
- `Aevora/DesignLab/DesignLabDirections.swift`
- `Aevora/DesignLab/DesignLabFixtures.swift`
- `Aevora/DesignLab/DesignLabMacWorkspace.swift`
- `Aevora/DesignLab/DesignLabMenuAndMini.swift`
- `Aevora/DesignLab/DesignLabMobileAndPad.swift`
- `Aevora/DesignLab/DesignLabRenderSupport.swift`
- `Aevora/DesignLab/DesignLabSharedComponents.swift`
- `Aevora/DesignLab/DesignLabSystemSurfaces.swift`
- `Aevora/DesignLab/DesignLabTokens.swift`
- `Aevora/DesignSystem/AevoraDesignMetrics.swift`
- `Aevora/DesignSystem/AevoraDesignTokens.swift`
- `Aevora/DesignSystem/AevoraSharedComponents.swift`

## Widgets, App Intents et localisations

- `AevoraWidgets/AevoraDesignTokens.swift`
- `AevoraWidgets/AevoraLiveActivity.swift`
- `AevoraWidgets/AevoraWidgets.swift`
- `AevoraWidgets/AevoraWidgetsBundle.swift`
- `AevoraWidgets/TimerSurfaceSnapshot.swift`
- `Aevora/Aevora-InfoPlist.xcstrings`
- `Aevora/AppShortcuts.xcstrings`
- `Aevora/Localizable.xcstrings`
- `AevoraWidgets/InfoPlist.xcstrings`
- `AevoraWidgets/Localizable.xcstrings`

### Types App Intents repérés

- `AevoraShortcuts` — `Aevora/Services/AevoraIntents.swift`
- `FocusControlToggleIntent` — `Aevora/Services/TimerSurfaceSnapshot.swift`
- `FocusControlToggleIntent` — `AevoraWidgets/TimerSurfaceSnapshot.swift`
- `FocusProfileEntity` — `Aevora/Services/FocusSelectionIntents.swift`
- `FocusProjectEntity` — `Aevora/Services/FocusSelectionIntents.swift`
- `FocusStatusIntent` — `Aevora/Services/AevoraIntents.swift`
- `FocusTaskEntity` — `Aevora/Services/FocusSelectionIntents.swift`
- `PauseFocusIntent` — `Aevora/Services/AevoraIntents.swift`
- `ResumeFocusIntent` — `Aevora/Services/AevoraIntents.swift`
- `StartFocusIntent` — `Aevora/Services/AevoraIntents.swift`
- `StartProfileFocusIntent` — `Aevora/Services/FocusSelectionIntents.swift`
- `StartProjectFocusIntent` — `Aevora/Services/FocusSelectionIntents.swift`
- `StartTaskFocusIntent` — `Aevora/Services/FocusSelectionIntents.swift`
- `TimerProvider` — `AevoraWidgets/AevoraWidgets.swift`
- `WidgetFocusProfile` — `AevoraWidgets/AevoraWidgets.swift`

## Tests, scripts et site

- `AevoraTests/AppPersistenceTests.swift`
- `AevoraTests/CalendarResilienceTests.swift`
- `AevoraTests/CloudSyncServiceTests.swift`
- `AevoraTests/CloudSyncV3ArchiveTests.swift`
- `AevoraTests/CloudSyncV3JournalTests.swift`
- `AevoraTests/CloudSyncV3SyncEngineTests.swift`
- `AevoraTests/DesignSystemTests.swift`
- `AevoraTests/EcosystemTests.swift`
- `AevoraTests/FocusCommandTests.swift`
- `AevoraTests/FocusPresentationTests.swift`
- `AevoraTests/HistoryPerformanceTests.swift`
- `AevoraTests/HistorySummaryTests.swift`
- `AevoraTests/LocalizationTests.swift`
- `AevoraTests/MacFocusSurfaceTests.swift`
- `AevoraTests/MacProductionRenderingTests.swift`
- `AevoraTests/NotificationManagerTests.swift`
- `AevoraTests/OrganizationDataTests.swift`
- `AevoraTests/Phase11ResilienceAndEnduranceTests.swift`
- `AevoraTests/SessionHistoryStoreTests.swift`
- `AevoraTests/SessionLifecycleTests.swift`
- `AevoraTests/SessionPreparationTests.swift`
- `AevoraTests/SharedFocusControllerTests.swift`
- `AevoraTests/SharedFocusProtocolTests.swift`
- `AevoraTests/SharedFocusV3StoreTests.swift`
- `AevoraTests/SpotlightIndexerTests.swift`
- `AevoraTests/TimerSessionTests.swift`
- `AevoraTests/TimerSurfaceTests.swift`
- `AevoraTests/TitleValidationTests.swift`
- `AevoraTests/WorkspaceMigrationTests.swift`
- `AevoraTests/iPhoneProductionRenderingTests.swift`
- `AevoraUITests/AevoraUITests.swift`
- `ci_scripts/ci_post_clone.sh`
- `scripts/generate-codebase-map.py`
- `scripts/generate-visual-assets.py`
- `scripts/release-testflight.sh`
- `scripts/test-cloud-test-configuration.py`
- `scripts/validate-agent-skills.py`
- `scripts/validate-static.py`
- `scripts/validate.sh`
- `website/.nojekyll`
- `website/assets/device-continuity.svg`
- `website/assets/focus-dial.svg`
- `website/assets/history-ipad.jpg`
- `website/assets/history-mac.jpg`
- `website/assets/icon.png`
- `website/assets/session-context.svg`
- `website/assets/site.css`
- `website/assets/site.js`
- `website/assets/tasks-ipad.jpg`
- `website/assets/visual-renaissance-focus-ipad.jpg`
- `website/assets/visual-renaissance-focus-iphone.jpg`
- `website/index.html`
- `website/privacy.html`
- `website/robots.txt`
- `website/sitemap.xml`
- `website/support.html`

## Relations démontrées et limites

- SwiftPM tests `AevoraTests` dépendent de `"AevoraCore"`.
- Les relations entre symboles Swift, l’injection d’état, les frontières d’acteur et la portée effective des targets Xcode ne sont pas déduites des noms de fichiers. Vérifier les définitions, appels, phases et exceptions dans le code ou Xcode.
- Les listes repérées par symbole/nom sont des pointeurs de navigation, pas une analyse exhaustive du graphe d’appels.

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
- `DEVELOPER_TOOLCHAIN.md`
