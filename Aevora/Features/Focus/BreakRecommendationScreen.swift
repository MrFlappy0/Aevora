import SwiftUI

struct BreakRecommendationScreen: View {
    @Environment(\.aevoraPalette) private var palette
    let onChoose: (Int) -> Void
    let onDismiss: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: AevoraSpacing.lg) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(palette.symbolColor(for: .recovery))
                    .frame(width: 72, height: 72)
                    .background(palette.badgeFill(for: .recovery), in: Circle())
                    .accessibilityHidden(true)

                VStack(spacing: AevoraSpacing.xs) {
                    Text("Le moment de souffler")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(palette.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text("Tu as cumulé 1 h 30 de concentration. Une pause peut t’aider à repartir.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(palette.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 340)
                }

                VStack(spacing: AevoraSpacing.sm) {
                    Button("Démarrer 10 minutes") {
                        onChoose(10)
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(role: .recovery, fullWidth: true))

                    Button("Démarrer 15 minutes") {
                        onChoose(15)
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true))
                }
                .frame(maxWidth: 300)

                Text("Plus tard conserve ta progression et reporte la suggestion de 15 minutes, lorsque le minuteur est disponible.")
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 340)

                Button("Plus tard", action: onDismiss)
                    .buttonStyle(.plain)
                    .foregroundStyle(palette.textSecondary)
                    .frame(minHeight: AevoraPlatformMetrics.minControlHeight)
            }
            .padding(AevoraSpacing.xl)
            .frame(maxWidth: .infinity)
        }
        .background(palette.canvas.ignoresSafeArea())
        .frame(minWidth: 280)
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    BreakRecommendationScreen(onChoose: { _ in }, onDismiss: {})
        .frame(width: 400, height: 380)
        .aevoraThemed()
}
