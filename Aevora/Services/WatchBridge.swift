#if os(iOS)
import WatchConnectivity

/// Mirrors the phone's timer to the watch. The watch owns no timer: its buttons are
/// sent back here and go through the same command path as the Live Activity.
final class WatchBridge: NSObject, WCSessionDelegate {
    static let shared = WatchBridge()
    private var latest: [String: Any] = [:]

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func publish(_ snapshot: TimerSurfaceSnapshot) {
        var context: [String: Any] = [
            "intervalID": snapshot.intervalID, "state": snapshot.state,
            "remaining": snapshot.remainingSeconds, "title": snapshot.title
        ]
        context["deadline"] = snapshot.deadline
        latest = context
        send()
    }

    private func send() {
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated, session.isWatchAppInstalled,
              !latest.isEmpty else { return }
        try? session.updateApplicationContext(latest)
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in WatchBridge.shared.send() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) { session.activate() }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        guard let action = message["action"] as? String else { return }
        let intervalID = message["intervalID"] as? String ?? ""
        let commandID = message["commandID"] as? String
        let expectedState = message["expectedState"] as? String
        Task { @MainActor in
            // A stale command is refused by the timer itself; the next context corrects the watch.
            try? await TimerSurfaceLiveActivityBridge.perform(action, intervalID, commandID, expectedState)
        }
    }
}
#endif
