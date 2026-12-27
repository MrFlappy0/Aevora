// Shared token contract. Keep identical between Aevora/DesignSystem and AevoraWidgets.
import SwiftUI

enum AevoraSemanticRole: Equatable, Sendable {
    case focus
    case recovery
    case attention
    case destructive
    case neutral
}

enum AevoraAppearanceMode {
    static func colorScheme(for rawValue: Int) -> ColorScheme? {
        switch rawValue {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }
}

/// Calibrated production color tokens separating identity accent, progression,
/// semantic status, interactive controls, selections, surfaces, borders, symbols, and disabled states.
struct AevoraPalette: Equatable, Sendable {
    let colorScheme: ColorScheme
    let increasedContrast: Bool
    let reduceTransparency: Bool

    init(
        colorScheme: ColorScheme,
        increasedContrast: Bool = false,
        reduceTransparency: Bool = false
    ) {
        self.colorScheme = colorScheme
        self.increasedContrast = increasedContrast
        self.reduceTransparency = reduceTransparency
    }

    init(
        colorScheme: ColorScheme,
        contrast: ColorSchemeContrast,
        reduceTransparency: Bool = false
    ) {
        self.init(
            colorScheme: colorScheme,
            increasedContrast: contrast == .increased,
            reduceTransparency: reduceTransparency
        )
    }

    var isDark: Bool { colorScheme == .dark }

    private static func hex(_ value: UInt32, opacity: Double = 1.0) -> Color {
        Color(
            red: Double((value >> 16) & 0xFF) / 255.0,
            green: Double((value >> 8) & 0xFF) / 255.0,
            blue: Double(value & 0xFF) / 255.0
        )
        .opacity(opacity)
    }

    // MARK: - 1. Surfaces (L0 Canvas -> L1 Primary -> L2 Secondary -> L3 Tertiary)

    /// Neutral window/canvas backdrop. Content cards & dial rest on elevated L1 surfaces.
    var canvas: Color {
        isDark ? Self.hex(0x121418) : Self.hex(0xF4F5F8)
    }

    /// App window canvas that follows macOS semantic window materials without changing iOS surfaces.
    var macWindowCanvas: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        canvas
        #endif
    }

    /// Stable primary surface for dials, cards, forms, and opaque Reduced Transparency chrome.
    var surfacePrimary: Color {
        isDark ? Self.hex(0x1C1F25) : Self.hex(0xFFFFFF)
    }

    /// Subtle secondary container fill for wells, unselected chips, and grouped accessories.
    var surfaceSecondary: Color {
        isDark ? Self.hex(0x252931) : Self.hex(0xEEF1F6)
    }

    var surfaceTertiary: Color {
        isDark ? Self.hex(0x2E333D) : Self.hex(0xE3E7F0)
    }

    /// Backdrop underneath system `.glassEffect` on floating chrome; switches to solid `surfacePrimary`
    /// under Reduce Transparency or Increased Contrast.
    var floatingChromeBacking: Color {
        if reduceTransparency || increasedContrast {
            return surfacePrimary
        }
        return surfacePrimary.opacity(0.76)
    }

    // MARK: - 2. Text Hierarchy

    var textPrimary: Color {
        isDark ? Self.hex(0xF5F7FA) : Self.hex(0x14171C)
    }

    var textSecondary: Color {
        if increasedContrast {
            return isDark ? Self.hex(0xCFD6E3) : Self.hex(0x333A48)
        }
        return isDark ? Self.hex(0xABB4C4) : Self.hex(0x525A6B)
    }

    var textTertiary: Color {
        if increasedContrast {
            return isDark ? Self.hex(0xB5BFCE) : Self.hex(0x404757)
        }
        return isDark ? Self.hex(0x8F98AA) : Self.hex(0x5E6678)
    }

    // MARK: - 3. Identity Accent

    /// Preserved Aevora brand blue (`#0060D6` light / `#4099FF` dark).
    var identityAccent: Color {
        if increasedContrast {
            return isDark ? Self.hex(0x66B0FF) : Self.hex(0x004AAD)
        }
        return isDark ? Self.hex(0x4099FF) : Self.hex(0x0060D6)
    }

    // MARK: - 4. Progress & Dial Arcs

