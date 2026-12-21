# Aevora — plan d'amélioration fonctionnelle et visuelle

Statut : document de travail, non committé. Aucun code modifié pendant l'analyse. Base : branche `main`, état des documents du 14 décembre 2026 et scan de code du jour.

Contrats de `PROJECT.md` respectés : aucun changement de schéma SwiftData, de format de snapshot, de `pomodoro.activeTimer.v1`, de CloudKit Production, de versionnement ou de publication. `Delivery/`, `xcuserdata/`, `graphify-out/`, `.serena/`, `.build/`, `DerivedData/` non touchés.

## 1. Constats

### Critiques

| # | Constat | Fichier:ligne | Pourquoi |
| --- | --- | --- | --- |
| C1 | Fichier monolithique : 4 519 lignes, une struct principale et une dizaine de vues `private` (éditeur de titre, CSV, rapport, ligne de session, heatmap, sessions, saisie manuelle). | `Aevora/Features/History/HistoryScreen.swift:10`, `:3214`, `:3417`, `:3529`, `:3867`, `:4304` | Risque de régression, revue difficile. VALIDATION signale aussi une prévisualisation History expirée pendant le type-check après 30 s (VISUAL_RENAISSANCE.md, section Preuves). |
| C2 | Validation Mac interactive non prouvée : le test 918 × 766 pt a échoué trois fois avant activation de l'app ; le clic Start n'a pas été atteint. | VISUAL_RENAISSANCE.md, section Preuves ; ROADMAP RLS-03 | Parcours principal (Start) non vérifié sur Mac. |

### Importants

| # | Constat | Fichier:ligne | Pourquoi |
| --- | --- | --- | --- |
| I1 | Tailles de police fixes dans les vues d'historique, qui ne suivent pas Dynamic Type. | `HistoryScreen.swift:1050`, `:2312`, `:2519`, `:2559`, `:2572` (size 10) | DESIGN_SYSTEM exige le reflow à AX5 ; ces textes restent à 10 pt. |
| I2 | Autres tailles fixes dans les surfaces Focus. | `DurationDial.swift:439` (8–9 pt), `MacFocusControls.swift:274` (30/40 pt), `MenuPreparationView.swift:402`, `:494`, `:612` (9–10 pt), `AevoraSharedComponents.swift:300` (24 pt) | Idem. Le chiffre central `DurationDial.swift:350` passe par `timeFontSize` : à vérifier qu'il s'adapte. |
| I3 | `reduceTransparency` n'apparaît que dans un seul fichier de production hors DesignLab (à localiser par grep) ; `reduceMotion` dans sept. | Grep du 14 décembre | DESIGN_SYSTEM exige un repli opaque et une absence de mouvement ; couverture à compléter. |
| I4 | Vue annuelle History : états vides et sélectionnés annuels non couverts. | VISUAL_RENAISSANCE.md, section Reprise visuelle | Parcours incomplet. |
| I5 | Tâches Mac : premier rang légèrement rogné ; fenêtre minimale 480 pt sous le preview 360 × 480. | VISUAL_RENAISSANCE.md, sections Preuves et Captures ; `TaskQueueScreen.swift` | Rendu non conforme sur la première ligne. |
| I6 | Widgets et Live Activities : tailles fixes (`size: 32`, `27`, `diameter * 0.28`, etc.). | `AevoraWidgets/AevoraWidgets.swift:277`, `:290`, `:308`, `:347`; `AevoraWidgets/AevoraLiveActivity.swift:174`, `:226`, `:244`, `:271`, `:339` | Acceptable pour les contraintes WidgetKit, mais à vérifier en AX5 sur appareil. |
| I7 | Fichiers volumineux : `FocusScreen.swift` (2 495 lignes), `CloudSyncService.swift` (1 586), `TaskQueueScreen.swift` (1 368), `SettingsScreen.swift` (1 154). | Comptage `wc -l` | Dette de lisibilité. CloudSync est sensible (contrats) : pas de refactor sans tests. |
| I8 | Code de démonstration : `Aevora/DesignLab/` (environ 5 000 lignes, toutes `#if DEBUG`) suit la production et peut dériver. | `DesignLabMacWorkspace.swift` (1 901), `DesignLabMobileAndPad.swift` (1 142), `DesignLabDirections.swift` (782), `DesignLabMenuAndMini.swift` (599), `DesignLabSystemSurfaces.swift` (522) | Pas de risque en Release ; coût de maintenance. |
| I9 | 75 candidats Periphery dans les sources modifiées (sur 272). | VALIDATION.md, audit 14 décembre | Code mort probable ; à trier avec `aevora-deep-clean`. |

