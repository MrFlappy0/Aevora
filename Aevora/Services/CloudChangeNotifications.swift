import CloudKit
import Foundation
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Stable subscription identities, shared by every supported platform.
nonisolated enum CloudChangeChannel: String {
    case archive = "aevora.archive.v2"
    case sharedFocus = "aevora.shared-focus.v2"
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
        case .archive:
            await CloudSyncService.shared.remoteDataChanged()
        case .sharedFocus:
            await coordinator.sharedFocus?.remoteDataChanged()
        }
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
