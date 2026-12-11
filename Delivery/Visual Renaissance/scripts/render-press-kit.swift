import AppKit
import CoreText
import Foundation

let project = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let productReinvention = CommandLine.arguments.contains("--product-reinvention")
let captureDirectory = productReinvention
    ? "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"
    : "iOS 27.2/en"
let iPadCaptureDirectory = productReinvention
    ? "iOS 27.2/en/Product Reinvention Final 2026-12-10 v6/Light"
    : captureDirectory
let captureName = productReinvention ? "focus-overview.png" : "focus-ready.png"
let captureURL = project.appendingPathComponent("Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/\(captureDirectory)/\(captureName)")
let output = project.appendingPathComponent(productReinvention
    ? "Delivery/Visual Renaissance/Product Reinvention Press Kit/Exports"
    : "Delivery/Visual Renaissance/Archive/Press Kit/Exports")
let iPadURL = project.appendingPathComponent("Delivery/Visual Renaissance/Original Captures/iPad Air 13-inch (M4)/\(iPadCaptureDirectory)/\(captureName)")
let macURL = project.appendingPathComponent("Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/focus-ready.png")
guard let capture = NSImage(contentsOf: captureURL),
      let iPadCapture = NSImage(contentsOf: iPadURL) else {
    fatalError("Missing Focus-ready iPhone capture.")
}
let macCapture = productReinvention ? nil : NSImage(contentsOf: macURL)

func draw(_ value: String, centerX: CGFloat, baseline: CGFloat, size: CGFloat, weight: NSFont.Weight, color: NSColor) {
    guard let context = NSGraphicsContext.current?.cgContext else { return }
    let appFont = NSFont.systemFont(ofSize: size, weight: weight)
    let font = CTFontCreateWithName(appFont.fontName as CFString, size, nil)
    let attributes: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.cgColor
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: value, attributes: attributes))
    let width = CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
    context.textPosition = CGPoint(x: centerX - width / 2, y: baseline)
    CTLineDraw(line, context)
}

func drawDevice(_ image: NSImage, frame: CGRect, inset: CGFloat, radius: CGFloat) {
    let card = frame.insetBy(dx: -inset, dy: -inset)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor(calibratedWhite: 0.06, alpha: 0.20)
    shadow.shadowBlurRadius = frame.width * 0.035
    shadow.shadowOffset = CGSize(width: 0, height: -frame.height * 0.012)
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    NSColor.white.setFill()
    NSBezierPath(roundedRect: card, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.current?.restoreGraphicsState()
    image.draw(in: frame, from: .zero, operation: .sourceOver, fraction: 1)
}

func render(name: String, size: CGSize, layout: String) throws {
    let image = NSImage(size: size)
    image.lockFocus()

    NSColor(calibratedRed: 0.958, green: 0.967, blue: 0.984, alpha: 1).setFill()
    NSBezierPath(rect: CGRect(origin: .zero, size: size)).fill()

    let blue = NSColor(calibratedRed: 0.05, green: 0.34, blue: 0.77, alpha: 1)
    let ink = NSColor(calibratedRed: 0.08, green: 0.10, blue: 0.14, alpha: 1)
    let muted = NSColor(calibratedRed: 0.32, green: 0.36, blue: 0.43, alpha: 1)
    let scale: CGFloat
    let origin: CGPoint
    let textCenter: CGFloat

    if layout == "horizontal" {
        scale = size.height * 0.86 / capture.size.height
        origin = CGPoint(x: size.width * 0.69, y: size.height * 0.07)
        textCenter = size.width * 0.25
        draw("AEVORA  /  FOCUS", centerX: textCenter, baseline: size.height * 0.78, size: 32, weight: .semibold, color: blue)
        draw("Quiet time.", centerX: textCenter, baseline: size.height * 0.60, size: 112, weight: .bold, color: ink)
        draw("Clear mind.", centerX: textCenter, baseline: size.height * 0.49, size: 112, weight: .bold, color: ink)
        draw("A thoughtful timer, shaped around your rhythm.", centerX: textCenter, baseline: size.height * 0.39, size: 34, weight: .regular, color: muted)
        draw("Quiet Sophistication. Native by design.", centerX: textCenter, baseline: size.height * 0.32, size: 26, weight: .medium, color: muted)
    } else {
        let maxHeight = size.height * (layout == "square" ? 0.53 : 0.55)
        scale = maxHeight / capture.size.height
        let imageWidth = capture.size.width * scale
        origin = CGPoint(x: (size.width - imageWidth) / 2, y: size.height * 0.045)
        textCenter = size.width / 2
        let headingSize = size.width * (layout == "square" ? 0.074 : 0.068)
        draw("AEVORA  /  FOCUS", centerX: textCenter, baseline: size.height * 0.91, size: size.width * 0.024, weight: .semibold, color: blue)
        draw("Quiet time.", centerX: textCenter, baseline: size.height * 0.82, size: headingSize, weight: .bold, color: ink)
        draw("Clear mind.", centerX: textCenter, baseline: size.height * 0.82 - headingSize * 1.14, size: headingSize, weight: .bold, color: ink)
        draw("A thoughtful timer, shaped around your rhythm.", centerX: textCenter, baseline: size.height * 0.66, size: size.width * 0.028, weight: .regular, color: muted)
        draw("Quiet Sophistication. Native by design.", centerX: textCenter, baseline: size.height * 0.615, size: size.width * 0.022, weight: .medium, color: muted)
    }

    if layout == "horizontal" {
        if let macCapture {
            let macHeight = size.height * 0.56
            let macFrame = CGRect(x: size.width * 0.50, y: size.height * 0.30,
                                  width: macHeight * macCapture.size.width / macCapture.size.height, height: macHeight)
            drawDevice(macCapture, frame: macFrame, inset: 12, radius: 24)
        }
        let iPadHeight = size.height * 0.54
        let iPadFrame = CGRect(x: size.width * 0.72, y: size.height * 0.16,
                               width: iPadHeight * iPadCapture.size.width / iPadCapture.size.height, height: iPadHeight)
        let phoneHeight = size.height * 0.56
        let phoneFrame = CGRect(x: size.width * 0.84, y: size.height * 0.09,
                                width: phoneHeight * capture.size.width / capture.size.height, height: phoneHeight)
        drawDevice(iPadCapture, frame: iPadFrame, inset: 10, radius: 22)
        drawDevice(capture, frame: phoneFrame, inset: 8, radius: 20)
    } else {
        let imageSize = CGSize(width: capture.size.width * scale, height: capture.size.height * scale)
        let frame = CGRect(origin: origin, size: imageSize)
        drawDevice(capture, frame: frame, inset: 16, radius: size.width * 0.025)
    }
    image.unlockFocus()

    guard let tiff = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let jpg = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.94]) else {
        throw NSError(domain: "VisualRenaissance", code: 4, userInfo: [NSLocalizedDescriptionKey: "Could not encode press asset"])
    }
    let url = output.appendingPathComponent(name)
    try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    try jpg.write(to: url)
}

try render(name: "aevora-press-horizontal-2400x1350.jpg", size: CGSize(width: 2400, height: 1350), layout: "horizontal")
try render(name: "aevora-launch-square-1600x1600.jpg", size: CGSize(width: 1600, height: 1600), layout: "square")
try render(name: "aevora-launch-vertical-1080x1920.jpg", size: CGSize(width: 1080, height: 1920), layout: "vertical")
print(productReinvention
    ? "Rendered Press & Launch assets from the current iPad and iPhone v6 captures."
    : "Rendered historical Visual Renaissance Press & Launch assets.")
