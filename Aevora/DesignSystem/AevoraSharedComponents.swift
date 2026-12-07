import SwiftUI

/// Compact semantic status badge that wraps cleanly onto multiple lines at Accessibility Dynamic Type sizes.
struct AevoraStatusPill: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: LocalizedStringKey
    var systemImage: String? = nil
    var role: AevoraSemanticRole = .focus
    var uppercase: Bool = false

    var body: some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let content = HStack(alignment: isAX ? .top : .center, spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
                    .padding(.top, isAX ? 2 : 0)
            }
            Text(title)
                .font(uppercase ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                .tracking(uppercase && !isAX ? 0.65 : 0)
                .textCase(uppercase ? .uppercase : nil)
                .lineLimit(isAX ? nil : 1)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: isAX)
        }
        .foregroundStyle(palette.badgeText(for: role))
        .padding(.horizontal, isAX ? AevoraSpacing.sm : 10)
        .padding(.vertical, isAX ? 6 : 5)

        if isAX {
            content
                .background(palette.badgeFill(for: role), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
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

/// Prominent primary CTA style guaranteed >= 4.5:1 white label contrast across Light, Dark, and Increased Contrast.
struct AevoraPrimaryButtonStyle: ButtonStyle {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    var role: AevoraSemanticRole = .focus
    var fullWidth: Bool = false
    var minHeight: CGFloat = AevoraPlatformMetrics.prominentControlHeight

    func makeBody(configuration: Configuration) -> some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let fill = isEnabled ? palette.interactivePrimaryFill(for: role) : palette.disabledFill
        let foreground = isEnabled ? palette.interactivePrimaryLabel : palette.disabledText
        let border = isEnabled
            ? Color.white.opacity(palette.increasedContrast ? 0.35 : 0.14)
            : palette.disabledBorder

        let labeled = configuration.label
            .font(.headline)
            .foregroundStyle(foreground)
            .lineLimit(isAX ? nil : 1)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: isAX)
            .padding(.horizontal, isAX ? AevoraSpacing.md : AevoraSpacing.lg)
            .padding(.vertical, isAX ? AevoraSpacing.sm : AevoraSpacing.xs)
            .frame(maxWidth: fullWidth ? .infinity : nil, minHeight: minHeight)
            .opacity(configuration.isPressed && isEnabled ? 0.88 : 1.0)
            .scaleEffect(!reduceMotion && configuration.isPressed && isEnabled ? 0.985 : 1.0)

        Group {
            if isAX {
                labeled
                    .background(fill, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous)
                            .strokeBorder(border, lineWidth: palette.increasedContrast ? 1.0 : 0.6)
                    }
            } else {
                labeled
                    .background(fill, in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(border, lineWidth: palette.increasedContrast ? 1.0 : 0.6)
                    }
            }
        }
        .contentShape(Rectangle())
        .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// Calm secondary action style using elevated primary surface and accessible outline.
struct AevoraSecondaryButtonStyle: ButtonStyle {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    var role: AevoraSemanticRole = .neutral
    var fullWidth: Bool = false
    var minHeight: CGFloat = AevoraPlatformMetrics.minControlHeight

    func makeBody(configuration: Configuration) -> some View {
        let isAX = dynamicTypeSize.isAccessibilitySize
        let fill = isEnabled ? palette.interactiveSecondaryFill : palette.disabledFill
        let foreground = isEnabled ? palette.interactiveSecondaryText(for: role) : palette.disabledText
        let border = isEnabled ? palette.interactiveSecondaryBorder(for: role) : palette.disabledBorder
        let strokeWidth: CGFloat = palette.increasedContrast ? 1.25 : 0.85

        let labeled = configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(foreground)
            .lineLimit(isAX ? nil : 1)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: isAX)
            .padding(.horizontal, isAX ? AevoraSpacing.sm : AevoraSpacing.md)
            .padding(.vertical, isAX ? AevoraSpacing.xs : 6)
            .frame(maxWidth: fullWidth || isAX ? .infinity : nil, minHeight: minHeight)
            .opacity(configuration.isPressed && isEnabled ? 0.82 : 1.0)
            .scaleEffect(!reduceMotion && configuration.isPressed && isEnabled ? 0.988 : 1.0)

        Group {
            if isAX {
                labeled
                    .background(fill, in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                            .strokeBorder(border, lineWidth: strokeWidth)
                    }
            } else {
                labeled
                    .background(fill, in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(border, lineWidth: strokeWidth)
                    }
            }
        }
        .contentShape(Rectangle())
        .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: configuration.isPressed)
    }
}

/// Elevated L1/L2 surface card preserving readable content away from glass chrome.
struct AevoraCardSurface<Content: View>: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.displayScale) private var displayScale

    var cornerRadius: CGFloat = AevoraRadius.card
    var padding: CGFloat = AevoraPlatformMetrics.cardPadding
    var secondary: Bool = false
    @ViewBuilder let content: () -> Content

    private var standardBorderWidth: CGFloat {
        #if os(macOS)
        1 / max(displayScale, 1)
        #else
        0.85
        #endif
    }

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                #if os(macOS)
                let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                if palette.reduceTransparency || palette.increasedContrast {
                    shape.fill(secondary ? palette.surfaceSecondary : palette.surfacePrimary)
                } else if secondary {
                    shape.fill(.thinMaterial)
                } else {
                    shape.fill(.regularMaterial)
                }
                #else
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(secondary ? palette.surfaceSecondary : palette.surfacePrimary)
                #endif
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        palette.increasedContrast ? palette.border : palette.borderSubtle,
                        lineWidth: palette.increasedContrast ? 1.25 : standardBorderWidth
                    )
                    .allowsHitTesting(false)
            }
    }
}

