#if DEBUG
import SwiftUI

/// Shared DS-004 primitives implementing the validated synthesis:
/// - Quiet Intelligence (calm hierarchy, surface separation, progressive disclosure)
/// - Pure Precision (horological dial & tabular typography)
/// - Refined Atmosphere (strictly bounded Liquid Glass on floating chrome + opaque fallbacks)
extension LabPalette {
    static func target(
        colorScheme: ColorScheme,
        increasedContrast: Bool = false,
        reduceTransparency: Bool = false
    ) -> LabPalette {
        LabPalette(
            colorScheme: colorScheme,
            increasedContrast: increasedContrast,
            reduceTransparency: reduceTransparency,
            direction: .quietIntelligence
        )
    }
}

struct LabStatusPill: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let text: String
    let symbol: String
    let role: LabSemanticRole
    let palette: LabPalette
    var uppercase: Bool = false

    init(
        text: String,
        symbol: String,
        role: LabSemanticRole,
        palette: LabPalette,
        uppercase: Bool = false
    ) {
        self.text = text
        self.symbol = symbol
        self.role = role
        self.palette = palette
        self.uppercase = uppercase
    }

    /// Convenience initializer mapping a `LabSessionState` cleanly to its semantic role.
    init(
        text: String,
        symbol: String,
        state: LabSessionState,
        palette: LabPalette,
        uppercase: Bool = false
    ) {
        self.init(text: text, symbol: symbol, role: palette.role(for: state), palette: palette, uppercase: uppercase)
    }

    /// Backwards-compatible fallback when a raw tint is provided.
    init(
        text: String,
        symbol: String,
        tint: Color,
        palette: LabPalette,
        uppercase: Bool = false
    ) {
        let inferred: LabSemanticRole
        if tint == palette.ringRecovery { inferred = .recovery }
        else if tint == palette.ringAttention { inferred = .attention }
        else if tint == palette.ringDestructive { inferred = .destructive }
        else { inferred = .focus }
        self.init(text: text, symbol: symbol, role: inferred, palette: palette, uppercase: uppercase)
    }

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let content = HStack(alignment: isAX ? .top : .center, spacing: 6) {
            Image(systemName: symbol)
                .font(.caption2.weight(.semibold))
                .padding(.top, isAX ? 2 : 0)
            Text(text)
                .font(uppercase ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                .tracking(uppercase && !isAX ? 0.65 : 0)
                .textCase(uppercase ? .uppercase : nil)
                .lineLimit(isAX ? nil : 1)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: isAX)
        }
        .foregroundStyle(palette.badgeText(for: role))
        .padding(.horizontal, isAX ? 12 : 10)
        .padding(.vertical, isAX ? 6 : 4)

        if isAX {
            content
                .background(palette.badgeFill(for: role), in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(palette.badgeBorder(for: role), lineWidth: palette.increasedContrast ? 1.1 : 0.6)
                }
        } else {
            content
                .background(palette.badgeFill(for: role), in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(palette.badgeBorder(for: role), lineWidth: palette.increasedContrast ? 1.1 : 0.6)
                }
        }
    }
}

struct LabFloatingChromeModifier<S: InsettableShape>: ViewModifier {
    let palette: LabPalette
    let shape: S

    func body(content: Content) -> some View {
        if palette.reduceTransparency || palette.increasedContrast {
            content
                .background(palette.surfacePrimary, in: shape)
                .overlay {
                    shape.strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.25 : 0.75)
                }
        } else {
            content
                .background(palette.surfacePrimary.opacity(0.76), in: shape)
                .glassEffect(.regular, in: shape)
                .overlay {
                    shape.strokeBorder(palette.border.opacity(0.85), lineWidth: 0.75)
                }
        }
    }
}

extension View {
    func labFloatingChrome<S: InsettableShape>(_ palette: LabPalette, in shape: S) -> some View {
        modifier(LabFloatingChromeModifier(palette: palette, shape: shape))
    }
}

struct LabCardSurface<Content: View>: View {
    let palette: LabPalette
    var cornerRadius: CGFloat = 14
    var padding: CGFloat = 14
    var elevated: Bool = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(elevated ? palette.surfaceSecondary : palette.surfacePrimary, in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.25 : 0.75)
            }
    }
}

struct LabPrimaryActionPill: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let symbol: String?
    let fill: Color
    var minHeight: CGFloat = 42
    var fullWidth: Bool = false
    var increasedContrast: Bool = false

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let content = HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
            }
            Text(title)
                .font(.headline)
                .lineLimit(isAX ? nil : 1)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: isAX)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .padding(.vertical, isAX ? 10 : 0)
        .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: minHeight)

        if isAX {
            content
                .background(fill, in: RoundedRectangle(cornerRadius: 16))
                .overlay {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(
                            Color.white.opacity(increasedContrast ? 0.35 : 0.14),
                            lineWidth: increasedContrast ? 1.0 : 0.6
                        )
                }
        } else {
            content
                .background(fill, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(
                            Color.white.opacity(increasedContrast ? 0.35 : 0.14),
                            lineWidth: increasedContrast ? 1.0 : 0.6
                        )
                }
        }
    }
}

