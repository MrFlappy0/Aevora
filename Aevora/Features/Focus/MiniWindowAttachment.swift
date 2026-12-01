#if os(macOS)
import SwiftUI
import AppKit

/// AppKit is limited to frame recovery, which SwiftUI scene placement does not
/// reapply when a previously saved display disappears. No focus or timer ownership.
struct MiniWindowAttachment: NSViewRepresentable {
    func makeNSView(context: Context) -> Attachment { Attachment() }
    func updateNSView(_ nsView: Attachment, context: Context) {}

    final class Attachment: NSView {
        private var observer: NSObjectProtocol?
        private var resizeObserver: NSObjectProtocol?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard NSClassFromString("XCTestCase") == nil, let window else { return }
            window.identifier = NSUserInterfaceItemIdentifier("mini-timer")
            window.setFrameAutosaveName("AevoraMiniTimer")
            recoverFrame()
            if resizeObserver == nil {
                resizeObserver = NotificationCenter.default.addObserver(
                    forName: NSWindow.didResizeNotification, object: window, queue: .main
                ) { [weak self] _ in
                    Task { @MainActor in self?.recoverFrame() }
                }
            }
            if observer == nil {
                observer = NotificationCenter.default.addObserver(
                    forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
                ) { [weak self] _ in
                    Task { @MainActor in self?.recoverFrame() }
                }
            }
        }

        private func recoverFrame() {
            guard let window else { return }
            let screens = NSScreen.screens.map(\.visibleFrame)
            guard !screens.contains(where: { $0.contains(window.frame) }),
                  let screen = window.screen?.visibleFrame ?? screens.first else { return }
            var frame = window.frame
            frame.origin.x = min(max(frame.minX, screen.minX), max(screen.minX, screen.maxX - frame.width))
            frame.origin.y = min(max(frame.minY, screen.minY), max(screen.minY, screen.maxY - frame.height))
            window.setFrame(frame, display: true)
        }

        deinit {
            if let observer { NotificationCenter.default.removeObserver(observer) }
            if let resizeObserver { NotificationCenter.default.removeObserver(resizeObserver) }
        }
    }
}
#endif
