import SwiftUI

struct DurationDial: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var timeFontSize = 56.0
    @Binding var minutes: Int
    let displayedSeconds: Int
    let isAdjustable: Bool
    let isBreak: Bool
    var isIntervalStarted: Bool = false
    var isPaused: Bool = false
    var hasPendingCompletion: Bool = false
    var activeProgress: Double = 1
    @State private var lastGestureAngle: Double?
    @State private var accumulatedGestureAngle = 0.0
    @State private var gestureStartMinutes = 25
    @State private var isDragging = false

    private var ringTint: Color {
        if hasPendingCompletion || isPaused { return .orange }
        if isBreak { return .green }
        return .accentColor
    }

    private var showsLiveProgress: Bool {
        isIntervalStarted && !isDragging
    }

    private var arcFraction: Double {
        if showsLiveProgress {
            return min(max(activeProgress, 0), 1)
        }
        return Double(minutes) / 180
    }

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = size * 0.46
            let ringInset: CGFloat = 14
            let trackRadius = max(0, size / 2 - ringInset)
            let ringAnimation: Animation? = reduceMotion || isDragging ? nil : .snappy(duration: 0.24)
            let progressAnimation: Animation? = reduceMotion || isDragging ? nil : .easeInOut(duration: 0.35)
            ZStack {
                Circle()
                    .stroke(ringTint.opacity(0.11), lineWidth: 8)
                    .padding(ringInset)
                Circle()
                    .trim(from: 0, to: arcFraction)
                    .stroke(
                        ringTint.opacity(isPaused ? 0.65 : 0.92),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .padding(ringInset)
                    .animation(showsLiveProgress ? progressAnimation : ringAnimation, value: arcFraction)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: ringTint)
                if isAdjustable && (!isIntervalStarted || isDragging) {
                    let angle = arcFraction * 2 * .pi - .pi / 2
                    let xOffset = cos(angle) * trackRadius
                    let yOffset = sin(angle) * trackRadius
                    ZStack {
                        Circle()
                            .fill(ringTint.opacity(isDragging ? 0.22 : 0))
                            .frame(width: isDragging ? 30 : 14, height: isDragging ? 30 : 14)
                        Circle()
                            .fill(ringTint)
                            .overlay {
                                Circle().strokeBorder(.background, lineWidth: 2)
                            }
                            .frame(width: isDragging ? 16 : 13, height: isDragging ? 16 : 13)
                    }
                    .offset(x: xOffset, y: yOffset)
                    .animation(ringAnimation, value: arcFraction)
                    .animation(reduceMotion ? nil : .snappy(duration: 0.18), value: isDragging)
                    .accessibilityHidden(true)
                } else if showsLiveProgress && arcFraction > 0.015 {
                    let angle = arcFraction * 2 * .pi - .pi / 2
                    Circle()
                        .fill(ringTint)
                        .overlay {
                            Circle().strokeBorder(.background, lineWidth: 1.5)
                        }
                        .frame(width: 10, height: 10)
                        .offset(x: cos(angle) * trackRadius, y: sin(angle) * trackRadius)
                        .animation(progressAnimation, value: arcFraction)
                        .accessibilityHidden(true)
                }
                ForEach(0..<60, id: \.self) { tick in
                    let isMajor = tick.isMultiple(of: 5)
                    Capsule()
                        .fill(isMajor ? ringTint.opacity(0.28) : .primary.opacity(0.08))
                        .frame(width: isMajor ? 1.5 : 1, height: isMajor ? 8 : 3.5)
                        .offset(y: -radius + 25)
                        .rotationEffect(.degrees(Double(tick) * 6))
                }
                VStack(spacing: 8) {
                    Text(timeString)
                        .font(.system(size: min(timeFontSize, size * 0.23), weight: .light).monospacedDigit())
                        .contentTransition(reduceMotion ? .identity : .numericText())
                        .lineLimit(1).minimumScaleFactor(0.5)
                    Text(isAdjustable ? "Tourne pour ajuster" : "Temps restant")
                        .font(.caption).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: size * 0.7)

            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Circle())
            #if os(iOS)
            .sensoryFeedback(.selection, trigger: minutes) { oldValue, newValue in
                isDragging && oldValue != newValue
            }
            #endif
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onChanged { value in
                        guard isAdjustable else { return }
                        isDragging = true
                        let dx = value.location.x - center.x
                        let dy = center.y - value.location.y
                        let angle = atan2(dx, dy) * 180 / .pi

                        if let previousAngle = lastGestureAngle {
                            var delta = angle - previousAngle
                            if delta < -180 { delta += 360 }
                            if delta > 180 { delta -= 360 }
                            accumulatedGestureAngle += delta
                            let change = Int((accumulatedGestureAngle / 2).rounded())
                            minutes = min(max(gestureStartMinutes + change, 1), 180)
                        } else {
                            gestureStartMinutes = minutes
                            accumulatedGestureAngle = 0
                        }
                        lastGestureAngle = angle
                    }
                    .onEnded { _ in
                        isDragging = false
                        lastGestureAngle = nil
                        accumulatedGestureAngle = 0
                    },
                including: isAdjustable ? .all : .none
            )
            .onChange(of: isAdjustable) { _, _ in
                isDragging = false
                lastGestureAngle = nil
                accumulatedGestureAngle = 0
            }
            .accessibilityElement()
            .accessibilityLabel(isAdjustable ? "Durée de concentration" : (isBreak ? "Temps restant de pause" : "Temps de concentration restant"))
            .accessibilityValue(accessibilityTime)
            .modifier(DialAdjustment(isAdjustable: isAdjustable, minutes: $minutes))
        }
    }

    private var accessibilityTime: LocalizedStringKey {
        let totalMinutes = displayedSeconds / 60
        let seconds = displayedSeconds % 60
        return seconds == 0 ? "\(totalMinutes) minutes" : "\(totalMinutes) minutes et \(seconds) secondes"
    }

    private var timeString: String {
        let hours = displayedSeconds / 3_600
        let minutes = (displayedSeconds % 3_600) / 60
        let seconds = displayedSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)

    }
}


private struct DialAdjustment: ViewModifier {
    let isAdjustable: Bool
    @Binding var minutes: Int

    @ViewBuilder
    func body(content: Content) -> some View {
        if isAdjustable {
            content
                .focusable()
                .onKeyPress(.upArrow) {
                    minutes = min(minutes + 1, 180)
                    return .handled
                }
                .onKeyPress(.downArrow) {
                    minutes = max(minutes - 1, 1)
                    return .handled
                }
                .accessibilityHint("Utilise les flèches haut et bas ou les actions d’ajustement pour modifier la durée.")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: minutes = min(minutes + 1, 180)
                    case .decrement: minutes = max(minutes - 1, 1)
                    @unknown default: break
                    }
                }
        } else {
            content
        }
    }
}
