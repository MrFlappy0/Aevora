# Aevora : refonte, plan de création et rentabilité

Statut : **proposition, non approuvée**. Aucun code modifié.
Maquette : https://claude.ai/artifact/PeAy5PK1Kx8hvHWau1Lc7B, page « Apple (dernier) ».

## 1. Intention

Aider à mieux employer son temps : prévoir une journée réaliste, lancer une session en quelques secondes, comprendre où le temps est passé, ajuster la semaine suivante. Ce n'est pas un gestionnaire de tâches généraliste.

**Objectifs** : démarrage clavier depuis la barre des menus ; planification et budgets de temps ; statistiques complètes ; synchronisation iCloud fiable et lisible ; interface presque monochrome ; une identité propre ; une offre payante simple.
**Hors périmètre** : blocage d'apps et de sites, sons d'ambiance, équipes, serveur, publicité.

## 2. Approches étudiées

| Approche | Pour | Contre | Choix |
| --- | --- | --- | --- |
| Recoloration de l'existant | Peu de risque | Ne change pas l'usage | Écartée |
| Nouvelle couche d'interface sur le moteur actuel | Refonte réelle, données et synchro intactes | Deux interfaces pendant la transition | **Retenue** |
| Réécriture complète | Code neuf | Remet en jeu minuteur, migrations et CloudKit | Écartée |

## 3. Règles de design

1. Neutres façon Apple, clair et sombre. Un seul accent : le bleu système (`#0071E3`), pour l’action principale, la sélection et le repère « maintenant ». Aucun orange.
2. SF Pro, chiffres tabulaires. Graisse fine réservée au grand chrono, à vérifier en lisibilité.
3. Grille de 4 pt. Panneaux blancs à rayon de 18 pt et ombre très douce, boutons en capsule, aucune carte dans une carte.
4. Un seul bouton plein par écran.
5. Pas de dégradé, de halo ni de point coloré par catégorie.
6. Composants natifs d'abord (barre d'onglets, contrôle segmenté, formulaires).
7. Contraste 4,5:1, Dynamic Type, Réduire les animations, VoiceOver.

**Signature : la règle des minutes.** Elle sert à régler la durée (glisser, flèches ±1, Maj ±5) et montre la progression. Elle affiche 0–60 min et s'étend à 180 au-delà de 60. Aux tailles d'accessibilité : champ numérique et barre simple. Elle remplace le cadran 300°.

## 4. Identité

- **Marque** : un A traversé par une ligne horizontale, la ligne de la journée. Une couleur, lisible à 16 px.
- **Mot** : « aevora » en SF semibold pour la maquette. La police SF est réservée par Apple aux interfaces : pour le logotype final, dessiner les lettres ou choisir une police sous licence adaptée.
- **Icône** : variantes claire, sombre et teintée, produites avec Icon Composer.
- **Barre des menus** : image modèle monochrome.
- Avant usage : vérifier la disponibilité de la marque et la ressemblance avec des logos existants (**non fait**).

## 5. Parcours

**Démarrer** : ⌥⌘A, taper un nom (ou rien), Entrée. Suggestions : reprises non terminées, noms récents, anciennes tâches.
**Pendant** : Espace pause, ⌘. terminer, +5 min.
**Fin** : la session est enregistrée d'abord. Ensuite : pause (bouton principal), note de reprise facultative, « Marquer comme terminé ».
**Échec d'enregistrement** : message stable et « Réessayer », aucun nouveau départ tant que la fin est en attente (contrat actuel).
**États vides** : History sans session propose de démarrer. Calendrier refusé : la liste du jour n'affiche que les sessions.

| Écran | Contenu |
| --- | --- |
| Today | Prochaine session, frise de la journée, agenda, budgets de la semaine, un conseil |
| Plan | Journée heure par heure, intentions à placer, budget du jour, remplissage proposé |
| Session | Temps, règle, pause, interruption, note, terminer |
| Statistics | Vue d'ensemble, rythme (jour × heure, année), projets (budgets, estimé contre réel) |
| Sessions | Table, recherche, filtre, correction, corbeille, export CSV |
| Review | Bilan hebdomadaire et réglage de la semaine suivante |
| Sync | État, appareils, activité, conflits, copie de secours, export |
| Settings, barre des menus, widgets, Live Activity | Réglages et accès rapide |

