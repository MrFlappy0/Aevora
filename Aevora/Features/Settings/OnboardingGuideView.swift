import SwiftUI

/// Replayable chapters. All demonstrations use local view state, never the runtime or services.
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
                VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                    DurationDial(minutes: .constant(25), displayedSeconds: 1500, isAdjustable: false, isBreak: false)
                        .frame(height: dynamicTypeSize.isAccessibilitySize ? 140 : 230)
                        .frame(maxWidth: 250).frame(maxWidth: .infinity)
                    VStack(spacing: 10) {
                        Text("Maîtrisez votre temps.").font(.largeTitle.weight(.bold)).accessibilityAddTraits(.isHeader)
                        Text("Les essentiels, à votre rythme.").foregroundStyle(.secondary)
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 0) {
                        ForEach(GuideChapter.allCases) { chapter in
                            NavigationLink {
                                GuideChapterScreen(chapter: chapter)
                            } label: {
                                HStack(alignment: .center, spacing: 16) {
                                    Image(systemName: chapter.symbol)
                                        .font(.title3).foregroundStyle(palette.identityAccent).frame(width: 30)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(chapter.title).font(.headline).foregroundStyle(palette.textPrimary)
                                        Text(chapter.subtitle).font(.subheadline).foregroundStyle(palette.textSecondary)
                                    }
                                    Spacer(minLength: 4)
                                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 16)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if chapter != GuideChapter.allCases.last { Divider() }
                        }
                    }
                    .padding(.horizontal, 16)
                    .background(palette.surfaceSecondary, in: RoundedRectangle(cornerRadius: AevoraRadius.card, style: .continuous))
                    if !isDismissedOnHome {
                        Button("Masquer l’invitation sur Focus") { onDismissFromHome() }
                            .font(.footnote)
                    }
                    if let onOpenSettings {
                        Button("Ouvrir les réglages", systemImage: "gearshape") {
                            dismiss(); onOpenSettings()
                        }
                    }
                }
                .padding(24).frame(maxWidth: 620).frame(maxWidth: .infinity)
            }
            .background(palette.surfacePrimary)
            .navigationTitle("Découvrir Aevora")
        }
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Terminé") { dismiss() } } }
        #if os(macOS)
        .frame(minWidth: 480, idealWidth: 620, minHeight: 540)
        #endif
    }
}

private enum GuideChapter: String, CaseIterable, Identifiable {
    case preparation, rhythm, organization, history, continuity, privacy
    var id: Self { self }
    var title: LocalizedStringKey {
        switch self {
        case .preparation: "Votre première concentration"
        case .rhythm: "Trouver votre rythme"
        case .organization: "Organiser vos activités"
        case .history: "Comprendre votre activité"
        case .continuity: "Vos appareils Apple"
        case .privacy: "Votre confidentialité"
        }
    }
    var subtitle: LocalizedStringKey {
        switch self {
        case .preparation: "Préparer, démarrer et ajuster"
        case .rhythm: "Pauses, cycles et profils"
        case .organization: "Catégories, activités et projets"
        case .history: "Bilan, semaine et calendrier annuel"
        case .continuity: "Une session commune, des choix indépendants"
        case .privacy: "Données, autorisations et limites"
        }
    }
    var symbol: String {
        switch self {
        case .preparation: "timer"
        case .rhythm: "sparkles"
        case .organization: "folder"
        case .history: "chart.bar"
        case .continuity: "laptopcomputer.and.iphone"
        case .privacy: "checkmark.shield"
        }
    }
}

