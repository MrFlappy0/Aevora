import SwiftUI

struct BreakRecommendationScreen: View {
    let onChoose: (Int) -> Void
    let onDismiss: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(.green)
                    .frame(width: 72, height: 72)
                    .background(Color.green.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)
                VStack(spacing: 8) {
                    Text("Le moment de souffler")
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Tu as cumulé 1 h 30 de concentration. Une pause peut t’aider à repartir.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: 340)
                }
                VStack(spacing: 12) {
                    Button {
                        onChoose(10)
                    } label: {
                        Text("Démarrer 10 minutes")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    Button {
                        onChoose(15)
                    } label: {
                        Text("Démarrer 15 minutes")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                .controlSize(.large)
                .buttonBorderShape(.capsule)
                .frame(maxWidth: 300)
                Text("Plus tard conserve ta progression et reporte la suggestion de 15 minutes, lorsque le minuteur est disponible.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 340)
                Button("Plus tard", action: onDismiss)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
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
