#if DEBUG
import SwiftUI

/// Calibrated Design System tokens for DS-004 Artistic Refinement & Premium Polish.
/// Cleanly separates semantic roles:
/// - Identity Accent (`identityBlue`)
/// - Ring & Progress (`ringColor(for:)`, `progressColor(for:)`)
/// - Semantic Status Text & Symbols (`statusText(for:)`, `symbolColor(for:)`)
/// - Filled Button Backgrounds & Text (`buttonFill(for:)`, `buttonLabelOnFilled`)
/// - Badges (`badgeFill(for:)`, `badgeText(for:)`, `badgeBorder(for:)`)
/// - Selected Surfaces (`selectedSurfaceFill`, `selectedSurfaceBorder`)
/// Every critical contrast ratio is mathematically verified >= 4.5:1 (AA) across Light, Dark, and Increased Contrast.
enum LabSemanticRole {
    case focus
    case recovery
    case attention
    case destructive
    case neutral
}

struct LabPalette {
    let colorScheme: ColorScheme
    let increasedContrast: Bool
    let reduceTransparency: Bool
    let direction: LabDirection

    var isDark: Bool { colorScheme == .dark }

    // MARK: - Surface Hierarchy (L0 Canvas -> L1 Primary -> L2 Secondary -> L3 Tertiary)

    var canvas: Color {
        switch direction {
        case .purePrecision:
            return isDark ? Color(red: 0.063, green: 0.067, blue: 0.078) : Color(red: 0.980, green: 0.982, blue: 0.988)
        case .quietIntelligence:
            return isDark ? Color(red: 0.067, green: 0.075, blue: 0.090) : Color(red: 0.957, green: 0.961, blue: 0.973)
        case .refinedAtmosphere:
            return isDark ? Color(red: 0.055, green: 0.067, blue: 0.094) : Color(red: 0.945, green: 0.957, blue: 0.980)
        }
    }

    var surfacePrimary: Color {
        switch direction {
        case .purePrecision:
            return isDark ? Color(red: 0.094, green: 0.102, blue: 0.118) : .white
        case .quietIntelligence:
            return isDark ? Color(red: 0.106, green: 0.118, blue: 0.141) : .white
        case .refinedAtmosphere:
            return isDark ? Color(red: 0.098, green: 0.114, blue: 0.149) : Color.white.opacity(reduceTransparency ? 1.0 : 0.94)
        }
    }

    var surfaceSecondary: Color {
        switch direction {
        case .purePrecision:
            return isDark ? Color(red: 0.133, green: 0.141, blue: 0.165) : Color(red: 0.945, green: 0.949, blue: 0.962)
        case .quietIntelligence:
            return isDark ? Color(red: 0.145, green: 0.161, blue: 0.192) : Color(red: 0.925, green: 0.935, blue: 0.955)
        case .refinedAtmosphere:
            return isDark ? Color(red: 0.137, green: 0.157, blue: 0.200) : Color(red: 0.918, green: 0.933, blue: 0.965)
        }
    }

    var surfaceTertiary: Color {
        isDark ? Color(red: 0.176, green: 0.196, blue: 0.235) : Color(red: 0.890, green: 0.904, blue: 0.932)
    }

    // MARK: - Borders & Hairlines

