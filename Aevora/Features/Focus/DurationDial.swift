import SwiftUI

enum DurationDialMilestones {
    static let minutes = [15, 30, 45, 60, 90, 120, 150, 180]
}

/// Both layouts share the same preference, scale, editor, keyboard and timer.
struct DialStylePicker: View {
    @AppStorage("focus.circularDial.v1") private var circular = true
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            choice(true, "Cercle", "circle.dotted")
            choice(false, "Règle", "ruler")
        }
        .padding(3)
        .background(palette.surfaceSecondary, in: Capsule())
    }

    private func choice(_ value: Bool, _ title: LocalizedStringKey, _ symbol: String) -> some View {
        let active = circular == value
        return Button {
            withAnimation(AevoraMotion.selectionTransition(reduceMotion: reduceMotion)) { circular = value }
        } label: {
            Image(systemName: symbol)
                .font(.body.weight(.medium))
                .foregroundStyle(active ? palette.identityAccent : palette.textSecondary)
                .frame(width: 44, height: AevoraPlatformMetrics.minimumHitTarget)
                .background(active ? palette.surfacePrimary : Color.clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(active ? .isSelected : [])
        .help(Text(title))
    }
}

struct FocusBackdrop: View {
    @Environment(\.aevoraPalette) private var palette
    var immersed = false

    var body: some View {
        ZStack {
            immersed ? Color.black : palette.canvas
            if !palette.increasedContrast && !palette.reduceTransparency {
                LinearGradient(colors: [palette.identityAccent.opacity(immersed ? 0.08 : 0.045), .clear],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .allowsHitTesting(false)
    }
}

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
    @AppStorage("focus.circularDial.v1") private var circular = true
    @State private var lastAngle: Double?
    @State private var rotationFraction = 0.0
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
        return "Temps restant"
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
                minuteDial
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

    private var minuteDial: some View {
        GeometryReader { proxy in
            withLiveValues { seconds, progress in
                let fraction = hasPendingCompletion ? 0 : arcFraction(for: progress)
                Group {
                    if circular {
                        ring(side: min(proxy.size.width, proxy.size.height), seconds: seconds, fraction: fraction)
                    } else {
                        VStack(spacing: min(20, proxy.size.height * 0.08)) {
                            centerReadout(diameter: min(proxy.size.width, proxy.size.height * 1.65), secondsValue: seconds)
                            ruler(fraction: fraction)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(isAdjustable ? "Durée de concentration" : (isBreak ? "Temps restant de pause" : "Temps de concentration restant"))
                .accessibilityValue(accessibilityTime(for: seconds))
                .modifier(DialKeyboardAndA11yModifier(isAdjustable: isAdjustable, isFocused: $isDialFocused,
                                                      minutes: $minutes, onOpenEditor: openDurationEditor))
            }
        }
        .onChange(of: gestureIsActive) { if !gestureIsActive { resetGesture() } }
        .onChange(of: isAdjustable) { resetGesture() }
        .onChange(of: circular) { resetGesture() }
        #if os(iOS)
        .sensoryFeedback(.selection, trigger: minutes) { old, new in
            interactionHapticsEnabled && isDragging && old != new
        }
        #endif
    }

    private func resetGesture() {
        lastAngle = nil
        isDragging = false
    }

    private func ring(side: CGFloat, seconds: Int, fraction: Double) -> some View {
        let stroke = max(palette.increasedContrast ? 6 : 4, side * 0.016)
        let radius = side * 0.5 - 10
        let tint = ringTint
        let angle = fraction * 2 * Double.pi
        return ZStack {
            Circle().fill(palette.surfacePrimary.opacity(0.65))
                .padding(10)
            Circle()
                .stroke(palette.textSecondary.opacity(palette.increasedContrast ? 0.35 : 0.13), lineWidth: stroke)
                .padding(10)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(tint, style: StrokeStyle(lineWidth: stroke, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(10)
            Canvas { context, size in
                context.translateBy(x: size.width / 2, y: size.height / 2)
                for tick in 0..<12 {
                    let major = tick.isMultiple(of: 3)
                    let mark = CGRect(x: -0.75, y: -radius + 12, width: 1.5, height: major ? 8 : 4)
                    context.fill(Path(roundedRect: mark, cornerRadius: 1),
                                 with: .color(palette.textSecondary.opacity(major ? 0.58 : 0.32)))
                    context.rotate(by: .degrees(30))
                }
            }
            if fraction > 0 && isAdjustable {
                Circle()
                    .fill(tint)
                    .frame(width: 14, height: 14)
                    .overlay { Circle().stroke(palette.surfacePrimary, lineWidth: 2) }
                    .offset(x: sin(angle) * radius, y: -cos(angle) * radius)
            }
            centerReadout(diameter: side * 0.76, secondsValue: seconds)
                .frame(width: side * 0.69)
        }
        .frame(width: side, height: side)
        .contentShape(Circle())
        .simultaneousGesture(DragGesture(minimumDistance: 6)
            .updating($gestureIsActive) { _, active, _ in active = true }
            .onChanged { value in
                let center = side / 2
                let distance = hypot(value.startLocation.x - center, value.startLocation.y - center)
                guard isAdjustable, distance >= side * 0.35 else { return }
                let angle = atan2(value.location.y - center, value.location.x - center)
                if let lastAngle {
                    let delta = angle - lastAngle
                    rotationFraction = min(1, max(0.01, rotationFraction + atan2(sin(delta), cos(delta)) / (2 * .pi)))
                    let updated = AevoraDialScale.minutes(forFraction: rotationFraction)
                    if minutes != updated { minutes = updated }
                } else {
                    rotationFraction = AevoraDialScale.fraction(forMinutes: minutes)
                }
                lastAngle = angle
                isDragging = true
            }, including: isAdjustable ? .all : .none)
    }

    private func ruler(fraction: Double) -> some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width - 16)
            let tint = ringTint
            let muted = palette.textSecondary
            Canvas { context, _ in
                for index in 0...60 {
                    let position = Double(index) / 60
                    let height: CGFloat = index.isMultiple(of: 5) ? 18 : 8
                    let x = 8 + width * position
                    let lit = fraction > 0 && position <= fraction
                    let tick = CGRect(x: x - 0.8, y: 16 - height / 2, width: 1.6, height: height)
                    context.fill(Path(roundedRect: tick, cornerRadius: 1), with: .color(lit ? tint : muted.opacity(0.45)))
                }
                let marker = CGRect(x: 6 + width * fraction, y: 0, width: 4, height: 32)
                context.fill(Path(roundedRect: marker, cornerRadius: 2), with: .color(tint))
                if isAdjustable && !isIntervalStarted {
                    for mark in [0, 15, 30, 45, 60, 120, 180] where width >= 240 || mark.isMultiple(of: 30) {
                        let position = mark == 0 ? 0 : AevoraDialScale.fraction(forMinutes: mark)
                        let label = Text(verbatim: String(mark)).font(.caption2.monospacedDigit()).foregroundStyle(muted)
                        context.draw(label, at: CGPoint(x: 8 + width * position, y: 45))
                    }
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 6)
                .updating($gestureIsActive) { _, active, _ in active = true }
                .onChanged { value in
                    guard isAdjustable, isDragging || abs(value.translation.width) > abs(value.translation.height) else { return }
                    isDragging = true
                    let newValue = AevoraDialScale.minutes(forFraction: (value.location.x - 8) / width)
                    if newValue != minutes { minutes = newValue }
                }, including: isAdjustable ? .all : .none)
        }
        .frame(height: isAdjustable && !isIntervalStarted ? 56 : 36)
    }

    @ViewBuilder
    private func centerReadout(diameter: CGFloat, secondsValue: Int) -> some View {
        let timeFontSize = min(scaledTimeFont * prominence, diameter * 0.29)
        let content = VStack(spacing: max(4, diameter * 0.02)) {
            Text(formattedTime(for: secondsValue))
                .font(.system(size: timeFontSize, weight: palette.increasedContrast ? .medium : .light, design: .rounded))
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
