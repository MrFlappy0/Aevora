import SwiftUI

struct ContentView: View {
    @State private var timer = PhoneTimer()

    var body: some View {
        VStack(spacing: 10) {
            if timer.state.isEmpty {
                Text("Ouvrez Aevora sur l’iPhone.")
                    .multilineTextAlignment(.center)
            } else {
                Text(timer.isBreak ? "Pause" : "Concentration")
                    .font(.headline)
                if !timer.title.isEmpty {
                    Text(verbatim: timer.title)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .privacySensitive()
                }
                countdown
                    .font(.system(size: 44, weight: .light))
                    .monospacedDigit()
                Button(timer.isRunning ? "Suspendre" : timer.isPaused ? "Reprendre" : "Démarrer") {
                    timer.toggle()
                }
                .buttonStyle(.borderedProminent)
            }
            if timer.unreachable {
                Text("iPhone hors de portée.").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding()
        .task { timer.activate() }
    }

    @ViewBuilder private var countdown: some View {
        if timer.isRunning, let deadline = timer.deadline, deadline > .now {
            Text(timerInterval: Date.now...deadline, countsDown: true)
        } else {
            Text(Duration.seconds(timer.isRunning ? 0 : timer.remaining).formatted(.time(pattern: .minuteSecond)))
        }
    }
}
