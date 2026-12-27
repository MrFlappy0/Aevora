import Foundation
import Observation
import WatchConnectivity

/// The last state the phone published. The watch never computes a timer of its own.
@Observable
final class PhoneTimer: NSObject, WCSessionDelegate {
    private(set) var intervalID = ""
    private(set) var state = ""
    private(set) var deadline: Date?
    private(set) var remaining = 0
    private(set) var title = ""
    private(set) var unreachable = false

    var isRunning: Bool { state == "focusing" || state == "takingBreak" }
    var isPaused: Bool { state == "focusPaused" || state == "breakPaused" }
    var isBreak: Bool { state.localizedCaseInsensitiveContains("break") }

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func toggle() {
        guard WCSession.default.isReachable else {
            unreachable = true
            return
        }
        unreachable = false
        var message: [String: Any] = ["commandID": UUID().uuidString, "intervalID": intervalID]
        if isRunning || isPaused {
            message["action"] = isRunning ? "pause" : "resume"
            message["expectedState"] = state
        } else {
            message["action"] = "toggleControl"
        }
        WCSession.default.sendMessage(message, replyHandler: nil) { _ in
            Task { @MainActor in self.unreachable = true }
        }
    }

    private func apply(_ context: [String: Any]) {
        guard let state = context["state"] as? String else { return }
        self.state = state
        intervalID = context["intervalID"] as? String ?? ""
        deadline = context["deadline"] as? Date
        remaining = context["remaining"] as? Int ?? 0
        title = context["title"] as? String ?? ""
        unreachable = false
    }

    nonisolated func session(_ session: WCSession, activationDidCompleteWith activation: WCSessionActivationState, error: Error?) {
        nonisolated(unsafe) let context = session.receivedApplicationContext
        Task { @MainActor in self.apply(context) }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        nonisolated(unsafe) let context = applicationContext
        Task { @MainActor in self.apply(context) }
    }
}
