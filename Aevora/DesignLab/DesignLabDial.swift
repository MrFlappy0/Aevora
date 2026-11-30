#if DEBUG
import SwiftUI

/// Aevora Signature Interrupted Chronograph Dial — calibrated for Quiet Sophistication.
/// Sweeps 300° clockwise from 7 o'clock (120°) to 5 o'clock (60°), leaving a calm 60° aperture at 6 o'clock.
/// Strictly flat horological surface: zero permanent halos, zero pulsing glows, zero decorative animations.
struct LabSignatureDial: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let direction: LabDirection
    let palette: LabPalette
    let state: LabSessionState
    let displayedSeconds: Int
    let totalMinutes: Int
    let activeProgress: Double
    let subtitleText: String
    let apertureLabel: String
    var diameter: CGFloat = 248
    var compact: Bool = false

    private let startAngleDeg: Double = 120   // 7 o'clock in SwiftUI coordinates (0° = 3 o'clock, +90° = 6 o'clock)
    private let sweepDeg: Double = 300        // 120° -> 420° (ends at 60° = 5 o'clock)

    private var accent: Color { palette.tint(for: state) }
    private var isActiveInterval: Bool { state != .ready }

    private var fraction: Double {
        if isActiveInterval {
            return min(max(activeProgress, 0), 1)
        }
        // Calibrated readiness scale: 1..60 min uses 60% of the arc, 60..180 min uses 40%
        let m = Double(min(max(totalMinutes, 1), 180))
        if m <= 60 {
            return (m / 60.0) * 0.60
        }
        return 0.60 + ((m - 60.0) / 120.0) * 0.40
    }

    private var strokeWidth: CGFloat {
        switch direction {
        case .purePrecision:
            return compact ? 4.5 : max(5, diameter * 0.024)
        case .quietIntelligence:
            return compact ? 6.0 : max(7.5, diameter * 0.034)
        case .refinedAtmosphere:
            return compact ? 7.0 : max(9.5, diameter * 0.042)
        }
    }

    private var tickCount: Int {
        switch direction {
        case .purePrecision: return 60
        case .quietIntelligence: return 48
        case .refinedAtmosphere: return 30
        }
    }

    private var timeString: String {
        let h = displayedSeconds / 3600
        let m = (displayedSeconds % 3600) / 60
        let s = displayedSeconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    var body: some View {
        // At AX5 without compact mode, prioritize legible numeric time + linear track rather than crushing controls inside a small ring.
        if !compact && dynamicTypeSize >= .accessibility3 {
            accessibleLinearDial
        } else {
            circularDial
        }
    }

    private var circularDial: some View {
        let inset = strokeWidth * 0.8 + 10
        let trackRadius = max(20, diameter / 2 - inset)
        let trimEnd = (sweepDeg / 360.0) * fraction
        let trimTrackEnd = sweepDeg / 360.0

        return ZStack {
            if direction == .refinedAtmosphere {
                Circle()
                    .fill(palette.surfacePrimary)
                    .overlay {
                        Circle().strokeBorder(palette.border, lineWidth: 1)
                    }
                    .padding(4)
            } else if direction == .quietIntelligence && !compact {
                Circle()
                    .fill(palette.surfacePrimary.opacity(0.82))
                    .overlay {
                        Circle().strokeBorder(palette.border.opacity(0.85), lineWidth: 0.75)
                    }
                    .padding(inset + strokeWidth * 0.88)
            }

            if !compact {
                graduationsLayer(trackRadius: trackRadius)
            }

            // Track arc (300° interrupted ring)
            Circle()
                .trim(from: 0, to: trimTrackEnd)
                .stroke(
                    palette.textPrimary.opacity(palette.increasedContrast ? 0.22 : (palette.isDark ? 0.13 : 0.09)),
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: direction == .purePrecision ? .butt : .round)
                )
                .rotationEffect(.degrees(startAngleDeg))
                .padding(inset)

            // Active progress arc
            Circle()
                .trim(from: 0, to: max(0.012, trimEnd))
                .stroke(
                    arcShapeStyle,
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: direction == .purePrecision ? .butt : .round)
                )
                .rotationEffect(.degrees(startAngleDeg))
                .padding(inset)
                .opacity(state == .focusPaused ? 0.76 : 1.0)

            startMarker(trackRadius: trackRadius)

            if !compact {
                endIndicator(trackRadius: trackRadius)
            }

            // Center Time Typography (nudged -2.5% upward for generous clearance above the 6 o'clock aperture)
            VStack(spacing: compact ? 2 : 5) {
                Text(timeString)
                    .font(timeFont)
                    .monospacedDigit()
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)

                if !subtitleText.isEmpty {
                    Text(subtitleText)
                        .font(direction == .purePrecision ? .system(size: 10.5, weight: .semibold) : .caption.weight(.medium))
                        .tracking(direction == .purePrecision ? 1.0 : 0.2)
                        .foregroundStyle(state == .focusPaused || state == .pendingSave ? accent : palette.textSecondary)
                        .textCase(direction == .purePrecision ? .uppercase : nil)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(width: diameter * 0.62)
            .offset(y: compact ? 0 : -diameter * 0.025)

            // 6 o'clock aperture anchor label
            if !compact && !apertureLabel.isEmpty {
                Text(apertureLabel)
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .tracking(0.5)
                    .foregroundStyle(accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3.5)
                    .background(accent.opacity(palette.isDark ? 0.17 : 0.11), in: Capsule())
                    .overlay {
                        if palette.increasedContrast {
                            Capsule().strokeBorder(accent.opacity(0.65), lineWidth: 1)
                        }
                    }
                    .offset(y: trackRadius * 0.96)
            }
        }
        .frame(width: diameter, height: diameter)
    }

    private var accessibleLinearDial: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(timeString)
                    .font(.largeTitle.weight(.light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                Spacer(minLength: 8)
                if !apertureLabel.isEmpty {
                    Text(apertureLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(accent.opacity(0.14), in: Capsule())
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.textPrimary.opacity(0.12))
                    Capsule().fill(accent).frame(width: max(8, geo.size.width * fraction))
                }
            }
            .frame(height: 8)
            if !subtitleText.isEmpty {
                Text(subtitleText)
                    .font(.callout.weight(.medium))
                    .foregroundStyle(state == .focusPaused || state == .pendingSave ? accent : palette.textSecondary)
            }
        }
        .padding(16)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16).strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.5 : 0.75)
        }
    }

    @ViewBuilder
    private func graduationsLayer(trackRadius: CGFloat) -> some View {
        let tickRadius = trackRadius - strokeWidth * 0.85 - 7
        let majorEvery = max(1, tickCount / 6)
        ZStack {
            ForEach(0...tickCount, id: \.self) { idx in
                let t = Double(idx) / Double(tickCount)
                let deg = startAngleDeg + t * sweepDeg
                let isMajor = idx % majorEvery == 0
                Rectangle()
                    .fill(
                        isMajor
                        ? palette.textSecondary.opacity(palette.increasedContrast ? 0.85 : 0.60)
                        : palette.textTertiary.opacity(palette.increasedContrast ? 0.45 : 0.25)
                    )
                    .frame(width: isMajor ? 1.5 : 0.9, height: isMajor ? 7 : 3.5)
                    .offset(y: -tickRadius)
                    .rotationEffect(.degrees(deg + 90))
            }
        }
    }

    private func startMarker(trackRadius: CGFloat) -> some View {
        let rad = startAngleDeg * .pi / 180
        let outerR = trackRadius + strokeWidth * 0.65 + 4
        return Circle()
            .fill(palette.textTertiary.opacity(0.65))
            .frame(width: compact ? 3 : 4, height: compact ? 3 : 4)
            .offset(x: cos(rad) * outerR, y: sin(rad) * outerR)
    }

    private func endIndicator(trackRadius: CGFloat) -> some View {
        let deg = startAngleDeg + fraction * sweepDeg
        let rad = deg * .pi / 180
        let x = cos(rad) * trackRadius
        let y = sin(rad) * trackRadius
        let dotSize: CGFloat = direction == .purePrecision ? 10 : 12.5
        return ZStack {
            if direction != .purePrecision {
                Circle()
                    .fill(palette.surfacePrimary)
                    .frame(width: dotSize + 4, height: dotSize + 4)
            }
            Circle()
                .fill(accent)
                .overlay {
                    Circle().strokeBorder(palette.surfacePrimary, lineWidth: direction == .purePrecision ? 1.5 : 2)
                }
                .frame(width: dotSize, height: dotSize)
        }
        .offset(x: x, y: y)
    }

    private var arcShapeStyle: AnyShapeStyle {
        if direction == .refinedAtmosphere {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [accent.opacity(0.82), accent],
                    startPoint: .bottomLeading,
                    endPoint: .topTrailing
                )
            )
        }
        return AnyShapeStyle(accent)
    }

    private var timeFont: Font {
        let base = compact ? diameter * 0.24 : diameter * 0.232
        switch direction {
        case .purePrecision:
            return .system(size: base, weight: .ultraLight, design: .default)
        case .quietIntelligence:
            return .system(size: base, weight: .light, design: .default)
        case .refinedAtmosphere:
            return .system(size: base, weight: .light, design: .rounded)
        }
    }
}
#endif