iPhone : Today, Plan, Statistics, Sync et session. Sessions, Review et Settings iPhone, ainsi que l'iPad, **ne sont pas encore maquettés**.

### Fonctions qui améliorent l'usage du temps

- **Budgets par projet** (semaine ou mois) avec repère « où tu devrais être aujourd'hui ».
- **Plan du jour** : créneaux libres calculés avec le calendrier ; le remplissage propose, l'utilisateur valide.
- **Interruptions** : une touche (I), comptées par session.
- **Conseil du jour** : règles locales et explicables, affiché seulement avec assez de données (au moins 20 sessions), sans score de productivité.
- **Bilan hebdomadaire** : ce qui a marché, ce qui a glissé, budgets suivants, un seul changement.

### Définitions des statistiques

Attribution au jour local de départ (contrat actuel) ; corbeille exclue ; « terminé comme prévu » = session finie sans abandon ni raccourcissement ; comparaisons à durée de période égale. Chaque chiffre a un test sur données synthétiques.

## Synchronisation iCloud

État réel : l'archive V3 (`CKSyncEngine`, journaux durables) est implémentée localement ; **elle n'a jamais été validée sur CloudKit réel** (voir `ROADMAP.md`). La maquette ne la rend pas fiable : ces étapes le font.

1. Tests synthétiques : coupure à chaque étape, doublons, désordre, jeton expiré, changement de compte.
2. Deux puis trois appareils de test sur CloudKit Development.
3. Mesures p50/p95/p99. Objectifs : p95 ≤ 5 s avec notification, ≤ 20 s en activité sans, ≤ 70 s au repos.
4. Écran Sync branché sur des états réels : en attente, confirmé à date, conflit, hors ligne, compte indisponible. Jamais « à jour » sans confirmation.
5. Copie locale automatique avant toute fusion et restauration testée.
6. Cutover et schéma Production seulement sur autorisation explicite.

La liste des appareils, le journal d'activité et la copie de secours de 30 jours sont **nouveaux** et demandent leur propre conception.

## 6. Données et contrats

- Moteur de minuteur, `pomodoro.activeTimer.v1`, snapshot format 4, schémas SwiftData V1→V3 et protocoles CloudKit : **inchangés**.
- `FocusTask` reste stocké et synchronisé et alimente les « intentions » du plan et des suggestions. Seul son écran disparaît ; aucune suppression.
- Budgets, créneaux planifiés, interruptions et appareil d'origine sont de nouvelles données : une V4 additive, migration testée, archive et CloudKit mis à jour dans un lot dédié avant l'interface qui les utilise.
- « Marquer comme terminé » réutilise l'état des tâches. Note de reprise : vérifier d'abord si `SessionDetail` convient ; sinon une V4 additive, avec migration testée et impact CloudKit et archive traité dans un lot séparé.
- Calendrier : lire les événements du jour demande l'accès complet. Vérifier l'autorisation actuelle ; la demander seulement quand l'utilisateur active l'option.
- Raccourci global ⌥⌘A : vérifier la voie compatible avec le bac à sable et le conflit possible ; il doit être modifiable.
- Comparaison « semaine précédente » : calcul nouveau, lecture seule.

## 7. Plan de réalisation

Chaque lot : tests ciblés, un build et la suite en fin de lot, captures, commit local. L'ancienne interface reste active jusqu'au lot 7, derrière un réglage de développement.

