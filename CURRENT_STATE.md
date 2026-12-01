# Aevora — état actuel

## Phase 07 — finalisation & revue indépendante iPadOS, 1 décembre 2026

`IPAD-001` et `IPAD-002` **Implémentés — validation physique, matériel clavier/pointeur, multitâche OS complet et VoiceOver humain restante** (non marqués `Validé`). Branche `transform/quiet-sophistication`, suite de `c87bada` (reprise d’urgence Codex GPT-6.1 Sol + revue indépendante Antigravity), version `2.0 (4)` inchangée, Phase 08 non engagée.

- **Récupération & finalisation livrée (`FocusScreen.swift`, `TaskQueueScreen.swift`, `SettingsScreen.swift`, `HistoryScreen.swift`, `Localizable.xcstrings`, `project.pbxproj`, `FocusPresentationTests.swift`, `LocalizationTests.swift`, `iPhoneProductionRenderingTests.swift`, `PHASE07_REVIEW.md`) :**
  - **Focus iPad (`FocusScreen.swift`) :** maintien du mode immersion à l’intérieur de `padWorkspace` (sans éjection vers la mise en page iPhone), scène centrée dédiée avec pilule flottante `Quitter l’immersion` + mention `Échap`, contrôles horizontaux proportionnés (`ViewThatFits`, sans méga-pilule 480 pt empilée, iPhone strictement inchangé), « Profils et pause » forcé sur 1 ligne en portrait 11", indices clavier discrets (`⌘↩`, `↑/↓ Durée`, `⌘R`), `.hoverEffect(.highlight)` et continuité du `UITextField` / brouillon conservée sur `1032 → 640 → 375 → 1032`.
  - **Réglages iPad (`SettingsScreen.swift`) :** nouveau `padSettings` (`NavigationSplitView` natif dès `760 pt` hors accessibilité AX, recherche live, sidebar épurée sans section `Minuteur` redondante, repli `mobileSettings` en compact/AX) et suppression de la double barre lors de l’ouverture de `HistoryScreen` depuis *Données et export* (`embedsInNavigationStack: false`).
  - **Tâches & Historique (`TaskQueueScreen.swift`, `HistoryScreen.swift`) :** surlignage de la ligne inspectée (`isInspected`), fermeture clavier `.onKeyPress(.escape)` de `.inspector`, suppression du bouton redondant `Terminé` en push compact (`showsCloseButton: false`), `.hoverEffect(.highlight)` et dispositions 2 zones côte à côte en Bilan large iPad.
