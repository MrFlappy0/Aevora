import SwiftUI
import SwiftData

@main struct AevoraApp: App {
    @State private var persistence: AppPersistence?
    @AppStorage("appearanceMode") private var appearanceMode = 0
    #if os(macOS)
    @AppStorage("menuBarTimerEnabled.v1") private var showsMenuBarTimer = true
    @AppStorage("miniTimerFloating.v1") private var miniTimerFloating = false
    // Draft survives popover destruction without sharing attribution with other windows.
    @State private var menuDraft = FocusPreparationDraft()
    @State private var menuDraftInitialized = false
    #endif

    // A test host must not restore a real timer, request permissions or open personal data.
    private static var isTestHost: Bool {
        let environment = ProcessInfo.processInfo.environment
        return environment["XCTestConfigurationFilePath"] != nil
            || environment["XCTestBundlePath"] != nil
            || NSClassFromString("XCTestCase") != nil
    }

    init() {
        guard !Self.isTestHost else { return }
        #if os(macOS)
        TimerPreferences.migrateAutoStart()
        let storage = AppPersistence.shared
        _persistence = State(initialValue: storage)
        if let container = storage.container {
            CalendarCoordinator.shared.configureRuntime(container: container)
            CloudSyncService.shared.configure(container: container)
        }
        #endif
        #if os(iOS) && canImport(AppIntents)
        TimerSurfaceLiveActivityBridge.performHandler = { action, intervalID, commandID, expectedState in
            guard let container = AppPersistence.shared.container else { return }
            let coordinator = CalendarCoordinator.shared
            coordinator.configureRuntime(container: container)
            coordinator.runtime?.process()
            _ = coordinator.executeSurfaceAction(
                action: action,
                intervalID: intervalID,
                commandID: commandID,
                expectedStateRaw: expectedState
            )
            await TimerSurfaces.shared.waitForPendingUpdate()
        }
        #endif
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            Group {
                if Self.isTestHost {
                    Color.clear
                } else if let container = persistence?.container {
                    ContentView(notificationManager: NotificationManager.shared,
                                calendarCoordinator: CalendarCoordinator.shared)
                        .modelContainer(container)
                } else if let errorMessage = persistence?.errorMessage {
                    ContentUnavailableView {
                        Label("Historique indisponible", systemImage: "externaldrive.badge.exclamationmark")
                    } description: {
                        Text("Le stockage local n’a pas pu être ouvert. Réessaie après avoir vérifié l’espace disponible. Aucun fichier n’a été supprimé.\n\(errorMessage)")
                    } actions: {
                        Button("Réessayer") { persistence?.load() }
                            .buttonStyle(.borderedProminent)
                    }
                    .padding(24)
                } else {
                    ProgressView("Ouverture d’Aevora…")
                }
            }
            .task {
                guard !Self.isTestHost, persistence == nil else { return }
                TimerPreferences.migrateAutoStart()
                persistence = AppPersistence.shared
            }
            .onChange(of: persistence?.container != nil, initial: true) { _, available in
                guard !Self.isTestHost, available else { return }
                if let container = persistence?.container {
                    CalendarCoordinator.shared.configureRuntime(container: container)
                    CloudSyncService.shared.configure(container: container)
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 700)
        .commands {
            if !Self.isTestHost {
                MacTimerCommands(isStorageAvailable: persistence?.container != nil,
                                 showsMenuBarTimer: $showsMenuBarTimer)
            }
        }
        #endif

        #if os(macOS)
        MenuBarExtra(isInserted: Self.isTestHost ? .constant(false) : $showsMenuBarTimer) {
            Group {
                if !Self.isTestHost, let container = persistence?.container {
                    MenuTimerAccess(draft: $menuDraft, initialized: $menuDraftInitialized).modelContainer(container)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Historique indisponible").font(.headline)
                        if let message = persistence?.errorMessage {
                            AevoraErrorBanner(message: message)
                        }
                        Button("Réessayer") {
                            persistence?.load()
                            if let container = persistence?.container {
                                CalendarCoordinator.shared.configureRuntime(container: container)
                            }
                        }
                    }
                    .padding().frame(width: 300)
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
        } label: {
            MenuBarTimerLabel(isTestHost: Self.isTestHost)
        }
        .menuBarExtraStyle(.window)

        Window("Mini-minuteur", id: "mini-timer") {
            Group {
                if !Self.isTestHost, let container = persistence?.container {
                    MiniTimerView().modelContainer(container)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Historique indisponible").font(.headline)
                        if let message = persistence?.errorMessage {
                            AevoraErrorBanner(message: message)
                        }
                        Button("Réessayer") {
                            persistence?.load()
                            if let container = persistence?.container {
                                CalendarCoordinator.shared.configureRuntime(container: container)
                            }
                        }
                    }
                    .padding().frame(width: 300)
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
        }
        .windowStyle(.hiddenTitleBar)
        .windowLevel(miniTimerFloating ? .floating : .normal)
        .defaultLaunchBehavior(.suppressed)
        .windowBackgroundDragBehavior(.enabled)
        .windowResizability(.contentSize)
        #endif
    }
}
