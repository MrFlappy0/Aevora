import StoreKit
import SwiftUI

struct PlusScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.aevoraPalette) private var palette
    private var store: PlusStore { .shared }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: store.unlocked ? "checkmark.seal.fill" : "sparkles")
                        .font(.system(size: 32, weight: .medium))
                        .foregroundStyle(palette.identityAccent)
                        .frame(width: 72, height: 72)
                        .background(palette.selectionFill, in: Circle())
                        .accessibilityHidden(true)
                    Text(store.unlocked ? "Aevora Plus est actif." : "Achat unique, sans abonnement")
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                    AevoraCardSurface {
                        VStack(alignment: .leading, spacing: 16) {
                            Label("Budgets de temps par projet", systemImage: "folder")
                            Label("Remplir les créneaux libres", systemImage: "calendar.badge.plus")
                            Label("Statistiques du mois et de l’année", systemImage: "chart.bar")
                            Label("Bilan hebdomadaire", systemImage: "calendar.badge.checkmark")
                        }
                        .labelStyle(.titleAndIcon)
                    }
                    if !store.unlocked {
                        if store.loading {
                            ProgressView()
                        } else if let product = store.products.first {
                            Button {
                                Task { await store.purchase(product) }
                            } label: {
                                VStack(spacing: 2) {
                                    Text(product.displayName)
                                    Text(product.displayPrice).monospacedDigit()
                                }
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(AevoraPrimaryButtonStyle(fullWidth: true))
                            .disabled(store.processing)
                        } else {
                            Text("Achats indisponibles pour le moment.").foregroundStyle(palette.textSecondary)
                            Button("Réessayer") { Task { await store.start() } }
                        }
                    }
                    if store.processing { ProgressView() }
                    if let message = store.message { Text(message).font(.footnote) }
                    Button("Restaurer les achats") { Task { await store.restore() } }
                        .disabled(store.loading || store.processing)
                    Text("La synchro, l’export et tes données restent gratuits.")
                        .font(.footnote)
                        .foregroundStyle(palette.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding(24)
                .frame(maxWidth: 480)
                .frame(maxWidth: .infinity)
            }
            .background { FocusBackdrop().ignoresSafeArea() }
            .navigationTitle("Aevora Plus")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Terminé") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 540)
        #endif
        .task { await store.start() }
    }
}

private struct PlusGate: ViewModifier {
    @Environment(\.aevoraPalette) private var palette
    @State private var showsPlus = false

    func body(content: Content) -> some View {
        if PlusStore.shared.isLocked {
            VStack(spacing: AevoraSpacing.sm) {
                Text("Disponible avec Aevora Plus").foregroundStyle(palette.textSecondary)
                Button("Voir Aevora Plus") { showsPlus = true }
                    .buttonStyle(.borderedProminent)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(AevoraSpacing.md)
            .sheet(isPresented: $showsPlus) { PlusScreen() }
        } else {
            content
        }
    }
}

extension View {
    /// Replaces a Plus feature with an invitation; the data behind it is left untouched.
    func requiresPlus() -> some View { modifier(PlusGate()) }
}
