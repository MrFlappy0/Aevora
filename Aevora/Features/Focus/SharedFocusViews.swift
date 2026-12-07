import SwiftUI

/// The canonical shared controller owns all cross-device state and commands.
struct SharedSessionStatusView: View {
    var body: some View {
        if let shared = CalendarCoordinator.shared.sharedFocus, shared.enabled {
            if shared.blockingMessage != nil {
                SharedFocusStatusView(controller: shared)
            } else {
                HStack(spacing: AevoraSpacing.xxs) {
                    Image(systemName: "icloud")
                        .accessibilityHidden(true)
                    Text("Continuité iCloud")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct SharedFocusStatusView: View {
    let controller: SharedFocusController
    @Environment(\.aevoraPalette) private var palette

    var body: some View {
        if let message = controller.blockingMessage {
            HStack(alignment: .top, spacing: AevoraSpacing.xs) {
                Image(systemName: controller.canResolveConflict ? "arrow.triangle.2.circlepath" : "exclamationmark.triangle")
                    .foregroundStyle(palette.statusText(for: .attention))
                    .accessibilityHidden(true)
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if controller.canResolveConflict {
                    Button("Actualiser après conflit") { Task { await controller.resolveConflict() } }
                        .font(.footnote.weight(.medium))
                } else if controller.pending {
                    Button("Réessayer") { Task { await controller.synchronize() } }
                        .font(.footnote.weight(.medium))
                        .disabled(controller.busy)
                }
            }
            .padding(.vertical, AevoraSpacing.xxs)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ActiveSessionSharingSection: View {
    var body: some View {
        Section("Continuité iCloud") {
            if let shared = CalendarCoordinator.shared.sharedFocus {
                Text("La session suit automatiquement la synchronisation iCloud sur vos appareils. Les commandes sont confirmées par iCloud.")
                    .font(.footnote).foregroundStyle(.secondary)
                if shared.enabled { SharedFocusStatusView(controller: shared) }
            } else {
                Text("iCloud indisponible")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
