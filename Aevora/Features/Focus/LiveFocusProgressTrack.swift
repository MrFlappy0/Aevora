import SwiftUI
import SwiftData

struct LiveFocusProgressTrack: View {
    let liveTimer: TimerSessionModel?
    let isRunning: Bool
    let breakMinutes: Int
    let fallbackProgress: Double
    let role: AevoraSemanticRole
    var height: CGFloat = 6
    @State private var isVisible = true

    var body: some View {
        Group {
            if let liveTimer, isRunning, isVisible {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    AevoraProgressTrack(
                        progress: liveTimer.intervalProgress(breakMinutes: breakMinutes, now: context.date),
                        role: role,
                        height: height
                    )
                }
            } else {
                AevoraProgressTrack(
                    progress: fallbackProgress,
                    role: role,
                    height: height
                )
            }
        }
        .onAppear { isVisible = true }
        .onDisappear { isVisible = false }
    }
}