/// Consistent section header respecting Dynamic Type and hierarchy.
struct AevoraSectionHeader: View {
    @Environment(\.aevoraPalette) private var palette
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .tracking(0.6)
            .textCase(.uppercase)
            .foregroundStyle(palette.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Crisp linear progress bar matching Aevora semantic roles.
struct AevoraProgressTrack: View {
    @Environment(\.aevoraPalette) private var palette

    let progress: Double
    var role: AevoraSemanticRole = .focus
    var height: CGFloat = 5

    var body: some View {
        let clamped = min(max(progress, 0), 1)
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(palette.progressTrack(for: role))
                if clamped > 0 {
                    Capsule()
                        .fill(palette.progressColor(for: role))
                        .frame(width: max(height, proxy.size.width * clamped))
                }
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// Inline validation / sync / persistence alert card with full multiline legibility.
struct AevoraErrorBanner: View {
    @Environment(\.aevoraPalette) private var palette

    let message: String
    var role: AevoraSemanticRole = .destructive
    var systemImage: String = "exclamationmark.triangle.fill"
    var retryTitle: LocalizedStringKey? = nil
    var onRetry: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
            HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                Image(systemName: systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.statusText(for: role))
                    .padding(.top, 2)
                    .accessibilityHidden(true)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let retryTitle, let onRetry {
                Button(retryTitle, action: onRetry)
                    .buttonStyle(AevoraSecondaryButtonStyle(role: role, fullWidth: false, minHeight: AevoraPlatformMetrics.minControlHeight))
            }
        }
        .padding(AevoraSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.badgeFill(for: role), in: RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AevoraRadius.compact, style: .continuous)
                .strokeBorder(palette.badgeBorder(for: role), lineWidth: palette.increasedContrast ? 1.25 : 0.75)
                .allowsHitTesting(false)
        }
    }
}

/// Calm empty state container with optional primary CTA.
struct AevoraEmptyState: View {
    @Environment(\.aevoraPalette) private var palette

    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var role: AevoraSemanticRole = .focus
    var actionTitle: LocalizedStringKey? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.lg) {
            VStack(spacing: AevoraSpacing.sm) {
                Image(systemName: symbol)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundStyle(palette.symbolColor(for: role))
                    .frame(width: 48, height: 48)
                    .background(palette.badgeFill(for: role), in: Circle())
                    .accessibilityHidden(true)

                VStack(spacing: AevoraSpacing.xxs) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(palette.textPrimary)
                        .multilineTextAlignment(.center)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(palette.textSecondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let actionTitle, let action {
                    Button(actionTitle, action: action)
                        .buttonStyle(AevoraPrimaryButtonStyle(role: role))
                        .padding(.top, AevoraSpacing.xxs)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// Strictly bounded Liquid Glass modifier for floating chrome; falls back to opaque `surfacePrimary`
/// whenever Reduce Transparency or Increased Contrast is active.
private struct AevoraFloatingChromeModifier<ChromeShape: InsettableShape>: ViewModifier {
    @Environment(\.aevoraPalette) private var palette
    let shape: ChromeShape

    @ViewBuilder
    func body(content: Content) -> some View {
        if palette.reduceTransparency || palette.increasedContrast {
            content
                .background(palette.surfacePrimary, in: shape)
                .overlay {
                    shape.strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.25 : 0.75)
                        .allowsHitTesting(false)
                }
        } else {
            content
                .background(palette.floatingChromeBacking, in: shape)
                .glassEffect(.regular, in: shape)
                .overlay {
                    shape.strokeBorder(palette.borderSubtle, lineWidth: 0.75)
                        .allowsHitTesting(false)
                }
        }
    }
}

extension View {
    /// Applies Liquid Glass strictly to floating chrome with automatic opaque accessibility fallback.
    func aevoraFloatingChrome<ChromeShape: InsettableShape>(in shape: ChromeShape) -> some View {
        modifier(AevoraFloatingChromeModifier(shape: shape))
    }
}

#Preview("Composants partagés — Clair & Sombre") {
    VStack(spacing: AevoraSpacing.md) {
        HStack {
            AevoraStatusPill(title: "Concentration", systemImage: "timer", role: .focus)
            AevoraStatusPill(title: "Pause", systemImage: "leaf.fill", role: .recovery)
            AevoraStatusPill(title: "En pause", systemImage: "pause.fill", role: .attention)
        }
        AevoraCardSurface {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraSectionHeader(title: "Profils de session")
                AevoraProgressTrack(progress: 0.65, role: .focus)
                AevoraErrorBanner(message: "Le stockage local nécessite une vérification.")
                HStack(spacing: AevoraSpacing.xs) {
                    Button("Démarrer") {}
                        .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true))
                    Button("Terminer") {}
                        .buttonStyle(AevoraSecondaryButtonStyle())
                }
            }
        }
    }
    .padding()
    .background(Color.gray.opacity(0.08))
    .aevoraThemed()
}
