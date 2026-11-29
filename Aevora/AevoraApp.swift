import SwiftUI
import SwiftData

@main struct AevoraApp: App {
    @State private var persistence: AppPersistence?

    // A test host must not restore a real timer, request permissions or open personal data.
    private var isTestHost: Bool {
        let environment = ProcessInfo.processInfo.environment
        return environment["XCTestConfigurationFilePath"] != nil
            || environment["XCTestBundlePath"] != nil
            || NSClassFromString("XCTestCase") != nil
    }

    var body: some Scene {
        WindowGroup(id: "main") {
            Group {
                if isTestHost {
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
                guard !isTestHost, persistence == nil else { return }
                TimerPreferences.migrateAutoStart()
                persistence = AppPersistence.shared
            }
            .onChange(of: persistence?.container != nil, initial: true) { _, available in
                guard !isTestHost, available else { return }
                if let container = persistence?.container {
                    CalendarCoordinator.shared.configureRuntime(container: container)
                    CloudSyncService.shared.configure(container: container)
                }
            }
        }
        #if os(macOS)
        .defaultSize(width: 900, height: 700)
        #endif

        #if os(macOS)
        MenuBarExtra("Aevora", systemImage: "timer", isInserted: .constant(!isTestHost)) {
            if !isTestHost, persistence?.container != nil {
                MenuTimerAccess()
            } else {
                Text("Ouvre la fenêtre Aevora pour accéder au stockage.")
                    .padding()
            }
        }
        .menuBarExtraStyle(.window)
        #endif
    }
}
