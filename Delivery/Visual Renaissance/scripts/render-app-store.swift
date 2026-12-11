import AppKit
import CoreText
import Foundation

struct CaptureSource {
    let directory: String
    let name: String
}

struct Creative {
    let iphoneCapture: CaptureSource
    let ipadCapture: CaptureSource
    let filename: String
    let eyebrow: String
    let title: [String]
    let subtitle: String
}

let project = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let captureRoot = project.appendingPathComponent("Delivery/Visual Renaissance/Original Captures")
let outputRoot = project.appendingPathComponent("Delivery/Visual Renaissance/App Store Kit/Compositions")
let v6Light = "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"
let runtimeV7 = "iOS 27.2/en/Runtime Visual Kit 2026-12-10 v7"

func v6Capture(_ name: String) -> CaptureSource {
    CaptureSource(directory: v6Light, name: name)
}

func runtimeCapture(_ name: String) -> CaptureSource {
    CaptureSource(directory: runtimeV7, name: name)
}

let creatives = [
    Creative(iphoneCapture: v6Capture("focus-overview"), ipadCapture: v6Capture("focus-overview"), filename: "01-focus", eyebrow: "FOCUS, AT YOUR OWN PACE", title: ["Make room", "for deep work."], subtitle: "A thoughtful timer that starts with your rhythm."),
    Creative(iphoneCapture: v6Capture("tasks-overview"), ipadCapture: v6Capture("tasks-overview"), filename: "02-tasks", eyebrow: "A PLACE FOR THE NEXT THING", title: ["Keep the next step", "in clear view."], subtitle: "Organize focus around work that matters."),
    Creative(iphoneCapture: runtimeCapture("history-sessions"), ipadCapture: runtimeCapture("history-overview"), filename: "03-history", eyebrow: "SEE YOUR RHYTHM", title: ["A clearer view of", "focused time."], subtitle: "Sessions and patterns, gathered in one place.")
]

func loadCapture(_ source: CaptureSource, device: String) throws -> NSImage {
    let url = captureRoot.appendingPathComponent(device)
        .appendingPathComponent(source.directory)
        .appendingPathComponent("\(source.name).png")
    guard let image = NSImage(contentsOf: url) else {
        throw NSError(domain: "VisualRenaissance", code: 1, userInfo: [NSLocalizedDescriptionKey: "Missing capture: \(url.path)"])
    }
    return image
}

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

func render(_ creative: Creative, device: String, size: CGSize, folder: String) throws {
    let captureSource: CaptureSource
    switch folder {
    case "iPhone": captureSource = creative.iphoneCapture
    case "iPad": captureSource = creative.ipadCapture
    case "Mac": throw NSError(domain: "VisualRenaissance", code: 3, userInfo: [NSLocalizedDescriptionKey: "Mac compositions are rendered by render-mac-app-store.swift"])
    default: throw NSError(domain: "VisualRenaissance", code: 3, userInfo: [NSLocalizedDescriptionKey: "Unknown output folder: \(folder)"])
    }
    let capture = try loadCapture(captureSource, device: device)
    let canvas = NSImage(size: size)
    canvas.lockFocus()

    NSColor(calibratedRed: 0.958, green: 0.967, blue: 0.984, alpha: 1).setFill()
    NSBezierPath(rect: CGRect(origin: .zero, size: size)).fill()

    let wash = NSGradient(colors: [
        NSColor(calibratedRed: 0.925, green: 0.951, blue: 0.989, alpha: 0.95),
        NSColor(calibratedRed: 0.985, green: 0.985, blue: 0.985, alpha: 0)
    ])!
    wash.draw(in: CGRect(x: 0, y: size.height * 0.52, width: size.width, height: size.height * 0.48), angle: 90)

    let phone = size.height > size.width * 1.7
    let scale = min(size.width * (phone ? 0.72 : 0.68) / capture.size.width,
                    size.height * (phone ? 0.61 : 0.56) / capture.size.height)
    let shotSize = CGSize(width: capture.size.width * scale, height: capture.size.height * scale)
    let inset: CGFloat = phone ? 17 : 24
    let card = CGRect(x: (size.width - shotSize.width) / 2 - inset,
                      y: size.height * 0.07,
                      width: shotSize.width + inset * 2,
                      height: shotSize.height + inset * 2)

    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedWhite: 0.08, alpha: 0.14)
    shadow.shadowBlurRadius = size.width * 0.025
    shadow.shadowOffset = CGSize(width: 0, height: -size.height * 0.008)
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    NSColor.white.setFill()
    NSBezierPath(roundedRect: card, xRadius: size.width * 0.035, yRadius: size.width * 0.035).fill()
    NSGraphicsContext.current?.restoreGraphicsState()

    capture.draw(in: CGRect(x: (size.width - shotSize.width) / 2,
                            y: card.minY + inset,
                            width: shotSize.width,
                            height: shotSize.height),
                 from: .zero,
                 operation: .sourceOver,
                 fraction: 1)

    let center = size.width / 2
    let blue = NSColor(calibratedRed: 0.05, green: 0.34, blue: 0.77, alpha: 1)
    let ink = NSColor(calibratedRed: 0.08, green: 0.10, blue: 0.14, alpha: 1)
    let muted = NSColor(calibratedRed: 0.32, green: 0.36, blue: 0.43, alpha: 1)
    let titlePointSize = size.width * (phone ? 0.064 : 0.045)
    let titleLineSpacing = size.width * (phone ? 0.068 : 0.052)
    drawLine(creative.eyebrow, centerX: center, baseline: size.height * 0.902,
             pointSize: size.width * (phone ? 0.024 : 0.019), weight: .semibold, color: blue)
    for (index, line) in creative.title.enumerated() {
        drawLine(line, centerX: center,
                 baseline: size.height * (phone ? 0.84 : 0.86) - CGFloat(index) * titleLineSpacing,
                 pointSize: titlePointSize, weight: .bold, color: ink)
    }
    drawLine(creative.subtitle, centerX: center, baseline: size.height * (phone ? 0.78 : 0.70),
             pointSize: size.width * (phone ? 0.028 : 0.021), weight: .regular, color: muted)
    canvas.unlockFocus()

    guard let tiff = canvas.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let jpg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.94]) else {
        throw NSError(domain: "VisualRenaissance", code: 2, userInfo: [NSLocalizedDescriptionKey: "Could not encode composition"])
    }
    let url = outputRoot.appendingPathComponent(folder).appendingPathComponent("\(creative.filename).jpg")
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try jpg.write(to: url)
}

for creative in creatives {
    // The exported bitmap follows the device pixel dimensions, not its logical point size.
    try render(creative, device: "iPhone 18 Pro", size: CGSize(width: 1206, height: 2622), folder: "iPhone")
    try render(creative, device: "iPad Air 13-inch (M4)", size: CGSize(width: 2048, height: 2732), folder: "iPad")
}
print("Rendered 3 iPhone (1206 × 2622 px) and 3 iPad (2048 × 2732 px) App Store compositions from v6 and v7 XCTest captures.")
