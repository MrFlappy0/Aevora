import SwiftUI

struct DurationDial: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var timeFontSize = 56.0
    @Binding var minutes: Int
    let displayedSeconds: Int
    let isAdjustable: Bool
    let isBreak: Bool
    @State private var lastGestureAngle: Double?
    @State private var accumulatedGestureAngle = 0.0
    @State private var gestureStartMinutes = 25

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
            let radius = size * 0.46
            ZStack {
                Circle()
                    .stroke(.primary.opacity(0.06), lineWidth: 6)
                    .padding(14)
                Circle()
                    .trim(from: 0, to: isAdjustable ? Double(minutes) / 180 : 1)
                    .stroke(Color.accentColor.opacity(isAdjustable ? 0.85 : 0.3), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(14)
                if isAdjustable {
                    let angle = Double(minutes) / 180 * 2 * .pi - .pi / 2
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 12, height: 12)
                        .offset(x: cos(angle) * (size / 2 - 14), y: sin(angle) * (size / 2 - 14))
                        .accessibilityHidden(true)
                }
                ForEach(0..<60, id: \.self) { tick in
                    Capsule()
                        .fill(.primary.opacity(tick.isMultiple(of: 5) ? 0.22 : 0.08))
                        .frame(width: 1, height: tick.isMultiple(of: 5) ? 8 : 3)
                        .offset(y: -radius + 24)
                        .rotationEffect(.degrees(Double(tick) * 6))
                }
                VStack(spacing: 10) {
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
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onChanged { value in
                        guard isAdjustable else { return }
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
                        lastGestureAngle = nil
                        accumulatedGestureAngle = 0
                    },
                including: isAdjustable ? .all : .none
            )
            .onChange(of: isAdjustable) { _, _ in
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