    func progressColor(for role: AevoraSemanticRole) -> Color {
        switch role {
        case .focus:
            return identityAccent
        case .recovery:
            if increasedContrast {
                return isDark ? Self.hex(0x5AD695) : Self.hex(0x0D5E30)
            }
            return isDark ? Self.hex(0x38C77D) : Self.hex(0x157A42)
        case .attention:
            if increasedContrast {
                return isDark ? Self.hex(0xFFB966) : Self.hex(0x853B00)
            }
            return isDark ? Self.hex(0xFFA338) : Self.hex(0xA14D00)
        case .destructive:
            if increasedContrast {
                return isDark ? Self.hex(0xFF8580) : Self.hex(0x9E1717)
            }
            return isDark ? Self.hex(0xFF615C) : Self.hex(0xC22121)
        case .neutral:
            return textSecondary
        }
    }

    func progressTrack(for role: AevoraSemanticRole) -> Color {
        let base = role == .neutral ? textPrimary : progressColor(for: role)
        if increasedContrast {
            return base.opacity(isDark ? 0.28 : 0.24)
        }
        return base.opacity(isDark ? 0.16 : 0.12)
    }

    // MARK: - 5. Semantic Status Text & Symbols

    func statusText(for role: AevoraSemanticRole) -> Color {
        switch role {
        case .focus:
            return identityAccent
        case .recovery, .attention, .destructive:
            return progressColor(for: role)
        case .neutral:
            return textSecondary
        }
    }

    func symbolColor(for role: AevoraSemanticRole) -> Color {
        statusText(for: role)
    }

    // MARK: - 6. Interactive Fills & Texts

    /// Prominent CTA background calibrated for `>= 4.5:1` white label contrast across Light/Dark/HC:
    /// - Focus: `#0060D6` light / `#116AD5` dark
    /// - Recovery: `#157A42` light / `#13743F` dark
    /// - Attention (Suspended / PendingSave): `#A14D00` light / `#A24E00` dark
    func interactivePrimaryFill(for role: AevoraSemanticRole) -> Color {
        switch role {
        case .focus:
            if increasedContrast {
                return isDark ? Self.hex(0x0E56AD) : Self.hex(0x004AAD)
            }
            return isDark ? Self.hex(0x116AD5) : Self.hex(0x0060D6)
        case .recovery:
            if increasedContrast {
                return isDark ? Self.hex(0x0E5B30) : Self.hex(0x0D5E30)
            }
            return isDark ? Self.hex(0x13743F) : Self.hex(0x157A42)
        case .attention:
            if increasedContrast {
                return isDark ? Self.hex(0x823E00) : Self.hex(0x853B00)
            }
            return isDark ? Self.hex(0xA24E00) : Self.hex(0xA14D00)
        case .destructive:
            if increasedContrast {
                return Self.hex(0x9E1717)
            }
            return isDark ? Self.hex(0xC72424) : Self.hex(0xC22121)
        case .neutral:
            return surfaceSecondary
        }
    }

    var interactivePrimaryLabel: Color { .white }

    var interactiveSecondaryFill: Color { surfacePrimary }

    func interactiveSecondaryText(for role: AevoraSemanticRole = .neutral) -> Color {
        role == .destructive ? statusText(for: .destructive) : textPrimary
    }

    func interactiveSecondaryBorder(for role: AevoraSemanticRole = .neutral) -> Color {
        if role == .destructive {
            return progressColor(for: .destructive).opacity(increasedContrast ? 0.85 : 0.45)
        }
        return border
    }

    var interactiveLinkText: Color { identityAccent }

    // MARK: - 7. Badges & Pills

    func badgeText(for role: AevoraSemanticRole) -> Color {
        switch role {
        case .focus:
            return isDark ? Self.hex(0x66B0FF) : Self.hex(0x004AAD)
        case .recovery:
            return isDark ? Self.hex(0x5AD695) : Self.hex(0x0D5E30)
        case .attention:
            return isDark ? Self.hex(0xFFB966) : Self.hex(0x853B00)
        case .destructive:
            return isDark ? Self.hex(0xFF8580) : Self.hex(0x9E1717)
        case .neutral:
            return textSecondary
        }
    }

    func badgeFill(for role: AevoraSemanticRole) -> Color {
        if role == .neutral { return surfaceSecondary }
        return progressColor(for: role).opacity(isDark ? 0.14 : 0.10)
    }

    func badgeBorder(for role: AevoraSemanticRole) -> Color {
        if role == .neutral { return border }
        let base = progressColor(for: role)
        return increasedContrast ? base.opacity(0.75) : base.opacity(isDark ? 0.24 : 0.16)
    }

    // MARK: - 8. Selections

