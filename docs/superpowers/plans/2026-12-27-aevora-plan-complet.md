# Aevora 2 : plan complet

> Plan directeur. Chaque lot reçoit son plan détaillé (tâches, tests, commits) juste avant son exécution.

**But :** faire d'Aevora l'application qui aide à prévoir une journée réaliste, s'y tenir et comprendre son temps.
**Architecture :** nouvelle couche d'interface SwiftUI sur le moteur, la persistance et la synchro existants ; données nouvelles en schéma V4 additif.
**Spec :** `docs/superpowers/specs/2026-12-27-aevora-refonte-design.md`. **Maquette :** page « ★ Maquette complète ».

## Contraintes globales

- Swift 6, SwiftUI, cible 27.2, aucune dépendance externe.
- Un seul moteur de minuteur ; `pomodoro.activeTimer.v1` et snapshot format 4 conservés.
- Schémas V1 à V3 jamais modifiés ; une erreur de stockage n'efface rien.
- CloudKit privé et facultatif ; aucun cutover ni schéma Production sans autorisation.
- Calendrier, notifications et filtres facultatifs ; un refus ne bloque jamais le minuteur.
- Neutres Apple, accent `#0071E3`, couleurs système par projet (jamais d'orange en accent), clair et sombre, sept langues, VoiceOver et tailles AX.

## 1. Fonctionnalités

| Domaine | Gratuit | Plus |
| --- | --- | --- |
| Session | Tout : durées, pauses, cycles, +5 min, interruptions, note | Sons d'ambiance |
| Accès rapide | Barre des menus, ⌘K, ⌥⌘A, App Intents, Siri, Spotlight | |
| iCloud | Synchro Mac, iPhone, iPad, état, copie de secours | |
| Plan | Intentions, plan du jour, calendrier | Semaine, rituel du matin, remplissage des créneaux |
| Projets | Illimités, avec couleur | Budgets de temps, estimé contre réel |
| Statistiques | Jour, semaine, objectif, série | Mois, année, rythme, comparaisons, conseils, bilan hebdo |
| Filtres (iPhone, iPad) | Un filtre | Filtres illimités et programmés |
| Surfaces | Widgets, Live Activity | Widgets configurables, Apple Watch |
| Données | Historique, export, archive, corbeille | |

Règle de partage : **agir aujourd'hui est gratuit, prendre du recul est payant.**

**Correction importante :** la documentation Apple indique que la capacité Family Controls est disponible sur iOS et visionOS. Le blocage d'apps **sur Mac n'est donc pas promis** ; le Mac s'appuie sur le mode Concentration de macOS.

## 2. Données nouvelles (V4)

```swift
@Model final class ProjectBudget    { var projectID: UUID; var periodRaw: String; var minutes: Int }
@Model final class PlannedBlock     { var id: UUID; var taskID: UUID?; var projectID: UUID?; var title: String; var startsAt: Date; var minutes: Int }
@Model final class SessionReflection{ var sessionID: UUID; var interruptions: Int; var focusRating: Int?; var finished: Bool?; var resumeNote: String?; var originDevice: String }
```

`FocusTask` devient l'« intention ». Chaque entité entre dans l'archive locale et l'archive CloudKit dans le même lot, avec valeurs par défaut pour les anciens fichiers. Avant de créer `resumeNote`, vérifier si `SessionDetail` la porte déjà.

## 3. Lots

Ordre imposé : un lot ne commence qu'après la preuve du précédent. Les durées sont des ordres de grandeur pour une personne à temps partiel soutenu, non mesurées.

| Lot | Livrable | Preuve de fin | Durée |
| --- | --- | --- | --- |
| 0 | Arbre propre, décisions de la section 6, demande Family Controls envoyée à Apple | `git status` propre, réponse attendue suivie | 1 sem. |
| 1 | Synchro actuelle fiabilisée | 2 puis 3 appareils sur CloudKit Development, p95 mesuré | 2 à 4 sem. |
| 2 | Schéma V4, archive et fusion | Migration V3 → V4 testée, anciens exports relus | 2 sem. |
| 3 | Système de design : tokens, composants, cadran | Previews clair, sombre, AX5 | 1 sem. |
| 4 | Shell Mac, Today, session, fin, barre des menus, ⌘K | Session complète au clavier | 3 sem. |
| 5 | iPhone et iPad, Live Activity, widgets | XCUITest, appareils réels | 3 sem. |
| 6 | Plan, semaine, rituel, calendrier, budgets | Créneaux testés avec et sans calendrier, fuseaux | 3 sem. |
| 7 | Statistiques, projets, sessions, bilan | Chiffres égaux à l'ancien écran sur les mêmes données | 3 sem. |
| 8 | Aevora Plus (StoreKit 2) | Achat, restauration, remboursement, hors ligne | 2 sem. |
| 9 | Bascule, retrait de l'ancien code, traductions, icône | Recette `VALIDATION.md` | 2 sem. |
| 10 | Bêta TestFlight, fiche, site, lancement 2.0 | Sur autorisation | 4 sem. |
| 11 | 2.1 : filtres iPhone ; 2.2 : Apple Watch | Autorisation Apple obtenue | après 2.0 |

La 2.0 sort sans filtres ni Watch : ce sont les deux plus gros risques.

## 4. Points à tester en priorité

1. Changement d'heure ou de fuseau pendant une session ou un bloc planifié : le restant et le jour d'attribution restent justes.
2. Même session ou même budget modifié sur deux appareils hors ligne : les deux versions sont conservées ou fusionnées sans perte.
3. Compte iCloud changé ou espace plein : les données locales restent, l'écran le dit.
4. Calendrier refusé ou révoqué : le plan fonctionne sans réunions.
5. Achat expiré : rien n'est effacé ni masqué dans les données déjà créées ; seules les fonctions Plus se ferment.

## 5. Modèle économique

| Offre | Prix | Net estimé par vente |
| --- | --- | --- |
| Mensuel | 0,99 € | ≈ 0,70 € par mois |
| Annuel, essai de 14 jours (mis en avant) | 9,99 € | ≈ 7,08 € par an |
| À vie | 24,99 € | ≈ 17,70 € |

Net : TVA supposée à 20 %, commission Apple de 15 % (programme petites entreprises, inscription à faire). Les taux varient selon le pays.

**Coûts fixes :** programme développeur Apple 99 € par an, domaine environ 15 €. Aucun serveur : la synchro utilise le CloudKit privé de chaque utilisateur. Seuil de rentabilité : environ 17 abonnements annuels (hors temps de développement).

**Scénarios illustratifs, pas des prévisions.** Hypothèses : 5 % d'acheteurs (hypothèse haute, portée par le prix bas) ; 60 % annuel, 15 % mensuel sur 6 mois, 25 % à vie. Net moyen par acheteur la première année : environ 9,30 €.

| Utilisateurs actifs | Net an 1 à 5 % | Net an 1 à 2 % |
| --- | --- | --- |
| 2 000 | ≈ 930 € | ≈ 370 € |
| 10 000 | ≈ 4 700 € | ≈ 1 900 € |
| 50 000 | ≈ 23 000 € | ≈ 9 300 € |

À ce prix, le modèle couvre les frais dès quelques centaines d'utilisateurs, mais **ne fait un revenu significatif qu'avec du volume**. L'année 2 dépend du renouvellement des annuels et des nouveaux venus.

**Règles :** synchro, export et données toujours gratuits ; aucune publicité ; paywall à l'usage d'une fonction Plus, jamais au premier lancement ; rien n'est masqué après un arrêt ; partage familial activé ; utilisateurs actuels conservent leurs fonctions. **Acquisition :** fiche App Store en 7 langues, page `website/`, communautés Mac, demande d'avis après la 10ᵉ session.

## 6. Décisions à prendre avant le lot 0

1. Partage gratuit / Plus ci-dessus (prix fixés : 0,99 €, 9,99 €, 24,99 € à vie proposé).
2. Filtres et Watch après la 2.0.
3. Synchro fiabilisée avant la nouvelle interface.
4. Nom et logo : vérification de marque à faire.

## 7. Non couvert

Équipe, partage social, suivi automatique du temps, web, Android, IA. Aucun n'est nécessaire au but.
