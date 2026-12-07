import SwiftUI

/// The canonical shared controller owns all cross-device state and commands.
struct SharedSessionStatusView: View {
    var reservedHeight: CGFloat? = nil

    var body: some View {
        Group {
            if let reservedHeight {
                ScrollView(.vertical) { statusContent }
                    .scrollIndicators(.hidden)
                    .frame(height: reservedHeight, alignment: .top)
            } else {
                statusContent
            }
        }
    }

    @ViewBuilder
    private var statusContent: some View {
        if let shared = CalendarCoordinator.shared.sharedFocus, shared.enabled,
           shared.busy || shared.pending || shared.message != nil {
            SharedFocusStatusView(controller: shared)
        } else if reservedHeight != nil {
            Color.clear.accessibilityHidden(true)
        }
    }
}

struct SharedFocusStatusView: View {
    let controller: SharedFocusController
    var body: some View {
        VStack(alignment: .leading, spacing: controller.busy && !controller.pending && controller.message == nil ? 0 : 8) {
            Label(controller.status, systemImage: controller.pending ? "clock.arrow.circlepath" : "icloud")
                .font(controller.busy && !controller.pending && controller.message == nil ? .caption : .footnote)
                .foregroundStyle(controller.busy && !controller.pending && controller.message == nil ? .secondary : .primary)
                .fixedSize(horizontal: false, vertical: true)
            if !controller.busy, let checkedAt = controller.checkedAt {
                LabeledContent("Dernière lecture iCloud", value: checkedAt.formatted(date: .omitted, time: .standard))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if controller.message != nil || controller.pending {
                HStack {
                    Button("Réessayer") { Task { await controller.synchronize() } }
                    if controller.canResolveConflict {
                        Button("Actualiser après conflit") { Task { await controller.resolveConflict() } }
                    }
                }
                .disabled(controller.busy)
                .font(.footnote)
            }
        }
        .padding(.vertical, controller.busy && !controller.pending && controller.message == nil ? 2 : 8)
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
