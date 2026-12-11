import SwiftUI

enum DurationDialMilestones {
    static let minutes = [15, 30, 45, 60, 90, 120, 150, 180]
}

/// Aevora Signature 300° Interrupted Chronograph Dial.
/// Sweeps 300° clockwise from 7 o'clock (120°) to 5 o'clock (420° / 60°),
/// leaving a calm 60° aperture at 6 o'clock without permanent decorative halos.
struct DurationDial: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var scaledTimeFont = 56.0
    @AppStorage("interactionHapticsEnabled.v1") private var interactionHapticsEnabled = true

    @Binding var minutes: Int
    let displayedSeconds: Int
    let isAdjustable: Bool
    let isBreak: Bool
    var isIntervalStarted: Bool = false
    var isPaused: Bool = false
    var hasPendingCompletion: Bool = false
    var activeProgress: Double = 1
    var prominence: Double = 1
    var compact = false
    var liveTimer: TimerSessionModel? = nil
    var breakMinutes: Int = 5

    @FocusState private var isDialFocused: Bool
    @State private var lastGestureAngle: Double?
    @State private var draggedFraction: Double?
    @State private var isDragging = false
    @GestureState private var gestureIsActive = false

    @State private var showDurationEditor = false
    @State private var durationDraftText = ""
    @State private var durationValidationError = false
    @State private var isDialVisible = true

    private var role: AevoraSemanticRole {
        if hasPendingCompletion || isPaused { return .attention }
        if isBreak { return .recovery }
        return .focus
    }

    private var ringTint: Color {
        palette.progressColor(for: role)
    }

    private var showsLiveProgress: Bool {
        isIntervalStarted && !isDragging
    }

    private func arcFraction(for progress: Double) -> Double {
        if showsLiveProgress {
            return AevoraDialScale.activeFraction(progress: progress)
        }
        return AevoraDialScale.fraction(forMinutes: minutes)
    }

    private var statusSubtitleKey: LocalizedStringKey {
        if hasPendingCompletion { return "Enregistrement à réessayer" }
        if isPaused { return "En pause" }
        return isAdjustable ? "Tourne pour ajuster" : "Temps restant"
    }

    private var subtitleColor: Color {
        (hasPendingCompletion || isPaused) ? palette.statusText(for: .attention) : palette.textSecondary
    }

    private func accessibilityTime(for secondsValue: Int) -> String {
        FocusPresentation.accessibleRemainingDescription(
            seconds: secondsValue,
            isRunning: showsLiveProgress && !isPaused && !hasPendingCompletion,
            locale: locale
        )
    }

    private func formattedTime(for secondsValue: Int) -> String {
        let hours = secondsValue / 3_600
        let mins = (secondsValue % 3_600) / 60
        let seconds = secondsValue % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, mins, seconds)
        }
        return String(format: "%02d:%02d", mins, seconds)
    }

    @ViewBuilder
    private func withLiveValues<Content: View>(@ViewBuilder content: @escaping (Int, Double) -> Content) -> some View {
        if let liveTimer, showsLiveProgress, !isPaused, !hasPendingCompletion, isDialVisible {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let seconds = liveTimer.liveDisplayedSeconds(focusMinutes: minutes, at: context.date)
                let progress = liveTimer.intervalProgress(breakMinutes: breakMinutes, now: context.date)
                content(seconds, progress)
            }
        } else {
            content(displayedSeconds, activeProgress)
        }
    }

    var body: some View {
        Group {
            if dynamicTypeSize >= .accessibility3 {
                accessibleLinearDial
            } else if compact {
                compactDial
            } else {
                circularDial
            }
        }
        .onAppear { isDialVisible = true }
        .onDisappear { isDialVisible = false }
        .popover(isPresented: $showDurationEditor) {
            durationEditorPopover
        }
    }

    private var compactDial: some View {
        VStack(spacing: AevoraSpacing.xxs) {
            withLiveValues { liveSeconds, _ in
                Text(formattedTime(for: liveSeconds))
                    .font(.largeTitle.weight(.light).monospacedDigit())
                    .foregroundStyle(palette.textPrimary)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .accessibilityLabel(isAdjustable ? "Durée de concentration" : (isBreak ? "Temps restant de pause" : "Temps restant"))
                    .accessibilityValue(accessibilityTime(for: liveSeconds))
            }
            Text(statusSubtitleKey)
                .font(.subheadline)
                .foregroundStyle(palette.statusText(for: role))
            if isAdjustable {
                Button("Modifier", systemImage: "keyboard") { openDurationEditor() }
                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 300° Chronograph Dial

    private var circularDial: some View {
        GeometryReader { geometry in
            let diameter = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            #if os(macOS)
            let strokeWidth = max(6.5, min(9.0, diameter * 0.026))
            #else
            let strokeWidth = max(7.0, min(11.0, diameter * 0.031))
            #endif
            let inset = strokeWidth * 0.85 + max(11, diameter * 0.044)
            let trackRadius = max(20, diameter / 2 - inset)
            let startAngle = AevoraDialScale.startAngleDegrees
            let sweep = AevoraDialScale.sweepDegrees
            let trimTrackEnd = sweep / 360.0
            let pivotTrim = (sweep / 360.0) * AevoraDialScale.pivotFraction
            let ringAnimation: Animation? = (reduceMotion || isDragging) ? nil : AevoraMotion.stateTransition(reduceMotion: false)

            if diameter > inset * 2 + 24 {
                ZStack {
                ZStack {
                    // Fine outer architectural bezel
                    Circle()
                        .strokeBorder(
                            isDialFocused ? palette.focusRing : palette.borderSubtle,
                            lineWidth: isDialFocused ? 2.0 : 0.75
                        )
                        .padding(max(2, inset - strokeWidth * 0.9 - 6))

                    // Calm elevated inner plate (no permanent glowing halo)
                    Circle()
                        .fill(palette.surfacePrimary.opacity(palette.isDark ? 0.92 : 0.98))
                        .overlay {
                            Circle().strokeBorder(palette.borderSubtle, lineWidth: 0.75)
                        }
                        .padding(inset + strokeWidth * 0.9 + (diameter >= 240 ? 12 : 8))

                    // Dual-zone selection graduations vs uniform 12-division linear active graduations
                    if diameter >= 150 {
                        if showsLiveProgress {
                            activeLinearGraduations(diameter: diameter, trackRadius: trackRadius, strokeWidth: strokeWidth)
                        } else {
                            readinessScaleGraduations(diameter: diameter, trackRadius: trackRadius, strokeWidth: strokeWidth)
                        }
                    }

                    // Track arc
                    if !showsLiveProgress {
                        // Zone 1: 1...60 minutes (60% of the arc)
                        Circle()
                            .trim(from: 0, to: pivotTrim)
                            .stroke(
                                palette.textPrimary.opacity(palette.increasedContrast ? 0.24 : (palette.isDark ? 0.15 : 0.10)),
                                style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                            )
                            .rotationEffect(.degrees(startAngle))
                            .padding(inset)

                        // Zone 2: 60...180 minutes (40% reserve zone)
                        Circle()
                            .trim(from: pivotTrim + 0.008, to: trimTrackEnd)
                            .stroke(
                                palette.textPrimary.opacity(palette.increasedContrast ? 0.15 : (palette.isDark ? 0.085 : 0.055)),
                                style: StrokeStyle(lineWidth: max(3.5, strokeWidth * 0.76), lineCap: .round)
                            )
                            .rotationEffect(.degrees(startAngle))
                            .padding(inset)
                    } else {
                        Circle()
                            .trim(from: 0, to: trimTrackEnd)
                            .stroke(
                                palette.textPrimary.opacity(palette.increasedContrast ? 0.22 : (palette.isDark ? 0.13 : 0.09)),
                                style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                            )
                            .rotationEffect(.degrees(startAngle))
                            .padding(inset)
                    }

                    // Start (120°) and End (420°) anchor hairlines
                    startAndEndAnchorMarkers(trackRadius: trackRadius, strokeWidth: strokeWidth)

                    // Explicit 60-minute pivot marker in selection mode
                    if !showsLiveProgress && diameter >= 150 {
                        sixtyMinutePivotMarker(diameter: diameter, trackRadius: trackRadius, strokeWidth: strokeWidth)
                    }
                }
                .accessibilityHidden(true)

                // Live 1 Hz leaf boundary: only arc trim, sweep pointer, countdown text, and live a11y value update while running.
                withLiveValues { liveSeconds, liveProgress in
                    let currentArcFraction = arcFraction(for: liveProgress)
                    let trimEnd = (sweep / 360.0) * currentArcFraction
                    ZStack {
                        // Active / selected arc
                        if !hasPendingCompletion {
                            Circle()
                                .trim(from: 0, to: max(0.012, trimEnd))
                                .stroke(
                                    ringTint,
                                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                                )
                                .rotationEffect(.degrees(startAngle))
                                .padding(inset)
                                .opacity(isPaused ? 0.78 : 1.0)
                                .animation(showsLiveProgress ? nil : ringAnimation, value: currentArcFraction)
                                .animation(AevoraMotion.stateTransition(reduceMotion: reduceMotion), value: role)
                        }

                        // Tactile crown handle (when adjustable) vs slim read-only sweep cap (when running)
                        if !hasPendingCompletion {
                            if isAdjustable && (!isIntervalStarted || isDragging) {
                                readinessKnobHandle(diameter: diameter, trackRadius: trackRadius, fraction: currentArcFraction)
                                    .animation(ringAnimation, value: currentArcFraction)
                                    .animation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion), value: isDragging)
                            } else if showsLiveProgress && currentArcFraction > 0.012 {
                                activeSweepPointer(trackRadius: trackRadius, strokeWidth: strokeWidth, fraction: currentArcFraction)
                            }
                        }

                        // Optical center readout
                        centerReadout(diameter: diameter, secondsValue: liveSeconds)
                            .frame(width: diameter * 0.62)
                            .offset(y: -diameter * 0.025)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(isAdjustable ? "Durée de concentration" : (isBreak ? "Temps restant de pause" : "Temps de concentration restant"))
                    .accessibilityValue(accessibilityTime(for: liveSeconds))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Circle())
            #if os(iOS)
            .sensoryFeedback(.selection, trigger: minutes) { oldValue, newValue in
                interactionHapticsEnabled && isDragging && oldValue != newValue
            }
            #endif
            .gesture(
                DragGesture(minimumDistance: 8)
                    .updating($gestureIsActive) { _, active, _ in active = true }
                    .onChanged { value in
                        guard isAdjustable else { return }
                        // Only an intentional rotation beginning on the scale adjusts time.
                        // A scroll beginning in the readout must leave the duration unchanged.
                        let startRadius = hypot(value.startLocation.x - center.x, value.startLocation.y - center.y)
                        guard startRadius >= diameter * 0.32, startRadius <= diameter * 0.55 else { return }
                        isDragging = true
                        let dx = value.location.x - center.x
                        let dy = value.location.y - center.y
                        let angle = atan2(dy, dx) * 180.0 / .pi

                        if let previousAngle = lastGestureAngle {
                            var delta = angle - previousAngle
                            if delta < -180 { delta += 360 }
                            if delta > 180 { delta -= 360 }
                            let currentBase = draggedFraction ?? AevoraDialScale.fraction(forMinutes: minutes)
                            let updatedFraction = min(max(currentBase + delta / AevoraDialScale.sweepDegrees, 0.005), 1.0)
                            draggedFraction = updatedFraction
                            minutes = AevoraDialScale.minutes(forFraction: updatedFraction)
                        } else {
                            draggedFraction = AevoraDialScale.fraction(forMinutes: minutes)
                        }
                        lastGestureAngle = angle
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastGestureAngle = nil
                        draggedFraction = nil
                    },
                including: isAdjustable ? .all : .none
            )
            .onChange(of: gestureIsActive) { _, active in
                if !active {
                    isDragging = false
                    lastGestureAngle = nil
                    draggedFraction = nil
                }
            }
            .onChange(of: isAdjustable) { _, _ in
                isDragging = false
                lastGestureAngle = nil
                draggedFraction = nil
            }
            .modifier(
                DialKeyboardAndA11yModifier(
                    isAdjustable: isAdjustable,
                    isFocused: $isDialFocused,
                    minutes: $minutes,
                    onOpenEditor: openDurationEditor
                )
            )
            } else {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    @ViewBuilder
    private func centerReadout(diameter: CGFloat, secondsValue: Int) -> some View {
        #if os(macOS)
        let timeFontSize = min(scaledTimeFont * prominence, diameter * 0.214)
        #else
        let timeFontSize = min(scaledTimeFont * prominence, diameter * 0.236)
        #endif
        let content = VStack(spacing: max(4, diameter * 0.02)) {
            Text(formattedTime(for: secondsValue))
                .font(.system(size: timeFontSize, weight: palette.increasedContrast ? .regular : .light))
                .monospacedDigit()
                .tracking(-0.8)
                .contentTransition(reduceMotion ? .identity : .numericText())
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)

            Text(statusSubtitleKey)
                .font(diameter >= 260 ? .subheadline.weight(.medium) : .caption.weight(.medium))
                .foregroundStyle(subtitleColor)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
        }

        if isAdjustable {
            Button(action: openDurationEditor) {
                content
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }

    // MARK: - Selection vs Active Graduations

    @ViewBuilder
    private func readinessScaleGraduations(diameter: CGFloat, trackRadius: CGFloat, strokeWidth: CGFloat) -> some View {
        let startAngle = AevoraDialScale.startAngleDegrees
        let sweep = AevoraDialScale.sweepDegrees
        let pivotFraction = AevoraDialScale.pivotFraction
        let innerTickR = trackRadius - strokeWidth * 0.85 - (diameter >= 240 ? 7 : 5)

        ZStack {
            // Zone 1: 0..60 minutes (12 intervals of 5 min -> 0.00 to 0.60)
            ForEach(0...12, id: \.self) { step in
                let t = (Double(step) / 12.0) * pivotFraction
                let deg = startAngle + t * sweep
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

            // Zone 2: 60..180 minutes (8 intervals of 15 min -> 0.60 to 1.00)
            ForEach(1...8, id: \.self) { step in
                let t = pivotFraction + (Double(step) / 8.0) * (1.0 - pivotFraction)
                let deg = startAngle + t * sweep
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

            if diameter >= 240 {
                readinessScaleLabels(diameter: diameter, trackRadius: trackRadius, strokeWidth: strokeWidth)
            }
        }
        .accessibilityHidden(true)
    }

    private func readinessScaleLabels(diameter: CGFloat, trackRadius: CGFloat, strokeWidth: CGFloat) -> some View {
        let labelRadius = trackRadius - strokeWidth * 0.85 - (diameter >= 320 ? 22 : 18)

        return ZStack {
            ForEach(DurationDialMilestones.minutes, id: \.self) { minute in
                let angle = AevoraDialScale.angleDegrees(forFraction: AevoraDialScale.fraction(forMinutes: minute))
                let radians = angle * .pi / 180
                Text(verbatim: String(minute))
                    .font(.system(size: diameter >= 320 ? 9 : 8, weight: minute == AevoraDialScale.pivotMinutes ? .semibold : .medium).monospacedDigit())
                    .foregroundStyle(minute == AevoraDialScale.pivotMinutes ? palette.statusText(for: .focus) : palette.textTertiary)
                    .offset(x: cos(radians) * labelRadius, y: sin(radians) * labelRadius)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func activeLinearGraduations(diameter: CGFloat, trackRadius: CGFloat, strokeWidth: CGFloat) -> some View {
        let startAngle = AevoraDialScale.startAngleDegrees
        let sweep = AevoraDialScale.sweepDegrees
        let tickCount = 48
        let majorEvery = 4
        let tickRadius = trackRadius - strokeWidth * 0.85 - (diameter >= 240 ? 7 : 5)

        ZStack {
            ForEach(0...tickCount, id: \.self) { idx in
                let t = Double(idx) / Double(tickCount)
                let deg = startAngle + t * sweep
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
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func sixtyMinutePivotMarker(diameter: CGFloat, trackRadius: CGFloat, strokeWidth: CGFloat) -> some View {
        let pivotDeg = AevoraDialScale.angleDegrees(forFraction: AevoraDialScale.pivotFraction)
        let rad = pivotDeg * .pi / 180
        let outerSpan = trackRadius + strokeWidth * 0.65 + 4

        ZStack {
            Capsule()
                .fill(ringTint)
                .frame(width: 2.2, height: strokeWidth + 8)
                .offset(y: -(trackRadius + 1))
                .rotationEffect(.degrees(pivotDeg + 90))

            Circle()
                .fill(ringTint)
                .frame(width: 4.5, height: 4.5)
                .offset(x: cos(rad) * outerSpan, y: sin(rad) * outerSpan)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private func startAndEndAnchorMarkers(trackRadius: CGFloat, strokeWidth: CGFloat) -> some View {
        let startRad = AevoraDialScale.startAngleDegrees * .pi / 180
        let endRad = (AevoraDialScale.startAngleDegrees + AevoraDialScale.sweepDegrees) * .pi / 180
        let outerR = trackRadius + strokeWidth * 0.65 + 4

        ZStack {
            Circle()
                .fill(palette.textTertiary.opacity(0.70))
                .frame(width: 3.6, height: 3.6)
                .offset(x: cos(startRad) * outerR, y: sin(startRad) * outerR)
            Circle()
                .fill(palette.textTertiary.opacity(0.45))
                .frame(width: 3.6, height: 3.6)
                .offset(x: cos(endRad) * outerR, y: sin(endRad) * outerR)
        }
        .accessibilityHidden(true)
    }

    private func readinessKnobHandle(diameter: CGFloat, trackRadius: CGFloat, fraction: Double) -> some View {
        let deg = AevoraDialScale.angleDegrees(forFraction: fraction)
        let rad = deg * .pi / 180
        let baseSize: CGFloat = diameter >= 260 ? 16 : 14
        let knobSize: CGFloat = isDragging ? baseSize + 3 : baseSize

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
                        .fill(palette.interactivePrimaryLabel)
                        .frame(width: knobSize * 0.34, height: knobSize * 0.34)
                }
                .frame(width: knobSize, height: knobSize)
        }
        .offset(x: cos(rad) * trackRadius, y: sin(rad) * trackRadius)
        .accessibilityHidden(true)
    }

    private func activeSweepPointer(trackRadius: CGFloat, strokeWidth: CGFloat, fraction: Double) -> some View {
        let deg = AevoraDialScale.angleDegrees(forFraction: fraction)
        let rad = deg * .pi / 180
        let capSize = max(8.5, strokeWidth + 1.5)

        return Circle()
            .fill(ringTint)
            .overlay {
                Circle().strokeBorder(palette.surfacePrimary, lineWidth: 1.8)
            }
            .frame(width: capSize, height: capSize)
            .offset(x: cos(rad) * trackRadius, y: sin(rad) * trackRadius)
            .accessibilityHidden(true)
    }

    // MARK: - AX3–AX5 Accessible Linear Dial

    private var accessibleLinearDial: some View {
        AevoraCardSurface(
            cornerRadius: AevoraRadius.card,
            padding: dynamicTypeSize >= .accessibility3 ? AevoraSpacing.sm : AevoraPlatformMetrics.cardPadding
        ) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                withLiveValues { liveSeconds, liveProgress in
                    Text(formattedTime(for: liveSeconds))
                        .font(.largeTitle.weight(.light).monospacedDigit())
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(isAdjustable ? "Durée de concentration" : (isBreak ? "Temps restant de pause" : "Temps de concentration restant"))
                        .accessibilityValue(accessibilityTime(for: liveSeconds))

                    AevoraProgressTrack(
                        progress: hasPendingCompletion ? 0 : arcFraction(for: liveProgress),
                        role: role,
                        height: 10
                    )
                }

                if !isAdjustable || hasPendingCompletion || isPaused {
                    Text(statusSubtitleKey)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(subtitleColor)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if isAdjustable {
                    VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                        Text("Durée : \(minutes) min")
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            .foregroundStyle(palette.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        Stepper("Durée de concentration", value: $minutes, in: AevoraDialScale.minMinutes...AevoraDialScale.maxMinutes)
                            .labelsHidden()
                            .accessibilityLabel("Durée de concentration")
                            .accessibilityValue(accessibilityTime(for: minutes * 60))

                        Button(action: openDurationEditor) {
                            if dynamicTypeSize >= .accessibility4 {
                                Text("Modifier")
                            } else {
                                Label("Modifier", systemImage: "keyboard")
                            }
                        }
                        .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                        .accessibilityLabel("Modifier")
                    }
                }
            }
        }
    }

    // MARK: - Bounded Direct Numeric Duration Editor (1...180 min)

    private var durationEditorPopover: some View {
        VStack(alignment: .leading, spacing: AevoraSpacing.md) {
            Text("Durée de concentration")
                .font(.headline)
                .foregroundStyle(palette.textPrimary)

            VStack(alignment: .leading, spacing: AevoraSpacing.xxs) {
                TextField("Durée en minutes", text: $durationDraftText)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .textFieldStyle(.roundedBorder)
                    .monospacedDigit()
                    .onSubmit { applyDurationInput() }
                    .onChange(of: durationDraftText) { _, newValue in
                        if durationValidationError, AevoraDurationInput.validatedMinutes(from: newValue) != nil {
                            durationValidationError = false
                        }
                    }

                Text("Entre 1 et 180 minutes.")
                    .font(.caption)
                    .foregroundStyle(durationValidationError ? palette.statusText(for: .destructive) : palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            durationEditorActions
        }
        .padding(AevoraSpacing.md)
        #if os(macOS)
        .frame(idealWidth: 260, maxWidth: 300)
        #else
        .frame(idealWidth: 320, maxWidth: 340)
        #endif
        #if os(iOS)
        .presentationCompactAdaptation(.sheet)
        .presentationDetents([.medium, .large])
        #endif
    }

    private var durationEditorActions: some View {
        #if os(macOS)
        let layout = AnyLayout(HStackLayout(spacing: AevoraSpacing.xs))
        #else
        let layout = AnyLayout(VStackLayout(spacing: AevoraSpacing.xs))
        #endif
        return layout {
            Button("Annuler") {
                showDurationEditor = false
            }
            .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
            .keyboardShortcut(.cancelAction)

            Button("Enregistrer") {
                applyDurationInput()
            }
            .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
        }
    }

    private func openDurationEditor() {
        guard isAdjustable else { return }
        durationDraftText = String(minutes)
        durationValidationError = false
        showDurationEditor = true
    }

    private func applyDurationInput() {
        guard let parsed = AevoraDurationInput.validatedMinutes(from: durationDraftText) else {
            durationValidationError = true
            return
        }
        minutes = parsed
        durationValidationError = false
        showDurationEditor = false
    }
}

private struct DialKeyboardAndA11yModifier: ViewModifier {
    let isAdjustable: Bool
    @FocusState.Binding var isFocused: Bool
    @Binding var minutes: Int
    let onOpenEditor: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if isAdjustable {
            content
                .focusable()
                .focused($isFocused)
                .onKeyPress(keys: [.upArrow, .rightArrow, .downArrow, .leftArrow]) { press in
                    let step = press.modifiers.contains(.shift) ? 5 : 1
                    switch press.key {
                    case .upArrow, .rightArrow:
                        minutes = AevoraDialScale.clampedMinutes(minutes + step)
                        return .handled
                    case .downArrow, .leftArrow:
                        minutes = AevoraDialScale.clampedMinutes(minutes - step)
                        return .handled
                    default:
                        return .ignored
                    }
                }
                .onKeyPress(.return) {
                    onOpenEditor()
                    return .handled
                }
                .onKeyPress(.space) {
                    onOpenEditor()
                    return .handled
                }
                .accessibilityHint("Utilise les flèches haut et bas ou les actions d’ajustement pour modifier la durée.")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment:
                        minutes = AevoraDialScale.clampedMinutes(minutes + 1)
                    case .decrement:
                        minutes = AevoraDialScale.clampedMinutes(minutes - 1)
                    @unknown default:
                        break
                    }
                }
                .accessibilityAction(named: Text("Modifier")) {
                    onOpenEditor()
                }
        } else {
            content
        }
    }
}

#Preview("Cadran prêt — 25 / 60 / 120") {
    VStack(spacing: 24) {
        DurationDial(minutes: .constant(25), displayedSeconds: 25 * 60, isAdjustable: true, isBreak: false)
            .frame(width: 240, height: 240)
        DurationDial(minutes: .constant(60), displayedSeconds: 60 * 60, isAdjustable: true, isBreak: false)
            .frame(width: 240, height: 240)
        DurationDial(minutes: .constant(120), displayedSeconds: 120 * 60, isAdjustable: true, isBreak: false)
            .frame(width: 240, height: 240)
    }
    .padding()
    .aevoraThemed()
}

#Preview("Cadran actif — Focus / Pause / Break / PendingSave") {
    VStack(spacing: 20) {
        HStack(spacing: 20) {
            DurationDial(minutes: .constant(25), displayedSeconds: 1125, isAdjustable: false, isBreak: false, isIntervalStarted: true, activeProgress: 0.75)
                .frame(width: 220, height: 220)
            DurationDial(minutes: .constant(25), displayedSeconds: 840, isAdjustable: true, isBreak: false, isIntervalStarted: true, isPaused: true, activeProgress: 0.56)
                .frame(width: 220, height: 220)
        }
        HStack(spacing: 20) {
            DurationDial(minutes: .constant(5), displayedSeconds: 210, isAdjustable: false, isBreak: true, isIntervalStarted: true, activeProgress: 0.70)
                .frame(width: 220, height: 220)
            DurationDial(minutes: .constant(25), displayedSeconds: 0, isAdjustable: false, isBreak: false, isIntervalStarted: true, hasPendingCompletion: true, activeProgress: 0)
                .frame(width: 220, height: 220)
        }
    }
    .padding()
    .aevoraThemed()
}

#Preview("Cadran AX5") {
    DurationDial(minutes: .constant(45), displayedSeconds: 45 * 60, isAdjustable: true, isBreak: false)
        .padding()
        .frame(width: 360)
        .environment(\.dynamicTypeSize, .accessibility5)
        .aevoraThemed()
}
