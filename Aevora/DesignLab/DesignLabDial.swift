#if DEBUG
import SwiftUI

/// Aevora Signature Interrupted Chronograph Dial — DS-004 Second-Pass Refinement.
/// Sweeps 300° clockwise from 7 o'clock (120°) to 5 o'clock (60°), leaving a calm 60° aperture at 6 o'clock.
///
/// Precision craft without decorative clutter:
/// - In `.ready` selection mode: displays the dual-zone duration scale (1–60m = 60%, 60–180m = 40%),
///   a deliberate 60-minute horological pivot marker at 1 o'clock (300°), and a tactile draggable crown handle.
/// - In active states (`.focusing`, `.focusPaused`, `.breakReady`, `.takingBreak`): switches cleanly to a uniform
///   12-division linear progress track with a sleek flush sweep tip (no misleading 60m scale marks, no slider thumb).
/// - Automatically transitions to an accessible linear bar layout at AX3–AX5.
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
    var diameter: CGFloat = 264
    var compact: Bool = false

    private let startAngleDeg: Double = 120   // 7 o'clock in SwiftUI coordinates (0° = 3 o'clock, +90° = 6 o'clock)
    private let sweepDeg: Double = 300        // 120° -> 420° (ends at 60° = 5 o'clock)
    private let pivotFraction: Double = 0.60  // 60-minute inflection point -> 300° (1 o'clock)

    private var role: LabSemanticRole { palette.role(for: state) }
    private var ringTint: Color { palette.ringColor(for: state) }
    private var isActiveInterval: Bool { state != .ready }

    private var fraction: Double {
        if isActiveInterval {
            return min(max(activeProgress, 0), 1)
        }
        // Calibrated readiness scale: 1..60 min uses 60% of the arc, 60..180 min uses 40%
        let m = Double(min(max(totalMinutes, 1), 180))
        if m <= 60 {
            return (m / 60.0) * pivotFraction
        }
        return pivotFraction + ((m - 60.0) / 120.0) * (1.0 - pivotFraction)
    }

    private var strokeWidth: CGFloat {
        switch direction {
        case .purePrecision:
            return compact ? 4.5 : max(5.5, diameter * 0.023)
        case .quietIntelligence:
            return compact ? 5.5 : max(7.0, min(11.0, diameter * 0.031))
        case .refinedAtmosphere:
            return compact ? 6.5 : max(8.5, min(12.5, diameter * 0.037))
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
        if !compact && dynamicTypeSize >= .accessibility3 {
            accessibleLinearDial
        } else {
            circularDial
        }
    }

    private var circularDial: some View {
        let inset = strokeWidth * 0.85 + (compact ? 6 : max(11, diameter * 0.044))
        let trackRadius = max(20, diameter / 2 - inset)
        let trimEnd = (sweepDeg / 360.0) * fraction
        let trimTrackEnd = sweepDeg / 360.0
        let pivotTrim = (sweepDeg / 360.0) * pivotFraction

        return ZStack {
            // Subtle architectural dial plate
            if direction == .refinedAtmosphere {
                Circle()
                    .fill(palette.surfacePrimary)
                    .overlay {
                        Circle().strokeBorder(palette.border, lineWidth: 1)
                    }
                    .padding(4)
            } else if direction == .quietIntelligence && !compact {
                // Fine outer bezel + calm inner face separation
                Circle()
                    .strokeBorder(palette.borderSubtle, lineWidth: 0.75)
                    .padding(max(2, inset - strokeWidth * 0.9 - 6))

                Circle()
                    .fill(palette.surfacePrimary.opacity(palette.isDark ? 0.88 : 0.92))
                    .overlay {
                        Circle().strokeBorder(palette.border.opacity(0.85), lineWidth: 0.75)
                    }
                    .padding(inset + strokeWidth * 0.9 + (diameter >= 240 ? 12 : 8))
            }

            // Graduations: dual-zone 60m pivot scale in .ready vs uniform 12-division linear progress track in active states
            if !compact {
                if isActiveInterval {
                    activeLinearGraduations(trackRadius: trackRadius)
                } else {
                    readinessScaleGraduations(trackRadius: trackRadius)
                }
            }

            // Track arc (in .ready, slightly differentiate 60–180m extended reserve zone from 1–60m core zone)
            if !isActiveInterval {
                Circle()
                    .trim(from: 0, to: pivotTrim)
                    .stroke(
                        palette.textPrimary.opacity(palette.increasedContrast ? 0.24 : (palette.isDark ? 0.15 : 0.10)),
                        style: StrokeStyle(lineWidth: strokeWidth, lineCap: direction == .purePrecision ? .butt : .round)
                    )
                    .rotationEffect(.degrees(startAngleDeg))
                    .padding(inset)

                Circle()
                    .trim(from: pivotTrim + 0.008, to: trimTrackEnd)
                    .stroke(
                        palette.textPrimary.opacity(palette.increasedContrast ? 0.15 : (palette.isDark ? 0.085 : 0.055)),
                        style: StrokeStyle(lineWidth: max(3.5, strokeWidth * 0.76), lineCap: .round)
                    )
                    .rotationEffect(.degrees(startAngleDeg))
                    .padding(inset)
            } else {
                Circle()
                    .trim(from: 0, to: trimTrackEnd)
                    .stroke(
                        palette.textPrimary.opacity(palette.increasedContrast ? 0.22 : (palette.isDark ? 0.13 : 0.09)),
                        style: StrokeStyle(lineWidth: strokeWidth, lineCap: direction == .purePrecision ? .butt : .round)
                    )
                    .rotationEffect(.degrees(startAngleDeg))
                    .padding(inset)
            }

            // Active or selected arc
            if state != .pendingSave {
                Circle()
                    .trim(from: 0, to: max(0.012, trimEnd))
                    .stroke(
                        arcShapeStyle,
                        style: StrokeStyle(
                            lineWidth: strokeWidth,
                            lineCap: direction == .purePrecision ? .butt : .round
                        )
                    )
                    .rotationEffect(.degrees(startAngleDeg))
                    .padding(inset)
                    .opacity(state == .focusPaused ? 0.78 : 1.0)
            }

            // Start & End cap hairlines
            startAndEndAnchorMarkers(trackRadius: trackRadius)

            // 60-minute pivot marker (only shown in .ready duration selection mode)
            if !compact && !isActiveInterval {
                sixtyMinutePivotMarker(trackRadius: trackRadius)
            }

            // Handle (draggable crown in .ready) vs Flush sweep pointer (read-only indicator when active)
            if !compact && state != .pendingSave {
                if isActiveInterval {
                    activeSweepPointer(trackRadius: trackRadius)
                } else {
                    readinessKnobHandle(trackRadius: trackRadius)
                }
            }

            // Optical Center Time Theater
            VStack(spacing: compact ? 2 : max(4, diameter * 0.02)) {
                Text(timeString)
                    .font(timeFont)
                    .monospacedDigit()
                    .tracking(compact ? -0.4 : -0.8)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)

                if !subtitleText.isEmpty {
                    Text(subtitleText)
                        .font(subtitleFont)
                        .tracking(direction == .purePrecision ? 0.9 : 0.2)
                        .foregroundStyle((state == .focusPaused || state == .pendingSave) ? palette.statusText(for: .attention) : palette.textSecondary)
                        .textCase(direction == .purePrecision ? .uppercase : nil)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .frame(width: diameter * 0.62)
            .offset(y: compact ? 0 : -diameter * 0.028)

            // 6 o'clock aperture anchor badge
            if !compact && !apertureLabel.isEmpty {
                Text(apertureLabel)
                    .font(.system(size: max(9.5, min(11.5, diameter * 0.041)), weight: .semibold).monospacedDigit())
                    .tracking(0.6)
                    .foregroundStyle(palette.badgeText(for: role))
                    .padding(.horizontal, diameter >= 260 ? 12 : 10)
                    .padding(.vertical, diameter >= 260 ? 4.5 : 3.5)
                    .background(palette.badgeFill(for: role), in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(palette.badgeBorder(for: role), lineWidth: palette.increasedContrast ? 1.1 : 0.6)
                    }
                    .offset(y: trackRadius * 0.94)
            }
        }
        .frame(width: diameter, height: diameter)
    }

    // MARK: - Selection vs Active Graduations

    @ViewBuilder
    private func readinessScaleGraduations(trackRadius: CGFloat) -> some View {
        let innerTickR = trackRadius - strokeWidth * 0.85 - (diameter >= 240 ? 7 : 5)
        ZStack {
            // Zone 1: 0..60 minutes (12 intervals of 5 min -> 0.00 to 0.60)
            ForEach(0...12, id: \.self) { step in
                let t = (Double(step) / 12.0) * pivotFraction
                let deg = startAngleDeg + t * sweepDeg
                let isQuarter = step % 3 == 0 && step != 12
                let isPivot = step == 12
                if !isPivot {
                    Rectangle()
                        .fill(
                            isQuarter
                            ? palette.textSecondary.opacity(palette.increasedContrast ? 0.85 : 0.62)
                            : palette.textTertiary.opacity(palette.increasedContrast ? 0.55 : 0.34)
                        )
                        .frame(width: isQuarter ? 1.6 : 0.9, height: isQuarter ? 7.5 : 3.8)
                        .offset(y: -innerTickR)
                        .rotationEffect(.degrees(deg + 90))
                }
            }

            // Zone 2: 60..180 minutes (4 intervals of 30 min -> 0.60 to 1.00, 8 sub-ticks of 15 min)
            ForEach(1...8, id: \.self) { step in
                let t = pivotFraction + (Double(step) / 8.0) * (1.0 - pivotFraction)
                let deg = startAngleDeg + t * sweepDeg
                let isMajor30 = step % 2 == 0
                Rectangle()
                    .fill(
                        isMajor30
                        ? palette.textSecondary.opacity(palette.increasedContrast ? 0.72 : 0.48)
                        : palette.textTertiary.opacity(palette.increasedContrast ? 0.42 : 0.24)
                    )
                    .frame(width: isMajor30 ? 1.4 : 0.9, height: isMajor30 ? 6.0 : 3.2)
                    .offset(y: -innerTickR)
                    .rotationEffect(.degrees(deg + 90))
            }
        }
    }

    @ViewBuilder
    private func activeLinearGraduations(trackRadius: CGFloat) -> some View {
        let tickCount = direction == .purePrecision ? 60 : 48
        let tickRadius = trackRadius - strokeWidth * 0.85 - (diameter >= 240 ? 7 : 5)
        let majorEvery = max(1, tickCount / 12)
        ZStack {
            ForEach(0...tickCount, id: \.self) { idx in
                let t = Double(idx) / Double(tickCount)
                let deg = startAngleDeg + t * sweepDeg
                let isMajor = idx % majorEvery == 0
                Rectangle()
                    .fill(
                        isMajor
                        ? palette.textSecondary.opacity(palette.increasedContrast ? 0.85 : 0.58)
                        : palette.textTertiary.opacity(palette.increasedContrast ? 0.45 : 0.22)
                    )
                    .frame(width: isMajor ? 1.4 : 0.85, height: isMajor ? 6.5 : 3.0)
                    .offset(y: -tickRadius)
                    .rotationEffect(.degrees(deg + 90))
            }
        }
    }

    @ViewBuilder
    private func sixtyMinutePivotMarker(trackRadius: CGFloat) -> some View {
        let pivotDeg = startAngleDeg + pivotFraction * sweepDeg // 300° (1 o'clock)
        let rad = pivotDeg * .pi / 180
        let outerSpan = trackRadius + strokeWidth * 0.65 + 4
        let labelR = trackRadius - strokeWidth * 0.85 - (diameter >= 240 ? 18 : 14)

        ZStack {
            // Precision pivot notch straddling the ring transition
            Capsule()
                .fill(ringTint)
                .frame(width: 2.2, height: strokeWidth + 8)
                .offset(y: -(trackRadius + 1))
                .rotationEffect(.degrees(pivotDeg + 90))

            // Subtle outer jewel pip at 60m pivot
            Circle()
                .fill(ringTint)
                .frame(width: 4.5, height: 4.5)
                .offset(x: cos(rad) * outerSpan, y: sin(rad) * outerSpan)

            // Crisp horological "60" micro-numeral inside the ring at 1 o'clock
            if diameter >= 160 {
                Text("60")
                    .font(.system(size: diameter >= 260 ? 10.5 : 8.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(palette.statusText(for: .focus))
                    .offset(x: cos(rad) * labelR, y: sin(rad) * labelR)
            }
        }
    }

    @ViewBuilder
    private func startAndEndAnchorMarkers(trackRadius: CGFloat) -> some View {
        let startRad = startAngleDeg * .pi / 180
        let endRad = (startAngleDeg + sweepDeg) * .pi / 180
        let outerR = trackRadius + strokeWidth * 0.65 + (compact ? 2.5 : 4)
        let dotSize: CGFloat = compact ? 2.8 : 3.6
        ZStack {
            Circle()
                .fill(palette.textTertiary.opacity(0.70))
                .frame(width: dotSize, height: dotSize)
                .offset(x: cos(startRad) * outerR, y: sin(startRad) * outerR)
            if !compact {
                Circle()
                    .fill(palette.textTertiary.opacity(0.45))
                    .frame(width: dotSize, height: dotSize)
                    .offset(x: cos(endRad) * outerR, y: sin(endRad) * outerR)
            }
        }
    }

    /// Tactile dial crown handle used ONLY in `.ready` selection mode.
    private func readinessKnobHandle(trackRadius: CGFloat) -> some View {
        let deg = startAngleDeg + fraction * sweepDeg
        let rad = deg * .pi / 180
        let x = cos(rad) * trackRadius
        let y = sin(rad) * trackRadius
        let knobSize: CGFloat = diameter >= 260 ? 16 : 13.5

        return ZStack {
            Circle()
                .fill(palette.surfacePrimary)
                .frame(width: knobSize + 4, height: knobSize + 4)
            Circle()
                .fill(ringTint)
                .overlay {
                    Circle().strokeBorder(palette.surfacePrimary, lineWidth: 2.2)
                }
                .overlay {
                    Circle()
                        .fill(.white)
                        .frame(width: knobSize * 0.34, height: knobSize * 0.34)
                }
                .frame(width: knobSize, height: knobSize)
        }
        .offset(x: x, y: y)
    }

    /// Crisp jewel sweep cap used ONLY during active countdown — clearly non-draggable.
    private func activeSweepPointer(trackRadius: CGFloat) -> some View {
        let deg = startAngleDeg + fraction * sweepDeg
        let rad = deg * .pi / 180
        let x = cos(rad) * trackRadius
        let y = sin(rad) * trackRadius
        let capSize: CGFloat = max(8.5, strokeWidth + 1.5)

        return Circle()
            .fill(ringTint)
            .overlay {
                Circle().strokeBorder(palette.surfacePrimary, lineWidth: 1.8)
            }
            .frame(width: capSize, height: capSize)
            .offset(x: x, y: y)
    }

    private var accessibleLinearDial: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                Text(timeString)
                    .font(.largeTitle.weight(.light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if !apertureLabel.isEmpty {
                    LabStatusPill(
                        text: apertureLabel,
                        symbol: isActiveInterval ? "timer" : "dial.medium",
                        role: role,
                        palette: palette
                    )
                }
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.textPrimary.opacity(0.14))
                    Capsule().fill(ringTint).frame(width: max(8, geo.size.width * fraction))
                }
            }
            .frame(height: 9)
            if !subtitleText.isEmpty {
                Text(subtitleText)
                    .font(.callout.weight(.medium))
                    .foregroundStyle((state == .focusPaused || state == .pendingSave) ? palette.statusText(for: .attention) : palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16).strokeBorder(palette.border, lineWidth: palette.increasedContrast ? 1.5 : 0.75)
        }
    }

    private var arcShapeStyle: AnyShapeStyle {
        if direction == .refinedAtmosphere {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [ringTint.opacity(0.84), ringTint],
                    startPoint: .bottomLeading,
                    endPoint: .topTrailing
                )
            )
        }
        return AnyShapeStyle(ringTint)
    }

    private var timeFont: Font {
        let base = compact ? diameter * 0.24 : diameter * 0.236
        switch direction {
        case .purePrecision:
            return .system(size: base, weight: .ultraLight, design: .default)
        case .quietIntelligence:
            return .system(size: base, weight: palette.increasedContrast ? .regular : .light, design: .default)
        case .refinedAtmosphere:
            return .system(size: base, weight: .light, design: .rounded)
        }
    }

    private var subtitleFont: Font {
        if direction == .purePrecision {
            return .system(size: diameter >= 260 ? 11 : 9.5, weight: .semibold)
        }
        return diameter >= 260 ? .subheadline.weight(.medium) : .caption.weight(.medium)
    }
}
#endif