struct LabSecondaryActionPill: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    var symbol: String? = nil
    let palette: LabPalette
    var destructive: Bool = false
    var minHeight: CGFloat = 40

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let content = HStack(spacing: 6) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
            }
            Text(title)
                .font(.subheadline.weight(.medium))
                .lineLimit(isAX ? nil : 1)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: isAX)
        }
        .foregroundStyle(destructive ? palette.statusText(for: .destructive) : palette.textPrimary)
        .padding(.horizontal, 16)
        .padding(.vertical, isAX ? 8 : 0)
        .frame(maxWidth: isAX ? .infinity : nil, minHeight: minHeight)

        if isAX {
            content
                .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14).strokeBorder(
                        destructive ? palette.ringDestructive.opacity(0.45) : palette.border,
                        lineWidth: palette.increasedContrast ? 1.25 : 0.85
                    )
                }
        } else {
            content
                .background(palette.surfacePrimary, in: Capsule())
                .overlay {
                    Capsule().strokeBorder(
                        destructive ? palette.ringDestructive.opacity(0.45) : palette.border,
                        lineWidth: palette.increasedContrast ? 1.25 : 0.85
                    )
                }
        }
    }
}

struct LabSectionLabel: View {
    let title: String
    let palette: LabPalette

    var body: some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.85)
            .textCase(.uppercase)
            .foregroundStyle(palette.textTertiary)
    }
}

struct LabEmptyOrErrorPanel: View {
    let symbol: String
    let title: String
    let message: String
    let primaryActionTitle: String
    var secondaryActionTitle: String? = nil
    var role: LabSemanticRole = .focus
    let palette: LabPalette

    init(
        symbol: String,
        title: String,
        message: String,
        primaryActionTitle: String,
        secondaryActionTitle: String? = nil,
        role: LabSemanticRole = .focus,
        palette: LabPalette
    ) {
        self.symbol = symbol
        self.title = title
        self.message = message
        self.primaryActionTitle = primaryActionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.role = role
        self.palette = palette
    }

    init(
        symbol: String,
        title: String,
        message: String,
        primaryActionTitle: String,
        secondaryActionTitle: String? = nil,
        tint: Color,
        palette: LabPalette
    ) {
        let inferred: LabSemanticRole
        if tint == palette.ringRecovery { inferred = .recovery }
        else if tint == palette.ringAttention { inferred = .attention }
        else if tint == palette.ringDestructive { inferred = .destructive }
        else { inferred = .focus }
        self.init(
            symbol: symbol,
            title: title,
            message: message,
            primaryActionTitle: primaryActionTitle,
            secondaryActionTitle: secondaryActionTitle,
            role: inferred,
            palette: palette
        )
    }

    var body: some View {
        LabCardSurface(palette: palette, cornerRadius: 16, padding: 20) {
            VStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(palette.symbolColor(for: role))
                    .frame(width: 48, height: 48)
                    .background(palette.badgeFill(for: role), in: Circle())

                VStack(spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                        .multilineTextAlignment(.center)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .multilineTextAlignment(.center)
                }

                HStack(spacing: 10) {
                    Text(primaryActionTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.buttonLabelOnFilled)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 38)
                        .background(palette.buttonFillPrimary, in: Capsule())

                    if let secondaryActionTitle {
                        Text(secondaryActionTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.textPrimary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 38)
                            .background(palette.surfaceSecondary, in: Capsule())
                    }
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct LabRemoteSessionBanner: View {
    let deviceName: String
    let phaseLabel: String
    let estimatedRemaining: String
    let freshnessText: String
    let isUncertain: Bool
    let palette: LabPalette

    private var role: LabSemanticRole { isUncertain ? .attention : .focus }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "laptopcomputer.and.iphone")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.symbolColor(for: role))
                .frame(width: 34, height: 34)
                .background(palette.badgeFill(for: role), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(deviceName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("Lecture seule")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(isUncertain ? palette.badgeText(for: .attention) : palette.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(isUncertain ? palette.badgeFill(for: .attention) : palette.surfaceSecondary, in: Capsule())
                }
                Text("\(phaseLabel) · \(estimatedRemaining) · \(freshnessText)")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
            Text("Détails")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.statusText(for: .focus))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isUncertain ? palette.badgeBorder(for: .attention) : palette.border, lineWidth: palette.increasedContrast ? 1.25 : 0.75)
        }
    }
}
#endif
