import AppKit
import CoreText
import Foundation

struct Creative {
    let source: String
    let filename: String
    let eyebrow: String
    let title: [String]
    let subtitle: [String]
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let captureRoot = root.appendingPathComponent("Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/Product Reinvention Final 2026-12-10 v7/Mac")
let outputRoot = root.appendingPathComponent("Delivery/Visual Renaissance/App Store Kit/Compositions/Mac")
let creatives = [
    Creative(source: "focus-ready", filename: "01-focus", eyebrow: "AEVORA  /  MAC", title: ["Focus, with", "more room."], subtitle: ["A considered timer,", "ready for your desktop."]),
    Creative(source: "tasks-overview", filename: "02-tasks", eyebrow: "A PLACE FOR THE NEXT THING", title: ["Keep tasks", "close to focus."], subtitle: ["Plan the next step,", "then start when ready."]),
    Creative(source: "history-overview", filename: "03-history", eyebrow: "LOOK BACK WITH CLARITY", title: ["See your", "focus take shape."], subtitle: ["Sessions, summaries,", "and activity over time."])
]

func drawLine(_ text: String, centerX: CGFloat, baseline: CGFloat, pointSize: CGFloat, weight: NSFont.Weight, color: NSColor) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    let appFont = NSFont.systemFont(ofSize: pointSize, weight: weight)
    let font = CTFontCreateWithName(appFont.fontName as CFString, pointSize, nil)
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.cgColor
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
    let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    context.textPosition = CGPoint(x: centerX - width / 2, y: baseline)
    CTLineDraw(line, context)
}

func render(_ creative: Creative) throws {
    let captureURL = captureRoot.appendingPathComponent("\(creative.source).png")
    guard let capture = NSImage(contentsOf: captureURL) else {
        throw NSError(domain: "VisualRenaissance", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing authentic XCTest capture: \(captureURL.path)"])
    }

    let size = CGSize(width: 1280, height: 800)
    let canvas = NSImage(size: size)
    canvas.lockFocus()
    NSColor(calibratedRed: 0.953, green: 0.966, blue: 0.985, alpha: 1).setFill()
    NSBezierPath(rect: CGRect(origin: .zero, size: size)).fill()
    NSGradient(colors: [
        NSColor(calibratedRed: 0.89, green: 0.927, blue: 0.977, alpha: 0.84),
        NSColor(calibratedRed: 0.97, green: 0.977, blue: 0.992, alpha: 0.05)
    ])!.draw(in: CGRect(x: 0, y: 430, width: 1280, height: 370), angle: 90)

    let frame = CGRect(x: 56, y: 72, width: 820, height: 684)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedWhite: 0.04, alpha: 0.22)
    shadow.shadowBlurRadius = 28
    shadow.shadowOffset = CGSize(width: 0, height: -8)
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    NSColor.white.setFill()
    NSBezierPath(roundedRect: frame.insetBy(dx: -12, dy: -12), xRadius: 28, yRadius: 28).fill()
    NSGraphicsContext.current?.restoreGraphicsState()
    capture.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1)

    let blue = NSColor(calibratedRed: 0.04, green: 0.33, blue: 0.76, alpha: 1)
    let ink = NSColor(calibratedRed: 0.08, green: 0.10, blue: 0.15, alpha: 1)
    let muted = NSColor(calibratedRed: 0.32, green: 0.36, blue: 0.43, alpha: 1)
    drawLine(creative.eyebrow, centerX: 1072, baseline: 605, pointSize: 15, weight: .semibold, color: blue)
    drawLine(creative.title[0], centerX: 1072, baseline: 513, pointSize: 43, weight: .bold, color: ink)
    drawLine(creative.title[1], centerX: 1072, baseline: 458, pointSize: 43, weight: .bold, color: ink)
    drawLine(creative.subtitle[0], centerX: 1072, baseline: 398, pointSize: 20, weight: .regular, color: muted)
    drawLine(creative.subtitle[1], centerX: 1072, baseline: 367, pointSize: 20, weight: .regular, color: muted)
    canvas.unlockFocus()

    guard let tiff = canvas.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let jpg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.94]) else {
        throw NSError(domain: "VisualRenaissance", code: 2, userInfo: [NSLocalizedDescriptionKey: "Unable to encode Mac App Store composition"])
    }
    try FileManager.default.createDirectory(at: outputRoot, withIntermediateDirectories: true)
    try jpg.write(to: outputRoot.appendingPathComponent("\(creative.filename).jpg"))
}

for creative in creatives { try render(creative) }
print("Rendered three 1280 × 800 Mac compositions from current v7 XCTest window captures.")
