import Foundation

/// Appearance mode preference matching `@AppStorage("appearanceMode")`.
nonisolated enum AevoraAppearancePreference: Int, CaseIterable, Sendable {
    case automatic = 0
    case light = 1
    case dark = 2
}

/// Pure geometric and non-linear scale math for Aevora's 300° open-arc chronograph dial.
nonisolated enum AevoraDialScale {
    static let minMinutes: Int = 1
    static let maxMinutes: Int = 180
    static let pivotMinutes: Int = 60
    /// 60 % of the arc circumference is dedicated to 1...60 min for crisp 1-minute precision.
    static let pivotFraction: Double = 0.60
    /// 120° in SwiftUI coordinates corresponds to 7 o'clock (0° = 3 o'clock, 90° = 6 o'clock).
    static let startAngleDegrees: Double = 120.0
    /// 300° clockwise sweep ends at 420° (60°, 5 o'clock), preserving a calm 60° bottom aperture.
    static let sweepDegrees: Double = 300.0

    static func clampedMinutes(_ minutes: Int) -> Int {
        min(max(minutes, minMinutes), maxMinutes)
    }

    /// Maps a duration in `1...180` minutes to a normalized `[0, 1]` readiness dial position.
    static func fraction(forMinutes minutes: Int) -> Double {
        let clamped = Double(clampedMinutes(minutes))
        if clamped <= Double(pivotMinutes) {
            return (clamped / Double(pivotMinutes)) * pivotFraction
        }
        let extendedSpan = Double(maxMinutes - pivotMinutes)
        return pivotFraction + ((clamped - Double(pivotMinutes)) / extendedSpan) * (1.0 - pivotFraction)
    }

    /// Maps a normalized `[0, 1]` dial position back to a valid `1...180` integer duration.
    static func minutes(forFraction fraction: Double) -> Int {
        let f = min(max(fraction, 0.0), 1.0)
        if f <= pivotFraction {
            return clampedMinutes(Int((f / pivotFraction * Double(pivotMinutes)).rounded()))
        }
        let extendedSpan = Double(maxMinutes - pivotMinutes)
        let raw = Double(pivotMinutes) + ((f - pivotFraction) / (1.0 - pivotFraction)) * extendedSpan
        return clampedMinutes(Int(raw.rounded()))
    }

    /// Active countdown & break progress stays strictly linear from `FocusPresentation.progress`.
    static func activeFraction(progress: Double) -> Double {
        min(max(progress, 0.0), 1.0)
    }

    /// Degrees along the dial face (`120°...420°`) for a normalized `[0, 1]` position.
    static func angleDegrees(forFraction fraction: Double) -> Double {
        startAngleDegrees + min(max(fraction, 0.0), 1.0) * sweepDegrees
    }
}

/// Validates direct numeric duration entry against Aevora's supported `1...180` minute bounds.
nonisolated enum AevoraDurationInput {
    static func validatedMinutes(from rawText: String) -> Int? {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let value = Int(trimmed) else {
            return nil
        }
        guard value >= AevoraDialScale.minMinutes, value <= AevoraDialScale.maxMinutes else {
            return nil
        }
        return value
    }
}

/// Platform-independent sRGB color representation used for verified WCAG contrast checks.
nonisolated struct AevoraRGBA: Equatable, Sendable {
    let red: Double
    let green: Double
    let blue: Double
    let alpha: Double

    init(red: Double, green: Double, blue: Double, alpha: Double = 1.0) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
        self.alpha = min(max(alpha, 0), 1)
    }

    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }

    static let white = AevoraRGBA(red: 1, green: 1, blue: 1)
    static let black = AevoraRGBA(red: 0, green: 0, blue: 0)

    /// Alpha-composites this color over an opaque backdrop in sRGB space.
    func composited(over backdrop: AevoraRGBA) -> AevoraRGBA {
        let a = alpha
        return AevoraRGBA(
            red: red * a + backdrop.red * (1.0 - a),
            green: green * a + backdrop.green * (1.0 - a),
            blue: blue * a + backdrop.blue * (1.0 - a),
            alpha: 1.0
        )
    }

    /// Relative luminance per WCAG 2.1.
    var relativeLuminance: Double {
        func linearize(_ channel: Double) -> Double {
            if channel <= 0.04045 { return channel / 12.92 }
            return pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linearize(red) + 0.7152 * linearize(green) + 0.0722 * linearize(blue)
    }

    /// WCAG 2.1 contrast ratio against an opaque background color (`>= 1.0`).
    func contrastRatio(on background: AevoraRGBA) -> Double {
        let fg = alpha < 1.0 ? composited(over: background) : self
        let l1 = max(fg.relativeLuminance, background.relativeLuminance)
        let l2 = min(fg.relativeLuminance, background.relativeLuminance)
        return (l1 + 0.05) / (l2 + 0.05)
    }
}

