#if DEBUG
import SwiftUI

/// Shared DS-004 primitives implementing the winning "Quiet Intelligence + Pure Precision" synthesis
/// with strictly bounded Liquid Glass on floating chrome and opaque fallbacks for Reduce Transparency.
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
    let text: String
    let symbol: String
    let tint: Color
    let palette: LabPalette
    var uppercase: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.caption2.weight(.semibold))
            Text(text)
                .font(uppercase ? .system(size: 10.5, weight: .semibold) : .caption.weight(.semibold))
                .tracking(uppercase ? 0.65 : 0)
                .textCase(uppercase ? .uppercase : nil)
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(tint.opacity(palette.isDark ? 0.16 : 0.10), in: Capsule())
        .overlay {
            if palette.increasedContrast {
                Capsule().strokeBorder(tint.opacity(0.65), lineWidth: 1)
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
                .background(palette.surfacePrimary.opacity(0.72), in: shape)
                .glassEffect(.regular, in: shape)
                .overlay {
                    shape.strokeBorder(palette.border.opacity(0.8), lineWidth: 0.75)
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
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.25 : 0.75)
            }
    }
}

struct LabPrimaryActionPill: View {
    let title: String
    let symbol: String?
    let fill: Color
    var minHeight: CGFloat = 42
    var fullWidth: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
            }
            Text(title)
                .font(.headline)
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: minHeight)
        .background(fill, in: Capsule())
    }
}

struct LabSecondaryActionPill: View {
    let title: String
    var symbol: String? = nil
    let palette: LabPalette
    var destructive: Bool = false
    var minHeight: CGFloat = 40

    var body: some View {
        HStack(spacing: 6) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.caption.weight(.semibold))
            }
            Text(title)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
        }
        .foregroundStyle(destructive ? palette.errorRed : palette.textPrimary)
        .padding(.horizontal, 16)
        .frame(minHeight: minHeight)
        .background(palette.surfacePrimary, in: Capsule())
        .overlay {
            Capsule().strokeBorder(
                destructive ? palette.errorRed.opacity(0.45) : palette.border,
                lineWidth: palette.increasedContrast ? 1.25 : 0.9
            )
        }
    }
}

struct LabSectionLabel: View {
    let title: String
    let palette: LabPalette

    var body: some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.8)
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
    var tint: Color
    let palette: LabPalette

    var body: some View {
        LabCardSurface(palette: palette, cornerRadius: 16, padding: 20) {
            VStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(tint)
                    .frame(width: 48, height: 48)
                    .background(tint.opacity(0.12), in: Circle())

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
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 38)
                        .background(palette.actionPrimaryFill, in: Capsule())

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

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "laptopcomputer.and.iphone")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isUncertain ? palette.attentionAmber : palette.identityBlue)
                .frame(width: 34, height: 34)
                .background((isUncertain ? palette.attentionAmber : palette.identityBlue).opacity(0.12), in: RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(deviceName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                    Text("Lecture seule")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(isUncertain ? palette.attentionAmber : palette.textSecondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(palette.surfaceSecondary, in: Capsule())
                }
                Text("\(phaseLabel) · \(estimatedRemaining) · \(freshnessText)")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
            Text("Détails")
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.identityBlue)
        }
        .padding(12)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(isUncertain ? palette.attentionAmber.opacity(0.45) : palette.border, lineWidth: 0.75)
        }
    }
}
#endif