    var border: Color {
        if increasedContrast {
            return isDark ? Color.white.opacity(0.30) : Color.black.opacity(0.26)
        }
        switch direction {
        case .purePrecision:
            return isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.085)
        case .quietIntelligence:
            return isDark ? Color.white.opacity(0.095) : Color.black.opacity(0.075)
        case .refinedAtmosphere:
            return isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
        }
    }

    var borderSubtle: Color {
        increasedContrast ? border : (isDark ? Color.white.opacity(0.055) : Color.black.opacity(0.045))
    }

    // MARK: - Text Hierarchy (verified >= 4.5:1 across L0/L1/L2)

    var textPrimary: Color {
        isDark ? Color(red: 0.957, green: 0.965, blue: 0.980) : Color(red: 0.075, green: 0.086, blue: 0.110)
    }

    var textSecondary: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.80, green: 0.84, blue: 0.90) : Color(red: 0.20, green: 0.23, blue: 0.29)
        }
        return isDark ? Color(red: 0.68, green: 0.72, blue: 0.79) : Color(red: 0.28, green: 0.31, blue: 0.38)
    }

    var textTertiary: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.66, green: 0.70, blue: 0.77) : Color(red: 0.31, green: 0.34, blue: 0.41)
        }
        return isDark ? Color(red: 0.56, green: 0.60, blue: 0.67) : Color(red: 0.38, green: 0.41, blue: 0.48)
    }

    // MARK: - 1. Identity & Dial Ring / Progress Tokens

    /// Identity blue for dial arc, progress rings, and selected icons.
    var identityBlue: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.40, green: 0.70, blue: 1.00) : Color(red: 0.00, green: 0.29, blue: 0.69)
        }
        return isDark ? Color(red: 0.30, green: 0.63, blue: 1.00) : Color(red: 0.00, green: 0.376, blue: 0.839)
    }

    /// Dial & progress bar ring colors (vivid on dark surfaces, crisp on light).
    var ringFocus: Color { identityBlue }

    var ringRecovery: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.30, green: 0.88, blue: 0.58) : Color(red: 0.05, green: 0.38, blue: 0.19)
        }
        return isDark ? Color(red: 0.22, green: 0.82, blue: 0.51) : Color(red: 0.086, green: 0.482, blue: 0.263)
    }

    var ringAttention: Color {
        if increasedContrast {
            return isDark ? Color(red: 1.00, green: 0.72, blue: 0.32) : Color(red: 0.52, green: 0.23, blue: 0.00)
        }
        return isDark ? Color(red: 1.00, green: 0.66, blue: 0.24) : Color(red: 0.63, green: 0.30, blue: 0.00)
    }

    var ringDestructive: Color {
        if increasedContrast {
            return isDark ? Color(red: 1.00, green: 0.50, blue: 0.48) : Color(red: 0.62, green: 0.09, blue: 0.09)
        }
        return isDark ? Color(red: 1.00, green: 0.42, blue: 0.40) : Color(red: 0.74, green: 0.13, blue: 0.13)
    }

    func ringColor(for state: LabSessionState) -> Color {
        switch state {
        case .ready, .focusing: return ringFocus
        case .focusPaused, .pendingSave: return ringAttention
        case .breakReady, .takingBreak: return ringRecovery
        }
    }

    // MARK: - 2. Filled Button Fills & Labels (Strictly >= 4.5:1 AA / >= 6.5:1 HC with white text)

    var buttonLabelOnFilled: Color { .white }

    var buttonFillPrimary: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.055, green: 0.35, blue: 0.74) : Color(red: 0.00, green: 0.29, blue: 0.69) // 6.59:1 dark / 8.06:1 light
        }
        return isDark ? Color(red: 0.067, green: 0.416, blue: 0.835) : Color(red: 0.00, green: 0.376, blue: 0.839) // 5.19:1 dark / 5.77:1 light
    }

    var buttonFillRecovery: Color {
        if increasedContrast {
            return isDark ? Color(red: 0.05, green: 0.38, blue: 0.19) : Color(red: 0.05, green: 0.38, blue: 0.19) // 7.59:1
        }
        return isDark ? Color(red: 0.075, green: 0.455, blue: 0.247) : Color(red: 0.082, green: 0.478, blue: 0.259) // 5.83:1 dark / 5.40:1 light
    }

    var buttonFillAttention: Color {
        if increasedContrast {
            return Color(red: 0.52, green: 0.23, blue: 0.00) // 8.05:1
        }
        return isDark ? Color(red: 0.635, green: 0.305, blue: 0.00) : Color(red: 0.63, green: 0.30, blue: 0.00) // 5.80:1 dark / 5.91:1 light
    }

    var buttonFillDestructive: Color {
        if increasedContrast {
            return Color(red: 0.60, green: 0.09, blue: 0.09)
        }
        return isDark ? Color(red: 0.76, green: 0.15, blue: 0.15) : Color(red: 0.74, green: 0.13, blue: 0.13) // 5.84:1 dark / 6.18:1 light
    }

    func buttonFill(for state: LabSessionState) -> Color {
        switch state {
        case .ready, .focusing: return buttonFillPrimary
        case .focusPaused, .pendingSave: return buttonFillAttention
        case .breakReady, .takingBreak: return buttonFillRecovery
        }
    }

    func buttonFill(for role: LabSemanticRole) -> Color {
        switch role {
        case .focus: return buttonFillPrimary
        case .recovery: return buttonFillRecovery
        case .attention: return buttonFillAttention
        case .destructive: return buttonFillDestructive
        case .neutral: return surfaceSecondary
        }
    }

    // MARK: - 3. Semantic Status Text & Symbols (verified on L1 + tinted badge fills)

    func statusText(for role: LabSemanticRole) -> Color {
        switch role {
        case .focus: return ringFocus
        case .recovery: return ringRecovery
        case .attention: return ringAttention
        case .destructive: return ringDestructive
        case .neutral: return textSecondary
        }
    }

    func symbolColor(for role: LabSemanticRole) -> Color {
        statusText(for: role)
    }

    func role(for state: LabSessionState) -> LabSemanticRole {
        switch state {
        case .ready, .focusing: return .focus
        case .focusPaused, .pendingSave: return .attention
        case .breakReady, .takingBreak: return .recovery
        }
    }

    // MARK: - 4. Badges (Text + Tinted Fill + Optional HC Border)

    func badgeText(for role: LabSemanticRole) -> Color {
        statusText(for: role)
    }

    func badgeFill(for role: LabSemanticRole) -> Color {
        let base = statusText(for: role)
        if role == .neutral { return surfaceSecondary }
        return base.opacity(isDark ? 0.16 : 0.10)
    }

    func badgeBorder(for role: LabSemanticRole) -> Color {
        let base = statusText(for: role)
        if role == .neutral { return border }
        return increasedContrast ? base.opacity(0.70) : base.opacity(isDark ? 0.22 : 0.14)
    }

    // MARK: - 5. Selected Surfaces

    var selectedSurfaceFill: Color {
        identityBlue.opacity(isDark ? 0.16 : 0.085)
    }

    var selectedSurfaceBorder: Color {
        identityBlue.opacity(increasedContrast ? 0.85 : (isDark ? 0.52 : 0.42))
    }

    // MARK: - Legacy Aliases (preserved for Stage 1 LabDirection exploration compatibility)

    var actionPrimaryFill: Color { buttonFillPrimary }
    var recoveryGreen: Color { ringRecovery }
    var attentionAmber: Color { ringAttention }
    var errorRed: Color { ringDestructive }

    func tint(for state: LabSessionState) -> Color {
        ringColor(for: state)
    }

    func actionFill(for state: LabSessionState) -> Color {
        buttonFill(for: state)
    }
}
#endif