/// Pure RGB specification of Aevora's production palette tokens for automated WCAG verification.
nonisolated struct AevoraPaletteSpec: Equatable, Sendable {
    let isDark: Bool
    let increasedContrast: Bool

    // MARK: Validated Core Brand & CTA Hexes
    static let accentLight = AevoraRGBA(hex: 0x0060D6)
    static let accentDark = AevoraRGBA(hex: 0x4099FF)
    static let ctaDarkPrimary = AevoraRGBA(hex: 0x116AD5)
    static let ctaDarkRecovery = AevoraRGBA(hex: 0x13743F)
    static let ctaDarkAttention = AevoraRGBA(hex: 0xA24E00)

    // MARK: Surfaces
    var canvas: AevoraRGBA {
        isDark ? AevoraRGBA(hex: 0x121418) : AevoraRGBA(hex: 0xF4F5F8)
    }

    var surfacePrimary: AevoraRGBA {
        isDark ? AevoraRGBA(hex: 0x1C1F25) : AevoraRGBA(hex: 0xFFFFFF)
    }

    var surfaceSecondary: AevoraRGBA {
        isDark ? AevoraRGBA(hex: 0x252931) : AevoraRGBA(hex: 0xEEF1F6)
    }

    // MARK: Text Hierarchy
    var textPrimary: AevoraRGBA {
        isDark ? AevoraRGBA(hex: 0xF5F7FA) : AevoraRGBA(hex: 0x14171C)
    }

    var textSecondary: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0xCFD6E3) : AevoraRGBA(hex: 0x333A48)
        }
        return isDark ? AevoraRGBA(hex: 0xABB4C4) : AevoraRGBA(hex: 0x525A6B)
    }

    var textTertiary: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0xB5BFCE) : AevoraRGBA(hex: 0x404757)
        }
        return isDark ? AevoraRGBA(hex: 0x8F98AA) : AevoraRGBA(hex: 0x5E6678)
    }

    // MARK: Identity & Progress
    var identityAccent: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0x66B0FF) : AevoraRGBA(hex: 0x004AAD)
        }
        return isDark ? Self.accentDark : Self.accentLight
    }

    var progressRecovery: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0x5AD695) : AevoraRGBA(hex: 0x0D5E30)
        }
        return isDark ? AevoraRGBA(hex: 0x38C77D) : AevoraRGBA(hex: 0x157A42)
    }

    var progressAttention: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0xFFB966) : AevoraRGBA(hex: 0x853B00)
        }
        return isDark ? AevoraRGBA(hex: 0xFFA338) : AevoraRGBA(hex: 0xA14D00)
    }

    var progressDestructive: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0xFF8580) : AevoraRGBA(hex: 0x9E1717)
        }
        return isDark ? AevoraRGBA(hex: 0xFF615C) : AevoraRGBA(hex: 0xC22121)
    }

    // MARK: Prominent CTA Fills (paired with white label)
    var primaryCTAFill: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0x0E56AD) : AevoraRGBA(hex: 0x004AAD)
        }
        return isDark ? Self.ctaDarkPrimary : Self.accentLight
    }

    var recoveryCTAFill: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0x0E5B30) : AevoraRGBA(hex: 0x0D5E30)
        }
        return isDark ? Self.ctaDarkRecovery : AevoraRGBA(hex: 0x157A42)
    }

    var attentionCTAFill: AevoraRGBA {
        if increasedContrast {
            return isDark ? AevoraRGBA(hex: 0x823E00) : AevoraRGBA(hex: 0x853B00)
        }
        return isDark ? Self.ctaDarkAttention : AevoraRGBA(hex: 0xA14D00)
    }

    var destructiveCTAFill: AevoraRGBA {
        if increasedContrast {
            return AevoraRGBA(hex: 0x9E1717)
        }
        return isDark ? AevoraRGBA(hex: 0xC72424) : AevoraRGBA(hex: 0xC22121)
    }

    // MARK: Badge Text & Fill (verified >= 4.5:1 even on tinted elevated & canvas surfaces)
    func badgeText(for role: AevoraSemanticRoleCore) -> AevoraRGBA {
        switch role {
        case .focus:
            return isDark ? AevoraRGBA(hex: 0x66B0FF) : AevoraRGBA(hex: 0x004AAD)
        case .recovery:
            return isDark ? AevoraRGBA(hex: 0x5AD695) : AevoraRGBA(hex: 0x0D5E30)
        case .attention:
            return isDark ? AevoraRGBA(hex: 0xFFB966) : AevoraRGBA(hex: 0x853B00)
        case .destructive:
            return isDark ? AevoraRGBA(hex: 0xFF8580) : AevoraRGBA(hex: 0x9E1717)
        case .neutral:
            return textSecondary
        }
    }

    func badgeFill(base: AevoraRGBA) -> AevoraRGBA {
        AevoraRGBA(red: base.red, green: base.green, blue: base.blue, alpha: isDark ? 0.14 : 0.10)
    }
}

nonisolated enum AevoraSemanticRoleCore: Equatable, Sendable {
    case focus
    case recovery
    case attention
    case destructive
    case neutral
}

/// Layout inputs come from the detail region, after native sidebar allocation.
/// Large text and immersion deliberately reclaim the context column for the timer.
nonisolated struct AevoraMacFocusLayout: Equatable, Sendable {
    let hasSidePanel: Bool
    let dialDiameter: Double

    init(width: Double, height: Double, accessibility: Bool, immersed: Bool) {
        hasSidePanel = width >= 680 && !accessibility && !immersed
        let stageWidth = hasSidePanel ? width - 300 : width
        dialDiameter = max(160, min(immersed ? 420 : 380, stageWidth - 64, height - 230))
    }
}
