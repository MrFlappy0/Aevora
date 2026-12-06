# Aevora — Phase 12 · Ultimate Quality Review (`POLISH-001`, `POLISH-002`, `B09`)

- **Date :** 2 décembre 2026
- **Branche :** `transform/quiet-sophistication`
- **Version produit :** `2.0 (4)` (inchangée)
- **Commits Phase 12 :** `cf60171` (`POLISH-001`), `c79e253` (`POLISH-002` + `B09`), `1c7121b` (locale Mini Player), `7799256` (`AevoraUITests` macOS)

---

## 1. Périmètre & protection des actifs utilisateur

Cette phase réalise la grande revue globale technique, fonctionnelle, ergonomique et artistique d’Aevora sur l’ensemble des plateformes (**iPhone**, **iPadOS**, **macOS**, **Menu Bar**, **Mini Player**), des intégrations Apple (`SYS-001`–`SYS-004`), de l’architecture, des performances, de l’accessibilité (`AX3`–`AX5`) et des 7 langues.

- **Conservation stricte des 16 modifications utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` : empreinte vérifiée avant et après chaque commit (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), sans altération des ressources ni suppression artificielle du warning `WidgetBackground`.
- **Statut honnête conservé :** `POLISH-001` et `POLISH-002` passent à **Implémenté — campagne physique `R1`–`R7` & relecture linguistique humaine restantes**. Aucune recette matérielle ou humaine inaccessible dans l’environnement n’est déclarée validée.

---

## 2. Défauts identifiés & résolus en Phase 12

| ID | Gravité | Domaine | Constat | Résolution | Preuve |
| --- | --- | --- | --- | --- | --- |
| **D01** | P1 | iPadOS / Cadran (`DurationDial.swift`) | 2 avertissements runtime `Invalid frame dimension (negative or non-finite)` dans `iPhoneProductionRenderingTests` lors d’une passe `UIHostingController` à géométrie nulle | Garde explicite de dimensions finies `> 0` avant tracé/positionnement dans `DurationDial.swift` (`cf60171`) | `0` warning runtime dans `AevoraTests` sur macOS, iPadOS et iPhone |
| **D02** | P1 | Accueil guidé & explications (`POLISH-002`, `B09`) | Absence d’accueil guidé facultatif/rejouable sans retarder le premier focus ; explications CSV vs JSON, archive iCloud vs projection distante, titres privés et arrêt forcé insuffisamment regroupées | Création de `OnboardingGuideView.swift`, accès ignorable/rejouable depuis `FocusScreen` et `SettingsScreen` (*Bien démarrer*), cartes explicatives `BackupScreen`/`CloudSyncScreen` et aide widgets/Control Center `B09` différenciée (`c79e253`) | `DesignSystemTests`, `LocalizationTests`, rendus `onboarding_guide_*`, `controlled-onboarding-guide-*`, `pad-onboarding-guide-dark` + OCR |
| **D03** | P2 | Design System & Localisation (`POLISH-001`) | Derniers `Color.clear` / `.ultraThinMaterial` directs, couleurs de secours hors `AevoraPalette` et formatages sans `Bundle.aevoraLocalized(for: locale)` dans plusieurs sous-vues | Harmonisation `AevoraApp.swift`, `ContentView.swift`, `FocusScreen.swift`, `HistoryScreen.swift`, `MenuDailySummary.swift`, `MenuPreparationView.swift`, `RemoteSessionView.swift`, `SettingsScreen.swift` (`cf60171`) | `0` hit hors Design System sur les surfaces ciblées ; 7 langues vertes |
| **D04** | P2 | macOS Mini Player (`MenuTimerView.swift`) | `MiniTimerView.compactSubtitle` utilisait `presentation.compactStatusDescription` (`.current`) au lieu de `compactStatusDescription(locale: locale)` — mélange « Paused · Préparer u… » détecté à l’inspection OCR | Passage explicite de `locale: locale` à `MenuTimerView.swift:447` (`1c7121b`) | OCR vérifié sur `mini_compact_light.png` / `mini_compact_dark.png` : « En pause · Préparer u… » |
| **D05** | P2 | Tests UI macOS (`AevoraUITests.swift`) | Restauration AppKit multi-fenêtres après lancements `xctrace` externes et requête `taskField` sans `.firstMatch` | Ajout `-ApplePersistenceIgnoreState YES` sur macOS et `.firstMatch` dans `taskField(in:)` (`7799256`) | `AevoraUITests` macOS `2/2` verts |
| **D06** | P2 | iPadOS XCTest (hors code prod) | 2 avertissements `Invalid frame dimension (negative or non-finite)` persistants en fin de suite iPad | Diagnostic log confirmant 100 % côté synthèse d’événement `AevoraUITests` (`Synthesize event` / `kAXErrorServerNotFound`) après fermeture clavier ; `0` occurrence dans `AevoraTests` ni dans le code production | `/tmp/aevora-p12-final-ipad.log` |
| **D07** | P3 | Widgets / Assets | Warning compilation `WidgetBackground` | Lié aux 16 ressources utilisateur indexées ; conservé intact par contrainte stricte | `git diff --cached` inchangé (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`) |

