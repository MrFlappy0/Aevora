import StoreKit
import SwiftUI

struct PlusScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.aevoraPalette) private var palette
    private var store: PlusStore { .shared }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label("Budgets de temps par projet", systemImage: "folder")
                    Label("Statistiques du mois et de l’année", systemImage: "chart.bar")
                    Label("Bilan hebdomadaire", systemImage: "checkmark")
                    Label("Remplir les créneaux libres", systemImage: "calendar.badge.plus")
                } footer: {
                    Text("La synchro, l’export et tes données restent gratuits.")
                }
                Section {
                    if store.purchased {
                        Label("Aevora Plus est actif.", systemImage: "checkmark.seal")
                    } else if store.products.isEmpty {
                        Text("Achats indisponibles pour le moment.").foregroundStyle(palette.textSecondary)
                    } else {
                        ForEach(store.products) { product in
                            Button {
                                Task { await store.purchase(product) }
                            } label: {
                                LabeledContent(product.displayName, value: product.displayPrice)
                            }
                        }
                    }
                    Button("Restaurer les achats") { Task { await store.restore() } }
                    if let message = store.message { Text(message).font(.footnote) }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Aevora Plus")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Terminé") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 420, minHeight: 420)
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
