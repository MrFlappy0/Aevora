#if DEBUG
import SwiftUI

#if os(macOS)
import AppKit

/// Offscreen macOS AppKit snapshot helper for DS-004 high-fidelity visual verification.
/// Renders SwiftUI compositions inside real NSWindow + NSHostingView with explicit .aqua / .darkAqua
/// appearance, avoiding Xcode's 5s macOS preview thunk timeout without modifying code signing.
@MainActor
enum DesignLabMacRenderer {
    static func render<V: View>(
        _ view: V,
        size: CGSize,
        dark: Bool,
        outputPath: String,
        scale: CGFloat = 2.0
    ) throws {
        let appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let wrapped = view
            .environment(\.colorScheme, dark ? .dark : .light)
            .frame(width: size.width, height: size.height)

        let hostingView = NSHostingView(rootView: wrapped)
        hostingView.frame = NSRect(origin: .zero, size: size)
        hostingView.appearance = appearance

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.appearance = appearance
        window.contentView = hostingView
        window.isOpaque = true
        window.backgroundColor = dark ? NSColor(red: 0.067, green: 0.075, blue: 0.090, alpha: 1) : .windowBackgroundColor
        window.layoutIfNeeded()
        hostingView.layoutSubtreeIfNeeded()

        guard let rep = hostingView.bitmapImageRepForCachingDisplay(in: hostingView.bounds) else {
            throw NSError(domain: "DesignLabMacRenderer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing bitmap rep"])
        }
        let targetWidth = Int(size.width * scale)
        let targetHeight = Int(size.height * scale)
        guard let hiResRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: targetWidth,
            pixelsHigh: targetHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw NSError(domain: "DesignLabMacRenderer", code: 2, userInfo: [NSLocalizedDescriptionKey: "Failed hiResRep"])
        }
        hiResRep.size = size
        hostingView.cacheDisplay(in: hostingView.bounds, to: hiResRep)
        _ = rep

        guard let pngData = hiResRep.representation(using: .png, properties: [:]) else {
            throw NSError(domain: "DesignLabMacRenderer", code: 3, userInfo: [NSLocalizedDescriptionKey: "Failed PNG encoding"])
        }
        let url = URL(fileURLWithPath: outputPath)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try pngData.write(to: url)
    }

    static func renderStage1Comparison(outputDir: String) throws {
        for direction in LabDirection.allCases {
            for dark in [false, true] {
                let mode = dark ? "dark" : "light"
                try render(
                    LabComparativeMacFocusView(direction: direction, state: .ready),
                    size: CGSize(width: 900, height: 700),
                    dark: dark,
                    outputPath: "\(outputDir)/stage1_mac_focus_\(direction.shortCode)_\(mode).png"
                )
                try render(
                    LabComparativeMenuBarView(direction: direction, state: .ready),
                    size: CGSize(width: 348, height: 424),
                    dark: dark,
                    outputPath: "\(outputDir)/stage1_menubar_\(direction.shortCode)_\(mode).png"
                )
            }
        }
        try render(
            LabComparativeMacFocusView(direction: .quietIntelligence, state: .focusing),
            size: CGSize(width: 900, height: 700),
            dark: false,
            outputPath: "\(outputDir)/stage1_mac_focus_DirB_Intelligence_active_light.png"
        )
        try render(
            LabComparativeMenuBarView(direction: .quietIntelligence, state: .focusing),
            size: CGSize(width: 348, height: 332),
            dark: false,
            outputPath: "\(outputDir)/stage1_menubar_DirB_Intelligence_active_light.png"
        )
    }

    static func renderStage2Matrix(outputDir: String) throws {
        // 1. Signature Dial Showcase (Light & Dark + Increased Contrast)
        try render(LabDialShowcaseBoard(), size: CGSize(width: 980, height: 560), dark: false, outputPath: "\(outputDir)/stage2_dial_showcase_light.png")
        try render(LabDialShowcaseBoard(), size: CGSize(width: 980, height: 560), dark: true, outputPath: "\(outputDir)/stage2_dial_showcase_dark.png")
        try render(LabDialShowcaseBoard(increasedContrast: true), size: CGSize(width: 980, height: 560), dark: false, outputPath: "\(outputDir)/stage2_dial_showcase_highcontrast.png")

        // 2. macOS Focus Workspace Matrix (480x440, 900x700, 1180x760, 1380x860, Immersion)
        try render(LabMacFocusWorkspace(mode: .compact, state: .ready), size: CGSize(width: 480, height: 440), dark: false, outputPath: "\(outputDir)/stage2_mac_focus_compact_ready_light.png")
        try render(LabMacFocusWorkspace(mode: .standard, state: .ready), size: CGSize(width: 900, height: 700), dark: false, outputPath: "\(outputDir)/stage2_mac_focus_standard_ready_light.png")
        try render(LabMacFocusWorkspace(mode: .standard, state: .ready), size: CGSize(width: 900, height: 700), dark: true, outputPath: "\(outputDir)/stage2_mac_focus_standard_ready_dark.png")
        try render(LabMacFocusWorkspace(mode: .extended, state: .ready), size: CGSize(width: 1180, height: 760), dark: false, outputPath: "\(outputDir)/stage2_mac_focus_extended_ready_light.png")
        try render(LabMacFocusWorkspace(mode: .wideExtended, state: .ready), size: CGSize(width: 1380, height: 860), dark: false, outputPath: "\(outputDir)/stage2_mac_focus_wide_extended_ready_light.png")
        try render(LabMacFocusWorkspace(mode: .wideExtended, state: .focusing), size: CGSize(width: 1380, height: 860), dark: true, outputPath: "\(outputDir)/stage2_mac_focus_wide_extended_active_dark.png")
        try render(LabMacFocusWorkspace(mode: .standard, state: .focusing), size: CGSize(width: 900, height: 700), dark: false, outputPath: "\(outputDir)/stage2_mac_focus_active_light.png")
        try render(LabMacFocusWorkspace(mode: .standard, state: .focusPaused), size: CGSize(width: 900, height: 700), dark: false, outputPath: "\(outputDir)/stage2_mac_focus_paused_light.png")
        try render(LabMacFocusWorkspace(mode: .standard, state: .takingBreak), size: CGSize(width: 900, height: 700), dark: true, outputPath: "\(outputDir)/stage2_mac_focus_break_dark.png")
        try render(LabMacFocusWorkspace(mode: .immersion, state: .focusing), size: CGSize(width: 960, height: 680), dark: true, outputPath: "\(outputDir)/stage2_mac_focus_immersion_dark.png")

        // 3. macOS Tasks, History & Settings
        try render(LabMacTasksView(), size: CGSize(width: 960, height: 680), dark: false, outputPath: "\(outputDir)/stage2_mac_tasks_light.png")
        try render(LabMacTasksView(), size: CGSize(width: 960, height: 680), dark: true, outputPath: "\(outputDir)/stage2_mac_tasks_dark.png")
        try render(LabMacTasksView(emptyFiltered: true), size: CGSize(width: 960, height: 540), dark: false, outputPath: "\(outputDir)/stage2_mac_tasks_empty_light.png")
        try render(LabMacTasksView(useLongTitles: true), size: CGSize(width: 960, height: 680), dark: false, outputPath: "\(outputDir)/stage2_mac_tasks_longemoji_light.png")

        try render(LabMacHistoryView(subtab: .overview), size: CGSize(width: 1120, height: 880), dark: false, outputPath: "\(outputDir)/stage2_mac_history_overview_light.png")
        try render(LabMacHistoryView(subtab: .overview), size: CGSize(width: 1120, height: 880), dark: true, outputPath: "\(outputDir)/stage2_mac_history_overview_dark.png")
        try render(LabMacHistoryView(subtab: .sessions), size: CGSize(width: 1080, height: 680), dark: false, outputPath: "\(outputDir)/stage2_mac_history_sessions_light.png")
        try render(LabMacHistoryView(subtab: .sessions, showTrash: true), size: CGSize(width: 1080, height: 680), dark: false, outputPath: "\(outputDir)/stage2_mac_history_trash_light.png")
        try render(LabMacHistoryView(subtab: .sessions, emptyFiltered: true), size: CGSize(width: 960, height: 540), dark: false, outputPath: "\(outputDir)/stage2_mac_history_sessions_empty_light.png")

        try render(LabMacSettingsView(), size: CGSize(width: 780, height: 540), dark: false, outputPath: "\(outputDir)/stage2_mac_settings_light.png")
        try render(LabMacSettingsView(), size: CGSize(width: 780, height: 540), dark: true, outputPath: "\(outputDir)/stage2_mac_settings_dark.png")

        // 4. macOS Menu Bar Command Center (all lifecycle states)
        try render(LabMenuBarCommandCenter(state: .ready), size: CGSize(width: 348, height: 422), dark: false, outputPath: "\(outputDir)/stage2_menubar_ready_light.png")
        try render(LabMenuBarCommandCenter(state: .ready), size: CGSize(width: 348, height: 422), dark: true, outputPath: "\(outputDir)/stage2_menubar_ready_dark.png")
        try render(LabMenuBarCommandCenter(state: .focusing), size: CGSize(width: 348, height: 320), dark: false, outputPath: "\(outputDir)/stage2_menubar_active_light.png")
        try render(LabMenuBarCommandCenter(state: .focusPaused, showAbandonConfirm: true), size: CGSize(width: 348, height: 422), dark: true, outputPath: "\(outputDir)/stage2_menubar_paused_confirm_dark.png")
        try render(LabMenuBarCommandCenter(state: .breakReady), size: CGSize(width: 348, height: 344), dark: false, outputPath: "\(outputDir)/stage2_menubar_break_ready_light.png")
        try render(LabMenuBarCommandCenter(state: .takingBreak), size: CGSize(width: 348, height: 320), dark: false, outputPath: "\(outputDir)/stage2_menubar_taking_break_light.png")
        try render(LabMenuBarCommandCenter(state: .pendingSave), size: CGSize(width: 348, height: 340), dark: false, outputPath: "\(outputDir)/stage2_menubar_pending_save_light.png")

        // 5. macOS Mini Player (Compact, Expanded, Reduce Transparency Opaque Fallback)
        try render(LabMiniPlayerView(expanded: false, state: .focusing), size: CGSize(width: 254, height: 90), dark: false, outputPath: "\(outputDir)/stage2_miniplayer_compact_light.png")
        try render(LabMiniPlayerView(expanded: false, state: .focusPaused), size: CGSize(width: 254, height: 90), dark: true, outputPath: "\(outputDir)/stage2_miniplayer_compact_dark.png")
        try render(LabMiniPlayerView(expanded: true, state: .focusing), size: CGSize(width: 318, height: 168), dark: false, outputPath: "\(outputDir)/stage2_miniplayer_expanded_light.png")
        try render(LabMiniPlayerView(expanded: true, state: .takingBreak, reduceTransparency: true), size: CGSize(width: 318, height: 168), dark: true, outputPath: "\(outputDir)/stage2_miniplayer_expanded_opaque_dark.png")

        // 6. System Surfaces Boards (Dynamic Island/Live Activity & Widgets/Control Center)
        try render(LabLiveActivityBoard(), size: CGSize(width: 780, height: 830), dark: true, outputPath: "\(outputDir)/stage2_dynamic_island_and_live_activity.png")
        try render(LabWidgetsBoard(), size: CGSize(width: 780, height: 730), dark: false, outputPath: "\(outputDir)/stage2_widgets_and_control_center_light.png")
        try render(LabWidgetsBoard(), size: CGSize(width: 780, height: 730), dark: true, outputPath: "\(outputDir)/stage2_widgets_and_control_center_dark.png")
    }
}
#endif
#endif
