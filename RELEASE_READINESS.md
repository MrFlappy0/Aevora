# Aevora — état de préparation à la release

**Décision : NO-GO pour une distribution applicative.** L’application et le site sont à jour, mais les validations physiques, CloudKit réel, accessibilité et la décision sur la migration V1 → V2 ne sont pas fermées. Ce document est un instantané au 11 décembre 2026; les sorties et chemins de preuve détaillés sont dans [VALIDATION.md](VALIDATION.md).

## État du dépôt et du site

Au début du tri, `main` et `origin/main` étaient à `4622054`; aucun code Swift n’a changé depuis le lot applicatif `40214f4`. Le dépôt web associé `MrFlappy0/Aevora-site:main` a reçu le dernier ajustement de navigation (`847566ba29a42de44fb62a37b0f7624d1ed4d541`) et les pages publiques ont été rechargées. Ce push du site est distinct d’une distribution de l’application.

## Éléments validés sur le dernier code applicatif

| Domaine | Résultat | Portée réelle |
| --- | --- | --- |
| Xcode My Mac | 459/460, 0 échec, 1 test iPad ignoré; 8 tests UI | Inclut le clic Start à 918 × 766 pt; ce n’est pas une archive Release. |
| Build iOS | Build générique non signé réussi | Pas de signature ni d’installation physique prouvée par ce build. |
| SwiftPM | 168/168 tests, 21 suites | Ne prouve pas l’accès au serveur CloudKit. |
| CloudSync / Shared Focus | 73/73 | État simulé; aucun APNs, quota ou `retryAfter` serveur réel. |
| iPhone physique | 1 parcours XCUITest Focus → History → corbeille/restauration | Données synthétiques isolées; Tasks/captures n’a pas produit de résultat. |
| Web | Pages Accueil, Support, Privacy; interactions Focus/History/FAQ et navigation vérifiées sur le domaine public | Inspection finale post-navigation à 721 × 854 pt; matrice responsive et lecteur d’écran restent ouverts. |

Ces tests sont ceux du code `40214f4`; la documentation et le site ont changé après ce run. Ils n’ont pas été rejoués pendant le tri.

## Conditions bloquantes

| Priorité | Élément | État |
| --- | --- | --- |
| P0 | Contrat de migration V1 → V2 : code/test et `ICLOUD_PRODUCTION.md` divergent | Décision produit/technique requise avant distribution. |
| P1 | CloudKit Development Mac + iPhone : conflit 60/38, hors ligne/reprise, relance, changement de compte, commandes en retard/doublées | Non testé de bout en bout; l’essai propriétaire est rapporté, sans scénario détaillé. |
| P1 | Interactions physiques Focus, Tasks et History; clavier Mac, inspecteurs, redimensionnement | Partiellement validées. |
| P1 | VoiceOver, Dynamic Type, clair/sombre sur appareils et haptique physique | Validation manuelle manquante. |
| P1 | Site responsive, clavier et accessibilité après le dernier ajustement de navigation | Revalidation multi-largeur à exécuter avant un autre jalon. |
| P2 | Archive Release signée, profilage mémoire/énergie et fuites | Non exécutés sur build candidate exacte. |
| P2 | Texte App Store, identité éditeur, support, confidentialité, prix/disponibilité et droits | Revue finale propriétaire requise. |

## Règles de sortie

- Après toute modification de source, relancer les vérifications affectées; avant distribution, valider le SHA exact sur les destinations prises en charge.
- Séparer les résultats simulés, les interactions physiques, le vrai transport CloudKit/APNs et les opérations App Store.
- Ne pas réinitialiser de données, ni déployer CloudKit Production pour établir une preuve.
- Le site peut être modifié dans son dépôt associé après autorisation appropriée; ne pas assimiler son déploiement à une release App Store.

Aucun changement de version, tag, lancement Xcode Cloud manuel, archive signée, TestFlight ou upload App Store Connect n’a été effectué pendant le tri. Le site avait déjà été poussé au dépôt associé dans le travail autorisé précédent.
