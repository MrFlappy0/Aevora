// swift-tools-version: 6.0
#if canImport(PackageDescription)
import PackageDescription

// A dependency-free test harness for the existing app sources.
let package = Package(
    name: "AevoraValidation",
    platforms: [.iOS("27.2"), .macOS("27.2")],
    targets: [
        .target(
            name: "AevoraCore",
            path: "Aevora",
            exclude: ["PrivacyInfo.xcprivacy", "Assets.xcassets", "Localizable.xcstrings", "Aevora-InfoPlist.xcstrings", "AppShortcuts.xcstrings", "ContentView.swift", "AevoraApp.swift",
                      "Services/CloudChangeNotifications.swift", "Services/SharedFocusCloudStore.swift", "Services/SharedFocusController.swift", "Services/CalendarHistoryService.swift", "Services/AppSceneCoordinator.swift", "Features/Focus/SharedFocusViews.swift", "Services/TimerSurfaces.swift", "Services/CloudSyncService.swift", "Services/AevoraIntents.swift", "Services/FocusSelectionIntents.swift", "Services/SpotlightIndexer.swift",
                      "Services/CloudSyncV3Journal.swift", "Services/CloudSyncV3Transport.swift", "Services/CloudSyncV3SyncEngine.swift",
                      "Services/SharedFocusV3CloudKitRemote.swift", "Services/SharedFocusV3TransportAdapter.swift",
                      "Features/Focus/MenuPreparationView.swift", "Features/Focus/MacFocusControls.swift", "Features/Focus/MenuDailySummary.swift", "Features/Focus/MiniWindowAttachment.swift",
                      "Features/Focus/BreakRecommendationScreen.swift",
                      "Features/Focus/DurationDial.swift", "Features/Focus/WorkspaceScreen.swift", "Features/Focus/ActivitySuggestionsView.swift",
                      "Features/Focus/FocusScreen.swift", "Features/Focus/TaskQueueScreen.swift", "Features/Focus/MenuTimerView.swift", "Features/Focus/SessionPreparationViews.swift",
                      "DesignSystem", "DesignLab",
                      "Features/History/HistoryScreen.swift", "Features/History/CalendarSessionPanel.swift", "Features/History/SessionRecordedDetails.swift", "Features/History/WeeklyReviewScreen.swift", "Features/Settings", "Services/CalendarManager.swift", "Services/CalendarCoordinator.swift"],
            sources: ["Services/SharedFocusProtocol.swift", "Services/AppPersistence.swift", "Features/Focus/SessionPreparation.swift", "Features/Focus/TimerSessionModel.swift",
                      "Models/PomodoroSession.swift", "Models/OrganizationModels.swift", "Models/WorkspaceModels.swift", "Services/SessionHistoryStore.swift",
                      "Services/LocalBackup.swift", "Services/PortablePreferences.swift", "Services/PlanSync.swift", "Services/TimerRuntime.swift", "Services/FocusLaunchRequest.swift", "Services/FocusContinuity.swift", "Services/CloudMerge.swift", "Services/CloudSafetyCopy.swift",
                      "Features/History/HistorySummary.swift", "Features/History/HistoryProjectSummary.swift", "Services/NotificationManager.swift", "Services/NotificationTone.swift",
                      "Services/TimerSurfaceSnapshot.swift", "Services/FocusCommands.swift", "Services/FocusPresentation.swift", "Services/TitleValidation.swift", "Services/AevoraDesignCore.swift", "Services/CloudSyncV3Archive.swift",
                      "Services/SharedFocusV3Protocol.swift", "Services/SharedFocusV3Journal.swift", "Services/SharedFocusV3Store.swift"]
        ),
        .testTarget(name: "AevoraTests", dependencies: ["AevoraCore"], path: "AevoraTests")
    ]
)

#endif
