#if DEBUG
import SwiftUI

/// Calibrated Design System tokens for DS-004 comparative exploration & refinement.
/// Respects identity blue, neutral canvas/surfaces, semantic status pairings (color + symbol + text),
/// and opaque fallbacks for Reduce Transparency & Increased Contrast.
struct LabPalette {
    let colorScheme: ColorScheme
    let increasedContrast: Bool
    let reduceTransparency: Bool
    let direction: LabDirection

    var isDark: Bool { colorScheme == .dark }

    // L0: App canvas
    var canvas: Color {
        switch direction {
        case .purePrecision:
            return isDark ? Color(red: 0.063, green: 0.067, blue: 0.078) : Color(red: 0.984, green: 0.984, blue: 0.992)
        case .quietIntelligence:
            return isDark ? Color(red: 0.071, green: 0.078, blue: 0.094) : Color(red: 0.957, green: 0.961, blue: 0.973)
        case .refinedAtmosphere:
            return isDark ? Color(red: 0.055, green: 0.067, blue: 0.094) : Color(red: 0.945, green: 0.957, blue: 0.980)
        }
    }

    // L1: Primary stable surface (cards, dial stage, charts, forms)
    var surfacePrimary: Color {
        switch direction {
        case .purePrecision:
            return isDark ? Color(red: 0.094, green: 0.102, blue: 0.118) : Color.white
        case .quietIntelligence:
            return isDark ? Color(red: 0.110, green: 0.122, blue: 0.145) : Color.white
        case .refinedAtmosphere:
            return isDark ? Color(red: 0.098, green: 0.114, blue: 0.149) : Color.white.opacity(reduceTransparency ? 1.0 : 0.94)
        }
    }

    // L2: Secondary nested grouping (field wells, chips, inspector tracks)
    var surfaceSecondary: Color {
        switch direction {
        case .purePrecision:
            return isDark ? Color(red: 0.133, green: 0.141, blue: 0.165) : Color(red: 0.953, green: 0.957, blue: 0.969)
        case .quietIntelligence:
            return isDark ? Color(red: 0.145, green: 0.161, blue: 0.192) : Color(red: 0.933, green: 0.941, blue: 0.961)
        case .refinedAtmosphere:
            return isDark ? Color(red: 0.137, green: 0.157, blue: 0.200) : Color(red: 0.918, green: 0.933, blue: 0.965)
        }
    }

    // Hairline structural border
    var border: Color {
        if increasedContrast {
            return isDark ? Color.white.opacity(0.28) : Color.black.opacity(0.24)
        }
        switch direction {
        case .purePrecision:
            return isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
        case .quietIntelligence:
            return isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.065)
        case .refinedAtmosphere:
            return isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.07)
        }
    }

    // Text hierarchy
    var textPrimary: Color {
        isDark ? Color(red: 0.96, green: 0.97, blue: 0.98) : Color(red: 0.08, green: 0.09, blue: 0.11)
    }

    var textSecondary: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.78, green: 0.81, blue: 0.86) : Color(red: 0.25, green: 0.28, blue: 0.34)
        }
        return isDark ? Color(red: 0.62, green: 0.66, blue: 0.73) : Color(red: 0.37, green: 0.40, blue: 0.47)
    }

    var textTertiary: Color {
        isDark ? Color(red: 0.45, green: 0.49, blue: 0.56) : Color(red: 0.52, green: 0.55, blue: 0.62)
    }

    // Identity Blue (calibrated for WCAG >= 4.5:1 with white text on actionPrimary in Light mode)
    var identityBlue: Color {
        isDark ? Color(red: 0.25, green: 0.60, blue: 1.00) : Color(red: 0.00, green: 0.376, blue: 0.839) // #0060D6 light / #4099FF dark
    }

    // Prominent CTA background (darkened slightly in dark mode so white text stays crisp >= 4.5:1)
    var actionPrimaryFill: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.09, green: 0.44, blue: 0.90) : Color(red: 0.00, green: 0.31, blue: 0.73)
        }
        return isDark ? Color(red: 0.09, green: 0.46, blue: 0.92) : Color(red: 0.00, green: 0.376, blue: 0.839)
    }

    var recoveryGreen: Color {
        isDark ? Color(red: 0.22, green: 0.78, blue: 0.49) : Color(red: 0.10, green: 0.53, blue: 0.29) // >= 4.5:1 on light with white text
    }

    var attentionAmber: Color {
        isDark ? Color(red: 1.00, green: 0.64, blue: 0.22) : Color(red: 0.72, green: 0.36, blue: 0.00)
    }

    var errorRed: Color {
        isDark ? Color(red: 1.00, green: 0.38, blue: 0.36) : Color(red: 0.78, green: 0.14, blue: 0.14)
    }

    func tint(for state: LabSessionState) -> Color {
        switch state {
        case .ready, .focusing:
            return identityBlue
        case .focusPaused, .pendingSave:
            return attentionAmber
        case .breakReady, .takingBreak:
            return recoveryGreen
        }
    }

    func actionFill(for state: LabSessionState) -> Color {
        switch state {
        case .ready, .focusing:
            return actionPrimaryFill
        case .focusPaused, .pendingSave:
            return isDark ? Color(red: 0.72, green: 0.38, blue: 0.00) : Color(red: 0.68, green: 0.33, blue: 0.00)
        case .breakReady, .takingBreak:
            return recoveryGreen
        }
    }
}
#endif
