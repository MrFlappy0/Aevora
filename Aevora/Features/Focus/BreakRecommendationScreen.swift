import SwiftUI

struct BreakRecommendationScreen: View {
    let onChoose: (Int) -> Void
    let onDismiss: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Image(systemName: "leaf")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("Le moment de souffler")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text("Tu as cumulé 1 h 30 de concentration. Une pause peut t’aider à repartir.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: 360)
                VStack(spacing: 12) {
                    Button("Démarrer 10 minutes") { onChoose(10) }
                        .buttonStyle(.borderedProminent)
                    Button("Démarrer 15 minutes") { onChoose(15) }
                        .buttonStyle(.bordered)
                }
                .controlSize(.large)
                Text("Plus tard conserve ta progression et reporte la suggestion de 15 minutes, lorsque le minuteur est disponible.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Plus tard", action: onDismiss)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
            .padding(28)
            .frame(maxWidth: .infinity)
        }
        .frame(minWidth: 280)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    BreakRecommendationScreen(onChoose: { _ in }, onDismiss: {})
        .frame(width: 400, height: 380)
        .tint(.blue)
}