### Mineurs

| # | Constat | Fichier:ligne |
| --- | --- | --- |
| M1 | `CODEBASE_MAP.md` indique la branche `codex/aevora-3.5` et un checkout modifié ; à régénérer après commit. | `CODEBASE_MAP.md:7-8` |
| M2 | Chiffres de tests répétés dans `CURRENT_STATE.md` et `VALIDATION.md` (459/460, 457/460, 533) ; à consolider dans une seule table datée. | `CURRENT_STATE.md:41`, `:21` |
| M3 | `PROJECT.md` cite `.claude/rules/swift.md` : fichier non vérifié. | `PROJECT.md:10` |
| M4 | Site : navigation étroite et responsive déjà corrigée, mais recette clavier et lecteur d'écran non faite. | `CURRENT_STATE.md:46`, ROADMAP RLS-05 |

### Non vérifié dans cette passe

- Contenu détaillé de `CalendarCoordinator.swift`, `LocalBackup.swift` (merge, import), `CloudSyncService.swift`, `AppSceneCoordinator.swift` : seuls les noms, tailles et signatures ont été relevés (`LocalBackup.swift:330` apply, `:440` applyAndSnapshot).
- Couverture VoiceOver réelle : non mesurable sans appareil. Les labels d'accessibilité relevés par fichier : `HistoryScreen.swift` (22), `FocusScreen.swift` (12), `MenuPreparationView.swift` (8), `DurationDial.swift` (5).
- Chiffres de performance : aucun profil Instruments.

## 2. Plan — Fonctionnel

### F1 — Découper `HistoryScreen.swift` (critique)

- **Objectif :** extraire les vues `private` en fichiers dans `Aevora/Features/History/` (éditeur de titre, export CSV et rapport, ligne de session, heatmap, espace sessions, saisie manuelle). Aucun changement de comportement.
- **Fichiers :** `HistoryScreen.swift`, nouveaux fichiers sous `Features/History/`. Pas de changement de projet Xcode nécessaire pour les groupes synchronisés.
- **Risque :** moyen (refactor). Mitigation : déplacer une vue par commit.
- **Preuve :** build via MCP `BuildProject` en fin de lot ; `HistorySummaryTests`, `HistoryPerformanceTests` ; captures XCTest History iPhone/iPad ; preview à nouveau compilable dans le délai.
- **Contrats :** historique attribué au jour local de départ ; export inchangé. OK.
- **Dépend de :** rien. **Bloque :** F4, I1 (mêmes fichiers).

### F2 — Compléter la validation Mac du parcours Start (critique, validation)

- **Objectif :** rejouer le test 918 × 766 pt sur un runner Mac isolé, vérifier Start et le passage à Pause, puis le premier rang Tasks dans une fenêtre active.
- **Fichiers :** aucun code attendu ; correction seulement si le test révèle un défaut.
- **Risque :** faible pour le code ; coût élevé pour l'environnement.
- **Preuve :** résultat `Réussi` ou `Échec` avec build, OS et capture, consigné dans `VALIDATION.md`.
- **Contrats :** OK. **Dépend de :** rien.

### F3 — Revue des parcours minuteur, Tasks et Shared Focus (important)

- **Objectif :** vérifier, par tests existants et lecture ciblée, que les parcours de préparation, d'annulation et de fin sauvegardée restent couverts après les changements récents.
- **Fichiers :** `TimerSessionModel.swift`, `FocusCommands.swift`, tests `FocusCommandTests`, `TimerSessionTests`.
- **Risque :** faible (lecture et tests).
- **Preuve :** tests ciblés (`FocusCommandTests`, `TimerSessionTests`) ; pas de nouveau comportement.
- **Contrats :** minuteur, durées et démarrage automatique respectés. **Dépend de :** rien.

### F4 — Vue annuelle History : états vides et sélectionnés (important)

