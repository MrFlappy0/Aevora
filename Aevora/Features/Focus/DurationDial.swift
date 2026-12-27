import SwiftUI

enum DurationDialMilestones {
    static let minutes = [15, 30, 45, 60, 90, 120, 150, 180]
}

/// Full 60-tick ring around a light monospaced-digit readout.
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
    var deadline: Date? = nil

    @FocusState private var isDialFocused: Bool
    @State private var lastGestureAngle: Double?
    @State private var draggedFraction: Double?
    @State private var isDragging = false
    @GestureState private var gestureIsActive = false

    @State private var showDurationEditor = false
    @State private var durationDraftText = ""
    @State private var durationValidationError = false
    @State private var isDialVisible = true

    private var ringTint: Color {
        isPaused ? palette.textSecondary : palette.identityAccent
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

    @ViewBuilder
    private var statusSubtitle: some View {
        if hasPendingCompletion || isPaused {
            Text(statusSubtitleKey)
        } else if isIntervalStarted, let deadline {
            endTime(deadline)
        } else if isAdjustable && !isIntervalStarted {
            TimelineView(.everyMinute) { context in
                endTime(context.date.addingTimeInterval(TimeInterval(minutes * 60)))
            }
        } else {
            Text(statusSubtitleKey)
        }
    }

    private func endTime(_ date: Date) -> some View {
        Text("Fin à \(date.formatted(Date.FormatStyle(date: .omitted, time: .shortened).locale(locale)))")
            .monospacedDigit()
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
            statusSubtitle
                .font(.subheadline)
                .foregroundStyle(palette.textSecondary)
            if isAdjustable {
                Button("Modifier", systemImage: "keyboard") { openDurationEditor() }
                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Tick Ring

    private var circularDial: some View {
        GeometryReader { geometry in
            let diameter = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)

            if diameter > 80 {
                // Live 1 Hz leaf boundary: only ticks, countdown text and live a11y value update while running.
                withLiveValues { liveSeconds, liveProgress in
                    ZStack {
                        tickRing(fraction: hasPendingCompletion ? 0 : arcFraction(for: liveProgress))
                            .frame(width: diameter, height: diameter)
                        if isDialFocused {
                            Circle()
                                .strokeBorder(palette.focusRing, lineWidth: 2)
                                .frame(width: diameter * 0.86, height: diameter * 0.86)
                                .accessibilityHidden(true)
                        }
                        centerReadout(diameter: diameter, secondsValue: liveSeconds)
                            .frame(width: diameter * 0.72)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(isAdjustable ? "Durée de concentration" : (isBreak ? "Temps restant de pause" : "Temps de concentration restant"))
                    .accessibilityValue(accessibilityTime(for: liveSeconds))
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
                        guard startRadius >= diameter * 0.34, startRadius <= diameter * 0.55 else { return }
                        isDragging = true
                        let dx = value.location.x - center.x
                        let dy = value.location.y - center.y
                        let angle = atan2(dy, dx) * 180.0 / .pi

                        if let previousAngle = lastGestureAngle {
                            var delta = angle - previousAngle
                            if delta < -180 { delta += 360 }
                            if delta > 180 { delta -= 360 }
                            let currentBase = draggedFraction ?? AevoraDialScale.fraction(forMinutes: minutes)
                            let updatedFraction = min(max(currentBase + delta / 360, 0.005), 1.0)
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
        let timeFontSize = min(scaledTimeFont * prominence, diameter * 0.24)
        let content = VStack(spacing: max(4, diameter * 0.02)) {
            Text(formattedTime(for: secondsValue))
                .font(.system(size: timeFontSize, weight: palette.increasedContrast ? .regular : .light))
                .monospacedDigit()
                .tracking(-0.8)
                .contentTransition(reduceMotion ? .identity : .numericText())
                .foregroundStyle(palette.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)

            statusSubtitle
                .font(diameter >= 260 ? .subheadline : .caption)
                .foregroundStyle(palette.textSecondary)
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

    // MARK: - Ticks

    private func tickRing(fraction: Double) -> some View {
        let tint = ringTint
        let unlit = palette.textPrimary.opacity(palette.increasedContrast ? 0.4 : 0.18)
        return Canvas { context, size in
            let radius = min(size.width, size.height) / 2
            let lineWidth = max(1.8, radius * 0.018)
            let litCount = fraction > 0 ? max(1, Int((fraction * 60).rounded(.up))) : 0
            context.translateBy(x: size.width / 2, y: size.height / 2)
            for index in 0..<60 {
                let angle = Double(index) / 60 * 2 * .pi - .pi / 2
                let length = radius * (index % 5 == 0 ? 0.072 : 0.044)
                let outer = radius - lineWidth
                var path = Path()
                path.move(to: CGPoint(x: cos(angle) * outer, y: sin(angle) * outer))
                path.addLine(to: CGPoint(x: cos(angle) * (outer - length), y: sin(angle) * (outer - length)))
                context.stroke(path, with: .color(index < litCount ? tint : unlit),
                               style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            }
        }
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
                        role: .focus,
                        height: 10
                    )
                }

                if !isAdjustable || hasPendingCompletion || isPaused {
                    statusSubtitle
                        .font(.callout.weight(.medium))
                        .foregroundStyle(palette.textSecondary)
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