    var selectionFill: Color {
        identityAccent.opacity(isDark ? 0.18 : 0.11)
    }

    var selectionBorder: Color {
        identityAccent.opacity(increasedContrast ? 0.90 : (isDark ? 0.56 : 0.44))
    }

    var selectionForeground: Color {
        isDark ? Self.hex(0x75B8FF) : Self.hex(0x004AAD)
    }

    // MARK: - 9. Borders, Separators & Keyboard Focus Ring

    var border: Color {
        if increasedContrast {
            return isDark ? Color.white.opacity(0.32) : Color.black.opacity(0.28)
        }
        return isDark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    var borderSubtle: Color {
        increasedContrast ? border : (isDark ? Color.white.opacity(0.06) : Color.black.opacity(0.05))
    }

    var separator: Color {
        increasedContrast
            ? (isDark ? Color.white.opacity(0.24) : Color.black.opacity(0.22))
            : (isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.08))
    }

    var focusRing: Color { identityAccent }

    // MARK: - 10. Disabled States

    var disabledFill: Color {
        isDark ? Self.hex(0x262A33) : Self.hex(0xE7EAEF)
    }

    var disabledText: Color {
        isDark ? Self.hex(0x788192) : Self.hex(0x6B7385)
    }

    var disabledBorder: Color {
        isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }
}

private struct AevoraPaletteKey: EnvironmentKey {
    static let defaultValue = AevoraPalette(colorScheme: .light)
}

extension EnvironmentValues {
    var aevoraPalette: AevoraPalette {
        get { self[AevoraPaletteKey.self] }
        set { self[AevoraPaletteKey.self] = newValue }
    }
}

private struct AevoraPaletteEnvironmentModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content.environment(
            \.aevoraPalette,
            AevoraPalette(
                colorScheme: colorScheme,
                contrast: contrast,
                reduceTransparency: reduceTransparency
            )
        )
    }
}

/// Tells the surrounding layout to step aside while a session fills the screen.
struct FocusImmersionKey: PreferenceKey {
    static let defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

/// Turns the running session black without touching the window's own appearance.
struct ImmersiveDark: ViewModifier {
    let active: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let scheme = active ? .dark : colorScheme
        let palette = AevoraPalette(colorScheme: scheme, contrast: contrast, reduceTransparency: reduceTransparency)
        content
            .environment(\.colorScheme, scheme)
            .environment(\.aevoraPalette, palette)
            .background((active ? Color.black : .clear).ignoresSafeArea())
    }
}

private struct AevoraSceneThemeModifier: ViewModifier {
    let appearanceMode: Int
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        // A running session fills the screen in black, whatever the appearance setting.
        let explicitScheme = AevoraAppearanceMode.colorScheme(for: appearanceMode)
        let resolvedScheme = explicitScheme ?? systemColorScheme
        let palette = AevoraPalette(
            colorScheme: resolvedScheme,
            contrast: contrast,
            reduceTransparency: reduceTransparency
        )
        content
            .preferredColorScheme(explicitScheme)
            .environment(\.colorScheme, resolvedScheme)
        .environment(\.aevoraPalette, palette)
        .tint(palette.identityAccent)
    }
}

extension View {
    /// Injects the resolved `AevoraPalette` reacting automatically to Light/Dark,
    /// Increased Contrast, and Reduce Transparency.
    func aevoraThemed() -> some View {
        modifier(AevoraPaletteEnvironmentModifier())
    }

    /// Applies user appearance preference, palette environment, and brand tint uniformly across scenes.
    func aevoraSceneTheme(appearanceMode: Int) -> some View {
        modifier(AevoraSceneThemeModifier(appearanceMode: appearanceMode))
    }

    /// Native macOS inspector surface with an opaque accessibility fallback and a hairline divider.
    func aevoraMacInspectorSurface(isActive: Bool = true) -> some View {
        modifier(AevoraMacInspectorSurfaceModifier(isActive: isActive))
    }
}

private struct AevoraMacInspectorSurfaceModifier: ViewModifier {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.displayScale) private var displayScale
    var isActive: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(macOS)
        if isActive {
            content
                .background {
                    if palette.reduceTransparency || palette.increasedContrast {
                        palette.surfacePrimary
                    } else {
                        Rectangle().fill(.regularMaterial)
                    }
                }
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(palette.borderSubtle)
                        .frame(width: 1 / max(displayScale, 1))
                        .allowsHitTesting(false)
                }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
