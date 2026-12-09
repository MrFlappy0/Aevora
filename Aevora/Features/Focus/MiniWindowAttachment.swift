#if os(macOS)
import SwiftUI
import AppKit

nonisolated enum MiniWindowFrameRecovery {
    static func clampedFrame(
        _ frame: CGRect,
        availableScreens: [CGRect],
        preferredScreen: CGRect?
    ) -> CGRect? {
        guard !availableScreens.isEmpty else { return nil }
        guard !availableScreens.contains(where: { $0.contains(frame) }),
              let screen = preferredScreen ?? availableScreens.first else {
            return nil
        }
        var adjusted = frame
        adjusted.origin.x = min(max(frame.minX, screen.minX), max(screen.minX, screen.maxX - frame.width))
        adjusted.origin.y = min(max(frame.minY, screen.minY), max(screen.minY, screen.maxY - frame.height))
        return adjusted
    }
}

/// AppKit is limited to frame recovery, which SwiftUI scene placement does not
/// reapply when a previously saved display disappears. No focus or timer ownership.
struct MiniWindowAttachment: NSViewRepresentable {
    func makeNSView(context: Context) -> Attachment { Attachment() }
    func updateNSView(_ nsView: Attachment, context: Context) {}

    final class Attachment: NSView {
        private var observer: NSObjectProtocol?
        private var resizeObserver: NSObjectProtocol?
        private weak var observedWindow: NSWindow?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if observedWindow !== window {
                if let resizeObserver {
                    NotificationCenter.default.removeObserver(resizeObserver)
                    self.resizeObserver = nil
                }
                observedWindow = window
            }
            guard NSClassFromString("XCTestCase") == nil, let window else { return }
            window.identifier = NSUserInterfaceItemIdentifier("mini-timer")
            window.setFrameAutosaveName("AevoraMiniTimer")
            recoverFrame()
            if resizeObserver == nil {
                resizeObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.didResizeNotification, object: window, queue: .main
                ) { [weak self] _ in
                    guard let self else { return }
                    Task { @MainActor in self.recoverFrame() }
                }
            }
            if observer == nil {
                observer = NotificationCenter.default.addObserver(
                    forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
                ) { [weak self] _ in
                    guard let self else { return }
                    Task { @MainActor in self.recoverFrame() }
                }
            }
        }

        private func recoverFrame() {
            guard let window else { return }
            guard let adjusted = MiniWindowFrameRecovery.clampedFrame(
                window.frame,
                availableScreens: NSScreen.screens.map(\.visibleFrame),
                preferredScreen: window.screen?.visibleFrame
            ) else { return }
            window.setFrame(adjusted, display: true)
        }

        isolated deinit {
            if let observer { NotificationCenter.default.removeObserver(observer) }
            if let resizeObserver { NotificationCenter.default.removeObserver(resizeObserver) }
        }
    }
}
#endif
