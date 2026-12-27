import SwiftUI
import SwiftData

@main struct AevoraApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(AevoraCloudNotificationDelegate.self) private var cloudNotificationDelegate
    #else
    @NSApplicationDelegateAdaptor(AevoraCloudNotificationDelegate.self) private var cloudNotificationDelegate
    #endif
    @State private var persistence: AppPersistence?
    @AppStorage("appearanceMode", store: Self.isolatedDefaults) private var appearanceMode = 0
    #if os(macOS)
    @AppStorage("menuBarTimerEnabled.v1", store: Self.isolatedDefaults) private var showsMenuBarTimer = true
    @AppStorage("miniTimerFloating.v1", store: Self.isolatedDefaults) private var miniTimerFloating = false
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

    private static var isIsolatedValidation: Bool {
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        return !(env["AEVORA_ISOLATED_VALIDATION_DIR"] ?? "").isEmpty
            || !(env["AEVORA_ISOLATED_DEFAULTS_SUITE"] ?? "").isEmpty
        #else
        return false
        #endif
    }

    private static var isolatedDefaults: UserDefaults? {
        #if DEBUG
        if let suite = ProcessInfo.processInfo.environment["AEVORA_ISOLATED_DEFAULTS_SUITE"], !suite.isEmpty {
            return UserDefaults(suiteName: suite)
        }
        #endif
        return nil
    }

    init() {
        guard !Self.isTestHost else { return }
        #if os(iOS)
        if !Self.isIsolatedValidation { WatchBridge.shared.activate() }
        #endif
        if !Self.isIsolatedValidation {
            WelcomePolicy.prepare(in: .standard, storeURL: ModelConfiguration(cloudKitDatabase: .none).url)
        }
        #if os(macOS)
        let activeDefaults = Self.isolatedDefaults ?? .standard
        TimerPreferences.migrateAutoStart(in: activeDefaults)
        let storage = AppPersistence.shared
        _persistence = State(initialValue: storage)
        if let container = storage.container {
            CalendarCoordinator.shared.configureRuntime(container: container)
            if !Self.isIsolatedValidation {
                CloudSyncService.shared.configure(container: container)
            }
        }
        #endif
        #if os(iOS) && canImport(AppIntents)
        TimerSurfaceLiveActivityBridge.performHandler = { action, intervalID, commandID, expectedState in
            guard let container = AppPersistence.shared.container else {
                throw FocusIntentError.storageUnavailable
            }
            let coordinator = CalendarCoordinator.shared
            coordinator.configureRuntime(container: container)
            coordinator.runtime?.process()
            let outcome = coordinator.executeSurfaceAction(
                action: action,
                intervalID: intervalID,
                commandID: commandID,
                expectedStateRaw: expectedState
            )
            TimerSurfaces.shared.reconcile(coordinator.timerSession, force: true)
            await TimerSurfaces.shared.waitForPendingUpdate()
            switch outcome {
            case .rejected(.pendingCompletion), .failed:
                throw FocusIntentError.timerBusy
            case .executed, .queued, .rejected(.duplicateCommand):
                break
            case .rejected:
                throw FocusIntentError.staleSurface
            }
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
                TimerPreferences.migrateAutoStart(in: Self.isolatedDefaults ?? .standard)
                persistence = AppPersistence.shared
            }
            .onChange(of: persistence?.container != nil, initial: true) { _, available in
                guard !Self.isTestHost, !Self.isIsolatedValidation, available else { return }
                CloudReachabilityMonitor.shared.start()
                if let container = persistence?.container {
                    CalendarCoordinator.shared.configureRuntime(container: container)
                    if !Self.isIsolatedValidation {
                        CloudSyncService.shared.configure(container: container)
                    }
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
            .aevoraIsolatedStorage(Self.isolatedDefaults)
        }
        #if os(macOS)
        .defaultSize(width: 1180, height: 780)
        .handlesExternalEvents(matching: ["*"])
        .commands {
            if !Self.isTestHost {
                MacTimerCommands(isStorageAvailable: persistence?.container != nil,
                                 showsMenuBarTimer: $showsMenuBarTimer)
            }
        }
        #endif

        #if os(macOS)
        Settings {
            Group {
                if !Self.isTestHost, let container = persistence?.container {
                    MacSettingsRoot().modelContainer(container)
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        ContentUnavailableView {
                            Label("Historique indisponible", systemImage: "externaldrive.badge.exclamationmark")
                        } description: {
                            if let message = persistence?.errorMessage {
                                Text(verbatim: message)
                            } else {
                                Text("Le stockage local n’a pas pu être ouvert. Réessaie après avoir vérifié l’espace disponible. Aucun fichier n’a été supprimé.")
                            }
                        } actions: {
                            Button("Réessayer") {
                                persistence?.load()
                                if let container = persistence?.container {
                                    CalendarCoordinator.shared.configureRuntime(container: container)
                                    if !Self.isIsolatedValidation {
                                        CloudSyncService.shared.configure(container: container)
                                    }
                                }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(24)
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
            .aevoraIsolatedStorage(Self.isolatedDefaults)
        }
        .defaultSize(width: 820, height: 620)

        MenuBarExtra(isInserted: Self.isTestHost ? .constant(false) : Binding(
            get: { showsMenuBarTimer },
            set: { newValue in
                guard newValue != showsMenuBarTimer else { return }
                showsMenuBarTimer = newValue
            }
        )) {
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
                                if !Self.isIsolatedValidation {
                                    CloudSyncService.shared.configure(container: container)
                                }
                            }
                        }
                    }
                    .padding().frame(width: 300)
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
            .aevoraIsolatedStorage(Self.isolatedDefaults)
        } label: {
            MenuBarTimerLabel(isTestHost: Self.isTestHost)
                .aevoraIsolatedStorage(Self.isolatedDefaults)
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
                                if !Self.isIsolatedValidation {
                                    CloudSyncService.shared.configure(container: container)
                                }
                            }
                        }
                    }
                    .padding().frame(width: 300)
                }
            }
            .aevoraSceneTheme(appearanceMode: appearanceMode)
            .aevoraIsolatedStorage(Self.isolatedDefaults)
        }
        .windowStyle(.hiddenTitleBar)
        .windowLevel(miniTimerFloating ? .floating : .normal)
        .defaultLaunchBehavior(.suppressed)
        .windowBackgroundDragBehavior(.enabled)
        .windowResizability(.contentSize)
        #endif
    }
}

private extension View {
    @ViewBuilder
    func aevoraIsolatedStorage(_ defaults: UserDefaults?) -> some View {
        if let defaults {
            defaultAppStorage(defaults)
        } else {
            self
        }
    }
}
