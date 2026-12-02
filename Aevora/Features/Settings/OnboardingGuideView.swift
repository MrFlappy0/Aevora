import SwiftUI

/// Optional, non-blocking, replayable onboarding and privacy/limits guide for Aevora.
struct OnboardingGuideView: View {
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let isDismissedOnHome: Bool
    let onDismissFromHome: () -> Void
    var onOpenSettings: (() -> Void)? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AevoraSpacing.md) {
                    heroCard
                    workflowCard
                    privacyAndLimitsCard
                    dataAndCloudCard
                    optionalPermissionsCard
                }
                .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
                .padding(.vertical, AevoraSpacing.md)
                .frame(maxWidth: 640, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(palette.canvas.ignoresSafeArea())
            .navigationTitle("Bien démarrer")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Terminé") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomActionBar
            }
        }
        #if os(macOS)
        .frame(minWidth: 460, idealWidth: 540, minHeight: 520, idealHeight: 620)
        #endif
    }

    private var heroCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                AevoraStatusPill(
                    title: "Accueil facultatif",
                    systemImage: "sparkles",
                    role: .focus
                )
                Text("Démarre sans attendre")
                    .font(.headline)
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Aevora fonctionne immédiatement hors ligne, sans compte ni autorisation préalable. Tu peux ignorer ce guide ou le rouvrir à tout moment depuis l’écran Concentration ou Réglages.")
                    .font(.subheadline)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var workflowCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                guideRow(
                    symbol: "dial.medium",
                    role: .focus,
                    title: "1. Préparer en un geste",
                    detail: "Ajuste le cadran de 1 à 180 minutes (échelle précise jusqu’à 60 min), saisis un titre libre si besoin ou choisis une tâche ou un profil, puis touche Démarrer."
                )
                Divider().overlay(palette.borderSubtle)
                guideRow(
                    symbol: "pause.circle",
                    role: .attention,
                    title: "2. Rester maître du temps",
                    detail: "Suspendre fige l’intervalle ; +5 min prolonge l’échéance jusqu’à 180 minutes sans compter le temps en pause. Conserver enregistre le temps réel ; Abandonner remet à zéro."
                )
                Divider().overlay(palette.borderSubtle)
                guideRow(
                    symbol: "leaf",
                    role: .recovery,
                    title: "3. Récupérer à ton rythme",
                    detail: "Après la session, commence ta pause ou prépare directement l’intervalle suivant. Les options avancées (cycles, objectifs, calendrier) restent regroupées dans Réglages."
                )
            }
        }
    }

    private var privacyAndLimitsCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                Text("Confidentialité et comportement système")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                guideRow(
                    symbol: "lock.shield",
                    role: .neutral,
                    title: "Titres masqués par défaut",
                    detail: "Par souci de discrétion, les titres de tâches restent masqués sur l’écran verrouillé, Dynamic Island, les widgets et la projection iCloud. Active leur affichage uniquement si tu le souhaites dans Réglages → Widgets et Raccourcis."
                )
                Divider().overlay(palette.borderSubtle)
                guideRow(
                    symbol: "exclamationmark.triangle",
                    role: .attention,
                    title: "Limites en cas d’arrêt forcé",
                    detail: "Si tu forces la fermeture d’Aevora, le système suspend les mises à jour en direct (Dynamic Island, widgets), les alertes locales et l’enregistrement automatique jusqu’à la réouverture, où l’échéance écoulée est réconciliée."
                )
            }
        }
    }

    private var dataAndCloudCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md) {
            VStack(alignment: .leading, spacing: AevoraSpacing.sm) {
                Text("Données, sauvegardes et iCloud")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                guideRow(
                    symbol: "tablecells",
                    role: .neutral,
                    title: "Export CSV vs sauvegarde JSON",
                    detail: "L’export CSV dans Historique produit un relevé de consultation selon tes filtres, sans corbeille ni préférences et sans réimport. La sauvegarde JSON enregistre l’archive complète (corbeille, tâches, projets et réglages choisis) avec aperçu, gestion des conflits et annulation."
                )
                Divider().overlay(palette.borderSubtle)
                guideRow(
                    symbol: "icloud",
                    role: .focus,
                    title: "Archive iCloud vs projection distante",
                    detail: "La synchronisation iCloud réplique tes données au repos (mise en pause pendant un intervalle actif). La projection de session active entre appareils est en lecture seule : elle estime le décompte sans titre de tâche, sans transfert de contrôle et dépend du réseau et du système."
                )
            }
        }
    }

    private var optionalPermissionsCard: some View {
        AevoraCardSurface(cornerRadius: AevoraRadius.card, padding: AevoraSpacing.md, secondary: true) {
            VStack(alignment: .leading, spacing: AevoraSpacing.xs) {
                Label("Autorisations toujours facultatives", systemImage: "checkmark.shield")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                Text("Notifications, Calendrier, Widgets / Activités en direct, Spotlight et iCloud ne sont jamais demandés au lancement. Active uniquement ce qui t’est utile dans Réglages.")
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let onOpenSettings {
                    Button("Ouvrir les réglages") {
                        dismiss()
                        onOpenSettings()
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: false, minHeight: AevoraPlatformMetrics.minControlHeight))
                    .padding(.top, AevoraSpacing.xxs)
                }
            }
        }
    }

    private var bottomActionBar: some View {
        Group {
            if !isDismissedOnHome {
                HStack(spacing: AevoraSpacing.sm) {
                    Button("Commencer") {
                        onDismissFromHome()
                        dismiss()
                    }
                    .buttonStyle(AevoraPrimaryButtonStyle(role: .focus, fullWidth: true, minHeight: AevoraPlatformMetrics.prominentControlHeight))
                }
            } else {
                HStack(spacing: AevoraSpacing.sm) {
                    Button("Terminé") {
                        dismiss()
                    }
                    .buttonStyle(AevoraSecondaryButtonStyle(fullWidth: true, minHeight: AevoraPlatformMetrics.minControlHeight))
                }
            }
        }
        .padding(.horizontal, AevoraPlatformMetrics.contentHorizontalMargin)
        .padding(.vertical, AevoraSpacing.sm)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
        .background {
            if palette.reduceTransparency || palette.increasedContrast {
                palette.surfacePrimary
            } else {
                Rectangle().fill(.bar)
            }
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(palette.borderSubtle)
                .frame(height: 0.75)
                .allowsHitTesting(false)
        }
    }

    private func guideRow(
        symbol: String,
        role: AevoraSemanticRole,
        title: LocalizedStringKey,
        detail: LocalizedStringKey
    ) -> some View {
        HStack(alignment: .top, spacing: AevoraSpacing.sm) {
            if !dynamicTypeSize.isAccessibilitySize {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.symbolColor(for: role))
                    .frame(width: 28, height: 28)
                    .background(palette.badgeFill(for: role), in: Circle())
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
