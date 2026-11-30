import SwiftUI
import SwiftData

@main struct AevoraApp: App {
    @State private var persistence: AppPersistence?
    #if os(macOS)
    @AppStorage("menuBarTimerEnabled.v1") private var showsMenuBarTimer = true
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
        #if os(iOS) && canImport(AppIntents)
        TimerSurfaceLiveActivityBridge.performHandler = { action, intervalID in
            guard let container = AppPersistence.shared.container else { return }
            let coordinator = CalendarCoordinator.shared
            coordinator.configureRuntime(container: container)
            coordinator.runtime?.process()

            let timer = coordinator.timerSession
            if action == "toggleControl" {
                guard timer.pendingCompletion == nil else {
                    await TimerSurfaces.shared.waitForPendingUpdate()
                    return
                }
                if timer.state == .ready {
                    let stored = UserDefaults.standard.integer(forKey: "focusMinutes")
                    let minutes = (1...180).contains(stored) ? stored : 25
                    _ = try? coordinator.startFocus(
                        attribution: .none,
                        fallbackTitle: "",
                        focusDuration: minutes,
                        in: container.mainContext
                    )
                } else {
                    coordinator.toggleTimer(taskName: timer.sessionTitle)
                }
                await TimerSurfaces.shared.waitForPendingUpdate()
                return
            }

            guard timer.pendingCompletion == nil,
                  !timer.isBreak,
                  timer.sessionID?.uuidString == intervalID else {
                await TimerSurfaces.shared.waitForPendingUpdate()
                return
            }

            switch action {
            case "pause":
                guard timer.isRunning else { break }
                coordinator.toggleTimer(taskName: timer.sessionTitle)
            case "resume":
                guard timer.state == .focusPaused else { break }
                coordinator.toggleTimer(taskName: timer.sessionTitle)
            case "addFive":
                let calendarEnabled = UserDefaults.standard.bool(forKey: "calendarEnabled")
                if timer.addFiveMinutes(updateCalendar: calendarEnabled), calendarEnabled {
                    await coordinator.processPendingCalendarUpdates()
                }
            default:
                break
            }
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
            if !Self.isTestHost, persistence?.container != nil {
                MenuTimerAccess()
            } else {
                Text("Ouvre la fenêtre Aevora pour accéder au stockage.")
                    .padding()
            }
        } label: {
            MenuBarTimerLabel(isTestHost: Self.isTestHost)
        }
        .menuBarExtraStyle(.window)

        Window("Mini-minuteur", id: "mini-timer") {
            if !Self.isTestHost, persistence?.container != nil {
                MiniTimerView()
            } else {
                Text("Ouvre la fenêtre Aevora pour accéder au stockage.")
                    .padding()
            }
        }
        .windowStyle(.hiddenTitleBar)
        .windowLevel(.floating)
        .windowResizability(.contentSize)
        #endif
    }
}