- **Objectif :** couvrir les états annuels vides et sélectionnés, et le Q4 iPhone sous la barre flottante.
- **Fichiers :** `HistoryScreen.swift` (après F1), `HistorySummary.swift`, tests `HistorySummaryTests`.
- **Risque :** faible à moyen.
- **Preuve :** tests de capture iPhone/iPad, `HistorySummaryTests`.
- **Contrats :** « Sans gamification forcée » ; aucun score. **Dépend de :** F1.

### F5 — Tasks Mac : premier rang et largeur minimale (important)

- **Objectif :** corriger le rognage du premier rang et ajuster le preview 360 × 480 à la largeur minimale de 480 pt, ou documenter le preview comme hors-cible.
- **Fichiers :** `TaskQueueScreen.swift` (table, lignes 380 contextMenu, 794/800 swipeActions pour contrôle), `DesignLab` non concerné.
- **Risque :** faible.
- **Preuve :** capture Mac dans une fenêtre active ; preview ; `TaskWorkspaceFilter` tests.
- **Contrats :** table Mac et inspecteur conservés. **Dépend de :** rien.

### F6 — Import/export : vérification des fusions (mineur)

- **Objectif :** vérifier par lecture que `LocalBackup.merged` et `apply` gardent la fusion additive, sans effacement par absence (contrat `PROJECT.md`).
- **Fichiers :** `LocalBackup.swift:294`, `:330`, `:440`.
- **Risque :** faible (lecture). Si un écart est trouvé : correction minimale et test.
- **Preuve :** tests existants `WorkspaceMigrationTests`, `OrganizationDataTests`.
- **Dépend de :** rien.

## 3. Plan — Affichage

### A1 — Dynamic Type sur les tailles fixes (important)

- **Objectif :** remplacer les tailles fixes par des styles sémantiques ou des métriques relatives dans History, Focus et composants partagés.
- **Fichiers :** `HistoryScreen.swift:1050`, `:2312`, `:2519`, `:2559`, `:2572` (après F1) ; `MacFocusControls.swift:274` ; `DurationDial.swift:439` ; `AevoraSharedComponents.swift:300`.
- **Risque :** moyen pour le cadran (géométrie). Mitigation : ne pas toucher `DurationDial.swift:350` sans capture AX5.
- **Preuve :** build, captures AX5 clair/sombre iPhone et iPad, vérification sur Mac.
- **Contrats :** « corrections locales de fiabilité et d'accessibilité permises sans approbation visuelle générale » (CLAUDE.md). OK. **Dépend de :** F1.

### A2 — Repli opaque et réduction des mouvements (important)

- **Objectif :** étendre `accessibilityReduceTransparency` et `colorSchemeContrast` au chrome flottant et aux surfaces concernées, comme décrit dans DESIGN_SYSTEM (section Mouvement et DS-004).
- **Fichiers :** `AevoraSharedComponents.swift` (`.aevoraFloatingChrome`), composants Focus ; à localiser avant édition.
- **Risque :** faible.
- **Preuve :** build, `DesignSystemTests`, capture avec Reduce Transparency activé sur appareil ou simulateur.
- **Contrats :** DS-004 et « Liquid Glass borné au chrome ». OK. **Dépend de :** rien.

### A3 — Libellés VoiceOver et alternatives aux gestes (important)

- **Objectif :** vérifier que chaque action de swipe (`TaskQueueScreen.swift:794`, `:800`) a une alternative visible ou de menu, et que le cadran ajustable expose sa valeur.
- **Fichiers :** `TaskQueueScreen.swift`, `DurationDial.swift`, `MenuPreparationView.swift`.
- **Risque :** faible.
- **Preuve :** tests UI d'accessibilité ; recette VoiceOver réelle (à valider par l'humain, voir section 5).
- **Dépend de :** rien.

### A4 — Widgets et Live Activities en AX5 (mineur)

- **Objectif :** vérifier que les tailles fixes (`AevoraWidgets.swift:277` à `:347`, `AevoraLiveActivity.swift:174` à `:339`) ne tronquent pas le texte essentiel.
- **Fichiers :** `AevoraWidgets/*`.
- **Risque :** faible ; le widget est un processus séparé.
- **Preuve :** rendu Preview et capture sur appareil.
- **Contrats :** « Widgets et ActivityKit reflètent le moteur principal » — aucun changement de moteur. OK. **Dépend de :** rien.

