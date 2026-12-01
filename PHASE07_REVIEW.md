# Aevora — Phase 07 · Revue iPadOS, finalisation et validation

- **Date :** 1 décembre 2026
- **Branche :** `transform/quiet-sophistication`
- **Version produit :** `2.0 (4)` (inchangée)
- **Base de reprise après interruption Codex :** `c87bada`

---

## 1. Contexte de reprise & préservation du travail antérieur

Cette revue achève le lot **Phase 07 (`IPAD-001` & `IPAD-002`)** après l’interruption brutale de GPT-6.1 Sol pendant la préparation de la galerie finale.

- **Travail de Sol récupéré intact (sans reset ni perte) :**
  - Adaptations iPad initiales sur `c87bada` et retouches non commitées dans `FocusScreen.swift`, `TaskQueueScreen.swift`, `FocusPresentationTests.swift`, `LocalizationTests.swift`, `iPhoneProductionRenderingTests.swift`, `Localizable.xcstrings` et `Aevora.xcodeproj/project.pbxproj`.
  - Preuves hors Git dans `scratch/phase07/interactive/`, `scratch/phase07/completion/{before,after,final,selected-controlled,selected-references,checks}/` et ébauche `make_gallery.py`.
- **Modifications utilisateur préexistantes préservées :**
  - Les **16 modifications indexées** dans `AevoraWidgets/Assets.xcassets/` sont restées strictement intactes tout au long de l’intervention (`git diff --cached AevoraWidgets | shasum -a 256` = `8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).

---

## 2. Finalisation technique (`IPAD-001` & `IPAD-002`)

### Ce qui a été complété et vérifié

1. **Navigation adaptative & cohérence iPadOS (`ContentView.swift`, `SettingsScreen.swift`, `HistoryScreen.swift`) :**
   - Conservation de `TabView` `.sidebarAdaptable`, du coordinateur de scène unique et du moteur partagé `TimerSessionModel` / `TimerRuntime` / `CalendarCoordinator`.
   - Passage des **Réglages (`SettingsScreen.swift`)** en véritable `NavigationSplitView` natif sur iPad (`width >= 760 && !dynamicTypeSize.isAccessibilitySize`), avec sidebar à catégories (`Personnalisation`, `Intégrations`, `Informations`), recherche live et panneau de détail `.grouped`, avec repli automatique vers `mobileSettings` en largeur compacte (`375×553`) et en grand texte (`AX3–AX5`).
   - Suppression des doubles barres de navigation lors de l’ouverture de `HistoryScreen` depuis *Réglages → Données et export → Consulter* via `embedsInNavigationStack: false`.

2. **Continuité Focus, préparation & brouillon (`FocusScreen.swift`) :**
   - Préservation de l’identité structurelle du champ `UITextField` de saisie libre (`preparationView(isDesktopPanel: false)`) à travers les transitions `1032 → 640 → 375 → 1032` (test automatisé `inlinePreparationRetainsItsTextInputAcrossWindowWidths()`).
   - Conservation du cadran signature 300°, du démarrage immédiat en une action, de la préparation latérale facultative et de l’accessoire de session sans duplication de moteur ni de persistance.

3. **Inspecteur natif Tâches & Historique adaptatif (`TaskQueueScreen.swift`, `HistoryScreen.swift`) :**
   - Surlignage visuel de la ligne actuellement inspectée (`isInspected`) dans `TaskQueueScreen`.
   - Suppression du bouton redondant `Terminé` lorsque le détail est poussé via `.navigationDestination` en largeur compacte (`showsCloseButton: false`), tout en le conservant pour `.inspector` et `.sheet`.
   - Raccourci clavier `.onKeyPress(.escape)` pour fermer l’inspecteur natif iPad, plus `.hoverEffect(.highlight)` sur les filtres, lignes de tâches, présélections, boutons de contrôle et sessions d’historique.
   - Disposition côte à côte de la répartition par projet et des estimations de tâches dans `HistoryScreen` aux largeurs iPad (`hasWideMobileOverview && !dynamicTypeSize.isAccessibilitySize`), avec repli vertical en compact et `AX3–AX5`.

4. **Multifenêtre & continuité d’état :**
   - Vérification sur captures interactives (`two-scenes-shared-running-session`, `two-scenes-shared-paused-session`, `native-two-windows-distinct-drafts`) de la présence de deux scènes iPad distinctes partageant la même session active (`TimerSessionModel`) tout en conservant des brouillons locaux indépendants.

---

## 3. Revue indépendante technique & artistique (par rapport à `DesignLab`)

L’examen des captures `c87bada` et des rendus contrôlés a mis en évidence cinq défauts concrets qui ont tous été corrigés :

1. **Éjection d’immersion iPad vers la mise en page iPhone corrigée (`FocusScreen.swift`) :**
   - *Défaut observé :* Activer l’immersion sur iPad faisait basculer `usesPadWorkspace` vers la colonne mobile 460 pt dans un `ScrollView`.
   - *Correction :* L’immersion reste désormais dans `padWorkspace`, avec une scène centrée dédiée : barre haute `statusPill` + pilule flottante `Quitter l’immersion` (`.aevoraFloatingChrome(in: Capsule())`, `.hoverEffect(.highlight)`), cadran agrandi (`prominence: 1.55`), mention discrète `Échap pour quitter l’immersion` et contrôles proportionnés.

2. **Méga-pilule 480 pt empilée sur iPad corrigée (`FocusScreen.swift`) :**
   - *Défaut observé :* En session active ou pause, `controls(fullWidth: true)` imposait une pilule pleine largeur de 480 pt empilée verticalement, déséquilibrant la composition iPad par rapport aux références `DesignLab`.
   - *Correction :* En contexte large iPad (`!isWide ? true : false` -> `fullWidth: !isWide`), un `ViewThatFits(in: .horizontal)` compose `[Pause/Reprendre] [+5 min] [Terminer]` côte à côte, avec repli propre sur 2 lignes uniquement si l’horizontale devient trop serrée (ex. 834 pt en allemand), sans toucher à la mise en page fixe iPhone.

3. **Césure 2 lignes de « Profils et pause » sur iPad 11" portrait corrigée (`FocusScreen.swift`) :**
   - *Défaut observé :* Dans le panneau latéral de 320 pt sur `834×1210` (`iPad Pro 11-inch`), « Profils et pause » passait sur deux lignes en regard de « 5 min ».
   - *Correction :* `.lineLimit(1)` + `.minimumScaleFactor(0.82)` sur les deux libellés de la carte profils/pause ; vérifié sur simulateur et rendu `pad-focus-ready-portrait-11.png`.

4. **Section « Minuteur » dupliquée dans la sidebar Réglages iPad supprimée (`SettingsScreen.swift`) :**
   - *Défaut observé :* La sidebar `padSettings` répétait les steppers *Concentration / Pause* juste à côté du panneau *Minuteur et cycles* déjà ouvert par défaut, allongeant la liste jusqu’à faire glisser le dernier élément sous l’accessoire de session en bas d’écran.
   - *Correction :* Suppression de la section `Minuteur` redondante dans `padSettings` (comme sur macOS), permettant à toutes les catégories (`Personnalisation`, `Intégrations`, `Informations`, y compris `Bien démarrer`) de respirer nettement au-dessus de l’accessoire actif.

5. **Hiérarchie des indices clavier affinée (`FocusScreen.swift`) :**
   - Attenuation visuelle (`palette.textTertiary`), suppression du libellé doublon en état `hasPendingCompletion`, et ajout de `↑/↓ Durée` lorsque la durée est ajustable (`isFocusDurationAdjustable`).

---

## 4. Matrice de validation post-dernière modification (`SettingsScreen.swift`)

> Toutes les preuves ci-dessous ont été **ré-exécutées après la dernière modification de code**.

### 4.1 Compilations, tests automatisés & vérifications système

| Contrôle | Périmètre | Résultat | Artefact / Référence |
| --- | --- | --- | --- |
| `xcodebuild test` (Xcode) | `iPad Pro 13-inch (M5)`, iOS 27.2 | **234 / 234 réussis** (`0` échec, `0` ignoré, 190 nœuds / 54 param.) | `evidence/ipad-tests.json` |
| `xcodebuild test` (Xcode) | `My Mac`, macOS 27.2.1 | **234 / 234 réussis** (`0` échec, `0` ignoré) | `evidence/mac-tests.json` |
| `swift test --disable-sandbox` | `AevoraCore` (SwiftPM) | **131 / 131 réussis (19 suites)** | `evidence/swiftpm.log` |
| `BuildProject` Xcode | Debug `iPad Pro 13-inch (M5)` | **Succès** (`0` erreur) | `BuildProject-Log-20261201-231655.txt` |
| `XcodeListNavigatorIssues` | Workspace Xcode | **0 issue / 0 warning** | Vérifié après build final |
| Release iOS signée | `generic/platform=iOS` | **BUILD SUCCEEDED**, `codesign --verify --deep --strict` OK, `0` warning code (seul 1 warning préexistant `WidgetBackground` sur les assets widget utilisateur indexés), version `2.0 (4)` | `evidence/release-ios.log` |
| Release macOS signée | `generic/platform=macOS` | **BUILD SUCCEEDED**, `codesign --verify --deep --strict` OK, `0` warning code (seul 1 warning préexistant `WidgetBackground` sur les assets widget utilisateur indexés), version `2.0 (4)` | `evidence/release-macos.log` |
| Stripping Release (`strings`) | Binaires Release iOS & macOS | **`0` symbole/chaîne** `DesignLab`, `LabPadAdaptive`, `AEVORA_ISOLATED`, `PHASE06_RENDERS` | Vérifié en sortie `release-*` |
| Parité app / widget | `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift` | **Identiques octet pour octet** (`cmp -s` + `ci_post_clone.sh`) | `evidence/ci_post_clone.log` |
| Localisations 7 langues | `fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans` | **`0` manquante** sur `Aevora/Localizable.xcstrings` (742 clés), `Aevora-InfoPlist` (4), `AppShortcuts` (7), `AevoraWidgets/Localizable` (37) ; `3` `NSHumanReadableCopyright` préexistantes inchangées sur `AevoraWidgets/InfoPlist` | `evidence/localization.log` |

*Nouveaux tests de non-régression ajoutés dans `AevoraTests/iPhoneProductionRenderingTests.swift` :*
- `inlinePreparationRetainsItsTextInputAcrossWindowWidths()` — garantit la conservation du `UITextField` actif et de son brouillon sur `1032 → 640 → 375 → 1032`.
- `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression()` — vérifie par rendu `UIHostingController` + OCR `Vision` l’immersion iPad (`Quitter`, `Suspendre`, `Terminer`), les réglages split iPad (`1032×1360` : `Minuteur et cycles`, `Cycles personnalisés`, `Personnalisation`) et le repli mobile (`390×844` : `À ton rythme.`).

---

### 4.2 Typologie claire des preuves visuelles

- **A. Captures interactives simulateur isolé (`interactive/`, suite `AEVORA_ISOLATED_*` sur `iPad Pro 13-inch (M5)` & `11-inch (M5)`) :**
  - *Post-revue finale (`post-*`) :* Focus prêt (`Profils et pause` sur 1 ligne), Focus actif (contrôles horizontaux proportionnés), Immersion iPad dédiée + sortie via pilule flottante `Quitter l’immersion`, Tâches peuplées + menu contextuel + inspecteur `.inspector` natif + Historique iPad, Réglages `NavigationSplitView` épurés (toutes catégories sans chevauchement avec l’accessoire actif) et ouverture de l’Historique depuis *Données et export* sans double barre de navigation.
  - *Recettes Sol conservées (comportements inchangés) :* `AX3`/`AX4`/`AX5` compacts défilants, mode sombre compact, cycle pause et reprise, fin de session sauvegardée sans doublon dans l’Historique, création de projet modal, édition de tâche sauvegardée, continuité détail/saisie `1032 ↔ compact` et deux fenêtres partageant la session active (`two-scenes-shared-*`).
- **B. Rendus contrôlés UIKit (`controlled/`, 16 PNG exportés depuis `ipad-tests.xcresult`) :**
  - `pad-focus-ready-portrait-11.png`, états du cadran `ready`/`active`/`suspended`/`recovery*`, `pad-focus-pending-save-dark.png`, `pad-focus-immersion-dark.png` (refait), `pad-focus-{ax3,ax4,ax5}-de-dark.png`, `pad-tasks-populated.png`, `pad-history-overview.png`, `pad-history-sessions-dark.png`, `pad-settings-dark.png` (ré-exporté post-épuration sidebar).
  - *Note transparence :* Dans les rendus contrôlés UIKit où SwiftUI fixe `.environment(\.locale, Locale(identifier: "fr"))` sans modifier `Locale.current` du processus test, `CloudSyncService.syncState.shortStatus` affiche `Disabled` (processus simulateur en anglais), alors que l’application lancée dans la langue système du client utilise `String(localized:)` normalement.
- **C. Références `DesignLab` approuvées (`references/`, 4 PNG `#if DEBUG`) :**
  - `reference-pad-designlab-wide.png`, `reference-pad-designlab-compact.png`, `reference-designlab-focus-ready-{light,dark}.png`.
- **D. Previews Xcode :** utilisées ponctuellement en phase exploratoire ; non comptabilisées comme captures interactives.
- **E. Validations physiques :** **AUCUNE exécutée sur matériel réel dans ce lot.**

---

## 5. État honnête de `IPAD-001` et `IPAD-002` & réserves ouvertes

Conformément aux règles du projet, ni `IPAD-001` ni `IPAD-002` ne sont marqués `Validé` :

- **`IPAD-001` (Composer la navigation et les domaines iPad) :** **Implémenté — validation physique et multitâche système complet restante.**
- **`IPAD-002` (Achever clavier, pointeur et multitâche iPad) :** **Implémenté — validation clavier matériel, pointeur/trackpad, Stage Manager multi-apps et VoiceOver humain restante.**

### Validations restant explicitement ouvertes (hors périmètre simulateur)

1. Essai manuel sur **iPad physique** : tactile réel, gestion mémoire/énergie prolongée, orientation dynamique continue en main.
2. **Clavier matériel, trackpad et survol pointeur réels** (`Cmd+Return`, `Cmd+R`, `Échap`, flèches `↑/↓`, navigation `Tab`, `.hoverEffect(.highlight)`).
3. **Multitâche système réel complet** : Split View multi-apps, Slide Over, Stage Manager avec redimensionnement continu et écran externe.
4. **VoiceOver humain complet** sur iPadOS (annonces cadran, inspecteur `.inspector`, `NavigationSplitView` Réglages, tableau/heatmap Historique).
5. Réserves antérieures phases 04–06 & Phase 08 non engagée : Taptic Engine physique `IOS-003`, `MenuBarExtra` physique macOS, mesures énergie Release, CloudKit / Live Activities / Widgets signés (`TEST-003` / `SYS-001..003`).