| Lot | Travail | Fini quand |
| --- | --- | --- |
| 0 | Valider maquette et logo ; traiter la modification de `Localizable.xcstrings` | Décisions écrites, arbre propre |
| 1 | Fiabiliser la synchro actuelle (étapes 1 à 3 ci-dessus) | Recette Development réussie |
| 2 | Données V4 : budgets, plan, interruptions, origine | Migration et fusion testées |
| 3 | Tokens, composants, règle des minutes, marque | Previews clair, sombre, AX5 |
| 4 | Barre des menus, session, Today | Session complète au clavier |
| 5 | Plan et intentions | Créneaux justes avec et sans calendrier |
| 6 | Statistics, Sessions, Review ; découpage de `HistoryScreen.swift` | Chiffres testés contre l'ancien écran |
| 7 | iPhone, iPad, écran Sync, Settings | XCUITest et états d'erreur |
| 8 | Widgets, Live Activity, App Intents, Spotlight | Aucun second minuteur |
| 9 | Bascule, retrait de l'ancien code, icône, 7 langues, `DESIGN_SYSTEM.md` | Recette `VALIDATION.md` |
| 10 | Aevora Plus (StoreKit 2) | Achat, restauration, remboursement, hors ligne testés |
| 11 | Bêta, fiche, site | Appareils réels ; publication sur autorisation |

## 8. Rentabilité

**Recommandation : gratuit, plus un déblocage unique « Aevora Plus » à 19,99 $, valable Mac, iPhone et iPad.**

| Gratuit | Plus |
| --- | --- |
| Minuteur, pauses, cycles, barre des menus | Synchronisation iCloud |
| Historique récent et **export complet** | Historique long et projets |
| Widgets simples | Widgets et raccourcis personnalisables, Calendrier |

- Pourquoi pas d'abonnement : aucun coût de serveur, et l'achat unique est un argument face aux apps à abonnement.
- Pas de retrait : qui utilise déjà une fonction devenue payante la conserve. À trancher avant tout build distribué.
- Commission Apple : 15 % avec le Small Business Program (inscription nécessaire), [source](https://developer.apple.com/app-store/small-business-program/).
- Repère : à 19,99 $, hors taxes, environ 17 $ reviennent au développeur, soit environ 60 ventes par mois pour 1 000 $. Aucune estimation de ventes n'est fondée.
- Code public sous MPL-2.0 : un tiers peut compiler et vendre une copie. Protéger le nom et le logo ; faire vérifier la compatibilité MPL et App Store.

Comparables relevés par une recherche rapide, **non revérifiés** : [Session](https://apps.apple.com/us/app/session/id1521432881) 4,99 $/mois ou 39,99 $/an ; [Forest](https://apps.apple.com/app/id866450515) 5,99 $ une fois ; [Things](https://culturedcode.com/things/mac/store) 49,99 $ sur Mac ; [Endel](https://apps.apple.com/app/id1346247457) 39,99 $/an.

**Lancement** : bêta TestFlight, page produit centrée sur « au clavier, sans compte, sans abonnement », article de lancement, demande d'avis après plusieurs sessions réussies.

## 9. Décisions à prendre

1. Direction sobre et logo.
2. Retrait de l'écran Tasks au profit du Plan.
3. Modèle payant et ce qui reste gratuit.
4. Accepter que la synchro soit fiabilisée avant la nouvelle interface (lot 1).

## 10. Attentes du marché et ajouts de la maquette complète (2026-12-27)

Page « ★ Maquette complète ». Recherche rapide, sources surtout commerciales, prix non revérifiés : Session, Flow, Opal, Forest (minuteur, blocage, synchro Apple) ; Sunsama, Akiflow, Structured (rituel et journée visuelle) ; Rize, Toggl (statistiques).

Ajouts, **à valider avant d'entrer dans le périmètre** :

| Ajout | Contrainte à vérifier |
| --- | --- |
| Rituel « Plan my day » (hier, choisir, placer) | Aucune hors données V4 |
| Vue semaine | Lecture calendrier facultative |
| Filtres de concentration (blocage apps et sites) | iOS : droit FamilyControls à demander à Apple ; macOS : faisabilité sous sandbox non vérifiée |
| Ressenti de fin de session | Nouvelle donnée |
| Apple Watch | Nouvelle cible, hors plan actuel |
| Sons d'ambiance | Droits des fichiers audio |

Le blocage est le point le plus risqué : commencer par une étude de faisabilité avant toute promesse.
