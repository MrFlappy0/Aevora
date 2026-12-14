import CloudKit
import Foundation
import Network
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Stable subscription identities, shared by every supported platform.
nonisolated enum CloudChangeChannel: String {
    case archive = "aevora.archive.v2"
    case archiveV3 = "aevora.archive.v3"
    case archiveV3Control = "aevora.archive.v3.control-zone"
    case sharedFocus = "aevora.shared-focus.v2"
    case sharedFocusV3 = "aevora.shared-focus.v3"
}

@MainActor enum CloudChangeNotifications {
    static func receive(_ userInfo: [AnyHashable: Any]) async {
        guard let identifier = CloudSyncService.configuredIdentifier,
              let notification = CKNotification(fromRemoteNotificationDictionary: userInfo),
              notification.containerIdentifier == identifier,
              let id = notification.subscriptionID,
              let channel = CloudChangeChannel(rawValue: id),
              let container = AppPersistence.shared.container else { return }
        let coordinator = CalendarCoordinator.shared
        coordinator.configureRuntime(container: container)
        CloudSyncService.shared.configure(container: container)
        switch channel {
        case .archive, .archiveV3:
            await CloudSyncService.shared.remoteDataChanged()
        case .archiveV3Control:
            await CloudSyncService.shared.receiveV3Invalidation()
        case .sharedFocus, .sharedFocusV3:
            await coordinator.sharedFocus?.remoteDataChanged()
        }
    }
}

/// A satisfied network path is only a wake-up hint; CloudKit still confirms account
/// access and the canonical state before any local application occurs.
@MainActor final class CloudReachabilityMonitor {
    static let shared = CloudReachabilityMonitor()

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "Aevora.CloudReachability")
    private var started = false
    private var lastPathSatisfied: Bool?

    private init() {}

    func start() {
        guard !started else { return }
        started = true
        monitor.pathUpdateHandler = { [weak self] path in
            let satisfied = path.status == .satisfied
            Task { @MainActor [weak self] in self?.receive(satisfiedPath: satisfied) }
        }
        monitor.start(queue: queue)
    }

    private func receive(satisfiedPath: Bool) {
        let previous = lastPathSatisfied
        lastPathSatisfied = satisfiedPath
        guard Self.isReconnect(previouslySatisfied: previous, currentlySatisfied: satisfiedPath),
              let sharedFocus = CalendarCoordinator.shared.sharedFocus,
              sharedFocus.hasForegroundScene else { return }
        Task {
            await sharedFocus.remoteDataChanged()
            await CloudSyncService.shared.remoteDataChanged()
        }
    }

    static func isReconnect(previouslySatisfied: Bool?, currentlySatisfied: Bool) -> Bool {
        previouslySatisfied == false && currentlySatisfied
    }
}

#if os(iOS)
@MainActor final class AevoraCloudNotificationDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        if CloudSyncService.configuredIdentifier != nil { application.registerForRemoteNotifications() }
        return true
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any]) async -> UIBackgroundFetchResult {
        await CloudChangeNotifications.receive(userInfo)
        // An invalidation alone does not establish that new data was downloaded.
        return .noData
    }
}
#else
@MainActor final class AevoraCloudNotificationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if CloudSyncService.configuredIdentifier != nil { NSApplication.shared.registerForRemoteNotifications() }
    }

    func application(_ application: NSApplication, didReceiveRemoteNotification userInfo: [String: Any]) {
        Task { await CloudChangeNotifications.receive(userInfo) }
    }
}
#endif