- **Preuves exécutées après la toute dernière modification de code (`SettingsScreen.swift`) :**
  - **Tests :** Xcode `iPad Pro 13-inch (M5)` (iOS 27.2) **234/234** (`0` échec, `0` ignoré), Xcode `My Mac` (macOS 27.2.1) **234/234** (`0` échec, `0` ignoré), SwiftPM `AevoraCore` **131/131 (19 suites)**.
  - **Builds & Parité :** Debug `BuildProject` réussi (`XcodeListNavigatorIssues` = `0` issue), Release iOS & macOS signés `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `0` warning code ; seul `1` warning préexistant `WidgetBackground` lié aux assets widget utilisateur indexés), **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`** en Release, parité octets `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift` OK, version `2.0 (4)` et 7 langues vérifiées (`0` clé manquante sur `Aevora/Localizable.xcstrings`, `Aevora-InfoPlist`, `AppShortcuts`, `AevoraWidgets/Localizable`).
  - **Galerie & preuves Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 07 Review/` (`63` images : `31` captures interactives simulateurs iPad 13"/11" dont 9 post-revue, `16` rendus contrôlés UIKit, `4` références `DesignLab`, `12` avant/après, `VALIDATION_REPORT.md`, `index.html`, `CAPTURES.json`, `SHA256.json` à `118` entrées vérifiées) + `~/Desktop/Aevora 3.0 — Phase 07 Review.zip` (`54M`, vérifié `unzip -tq`).
- **Réserves & protection :** Les **16 modifications utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` sont strictement préservées (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`). Appareil iPad physique, clavier/trackpad/pointeur réels, multitâche OS multi-apps complet, VoiceOver humain complet et validations physiques antérieures restent ouverts (`PHASE07_REVIEW.md`).

Les points de reprise Phase 06 et antérieurs ci-dessous sont historiques ; leurs réserves non levées restent ouvertes.

## Synthèse historique — 01/12/2026, Phase 06 · Fixed Focus Layout (correctif ergonomique iPhone)

Branche `transform/quiet-sophistication`, version **2.0 (4)** conservée (aucun changement de version/build, tag, TestFlight, déploiement CloudKit Production ou fusion `main`). Phase 07 non engagée ; moteur unique (`TimerSessionModel`), runtime, commandes, modèles SwiftData, Design System, 7 langues, parité app/extension et surfaces macOS strictement préservés.

- **Correction livrée (`FocusScreen.swift`, `iPhoneProductionRenderingTests.swift`) :**
  - **Écran Concentration iPhone fixe et adaptatif lorsque le contenu tient :** mesure exacte des contrôles bas (`.safeAreaInset(edge: .bottom)` simple ou empilé, sans boucle géométrique avec `.frame(minHeight:)`), adaptation dynamique de `dialSize` (`172...308 pt`), `stackSpacing`, `verticalPadding` et `completionCard(compactPadding:)` à `availableViewportHeight`, suppression de l’espaceur fantôme dans `showsMobileActiveMetaRow`, et désactivation conditionnelle du défilement/rebond (`.scrollDisabled(!requiresVerticalScroll)` + `.scrollBounceBehavior(.basedOnSize)` + réinitialisation sur ancre haute).
  - **Paysage iPhone fixe (`mobileLandscapeBody`) & presets 1 ligne :** seuil des 4 presets sur une rangée abaissé à `availableWidth >= 276` et défilement du panneau droit désactivé lorsque `landscapeTrailingContentHeight <= landscapeTrailingViewportHeight + 1`.
  - **Exceptions conditionnelles préservées :** défilement conservé dès que le contenu déborde réellement (`Dynamic Type AX3–AX5`, petites hauteurs, bannière d’erreur de sauvegarde volumineuse, titres longs), dans les sheets de préparation/tâches/profils et sur les onglets `Tâches`, `Historique` et `Réglages`.
- **Preuves exécutées après la toute dernière modification de code :**
  - **Tests Xcode & SwiftPM :** `RunAllTests` **234 / 234 iOS** (`iPhone 18 Pro`, iOS 27.2) et **234 / 234 macOS** (`My Mac`, macOS 27.2.1), **131 / 131 SwiftPM (19 suites)**, `0` échec, `0` ignoré.
  - **Builds & Parité :** Debug + Release iOS & macOS réussis (`0` warning dans `FocusScreen.swift` et l’app ; `0` symbole `DesignLab` en Release ; version `2.0 (4)`), `ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) et `cmp -s` tokens (`TOKENS_PARITY_OK`).
  - **Recettes interactives simulateurs isolées (`AEVORA_ISOLATED_*`, 25 captures après-correctif + 16 avant) :** `iPhone 18 Pro` (`402×874` FR clair/sombre — 7 états portrait + Prêt/Actif paysage à **`0,0 pt` de déplacement vertical sur balayage**, rotation cadran `25 → 53 min` intacte, erreur réelle `AEVORA_FAIL_SAVE_FLAG` + réessai propre, défilement sheet & onglets conservé), `iPhone 17e` (`390×844` FR clair — Prêt portrait/paysage, Actif, Suspendu et Récupération prête avec `43,0 pt` libres et **`0,0 pt` de déplacement vertical**), `iPhone 18 Pro Max` (`440×956` DE sombre — standard fixe **`0,0 pt`** et **`AX5` défilant automatiquement** `-330,0 pt` / `-86,6 pt` puis retour immédiat à **`0,0 pt`** au passage en `large`).
  - **Galerie avant/après Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Fixed Focus/` (`16` avant, `25` après simulateur, `40` rendus contrôlés, `README.md`) + `Aevora 3.0 — Phase 06 Fixed Focus.zip` vérifié `unzip -tq`.

## Synthèse historique — 01/12/2026, Phase 06 (revue indépendante & polish iPhone Antigravity)

Branche `transform/quiet-sophistication`, version **2.0 (4)** conservée (aucun changement de version/build, tag, TestFlight, déploiement CloudKit Production ou fusion `main`). Phase 07 non engagée ; moteurs (`TimerSessionModel`, `TimerRuntime`, `CalendarCoordinator`, `FocusCommands`, `FocusPresentation`, `FocusCommandLedger`), modèles SwiftData, sauvegardes, contrats CloudKit et `DesignLab` strictement préservés ; aucun fichier spécifique macOS modifié.

`IOS-001`, `IOS-002` et `IOS-003` : **Implémentés — revue indépendante et polish iPhone achevés, validation physique restante** (non marqués `Validé` faute d’appareil physique).
- **Améliorations livrées :**
  - **Zéro warning Release iOS (`TimerSurfaceSnapshot.swift` app + widget)** : suppression de `nonisolated` sur `@Parameter` de `FocusControlToggleIntent`, éliminant les 3 diagnostics Swift 6 préexistants tout en préservant la parité binaire exacte.
  - **Focus iPhone & Récupération (`FocusScreen.swift`, `DurationDial.swift`)** : suppression du conflit `.bar` / cadran sur la récupération `05:00` (désormais intégralement visible avec `completionCard` sur `iPhone 18 Pro` et `iPhone 17e`), restauration du CTA bas dès l’initialisation `GeometryReader` à hauteur nulle, proportions petit écran ajustées (`154 pt` libres entre presets et `Démarrer`), presets 1 ligne adaptatifs, paysage 2 colonnes équilibré (`874×402`), noms de profils actifs localisés (`Lecture`/`Lesen`/`阅读`), haptique `+5 min` (`commandHapticTick += 1`) et suppression des césures `AX5` allemandes (`Bearbeiten`, `Aufgabe`, `Profile und Pausen`).
  - **Tâches, Profils & Historique (`TaskQueueScreen.swift`, `SessionPreparation.swift`, `SessionPreparationViews.swift`, `HistoryScreen.swift`, `HistorySummary.swift`, `LocalizationTests.swift`, `iPhoneProductionRenderingTests.swift`)** : métadonnées de tâches sur 2 lignes non tronquées, heure raccourcie sous durée dans `Sessions`, pluriel singulier exact dans `Bilan` (`1 min · 1 session` via `aevoraLocalized(for:)`), 58 rendus contrôlés UIKit et couverture localisée 7 langues renforcée.
- **Preuves exécutées après la toute dernière modification de code (`HistoryScreen.swift`) :**
  - **Tests Xcode & SwiftPM :** `RunAllTests` **234 / 234 iOS** (`iPhone 18 Pro`, iOS 27.2) et **234 / 234 macOS** (`My Mac`, macOS 27.2.1), **131 / 131 SwiftPM (19 suites)**, `0` échec, `0` ignoré.
  - **4 Builds verts (`0` warning, `0` erreur) :** macOS Debug, macOS Release signée (`0` symbole `DesignLab`), iOS Simulator Debug et iOS Device Release signée (`0` symbole `DesignLab`). Parité `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift` (`diff -u` vide).
  - **Recettes interactives simulateurs isolées (`AEVORA_ISOLATED_*`, 27 captures vérifiées OCR) :** `iPhone 18 Pro` FR (prêt, sheet titre libre `Écrire l’été 🧠`, rotation directe cadran `22:00`, actif, pause `+5 min`, paysage prêt/actif, arrière-plan/reprise `59:13`, récupération `05:00`, accessoire sur tous onglets, tâches peuplées, Bilan `1 min · 1 session`, sélection heatmap `mardi 1 décembre 2026`, **export CSV écrit dans Fichiers** `Aevora.csv` 139 octets, **retry après erreur réelle `AEVORA_FAIL_SAVE_FLAG` sans doublon** `2 sessions · 2 min`), `iPhone 17e` (`390×844` prêt/actif/récupération), `iPhone 18 Pro Max` (`DE Dark AX5` sans césure et `ZH-Hans Light AX3`).
  - **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Final Review/` (27 captures simulateur, 58 rendus contrôlés, 2 références `DesignLab`, 12 paires Avant/Après, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `.zip` vérifié `unzip -tq` ; galerie précédente `Phase 06 Review` intacte.
- **Validations restant ouvertes (non revendiquées) :** protocole physique `IOS-003` sur iPhone Taptic Engine, VoiceOver humain complet, énergie physique (`xctrace` simulateur échoue toujours par assertion `XRAugmentationManager`), export/import JSON interactif, et intégrations Apple signées (`TEST-003` CloudKit, EventKit, Widgets/Activity).

## Synthèse historique — Phase 06 Codex (1 décembre 2026)

`IOS-001`, `IOS-002` et `IOS-003` implémentés, validation complémentaire restante. Branche `transform/quiet-sophistication`, version **2.0 (4)** inchangée. Aucun moteur, runtime, schéma, snapshot, token, réglage de signature ou distribution modifié.

Focus iPhone : préparation facultative en sheet, titre libre multiligne, durée numérique stable au clavier, faible hauteur lisible, commandes pleine largeur, accessoire natif inline/expanded et haptique des interactions indépendante du retour de fin. Les passes interactives isolées ont permis de corriger les défauts de clavier (dont titre DE AX5), état vide Tâches, confirmation, durée et paysage. Test de relance ajouté pour la cohérence du titre de tâche sélectionnée.

Builds Debug Mac/iOS réussis ; derniers résultats Xcode **227/227** chaque destination (journaux Swift Testing : **188 cas macOS**, **186 cas iOS**, 27 suites), SwiftPM **131/19 suites**. Benchmark synthétique : **464,47 ms**, CSV **337,91 ms**. Release finales signées réussies ; trois avertissements iOS distincts sur l’Intent partagé inchangé. Aucun résultat de performance iPhone déduit : xctrace a échoué dans Instruments.

Détails et limites : [PHASE06_REVIEW.md](PHASE06_REVIEW.md), [VALIDATION.md](VALIDATION.md), reprise [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md). Les réserves physiques/VoiceOver/CSV/énergie des phases 04/05 restent ouvertes. Phase 06 non marquée Validé ; phase 07 non engagée.

## Synthèse historique — 01/12/2026, Phase 05 (revue indépendante & polish Antigravity)

Branche `transform/quiet-sophistication`, version **2.0 (4)** conservée (aucun tag, release, TestFlight ni fusion `main`). Phase 06 non commencée ; options `MAC-004` maintenues en report sans ajout de service/permission.

`MAC-002`, `TASK-001`, `HIST-001`, `MAC-003` : **Implémentés — revue indépendante et polish desktop achevés, vérifications manuelles complémentaires documentées**.
- **Améliorations livrées (`ContentView`, `FocusScreen`, `TaskQueueScreen`, `HistoryScreen`, `SettingsScreen`, `LocalizationTests`, `MacProductionRenderingTests`) :**
  - Extraction de `ActiveSessionBarContainer` dans `ContentView.swift` (les ticks 1 Hz n’invalident plus `NavigationSplitView`, `HistoryScreen` ni `TaskQueueScreen`).
  - Workspace Focus aligné et contextuel (presets 4 colonnes à grande largeur, panneau contextuel complet sans menus imbriqués, bouton principal proportionné, rappel `Échap` en immersion).
  - Tâches & Inspecteur hiérarchisés (séparation préparation vs édition/achèvement, fixtures réalistes multi-projets/emoji).
  - Bilan Historique apaisé à grande largeur, Swift Charts affinés sur séries variées, heatmap accessible avec défilement horizontal, séparation stricte des filtres Sessions.
  - Confirmation empirique sur vraie fenêtre sombre (`live_settings_dark.png`) que la sidebar `SettingsScreen` native est lisible (artefact hors écran non répercuté dans le code).
- **Preuves exécutées après la dernière modification de code :**
  - `RunAllTests` **217 / 217 macOS** (`My Mac`), **217 / 217 iOS** (`iPhone 18 Pro`, iOS 27.2), **131 / 131 SwiftPM (19 suites)**, `XcodeListNavigatorIssues` : **0**.
  - **Release macOS signée** (`BUILD SUCCEEDED`, **`0` warning**, `codesign --verify --deep --strict` valide, `0` symbole/chaîne `DesignLab`, `0` chaîne `AEVORA_ISOLATED_`), parité tokens/snapshots `cmp -s` OK, 7 langues vérifiées.
  - **Performances (`POMODORO_BENCHMARK=1` + `xctrace`) :** 50 000 sessions médiane **486,40 ms** (CSV **337,45 ms**) ; `Time Profiler` 4 s isolé : repos `1` échantillon (`0,00 ms` Main Thread), actif `234 ms` CPU (`229 ms` MT), Historique pendant ticks `312 ms` CPU (`257 ms` MT, Mini-minuteur ouvert).
  - **Recette macOS isolée réelle (`AEVORA_ISOLATED_*`) :** 16 captures réelles vérifiées par OCR (480×440 / 900×700 / 1180×760, conservation brouillon, sidebar, Immersion, Mini-minuteur, sombre `+5 min`, création tâche, sauvegarde réelle `Terminer et conserver`, Bilan/Sessions peuplés, Corbeille, Réglages clair/sombre).
  - **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 05 Final Review/` (`188` PNG, 12 comparaisons Avant/Après, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `.zip` vérifié `unzip -tq`. Galerie antérieure `Phase 05 Review` préservée intacte.
- **Reste manuel court (non marqué `Validé` par honnêteté) :** boîte de dialogue système export CSV (`NSSavePanel`), énergie physique prolongée, parcours VoiceOver humain complet et essai visuel `AEVORA_FAIL_SAVE_FLAG=1`.

## Synthèse historique — 1 décembre 2026, Phase 04 (revue finale Antigravity)

`MENU-001`, `MENU-002`, `MAC-001` **implémentés et raffinés — validation physique finale restante** : Command Center macOS perfectionné (hiérarchie, titre libre, profils, tâches, 7 bilans quotidiens), Mini Player horizontal compact (`300 pt`) / développé (`324 pt`) avec repli `AX5`, correction d'une fuite `100 %` CPU / `1,82 Go` RSS dans `MenuBarTimerLabel` (`MenuTimerView.swift`) et de la boucle au repos `MenuBarExtra(isInserted:)` (`AevoraApp.swift`), déduplication de fenêtre `aevora://`, et suppression des derniers warnings Swift 6 (`0` warning Xcode). Version **2.0 (4)**, moteur unique et schémas SwiftData inchangés ; branche `transform/quiet-sophistication`.

Preuves nouvelles exécutées après le dernier correctif :
- Builds Debug `My Mac` (macOS 27.2.1) et `iPhone 18 Pro` (iOS 27.2) sans erreur ni warning (`0` issue) ; **204 / 204 tests Xcode macOS**, **204 / 204 tests Xcode iOS**, **126 tests SwiftPM / 17 suites**.
- Build **Release macOS signé** (`codesign --verify --deep --strict` OK, `0` symbole `DesignLab`), parité octets `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift`, 5 catalogues × 7 langues (`698` clés app + `37` widget, `0` manquante / `new` / `needs_review`).
- **Recette macOS isolée réelle** (`AEVORA_ISOLATED_VALIDATION_DIR`, aucune donnée personnelle modifiée) : 2 captures réelles (`screencapture -x -l` + OCR) en français (`real_fr_ready.png`, `real_fr_focusing.png` via `aevora://start?minutes=15` dans la même fenêtre) + **62 rendus AppKit contrôlés** (dont `fr`/`de`/`zh-Hans`, 7 bilans quotidiens, `AX5`, Contraste augmenté / opaque) + 14 paires Avant/Après dans `~/Desktop/Aevora 3.0 — Phase 04 Final Review` (+ `.zip` vérifié).
- **`PERF-001` (`xctrace`, Debug isolé, M5 Pro) :** repos stable `0,0 %` CPU `ps` (`33 ms` Main Thread sur 10 s, `0` wakeup `TimelineView`) ; concentration sans fenêtre `4,3 %–9,2 %` CPU `ps` et `170–174 Mo` RSS plat (vs `100,0 %` CPU et `1 820 Mo` en 7 s avant correctif).

Restent à exécuter manuellement par le propriétaire (TCC Accessibilité `-25211` / matériel requis) : clic physique sur l'icône `MenuBarExtra` (navigation clavier/`VoiceOver`, fermeture/réouverture avec brouillon), Mini Player multi-écrans / Spaces / plein écran / veille-réveil / relance et *Énergie* Release dans Moniteur d'activité (procédure dans `VALIDATION_REPORT.md` du dossier Bureau). Phase 05 non démarrée à la date de cette revue Phase 04.

Les sections datées du 30 novembre ci-dessous conservent le contexte historique ; le présent bloc et les entrées Phase 04 de `VALIDATION.md` font autorité pour ce lot.


État documentaire consolidé le **30 novembre 2026**. Produit présent : **2.0 (4)**, vérifié dans `Aevora.xcodeproj/project.pbxproj`. La transformation « Quiet Sophistication » est engagée en préparation technique : TEST-001 validé au kickoff, TEST-002/PERF-001 partiels ; aucun code de refonte modifié. Reprise : [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md).

## Implémentation et maturité

| Domaine existant | Preuve disponible | Limite / suite |
| --- | --- | --- |
| Moteur unique, échéance absolue, segments actifs, cycles, auto-start indépendant, +5 min, recommandation/report, restauration, fin idempotente, frontière de commandes unifiée (`FocusCommands`), présentation dérivée & routes typées (`FocusPresentation`, `AppSceneCoordinator`) | Code, Phase 02 complète (`CORE-001`..`003`, `ARCH-001`..`002`) validée (périmètre unitaire/contrôlé, 182/182 Mac & iOS, 116/116 SwiftPM) | Endurance et surfaces système physiques (`TEST-005`) à recetter |
| Préparation, profils/préféré, titres récents/épinglés, immersion | Code ; modèles/préférences et validation UTF-8/profils testés (`CORE-003`) | Parcours complets à revalider ; profils et épingles locaux |
| Tâches/projets, estimations, ordre, filtre projet, gestes iOS | Code et tests de données ; validation UTF-8 commune 32 768 octets (`CORE-003`, B17 résolu) | Recherche et détail dédiés absents ; B02 AX5 ; recettes UI interactives à refaire sous Phase 05 |
| Historique, jours/semaine/mois/année/personnalisé, comparaisons, moyennes/rythmes, heatmap, objectifs, répartition projet/tâche | Code et calculs testés | UI bilan/sessions encore mêlée ; preview B14 ; sélection heatmap B16 ; tout l’historique chargé |
| Correction titre/projet, corbeille, CSV sécurisé, bilan texte, JSON v1 ≤20 Mo avec fusion/annulation | Tests de logique et migrations ; recettes partielles | Pas de purge définitive, CSV sans restauration ; JSON exclut profils/épingles/objectif hebdo/repos |
| Menu Mac, menu système, raccourcis locaux, Mini compact/développé | Phase 04 implémentée, builds/tests du 01/12 ; préparation/commandes/bilan autonomes | Recette réelle clavier/VoiceOver/veille/Spaces/multi-écrans et mesures restantes ; rendus contrôlés uniquement |
| Sidebar Mac, onglets iOS, réglages communs, clair/sombre | Code | Pas de scène Settings Mac ; iPad utilise branche iOS ; B18 thème entre scènes |
| CloudKit archive privée, fusion trois versions, conflits/backoff/compte | Tests contrôlés ; lecture Development réelle datée ; fonctionnement Production rapporté par utilisateur | Convergence applicative complète à deux appareils non démontrée ; TEST-003 |
| Projection distante lecture seule, consentement séparé, outbox/révisions/tombstones | Code et tests de transports contrôlés | B04 schéma/transport signé non validés ; B05 incertitude attendue ; B06 réveils ; aucun contrôle/transfert |
| Widgets Small/Medium, Live Activities/Dynamic Island, Control Center iOS, App Intents/Siri, Spotlight, Handoff, filtre Concentration | Code ; contrats testés ; observations simulateur historiques | Disponibilité et exécution physiques à recetter ; pause de récupération sans commandes Activity ; B08/B09/B11/B13 |
| EventKit, notifications locales, sons PCM, tactile iOS | Code ; programmation simulée et génération PCM testées | Permissions/reprise, événements réels, livraison/son/haptique non certifiés ; B07/B12 |
| Sept langues fr/en/vi/es/nl/de/zh-Hans, cinq catalogues | Catalogues présents et tests de ressources | Présence ≠ qualité linguistique ; relecture humaine et matrice visuelle ouvertes |

Absents : Flow autonome, chronomètre montant, contrôle/transfert distant, app Watch, lancement à la connexion, raccourcis globaux, purge générale et planification intelligente. Voir Future Backlog ; ne pas reconstruire leurs voisins déjà existants.

## Dernières preuves datées

| Source / date | Résultat historique | Ce que cela ne prouve pas |
| --- | --- | --- |
| Audit 30/11/2026, sections R/N | Builds Mac et simulateur iPhone réussis ; **145 tests Mac**, **145 simulateur**, **97 SwiftPM / 12 suites** ; parité réussie | Aucun de ces tests relancé pendant la consolidation ; pas 290 cas métier différents |
| Même audit, benchmark Debug synthétique | 50 000 sessions, 7 passes, médiane agrégats/recherche **473,81 ms** ; CSV **333,58 ms**, 50 001 lignes | Ni fluidité du vrai écran ni CPU/RAM/énergie |
| VALIDATION, audit production 29/11 | 127 tests sur Mac, iPhone physique et simulateur ; codesign strict Development ; lecture archive CloudKit Development | Ni nouvelle projection signée ni distribution Mac |
| VALIDATION, C-01/C-07 30/11 | 145/145 Mac et simulateur, 97 SwiftPM ; previews distantes et section de consentement | Pas de transport serveur de projection |

Journal détaillé : [VALIDATION.md](VALIDATION.md). L’audit du 30/11 contient ses propres résultats, désormais référencés dans ce journal ; artefacts temporaires à vérifier avant réemploi.

## Risques et travaux ouverts

Aucun P0 de perte de données démontré dans l’audit. B01–B18 restent ouverts : code confirmé, déduction, risque ou absence de validation selon le [registre ROADMAP](ROADMAP.md#registre-des-problèmes-b01b18). Aucun correctif revendiqué par cette consolidation. Priorités : baseline reproductible, attribution robuste, commandes communes, défauts AX5/contraste puis Design System et autonomie du menu Mac.

CloudKit : témoignage utilisateur positif sur l’archive Production distinct de la procédure historiquement en attente dans ICLOUD_PRODUCTION. Ne pas réécrire ce document localement modifié ; vérifier l’environnement signé avant conclusion. Le type de projection active reste séparé et non validé. Aucun déploiement autorisé.

## Livraison et environnement

App native multiplateforme, extension AevoraWidgets, AevoraTests ; banc SwiftPM AevoraCore indépendant, sans dépendance. Minimums déclarés iOS/macOS 27.2, Swift 5.0 ; compatibilité effective du produit distribué à vérifier. Identifiants et récupération : [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md).

Dernier tag documenté : `testflight-2.0-b4`, release `d979e34`, après fonctionnel `0631522`. Lecture distante `git ls-remote` lors du complément workflow : tag b4 déréférencé d979e34 et main ff89b4f confirmés avant commit documentaire ; GitHub connecté confirme dépôt privé/main, aucun statut combiné sur ff89b4f. Les workflows Apple ne sont pas exposés par ces résultats. Ni exécution Xcode Cloud ni disponibilité TestFlight du build 4 confirmées. `Delivery/` conserve le candidat **1.0 (1) Development**, pas une archive actuelle de distribution.

État Git initial de la consolidation : ` M Aevora.xcodeproj/project.pbxproj`, ` M ICLOUD_PRODUCTION.md`, `A  audit-2026-11-30.md`. Préservés. Aucun travail Swift engagé ; seule DOC-001 peut devenir Validé après contrôle documentaire.

## Lire selon le besoin

[AGENTS](AGENTS.md) : règles ; [PROJECT_CONTEXT](PROJECT_CONTEXT.md) : architecture ; [ROADMAP](ROADMAP.md) : futur ; [DESIGN_SYSTEM](DESIGN_SYSTEM.md) : cible UI ; [TRANSFORMATION_PROGRESS](TRANSFORMATION_PROGRESS.md) : reprise ; [CONSOLIDATION_REPORT](CONSOLIDATION_REPORT.md) : tri/traçabilité documentaire ; [audit complet](audit-2026-11-30.md) : référence approfondie ; [archives](Archives/CONSOLIDATION_2026-11-30.md) : versions antérieures inactives.

## Workflow permanent — complément du 30/11

[RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md) centralise Git/versionnement/distribution. Development et Milestone autorisent commits et push contrôlés, pas TestFlight ; release uniquement pour jalon explicitement autorisé. main actuelle, transformation future sur branche dédiée après arbre propre. Script et infrastructure existants conservés ; version **2.0 (4)** inchangée. Compteur Cloud distinct du build local à vérifier. Triggers tag-only historiquement documentés, **configuration serveur actuelle à confirmer avant push** ; aucune livraison dans cette mission. Suivi du commit/push dans TRANSFORMATION_PROGRESS et VALIDATION.

Sauvegarde du complément : commit local `5cb00bb` (consolidation/design/roadmap/workflow), puis relevé documentaire de suivi. main distante lue à `ff89b4f` avant commit ; **aucun push effectué tant que les conditions de distribution serveur ne sont pas confirmées**. Les trois changements utilisateur initiaux restent séparés et préservés. Les anciennes phrases de non-commit dans les rapports datés décrivent la mission initiale, remplacées ensuite par cette autorisation Git complémentaire.

## Baseline kickoff — 30/11/2026, 19:10–19:20 Paris

Résultats **nouvellement exécutés** (repris et complétés ci-dessous en reprise Antigravity) sur code `da47ee2` avec changements documentaires utilisateur connus : BuildProject My Mac 1,501 s et simulateur iPhone 18 Pro 2,519 s réussis ; 145/145 tests Xcode sur chaque destination ; SwiftPM 97/97 ; benchmark Debug 50 000 sessions médiane 465,74 ms ; Instruments alors bloqué Cocoa 513/EPERM.

## Reprise Antigravity & Phase 01 — 30/11/2026

- **Git & préservation utilisateur (`GIT-001` — Validé sur périmètre local & push GitHub sans tag)** : commit dédié `8a88003` enregistrant `audit-2026-11-30.md` et sa référence `Aevora.xcodeproj/project.pbxproj` selon autorisation propriétaire ; faute de frappe `CloudKtesit` dans `ICLOUD_PRODUCTION.md` restaurée à `CloudKit Console` et doublon indexé/supprimé `Archives/RELEASE_WORKFLOW.md` désindexé ; `main` synchronisée sans tag à `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe` et branche `transform/quiet-sophistication` créée proprement.
- **Xcode Cloud (`CI-001` — En cours)** : confirmation utilisateur enregistrée (`Default` : tags `testflight-*` et manuel `main` uniquement, aucun déclencheur branche/PR, Build/Test/Archive iOS+macOS, `Aevora` `Required To Pass`, Internal TestFlight iOS+macOS groupe `Test`, aucun autre workflow actif branche/PR). **Non vérifié directement sur les serveurs Apple** ; aucune distribution TestFlight iOS/macOS prouvée sans run réel.
- **Re-validation `TEST-001` (Validé)** : re-exécuté sur `96946e3` + modifications doc utilisateur (code/ressources identiques à `8a88003`) : `BuildProject` iPhone 18 Pro (4,025 s, 0 warning) et My Mac (1,364 s, 0 warning), `RunAllTests` **145/145** sur iOS et **145/145** sur macOS, SwiftPM **97 tests / 12 suites**, parité `ci_post_clone.sh` OK, 5 catalogues `.xcstrings` × 7 langues (0 manquante / `new` / `needs_review`).
- **Avancement `TEST-002` (En cours)** : parcours interactif iPhone 18 Pro exécuté (prêt → démarrage en une action sans tâche → actif → suspendu → dialogue Terminer/Abandonner → Tâches → Historique live → Réglages → mode sombre, session fermée proprement) + previews `iPad Pro 13-inch (M5)` (`ContentView`, `TaskQueueScreen`, `SettingsScreen`, `FocusScreen` `de`) et `iPhone 18 Pro` (`AX5`, `zh-Hans`, `BreakRecommendationScreen`, `RemoteSessionView`, `AevoraWidgets`). Timeout `RenderPreview` Mac (>5 s) et échec type-check preview `HistoryScreen` (B14) reproduits.
- **Avancement `PERF-001` (En cours)** : `xcrun xctrace` accessible sous Antigravity (Cocoa 513 levé). Matériel relevé (`MacBook Pro Mac17,9`, Apple M5 Pro 15 cœurs, 24 Go, macOS 27.2.1). Benchmark SwiftPM 50k sessions : Debug médiane **483,20 ms** (CSV 335,17 ms), Release médiane **497,93 ms** (CSV 313,24 ms). Premières traces simulateur Debug `xctrace` (`Time Profiler` 6 s : CPU lancement max 100 % / moy. 53,67 %, repos médiane 30,00 % / moy. 40,73 %, **1 hang main thread 1,32 s** à 5,33 s ; `Allocations` 5 s enregistrée). Traces Release symboliquées Mac/iPhone et énergie physique restantes.
- **Phase 02 complétée (`CORE-001`, `CORE-002`, `ARCH-001`, `ARCH-002`, `CORE-003` — Validés le 30/11/2026 sur périmètre unitaire/contrôlé)** : progression des pauses restaurées stabilisée (`breakTotalSeconds`), attribution durable avant activation (`OrganizationStore.prepareAndCaptureFocusStart`, `activeAttributionTarget`), frontière de commandes unifiée (`FocusCommands` + `FocusCommandLedger` + `transitionGeneration`), présentation dérivée et routes typées (`FocusPresentation`, `AppSceneCoordinator`, `ContentView` 882 → 499 lignes), et validation UTF-8 commune (32 768 octets, `TitleValidation`, `B17` résolu). Validation finale : **116/116 SwiftPM (15 suites)**, **182/182 Xcode `My Mac`**, **182/182 Xcode `iPhone 18 Pro`**, parité snapshots et 7 langues verts ; `XcodeListNavigatorIssues` : 0.
- **Clôture `DS-004` & Achèvement Phase 03 (`DS-001`, `DS-002`, `DS-003` — Validés le 30/11/2026)** : direction artistique `Quiet Sophistication` approuvée sur `Visual Review V2`, défauts résiduels V2 corrigés dans `Aevora/DesignLab/` (`#if DEBUG`) et rattachés aux lots cibles, puis Design System de production implémenté (`Services/AevoraDesignCore.swift`, `DesignSystem/AevoraDesignMetrics.swift`, `DesignSystem/AevoraDesignTokens.swift` + parité `AevoraWidgets/AevoraDesignTokens.swift`, `DesignSystem/AevoraSharedComponents.swift`), cadran chronographe 300° (`DurationDial.swift` + éditeur borné `1...180` + repli linéaire `AX3–AX5` sans halos), propagation multi-scènes (`AevoraApp`, `FocusScreen`, `BreakRecommendationScreen`, `SessionPreparationViews`, `ContentView`, `MenuTimerView`, `RemoteSessionView`, `AevoraLiveActivity`, `AevoraWidgets`). Validation finale Phase 03 : **122/122 SwiftPM (16 suites)**, **189/189 Xcode `My Mac`**, **189/189 Xcode `iPhone 18 Pro`**, rendus réels + OCR (`dial_*`, `ds003_*` fr/en/`de`/`zh-Hans`/`AX5` à `0` troncature), parité tokens/snapshots, `Release` macOS `BUILD SUCCEEDED` avec **0 symbole `DesignLab`**, et 7 langues `.xcstrings` vertes.
- **Suite recommandée** : achever la recette macOS réelle de **Phase 04 (`MENU-001`, `MENU-002`, `MAC-001`)**, code désormais implémenté sur `transform/quiet-sophistication`.

## Phase 05 — démarrage autorisé, 01/12/2026

Le propriétaire rapporte un premier essai manuel favorable de la phase 04 (« semble fonctionnelle ») et autorise explicitement la phase 05. Aucun scénario précis n’est attesté par ce retour. Les recettes physiques, VoiceOver, multi-écrans/Spaces/veille et énergie Release de la phase 04 restent ouvertes.

Premier lot MAC-002/MAC-003 en cours : composition Focus macOS séparée de la composition mobile, AnyLayout conservant l’identité du champ de préparation pendant le reflow, sidebar pilotée par largeur, scène Settings indépendante avec catégories natives et mêmes clés de préférences. Moteur et runtime inchangés. BuildProject macOS réussi ; 204/204 tests Xcode macOS réussis. Une preview étroite de Focus a été générée et inspectée, sans validation interactive revendiquée.