---

## 3. Matrice de validation post-dernière modification (`7799256`)

- **macOS (`My Mac`, macOS 27.2.1)** : **314 / 314** résultats `.xcresult` (`237/237` tests dont `235` Swift Testing + `2` `AevoraUITests`), `0` échec, `0` ignoré, `0` warning runtime.
- **iPadOS (`iPad Pro 13-inch (M5)`, iOS 27.2)** : **315 / 315** résultats `.xcresult` (`238/238` tests dont `236` Swift Testing + `2` `AevoraUITests`), `0` échec, `0` ignoré, `0` warning dans `AevoraTests` (`2` warnings transitoires `AevoraUITests` `Synthesize event`).
- **iPhone (`iPhone 18 Pro`, iOS 27.2)** : **314** réussis, **1** ignoré volontairement (`ipadImmersionStageAndSplitSettingsAdaptWithoutRegression`), `237/238` tests, `0` échec, `0` warning runtime.
- **SwiftPM (`AevoraCore`) Debug & Release** : **146 / 146** tests dans 20 suites (`1,149 s` Debug / `1,060 s` Release), `0` échec.
- **Benchmarks 50 000 sessions (`-c release`, `HistoryPerformanceTests`)** : `HISTORY_BASELINE` **370,19 ms** médiane (`368,05–375,71 ms` vs `450,21 ms` pré-Phase 09), CSV **201,71 ms** (`4 140 044` o vs `294,31 ms`) ; `PHASE09_HISTORY` (`0 / 1k / 10k / 50k`) agrégats `0,09 / 8,42 / 68,37 / 328,44 ms`, CSV `0,0004 / 6,74 / 63,51 / 314,55 ms` (`4 540 044` o) ; `PHASE09_BACKUP` 50k (`18 444 935` o) encodage `147,51 ms`, décodage `138,15 ms`, `CloudMerge.merge` **96,40 ms** (vs `235,84 ms` pré-Phase 09).
- **Profilage `xctrace` Mac isolé (Debug, M5 Pro `Mac17,9`, macOS 27.2.1)** : repos `6 s` (`0` ligne `SwiftUI Updates`, `0,1 %` CPU, `101,2 Mio` RSS) ; actif `aevora://start?minutes=25` `6 s` (`868` lignes `SwiftUI Updates` vs `58 230` pré-Phase 09, `4,00 ms` CPU total / `3,00 ms` Thread Principal, `3,0 %` CPU `ps`, `119,4 Mio` RSS).
- **Release signées (`generic/platform=macOS` & `iOS`)** : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` (`CODESIGN_MAC_OK`, `CODESIGN_IOS_OK`), version **`2.0 (4)`** `.app` + `AevoraWidgets.appex`, **`0` hit** `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, **`0` warning code** (`1` préexistant `WidgetBackground`).
- **Parité & 7 langues** : `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`), `cmp -s AevoraDesignTokens.swift` OK ; 5 catalogues `.xcstrings` (`886` clés : `826 + 4 + 7 + 46 + 3`) à `0` clé manquante/`new` sur les 6 langues cibles (`en/vi/es/nl/de/zh-Hans`), `fr` complet (`2` entrées auto-normalisées `state: "new"`).
- **Galerie Bureau hors Git** : `~/Desktop/Aevora 3.0 — Ultimate Quality Review/` (`308` fichiers dont `295` PNG répartis en 13 dossiers thématiques + `Preuves techniques/` + `index.html`, `FINAL_REVIEW.md`, `VALIDATION_REPORT.md`, `CAPTURES.json`, `SHA256.json`) + `~/Desktop/Aevora 3.0 — Ultimate Quality Review.zip` (`132 Mio`, vérifié `unzip -tq`).

---

## 4. Point de reprise pour la Phase 13 (`RELEASE-001`, `RELEASE-002`, `CI-002`)

La phase 13 **n’est pas engagée**. Prérequis restants avant toute livraison ou incrément de build :
1. Exécuter la campagne physique & humaine **`R1`–`R7`** consignée dans [VALIDATION.md](../VALIDATION.md).
2. Inspecter directement la configuration serveur Xcode Cloud / App Store Connect (`CI-001`) et relever les compteurs de build (`VERSION-001`).
3. Obtenir l’autorisation explicite du propriétaire avant d’engager `RELEASE-001` / `RELEASE-002` / `CI-002`.