### A5 — Site public : recette responsive et accessibilité (mineur)

- **Objectif :** refaire la passe responsive (320, 768, 1280), clavier et lecteur d'écran (RLS-05).
- **Fichiers :** `website/` seulement.
- **Preuve :** inspection navigateur autorisée. Aucune publication.
- **Contrats :** `website/` est la seule source ; pas de mise en ligne sans autorisation. OK.

## 4. Dette (hors fonctionnel et affichage)

### D1 — Nettoyage des candidats Periphery (important)

- **Objectif :** trier les 75 candidats des sources modifiées avec `aevora-deep-clean` ; supprimer seulement ce qui est prouvé inutilisé.
- **Fichiers :** à déterminer par le rapport.
- **Risque :** moyen (faux positifs sur données dynamiques, déjà relevé dans VALIDATION).
- **Preuve :** build et suites ciblées.
- **Dépend de :** à faire après F1 et A1 pour limiter les conflits.

### D2 — `FocusScreen.swift` et `TaskQueueScreen.swift` (important)

- **Objectif :** découper en fichiers par zone, sans changer de comportement. À faire après F1, et seulement si F3 et F5 sont terminés.
- **Risque :** moyen.

### D3 — `CloudSyncService.swift` : ne pas refactorer (contrat)

- **Décision :** pas de refactor dans ce plan. Les contrats CloudKit et la migration V3 imposent des preuves d'abord (ROADMAP ICLOUD-01 à ICLOUD-05).

### D4 — `DesignLab/` : garder ou alléger (mineur)

- **Décision par défaut :** garder, car il est isolé en `#if DEBUG` et utile aux captures. Le réduire seulement après validation humaine.

### D5 — Documents (mineur)

- Régénérer `CODEBASE_MAP.md` après commit (M1). Consolider les chiffres de tests (M2). Vérifier `.claude/rules/swift.md` (M3).

## 5. Ordre d'exécution

Lots indépendants, pouvant avancer dans un seul lot de travail :

1. **Lot A (parallèle, sans conflit de fichiers) :** F2 (validation Mac), F3 (revue minuteur), F6 (lecture import), A2 (repli opaque), A4 (widgets), A5 (site), M1 à M3 (documents).
2. **Lot B :** F1 (découpage History). Séquentiel, car il touche `HistoryScreen.swift`.
3. **Lot C (après F1) :** F4, A1.
4. **Lot D (indépendant de C) :** F5, A3.
5. **Lot E (en fin) :** D1 (Periphery), D2 (découpage Focus si demandé).

Conflits à éviter : F1, F4 et A1 touchent `HistoryScreen.swift` ; ne pas lancer deux d'entre eux en même temps. Un seul `BuildProject` par lot, en fin de lot.

## 6. Preuves attendues

| Lot | Build | Test | Rendu | Recette appareil |
| --- | --- | --- | --- | --- |
| F1 | oui | History et Performance | capture iPhone/iPad | non |
| F2 | non | parcours Start Mac | capture Mac | non |
| F3 | non | minuteur et commandes | non | non |
| F4 | non | historique annuel | captures | non |
| F5 | non | filtres Tasks | capture Mac | non |
| F6 | non | fusion import | non | non |
| A1 | oui | captures AX5 | captures AX5 | non |
| A2 | oui | `DesignSystemTests` | capture Reduce Transparency | à confirmer |
| A3 | oui | UI | non | VoiceOver réel |
| A4 | oui | non | Preview et capture | à confirmer |
| A5 | non | non | navigateur autorisé | non |
| D1 | oui | suites ciblées | non | non |

## 7. À valider par l'humain

- Recettes CloudKit sur deux appareils de test : convergence, hors ligne, changement de compte, commandes Shared Focus retardées (RLS-02). Aucune exécution automatique.
- Calendrier réel : permissions, refus, capture au départ (`CalendarManager.swift:252`).
- VoiceOver réel, navigation clavier complète, AX5 sur appareil (RLS-04).
- Haptique et gestes physiques sur iPhone et iPad (RLS-03).
- Choix de design : densité de l'inspecteur Focus Mac (`DESIGN_AUDIT.md`), direction Quiet Intelligence sur Tasks Mac, rendu du cadran en AX5.
- Publication du site ou d'un candidat : refusée sans autorisation de jalon (RLS-07).
