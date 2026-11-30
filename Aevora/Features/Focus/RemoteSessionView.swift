import SwiftUI

/// A display-only surface. It owns no timer and offers no timer commands.
struct RemoteSessionView: View {
    @Environment(\.aevoraPalette) private var palette
    let enabled: Bool
    let sessions: [RemoteSessionReceipt]
    let failure: String?
    let localActive: Bool

    var body: some View {
        if enabled && (!sessions.isEmpty || failure != nil) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                Label("Session sur un autre appareil", systemImage: "icloud")
                    .font(.headline)
                    .foregroundStyle(palette.textPrimary)
                if localActive || sessions.count > 1 {
                    Text("Sessions indépendantes en cours. Chaque appareil conserve son minuteur et son historique.")
                        .font(.callout)
                        .foregroundStyle(palette.statusText(for: .attention))
                }
                if let failure {
                    Text(failure).font(.footnote).foregroundStyle(palette.textSecondary)
                }
                ForEach(sessions) { receipt in
                    TimelineView(.periodic(from: .now, by: 1)) { timeline in
                        projection(receipt, now: timeline.date)
                    }
                }
            }
            .padding(AevoraPlatformMetrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surfacePrimary, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous)
                    .strokeBorder(palette.borderSubtle, lineWidth: 1)
            }
        }
    }

    private func projection(_ receipt: RemoteSessionReceipt, now: Date) -> some View {
        let value = receipt.projection
        let seconds = receipt.remaining(at: now)
        return VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: value.device + " · " + String(value.ownerID.uuidString.prefix(6)))
                .font(.subheadline.weight(.semibold))
            Text(value.phase == .rest || value.phase == .restPaused ? "Pause" : "Concentration")
            if value.phase.paused { Text("Suspendu").font(.subheadline) }
            Text(verbatim: String(format: "%02d:%02d", seconds / 60, seconds % 60))
                .font(.largeTitle.monospacedDigit())
            Text("Estimation en lecture seule — aucune commande distante")
                .font(.footnote).foregroundStyle(palette.textSecondary)
            if receipt.uncertain(at: now) {
                Text("Information ancienne ou horloge décalée. Ouvre l’appareil propriétaire pour confirmer.")
                    .font(.footnote)
                    .foregroundStyle(palette.statusText(for: .attention))
            }
            LabeledContent("Publié par le propriétaire", value: value.issuedAt.formatted(date: .abbreviated, time: .standard))
            LabeledContent("Reçu sur cet appareil", value: receipt.receivedAt.formatted(date: .abbreviated, time: .standard))
        }
        .font(.caption)
        .accessibilityElement(children: .contain)
    }
}

struct ActiveSessionSharingSection: View {
    private var sync: ActiveSessionSync { .shared }
    var body: some View {
        Section("Session active entre appareils") {
            Toggle("Partager et consulter l’état actif", isOn: Binding(
                get: { sync.isEnabled }, set: { sync.setEnabled($0) }))
                .disabled(!sync.isAvailable)
            Text("Partage facultatif avec ton compte iCloud : identifiants, type d’appareil, concentration ou pause, suspension et échéance. Aucun titre de tâche. Active ce choix sur chaque appareil.")
                .font(.footnote).foregroundStyle(.secondary)
            Text("Vérification toutes les 30 secondes lorsque l’app s’exécute. Livraison et réveil non garantis ; après fermeture ou arrêt forcé, les informations peuvent rester anciennes. Aucun transfert de propriété.")
                .font(.footnote).foregroundStyle(.secondary)
            if let failure = sync.failure { Text(failure).font(.footnote).foregroundStyle(.secondary) }
            if let checked = sync.lastCheckedAt {
                LabeledContent("Dernière lecture iCloud", value: checked.formatted(date: .abbreviated, time: .standard))
            }
        }
    }
}

#Preview("Remote projection — simulation") {
    let now = Date.now
    let value = ActiveSessionProjection(version: 1, ownerID: UUID(), device: "Mac", sessionID: UUID(),
                                        revision: 1, phase: .focusPaused, issuedAt: now.addingTimeInterval(-180),
                                        deadline: nil, remaining: 1234)
    ScrollView {
        RemoteSessionView(enabled: true, sessions: [.init(projection: value, receivedAt: now)],
                          failure: nil, localActive: true)
            .padding()
    }
    .frame(maxWidth: 380)
}