private struct GuideChapterScreen: View {
    let chapter: GuideChapter
    @Environment(\.aevoraPalette) private var palette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var demoMinutes = 30
    @State private var demoPaused = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AevoraSpacing.lg) {
                Label(chapter.subtitle, systemImage: chapter.symbol).font(.subheadline).foregroundStyle(.secondary)
                Text(chapter.title).font(.largeTitle.weight(.semibold))
                if chapter == .preparation || chapter == .rhythm {
                    DurationDial(minutes: $demoMinutes, displayedSeconds: demoMinutes * 60, isAdjustable: chapter == .preparation,
                                 isBreak: false, isPaused: demoPaused)
                        .frame(height: dynamicTypeSize.isAccessibilitySize ? 150 : 280)
                        .frame(maxWidth: 300).frame(maxWidth: .infinity)
                    HStack {
                        Button("−5 min") { demoMinutes = max(1, demoMinutes - 5) }.disabled(demoMinutes <= 5)
                        Spacer()
                        Button(demoPaused ? "Reprendre" : "Suspendre", systemImage: demoPaused ? "play.fill" : "pause.fill") { demoPaused.toggle() }
                        Spacer()
                        Button("+5 min") { demoMinutes = min(180, demoMinutes + 5) }.disabled(demoMinutes > 175)
                    }
                    .buttonStyle(.bordered)
                    Text("Démonstration · aucune session réelle").font(.caption).foregroundStyle(.secondary)
                } else {
                    Image(systemName: chapter.symbol).font(.system(size: 72, weight: .light))
                        .foregroundStyle(palette.identityAccent)
                        .frame(maxWidth: .infinity).padding(.vertical, 32).accessibilityHidden(true)
                }
                chapterContent
            }
            .padding(24).frame(maxWidth: 620).frame(maxWidth: .infinity)
        }
        .background(palette.surfacePrimary)
        .navigationTitle(chapter.title)
    }

    @ViewBuilder private var chapterContent: some View {
        switch chapter {
        case .preparation:
            Text("Réglez une durée de 1 à 180 minutes. Un titre, une activité ou une tâche restent facultatifs. Choisir une tâche prépare la session ; seul Démarrer lance le minuteur.")
            DisclosureGroup("Suspendre, conserver ou abandonner") {
                Text("Suspendre fige le temps restant. −5 et +5 ajustent l’échéance sans modifier le temps déjà concentré. Terminer et conserver enregistre les segments actifs, arrondis à la minute supérieure. Abandonner n’enregistre aucune concentration.")
                    .padding(.top, 8)
            }
        case .rhythm:
            Text("20/5, 25/5, 60/10 ou 90/20 : des points de départ, pas des règles. Les profils s’appliquent explicitement avant le départ.")
            DisclosureGroup("Cycles et enchaînements") {
                Text("Les cycles et démarrages automatiques sont facultatifs. Leur configuration est capturée au départ. Une concentration conservée compte dans le cycle ; un abandon le remet à zéro. Les pauses ne comptent jamais comme concentration.")
                    .padding(.top, 8)
            }
        case .organization:
            Text("Une catégorie donne du contexte. Une activité récurrente facilite la préparation. Les tâches et projets restent facultatifs, avec ou sans estimation.")
            DisclosureGroup("Notes et corrections") {
                Text("Ajoutez une note avant, pendant ou après la session. Le détail de l’historique permet de corriger les informations tout en conservant l’identité et les valeurs originales. Ces corrections ne réécrivent pas les événements Calendrier.")
                    .padding(.top, 8)
            }
        case .history:
            Text("Le Bilan résume le temps réellement enregistré. La synthèse hebdomadaire compare des périodes équivalentes. Le calendrier annuel permet de retrouver une journée ; Sessions garde les détails et les notes.")
            DisclosureGroup("Statistiques et exports") {
                Text("La corbeille est exclue des totaux et exports. Toute la durée appartient au jour local du départ, même après minuit. Le CSV est un relevé de consultation ; l’archive JSON permet la restauration avec aperçu et gestion des conflits.")
                    .padding(.top, 8)
            }
        case .continuity:
            Text("L’archive iCloud synchronise l’historique, l’organisation et les préférences portables. Le mode session commune est un choix distinct à activer sur chaque appareil.")
            DisclosureGroup("Piloter une session commune") {
                Text("Démarrer, suspendre, reprendre, ajuster et terminer passent par une confirmation iCloud. Une commande hors ligne reste en attente. Un conflit demande une actualisation ; aucune commande n’est silencieusement appliquée à une autre session.")
                    .padding(.top, 8)
            }
            DisclosureGroup("Calendrier et notifications") {
                Text("Les permissions et calendriers restent propres à chaque appareil. Depuis une session passée, un ajout explicite et un contrôle de présence sont disponibles. Une écriture confirmée ne garantit pas la présence actuelle de l’événement.")
                    .padding(.top, 8)
            }
        case .privacy:
            Text("Les titres sont masqués par défaut sur les widgets, l’écran verrouillé et Dynamic Island. Les notes ne sont jamais publiées sur ces surfaces ; leur ajout aux événements Calendrier est facultatif dans Réglages, et les personnes ayant accès à un calendrier partagé peuvent les voir.")
            DisclosureGroup("Ce qui quitte cet appareil") {
                Text("Avec votre accord, l’archive et la session commune utilisent votre compte iCloud privé. Le mode commun inclut le titre et les notes de la session ; l’ancienne consultation distante reste distincte. Les permissions, refus et identifiants locaux ne sont pas recopiés.")
                    .padding(.top, 8)
            }
            DisclosureGroup("Après un arrêt forcé") {
                Text("Le système ne garantit aucune exécution après un arrêt forcé. Ouvrez Aevora pour réconcilier l’échéance. Une notification ou une Live Activity ne prouve pas l’enregistrement de la session.")
                    .padding(.top, 8)
            }
        }
    }
}
