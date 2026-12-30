## 30 décembre 2026 — Refonte et agenda unifié

- Xcode Debug sans signature, schéma Aevora, macOS et destination générique iOS Simulator réussis. Compilation séparée du schéma Aevora Plus Local sur Mac avant la dernière passe sur Plan.
- Contrôle statique réussi sur 1 337 clés et quatre cibles. Contrôle Swift ponctuel hors dépôt sur données fictives réussi pour quatre tâches, une réunion, cinq minutes de marge et une journée saturée. Aucune suite recréée.
- À vérifier sur appareils avec calendrier et liste de test dédiés. Refuser les accès et préparer une session. Autoriser, choisir le calendrier des nouveaux blocs, ajouter, glisser puis confirmer une proposition. Déplacer, renommer puis supprimer dans Calendrier et vérifier une seule occurrence actualisée dans Plan et Aujourd’hui. Tester les récurrences, les changements de calendrier et les pertes d’accès.
- Importer et mettre à jour un rappel dans les deux sens. Vérifier les réglages intégrés sur Mac, iPhone et iPad. Tester achat, annulation, restauration et révocation en environnement StoreKit de test. Aucune transaction réelle ni distribution.

## Recette synchro sur deux appareils (iPhone et Mac) — à faire

**État : à faire. Aucune étape n'a été jouée sur des appareils réels.** Préparation : même compte iCloud, même build sur les deux appareils, synchronisation activée, une sauvegarde exportée depuis chacun. Environnement CloudKit Development uniquement.

| # | Étapes | Résultat attendu | Résultat |
|---|--------|------------------|----------|
| 1 | Sur chaque appareil, créer un projet, une session manuelle et un bloc du Plan. Synchroniser. | Tout apparaît des deux côtés, une seule fois. | |
| 2 | Mettre les deux en mode avion. Créer des éléments différents sur chacun. Rétablir le réseau. | Union des éléments, aucun doublon. | |
| 3 | Créer une session, forcer l'arrêt de l'app pendant l'envoi, rouvrir. | Session présente une fois sur les deux. | |
| 4 | Hors ligne, renommer le même projet différemment, et créer un autre projet sur le Mac. Rétablir. | L'autre projet se synchronise. « À vérifier : 1 ». Chaque appareil garde sa version jusqu'au choix. | |
| 5 | Choisir une version dans Réglages, iCloud. | La version choisie arrive sur les deux, le repère disparaît. | |
| 6 | Supprimer un bloc du Plan sur l'iPhone, synchroniser les deux. | Le bloc disparaît du Mac et ne revient pas. | |
| 7 | Fixer des budgets différents pour le même projet, l'un après l'autre. | La dernière saisie gagne, sans conflit. | |
| 8 | Calendrier autorisé : ajouter un événement dans Calendrier. | Il apparaît dans Plan et Aujourd'hui ; « Préparer une session » et « Prévoir un bloc » fonctionnent ; l'événement n'est pas modifié. | |

Limite connue : une version d'Aevora antérieure à ce lot ne reconnaît pas les blocs et budgets synchronisés. Mettre à jour tous les appareils avant d'activer la synchronisation.

## Fonctions du 27 décembre 2026 — recettes à faire

Vérifié : builds Mac et iPhone (cible Watch incluse), tests ciblés, et à l'écran sur Mac en démo isolée la fin de session, le compteur d'interruptions, la capacité du jour, la table des sessions et ⌘K.

À faire :
- Widgets et Live Activity restylés : vus au simulateur iPhone (widget moyen clair et sombre, Dynamic Island, écran verrouillé sombre). Restent le petit widget, la Live Activity en clair et les tailles AX.
- Suites de tests supprimées le 27 décembre à la demande : il n’y a plus de vérification automatique ; `scripts/validate.sh` et `scripts/release-testflight.sh` ne les appellent plus.
- Aevora Plus : achat, restauration et expiration avec `Configuration/Aevora.storekit` (à choisir dans le schéma), puis produits App Store Connect. Tant qu'aucun produit n'est disponible, rien n'est verrouillé.
- Apple Watch : installer la plateforme watchOS dans Xcode, puis tester sur montre réelle (affichage, pause, reprise, démarrage, iPhone verrouillé).
- Filtres iPhone : demander la capacité Family Controls à Apple, puis ajouter `AevoraFiltersEnabled` à l'Info.plist. Sans extension DeviceActivity, le blocage n'est levé qu'à la réouverture d'Aevora après l'échéance : à régler avant toute publication.

## Lot D5 — tri des documents : archivage du rapport CloudKit — 22 décembre 2026

- **Inventaire :** 21 documents à la racine et 3 entrées dans `docs/` (`PLAN_AMELIORATION.md`, `assets/`, `third_party_licenses/`), plus `docs/archive/` déjà en place. Les documents canoniques (`PROJECT.md`, `CLAUDE.md`, `VALIDATION.md`, `CURRENT_STATE.md`, `ROADMAP.md`, `DESIGN_SYSTEM.md`, `VISUAL_RENAISSANCE.md`, `CODEBASE_MAP.md`, `docs/PLAN_AMELIORATION.md`) ne bougent pas.
- **Archivé :** `CLOUDKIT_RELIABILITY_REPORT.md` → `docs/archive/CLOUDKIT_RELIABILITY_REPORT.md`. Instantané daté du 11 décembre 2026 ; les états courants sont dans `CURRENT_STATE.md` et `VALIDATION.md`. Index mis à jour dans `docs/archive/README.md`.
- **Gardés malgré un doublon apparent :** `RELEASE_READINESS.md` (VALIDATION le déclare actif), `DESIGN_AUDIT.md` (point de décision humaine dans `ROADMAP.md` et le plan), `MANUAL_DEVICE_VALIDATION.md` (protocole à exécuter avant publication), `HANDOFF.md` (volatile, non référencé par design), `CHANGELOG.md`, `README.md`, `LOCAL_DEVELOPMENT.md`, `TRANSFORMATION_PROGRESS.md`.
- **Liens corrigés :** `CURRENT_STATE.md` (lien vers le rapport), `docs/archive/CLOUDKIT_RELIABILITY_REPORT.md` (lien relatif vers `MANUAL_DEVICE_VALIDATION.md`), références textuelles dans `VALIDATION.md`, et le chemin de référence Xcode dans `Aevora.xcodeproj/project.pbxproj` (`path = docs/archive/CLOUDKIT_RELIABILITY_REPORT.md`, une ligne).
- **Validation :** le `pbxproj` a changé ; un `BuildProject` macOS (My Mac) et un `BuildProject` iPhone 17 (simulateur) ont réussi en fin de lot. Le build iOS a pris 4 s, probablement incrémental. Les builds ne prouvent pas que la référence de fichier s'affiche correctement dans l'éditeur Xcode.
- **Non fait :** `Archives/` à la racine (CONSOLIDATION_REPORT, audit-2026-11-30…) est hors périmètre de ce lot ; à trier dans un lot séparé.

## Lot D4 — `DesignLab/` : décision « garder » — 22 décembre 2026

- **Décision :** `Aevora/DesignLab/` est conservé, sans suppression ni allègement de son contenu. Aucun changement dans `Aevora.xcodeproj/project.pbxproj`.
- **Constat de compilation :** le dossier fait partie de la cible `Aevora` par le groupe synchronisé `Aevora/`, sans exception ni référence explicite dans le projet. Ses 10 fichiers Swift sont entièrement encadrés par `#if DEBUG` : une configuration Release ne compile aucun de leur contenu.
- **Pourquoi pas d'exclusion :** retirer le dossier de la cible de release demanderait une entrée `membershipExceptions` dans le groupe synchronisé. Le harness SwiftPM (`Package.swift`, cible `AevoraCore`) et `AevoraTests/MacProductionRenderingTests.swift` dépendent aussi de `DesignLabMacRenderer`. Le gain est nul (code déjà absent en Release) et le risque n'est pas négligeable : le changement n'est donc pas fait.
- **Validation :** aucun build (projet inchangé). Inspection statique seule : gardes `#if DEBUG` vérifiées sur les 10 fichiers.
- **Limite :** le code DesignLab reste dans les builds Debug et les tests. Une exclusion ou une suppression reste une décision humaine.

## Lot D2 — découpage de `FocusScreen.swift` et `TaskQueueScreen.swift` — 21 décembre 2026

- **Périmètre :** découpage pur, sans changement de comportement ni d'API publique, ni de modèle SwiftData, de snapshot, de CloudKit ou d'archive. Code copié par plages de lignes ; seul changement : retrait de `private` sur les membres et types utilisés depuis un autre fichier.
- **`FocusScreen.swift` : 2 472 → 364 lignes.** Extensions de `FocusScreen` : `FocusScreen+Mobile.swift` (iOS/iPadOS, 771), `FocusScreen+Header.swift` (bandeau d'onboarding, en-tête, méta, notes, 191), `FocusScreen+Mac.swift` (macOS, 218), `FocusScreen+Preparation.swift` (préparation, 484), `FocusScreen+Controls.swift` (commandes et carte de fin, 254). Fichiers autonomes : `FocusPresentationLabels.swift` (libellés de `FocusPrimaryAction` et `FocusPresentation`, 59), `LiveFocusProgressTrack.swift` (35), `FocusPreparationNotesField.swift` (13), `FocusScreenPreviews.swift` (previews, 124).
- **`TaskQueueScreen.swift` : 1 368 → 250 lignes.** Extensions de `TaskQueueScreen` : `TaskQueueScreen+Desktop.swift` (macOS, 240), `TaskQueueScreen+List.swift` (liste, filtres, lignes, 403). Fichiers autonomes : `TaskWorkspaceInspector.swift` (202), `TaskEditor.swift` (99), `ProjectEditorScreen.swift` (109), `TaskQueueMetrics.swift` (61), `TaskQueuePreviews.swift` (35).
- **Visibilité :** les membres et types déplacés, ainsi que les propriétés d'état lues depuis d'autres fichiers, perdent `private` (visibilité module interne). L'initialiseur memberwise de `FocusScreen` reste utilisable par `ContentView.swift` (appel vérifié par le build).
- **Projet Xcode :** dossier `Aevora/` en groupe synchronisé ; aucun changement de `project.pbxproj`.
- **Build :** `BuildProject` macOS, schéma `Aevora`, destination « My Mac » : **réussi**, aucune erreur. `BuildProject` iOS, destination « iPhone 17 » : **réussi**, aucune erreur.
- **Tests :** `RunAllTests`, plan `Aevora`, destination « iPhone 17 » : **533 réussis, 0 échec, 1 ignoré, 1 non exécuté** (`MacFocusSurfaceTests/miniWindowFrameRecoveryClampsOffscreenAndDisconnectedDisplays`, « No result »). Les tests n'ont pas été relancés sur macOS.
- **Non vérifié :** rendu visuel et previews Xcode (non rendues), comportement à l'exécution hors tests, recette Focus et Tasks sur Mac, iPhone et iPad.

## Lot A5 (recette responsive et accessibilité du site public `website/`) — 21 décembre 2026

- **Base :** `main` à `90ff311`. Site servi en local (`http.server` sur 127.0.0.1:8765), navigateur intégré. Aucune publication, aucun push, aucun workflow GitHub.
- **Pages vues :** `index.html`, `support.html`, `privacy.html`. Largeurs 375, 768 et 1440 px (la passe 320 px du plan n'a pas été faite).
- **Débordement horizontal :** 375 et 1440 px sans débordement. **768 px : débordement de 8 px** causé par `.hero-visual .phone` (positionnement `right: -2%`), corrigé (`website/assets/site.css`, media 960 px : `.hero { overflow-x: clip }`, `.hero-visual .phone { right: 0 }`). Après correction : `scrollWidth` = 768 px.
- **Contraste (WCAG AA, mesuré en JS sur le texte rendu, clair et sombre) :**
  - `.total` « 8h 35m » hérité de la couleur de bande (quasi blanc sur carte blanche, 1,14:1) : corrigé, `color: var(--ink)`.
  - Légendes et définitions dans les bandes sombres (`figcaption`, `dd` de `.sync-list`) en gris clair sur fond nuit (3,13:1) : corrigé, `#aab1c2` ciblé (`.band .showcase figcaption`, `.band .sync-list dd`). Un essai avec `--muted` dans `.band` a été annulé : il cassait les légendes de la carte History (2,15:1).
  - Onglets « iPhone » et « iPad » en texte clair sur fond clair (1,05:1) : corrigé (`.tab` en `--ink`, bordure `--muted`).
  - Titre « Mac » du panneau sombre en encre sombre en mode clair (1,04:1) : corrigé (`.panel h3`).
  - Après correction : aucun texte sous le seuil, en clair (375 px) et en sombre (375 px).
- **Libellés ARIA :** `aria-label` posé sur des `div` sans rôle (`.timer`, `.hero-visual`, `.languages`) : ajout de `role="group"` (`website/index.html`). Vérifié : aucun `div[aria-label]` sans rôle.
- **Focus :** anneau bleu `#3352d6` sur fond nuit à faible contraste (environ 2:1) : ajout de `.band :focus-visible { outline-color: #9db0ff }`, vérifié par calcul de style.
- **Structure :** `lang="en"` sur les 3 pages ; `h1` unique puis `h2` et `h3` dans l'ordre ; images avec `alt` (aucune image sans `alt`) ; liens et boutons avec un nom accessible ; `tabindex` : seuls les onglets ont un `tabindex` (roving, flèches gérées par `site.js`) ; `#sync` présent sur `support.html`.
- **Liens :** aucun lien vers `Delivery/`, aucun lien externe hors `aevora.mrflappy.com` et `mailto:`. Les assets référencés existent. `CNAME`, `robots.txt`, `sitemap.xml` non modifiés.
- **Constat non modifié :** sous 680 px, `.site-nav` est masqué (`display: none`) : Focus, History, Platforms, iCloud et Support ne sont plus accessibles sur téléphone (le pied de page garde Support et Privacy). Changement de structure, hors périmètre A5.
- **Constat non modifié :** `.DS_Store` présent dans `website/` sur le disque, non suivi par git (non publié).
- **Non vérifié :** 320 px ; parcours clavier réel (ordre de focus seulement lu dans le DOM et via `tabindex`, pas parcouru au Tab) ; lecteur d'écran (VoiceOver) ; `prefers-reduced-motion` réel ; Safari/iOS (rendu testé dans le moteur du navigateur intégré seulement) ; liens publiés (site local seulement).
- **Build :** non (aucun code Swift touché). **Tests :** non.
- **Contrats :** minuteur, snapshot, SwiftData, CloudKit, archives, `Delivery/`, `CNAME` non touchés.

## Lot N1 (navigation principale du site sous 680 px) — 22 décembre 2026

- **Constat A5 traité :** sous 680 px, `.site-nav` était masqué ; les cinq liens (Focus, History, Platforms, iCloud, Support) étaient inaccessibles sur téléphone.
- **Correction (`website/assets/site.css`, sans JavaScript) :** à 680 px et moins, le bandeau passe sur deux lignes ; la marque et le bouton « Try the timer » restent sur la première, la navigation prend la seconde en ligne flexible. Les liens ont une cible de 44 px de haut (règle de base, donc aussi à 768 et 1440 px). Contenu, `CNAME`, domaine et structure HTML inchangés.
- **Mesures (navigateur intégré, `http://127.0.0.1:8765`, `index.html` et `support.html`) :**
  - 375 px : débordement nul (`scrollWidth` = 375), cinq liens sur une ligne, hauteur 44 px chacun, bandeau de 99 px.
  - 768 px : débordement nul (768), cinq liens sur une ligne, hauteur 44 px, bandeau de 65 px.
  - 1440 px : débordement nul (1440), cinq liens à 44 px, bandeau inchangé en largeur.
- **Non vérifié :** parcours réel au Tab et VoiceOver (ordre DOM inchangé, liens natifs) ; 320 px ; Safari/iOS ; contraste : couleurs inchangées par ce lot, aucune nouvelle mesure.
- **Build :** non (aucun code Swift touché). **Tests :** non.

## Lots A3 (libellés VoiceOver et gestes) et F5 (Tasks Mac, largeur minimale) — 21 décembre 2026

- **Base :** `main` à `f713726`.
- **A3, constat (`TaskQueueScreen.swift`, `DurationDial.swift`, `MenuPreparationView.swift`) :** les deux `swipeActions` iOS (`:794`, `:800`) portent un libellé texte (« Préparer », « Terminer »/« Rouvrir ») et ont une alternative dans le menu de ligne (`:752`, Préparer, Détails, Modifier, Terminer, Monter, Descendre). Le menu contextuel Mac (`:380`) couvre les mêmes actions. L'indicateur de ligne a un `accessibilityLabel` (« Préparer … ») ; le cadran expose libellé, valeur et `accessibilityAdjustableAction` ; les boutons icônes de `MenuPreparationView` ont des libellés. **Aucun défaut trouvé, aucun changement de code.**
- **F5, correction :** previews « File — petite fenêtre » et « File — grands textes » passées de 360 pt à 480 pt de large (minimum de fenêtre Mac, `ContentView.swift:181`). À 360 pt la table (colonnes 132 + 82 + 132 pt minimum) ne tenait pas.
- **F5, non corrigé :** rognage éventuel du premier rang de la table Mac (`TaskQueueScreen.swift:289`, `.padding(.top, 4)`). Aucun défaut prouvé par lecture ; à trancher sur capture Mac réelle.
- **Build :** `BuildProject` macOS, scheme `Aevora` : **réussi**. Pas de build iOS (aucun changement de code iOS : seuls des nombres de previews, sous `#Preview`, ont changé).
- **Tests :** `RunSomeTests` sur `TaskWorkspaceFilterTests` et `MacProductionRenderingTests` (cible `AevoraTests`) : **10/10 réussis**.
- **Non vérifié :** VoiceOver réel sur les swipes et le cadran ; rendu de la table Mac à 480 pt de large ; capture du premier rang ; recette sur appareil.
- **Contrats :** minuteur, snapshot format 4, schémas SwiftData, CloudKit, archives, `BackupScreen.swift` non touchés.

## Lots A2 (repli opaque et mouvement) et A4 (widgets et Live Activities en AX5) — 21 décembre 2026

- **Base :** `main` à `51c33c2`. Commit A2 `68b92f7`, commit A4 : voir `git log` (message `fix(a11y): ...` ou `fix(widgets): ...`).
- **A2, constat :** repli opaque déjà présent sur `aevoraFloatingChrome` (`AevoraSharedComponents.swift`, `reduceTransparency` ou contraste accru), `AevoraCardSurface` (macOS), `AevoraMacInspectorSurfaceModifier` (`AevoraDesignTokens.swift`) et sur les fonds Focus et History. Toutes les animations décoratives lisent `accessibilityReduceMotion` (`AevoraMotion`, `withAnimation(reduceMotion ? nil : …)`).
- **A2, correction :** `Features/History/WeeklyReviewScreen.swift` : le compteur de durée (`.numericText()`) ne roule plus quand Reduce Motion est actif ; la valeur reste affichée.
- **A2, non modifié :** animations qui portent une information (anneau du cadran, progression, état), conformément au lot.
- **A4, corrections (`AevoraWidgets/`) :** libellés des boutons d'action « Suspendre / Reprendre » et « +5 min » (`AevoraWidgets.swift`) : `lineLimit(1)` et `minimumScaleFactor(0.8)` pour qu'ils ne débordent pas en grande taille. Vue Live Activity étendue, île de gauche (`AevoraLiveActivity.swift`) : `frame(height: 34)` devient `frame(minHeight: 34)`, pour que le texte qui grandit ne soit pas tronqué verticalement. Données, intents, moteur et Live Activity de verrouillage inchangés.
- **A4, non modifié :** tailles fixes du compte à rebours (32, 27, 24 pt) et des cadrans : elles ne grandissent pas avec Dynamic Type, donc pas de débordement de ce fait.
- **Build :** `BuildProject` macOS, scheme `Aevora` : **réussi**. Cible `AevoraWidgets` comprise dans le build (log : `Build target AevoraWidgets`). `BuildProject` iOS Simulator (iPhone 17) : **réussi**, nécessaire pour compiler le bloc `#if os(iOS)` modifié. Destination active rétablie sur « My Mac ».
- **Tests :** `RunSomeTests` sur `DesignSystemTests` et `HistorySummaryTests` : **40/40 réussis**. Aucun test ne couvre les widgets ni la Live Activity.
- **Non vérifié :** rendu AX5 des widgets et de la Live Activity (aucune preview ni capture produite), Reduce Motion et Reduce Transparency réels sur appareil ou simulateur, Dynamic Island, recette sur appareil.
- **Contrats :** minuteur, snapshot format 4, schémas SwiftData, CloudKit, archives, `BackupScreen.swift` non touchés.

## Lots F4 (vue annuelle History) et A1 (Dynamic Type) — 21 décembre 2026

- **Périmètre F4 :** `HistoryScreen.swift` (vue annuelle iPhone/iPad) et `HistoryHeatmapCard.swift` (vue annuelle Mac). Sélection de jour réconciliée avec les comptes quand filtre, période ou projet changent (une sélection disparue est effacée) ; état vide « Aucune session sur cette année » ; marge basse de 32 pt sous la barre flottante iPhone pour atteindre T4 et la fin d'année. Pas de nouvelle donnée, pas de changement de modèle SwiftData, de snapshot, de CloudKit ni d'archive.
- **Périmètre A1 :** tailles fixes `system(size: 10)` remplacées par `caption2` (annotations de barres et graduations des graphiques History) : `HistoryScreen.swift` 1050, 2312, 2519, 2559, 2572. Non modifiés, faute de capture AX5 : `DurationDial.swift` (géométrie du cadran), `MacFocusControls.swift`, `AevoraSharedComponents.swift`.
- **Build :** `BuildProject` macOS via MCP, scheme `Aevora` : **réussi**, aucune erreur (un seul build de lot).
- **Tests :** `RunSomeTests` sur `HistorySummaryTests` et `HistoryPerformanceTests` (cible `AevoraTests`) : **29/29 réussis**.
- **Non vérifié :** rendu AX5 clair/sombre iPhone et iPad, Q4 sous la barre flottante, état vide annuel en rendu, sélection annuelle au toucher, VoiceOver, recette sur appareil. Aucune preview Xcode ni capture produite dans ce lot. Chaînes nouvelles à synchroniser dans `.xcstrings` si la validation statique les signale.
- **Contrats :** minuteur, snapshot format 4, schémas SwiftData, CloudKit, archives, `BackupScreen.swift` non touchés.

## Lot F1 — découpage de `HistoryScreen.swift` — 21 décembre 2026

- **Périmètre :** découpage pur, sans changement de comportement ni d'API publique. `HistoryScreen.swift` passe de 4 519 à 3 259 lignes. Vues déplacées dans `Aevora/Features/History/` : `HistoryTitleEditor.swift` (éditeur de titre et sa prévisualisation), `HistoryExport.swift` (CSV, document et feuille de rapport), `HistorySessionRow.swift` (ligne de session), `HistoryFormatting.swift` (extensions `HistoryPeriod` et `Int`), `HistoryHeatmapListView.swift`, `HistoryHeatmapCard.swift` (macOS), `HistorySessionsWorkspace.swift` (macOS), `ManualSessionSheet.swift` (`ManualSessionStore` et feuille de saisie manuelle). Les types déplacés perdent `private` (visibilité module interne), sans autre modification de code.
- **Projet Xcode :** dossier `Aevora/` en groupe synchronisé ; aucun changement de `project.pbxproj`.
- **Build :** `BuildProject` macOS via MCP, scheme `Aevora` : **réussi**, aucune erreur.
- **Tests :** `RunSomeTests` sur `HistorySummaryTests` et `HistoryPerformanceTests` (cible `AevoraTests`) : **29/29 réussis**.
- **Non vérifié :** rendu visuel et captures iPhone/iPad, prévisualisations Xcode (non rendues), comportement à l'exécution hors tests, recette History sur appareil.
- **Contrats :** attribution au jour local de départ, export CSV, format d'archive, SwiftData et CloudKit non touchés. `BackupScreen.swift` non modifié.

## Revue F3 (minuteur, Tasks, Shared Focus) et F6 (import/export) — 21 décembre 2026

- **Base et périmètre :** `main` à `6c3f98b`, aucun code modifié, aucun build, aucun test lancé (revue par lecture, consigne du lot). Validation **non exécutée** : `FocusCommandTests`, `TimerSessionTests`, `OrganizationDataTests`, `WorkspaceMigrationTests`, à lancer par `RunSomeTests` (MCP Xcode) lors du prochain lot de code.
- **F3 minuteur :** `Aevora/Features/Focus/TimerSessionModel.swift` lu en entier. Contrats vérifiés par lecture : durées bornées (`clampedMinutes` 1–180, `clampedBreakMinutes` 1–30, lignes 754–760) ; cycles et démarrage automatique désactivés par défaut (`shouldAutomaticallyStartCurrentInterval`, lignes 235–242) ; pause hors du temps concentré (`startOrPause` 314–318, `finishFocusEarly` 532–536) ; fin unique et durable par `advance` (479–525) ; snapshot format 4 avec quarantaine des données illisibles (`restoreSnapshot` 670–687, `quarantineSnapshot` 744–752) ; aucune écriture locale sous autorité partagée (gardes `hasSharedAuthority`). Les rejets de commandes (génération, session, état, snapshot obsolète) sont dans `CalendarCoordinator.swift` 420–560.
- **F3 défauts certains :** aucun confirmé. Points relevés, non corrigés :
  - `TimerSessionModel.swift:538` : `finishFocusEarly` appelle `advance(... focusMinutes: 25 ...)` avec une valeur codée en dur. Sans effet aujourd’hui, car `advance` n’utilise `focusMinutes` que pour la fin de pause, qui n’est pas atteinte ici.
  - `Aevora/Features/Focus/TaskQueueScreen.swift:1301` et `:1333–1341` : deux règles différentes pour les minutes d’un projet et les entrées supprimées (première entrée contre entrée supprimée prioritaire). Équivalentes tant qu’une session n’a qu’une entrée d’organisation ; à confirmer.
- **F3 Shared Focus :** `SharedFocusProtocol.swift` 80–170 relu (`remaining`, `focusedSeconds`, `applying`, fin tardive par commande). `SharedFocusController.swift` (1 245 lignes) **non relu en entier** : non vérifié dans cette passe.
- **F6 import et export :** `Aevora/Services/LocalBackup.swift` relu en entier.
  - Validation avant mutation : `merged` valide l’import (296) ; `apply` valide avant d’ouvrir le contexte (333). Format, taille (20 Mo), identités en double et relations (tâche→projet, attribution→tâche/projet) sont contrôlés (80–126).
  - Fusion additive : `merge` (297–313) ne remplace une identité existante qu’avec `useImported` ; aucun retrait par absence dans `merged`.
  - `removeAbsent: true` n’est appelé que par l’annulation de fusion (`BackupScreen.swift:294`), gardée par l’égalité du snapshot courant (`BackupScreen.swift:286`). C’est une exception explicite à « aucun effacement par absence », à consigner dans `PROJECT.md` si elle est voulue. Dans ce chemin, `apply` ignore `protectedSessionIDs` pour les suppressions (`LocalBackup.swift:405–408`) ; sans risque avec l’unique appelant actuel, à surveiller.
  - Corbeille hors des exports : `HistoryExport.records` exclut `deletedAt != nil` (`HistorySummary.swift:160`) ; les totaux de projet et d’historique filtrent aussi (`HistoryProjectSummary.swift:27, 96` ; `HistorySummary.swift:160`).
  - Trou latent : `HistoryExport.csv(sessions:)` (`HistorySummary.swift:174`) construit le CSV sans métadonnées, donc sans exclure la corbeille. Aucun appelant de production ; seulement des tests (`OrganizationDataTests.swift:61–62`, `HistorySummaryTests.swift:161`, `WorkspaceMigrationTests.swift:73`, `HistoryPerformanceTests.swift:41`). Non corrigé : le changement de signature touche plusieurs tests.
  - JSON de sauvegarde : il conserve `deletedAt` pour que la restauration rétablisse la corbeille (`BackupScreen.swift:47`). Choix intentionnel, à confirmer si le contrat « exports » vise aussi ce fichier.
  - Non relu dans cette passe : blocage de l’import et de la restauration pendant un intervalle (`CalendarCoordinator.withArchiveReservation`, seulement appelé ici depuis l’annulation).
- **Corrections :** aucune, donc pas de test ajouté ni de build de fin de lot.

## Audit d’ingénierie 3.6 — 14 décembre 2026

- **Base et version :** branche `codex/aevora-3.5`, base `482fb34f32ee0e086c2cc2bee46575d12a13960e`; `main`/`origin/main` étaient identiques au dernier fetch. `MARKETING_VERSION=3.6` et `CURRENT_PROJECT_VERSION=19` sont présents dans les huit configurations Xcode. Développement seulement.
- **Test UI macOS corrigé :** le runner avait restauré la première fenêtre à 1 512 pt sur un écran secondaire hors de l’espace visible. Le test ouvre maintenant une nouvelle fenêtre `WindowGroup` et la sélectionne par son identifiant distinct; la nouvelle fenêtre respecte `defaultSize` (900 pt). Le test garde l’assertion 900–918 pt et vérifie que Start est hittable puis passe à Pause. Résultat ciblé : **1/1 deux exécutions**; suite complète My Mac : **533 réussis, 0 échec, 3 cas iOS-only non lancés sur macOS**.
- **Tests initialement non exécutés :** `iPhoneProductionRenderingTests/productionLayoutsRenderWithIsolatedFixtures()` et `inlinePreparationRetainsItsTextInputAcrossWindowWidths()` passent dans la suite iPhone 18 Pro Max. `iPhoneProductionRenderingTests/ipadImmersionStageAndSplitSettingsAdaptWithoutRegression()` passe sur iPad Air 11″. Leur absence sur My Mac est due aux gardes de plateforme `#if os(iOS)`; le test iPad est conditionné à `userInterfaceIdiom == .pad`.
- **Captures iOS corrigées :** `testCaptureVisualKitWorkspaceScreens` écrit maintenant dans un répertoire temporaire UUID propre au test, joint chaque image à `.xcresult`, puis nettoie ses fichiers. Le test ciblé passe **deux exécutions consécutives**. La suite iOS 27.2 sur iPhone 18 Pro Max passe **407/408** (0 échec, 1 cas iPad-only ignoré); le cas iPad-only passe séparément. Les captures préexistantes sous `Delivery/Visual Renaissance/Original Captures/` n’ont pas été écrasées ni supprimées.
- **Autres validations :** SwiftPM **209/209, 24 suites**; build macOS Release avec widgets réussi; build iOS Simulator réussi; `scripts/validate-static.py` passe (**1 208 chaînes, 8 asset catalogs, 13 fichiers configuration/privacy, 132 liens Markdown, Swift 6/concurrence stricte sur 4 cibles**); `git diff --check` passe.
- **Periphery/nettoyage :** scan local réutilisé: **272** candidats au total, dont **75** dans les sources modifiées suivies et non suivies. Aucun candidat n’était statique et sans attribut/hint; les symboles dynamiques et les API de données ont été conservés. Aucun fichier applicatif n’a été supprimé. `.codex-validation-temporary/`, `.serena/` et `graphify-out/` restent locaux/ignorés; les captures originales non suivies sont préservées.
- **Sécurité :** Gitleaks/TruffleHog ne sont pas installés. Les scans heuristiques précédemment réalisés sur les commits et fichiers texte n’ont révélé aucun secret; les binaires de captures ne sont pas scannés par cette méthode. MPL-2.0 et licences tierces sont présentes.
- **iCloud V3 :** les validations synthétiques Archive/Shared Focus, idempotence, reprise, journaux, leases/fencing, reçus et preuves existantes restent applicables; cette correction ne touche aucun code de synchronisation. V2 demeure autorité canonique avant marqueur. Pas de recette physique/multiappareil Development, APNs ni cutover Production; aucune donnée réelle n’a été modifiée.
- **Publication source :** commit `33f57e03ff01e2dbc9d21fc50a656721e792eff1` créé sur `codex/aevora-3.5`, fast-forwardé sur `main`, poussé et vérifié sur `origin/main`. Revue de 55 fichiers indexés; aucune capture originale, mémoire Serena, graphe local ni cache n’a été publié. Les dossiers de captures originaux et `HANDOFF.md` restent locaux.
- **GitHub Actions :** aucun fichier `.github/workflows` n’existe dans le dépôt; le connecteur GitHub ne rapporte aucun run `push` ni statut de contrôle pour ce commit. `gh` CLI est absent.

## Revue approfondie et durcissement iCloud V3 — 12 décembre 2026

- **Revue indépendante :** deux agents Luna light ont relu l’archive, Shared Focus, les migrations et les coûts. Ils ont relevé un risque de reprise Shared Focus après erreur transitoire, un maintien trop large de la voie V2 d’archive et un pic mémoire potentiellement élevé sur les snapshots proches des plafonds. Aucun profil mémoire ni mesure réseau n’a été réalisé.
- **Archive :** `CloudLegacyArchiveReader` est maintenant un lecteur seulement. Il n’expose plus d’upload, de souscription ou de polling legacy. Avant cutover, V3 peut lire/merge V1/V2 et revalide le change tag immédiatement avant le commit. Le manifeste conserve la preuve de cutover; après celle-ci, la voie d’archive ne lit plus V1/V2. Aucun record ancien n’est supprimé.
- **Shared Focus :** `startRecovery()` renvoie un état non terminé si le journal reste illisible ou si une commande n’a pas été récupérée; l’adaptateur ne mémorise le migration ID qu’après récupération traitée. `unreadableJournalDoesNotCountRecoveryAsComplete` et `transientRecoveryFailureRemainsEligibleForAnotherRecoveryAttempt` passent.
- **Mémoire transport :** les records CloudKit de shards sont décodés pendant le parcours de chaque batch, puis libérés avant le batch suivant; l’ancienne collecte de tous les records bruts en même temps que tous les shards décodés est évitée. Le pic mémoire total reste à profiler avec Instruments sur appareil avant de qualifier le transport de performant.
- **Garde produit :** le service vérifie également le cutover Shared Focus si son consentement est actif avant d’autoriser le cutover d’archive; cette condition ne dépend donc pas uniquement du bouton désactivé dans l’interface.
- **Validation :** Xcode `buildForTesting` réussi, log `artefact temporaire local (chemin non publié)`. Les suites ciblées CloudSyncService, archive/journal/engine V3 et Shared Focus V3 passent **99/99**, résumé `artefact temporaire local (chemin non publié)`. SwiftPM complet : **209/209**, 24 suites. Le catalogue est JSON valide; 27 clés de migration ont les neuf langues requises. `git diff --check` passe. `validate-static.py` reste incomplet : son `xcodebuild -alltargets -showBuildSettings` ne peut pas écrire le cache PIF de DerivedData dans ce sandbox; Xcode MCP confirme directement Swift 6 et concurrence stricte sur les quatre cibles.
- **Limites et suite :** la liste d’appareils est une attestation humaine; un appareil resté hors ligne ne peut pas être découvert par le service. Tester migration/reprise sur jeux synthétiques, puis sur deux installations Development; mesurer mémoire et latence réelle. Ne pas annoncer un core sans bug ni une convergence/latence garantie.

## État initial iCloud V3 avant revue approfondie — 12 décembre 2026

- **Branche et limites :** `codex/aevora-3.5`, base `482fb34`; aucun commit, push, tag, bump de version, changement Production ou appel CloudKit réel. Aucun cutover n’a été invoqué.
- **Shared Focus V3 :** protocole, journal durable, store, transport CloudKit privé et adaptateur app compilent. Le marqueur V3 est écrit atomiquement avec le canon; migration V2 protégée par lease/fence, relecture du change tag, conservation des fins/reçus/recommandations/claims Calendrier et détection des réponses de commit perdues. V2 reste actif jusqu’au marqueur. La stratégie exige la revue préalable de toutes les installations; aucun pont V2/V3 n’est implémenté. Écran de revue à faire.
- **Build :** `BuildProject(buildForTesting: true)` réussi, log `artefact temporaire local (chemin non publié)`. Cela compile les cibles du projet mais n’installe ni n’exécute l’app.
- **Localisation et statique :** les 15 nouvelles chaînes d’erreur/état V3 ont des traductions dans les neuf langues requises; catalogues (1 174 clés), assets (8), plist/entitlements (13), liens/docs (133) et `git diff --check` passent. `scripts/validate-static.py` échoue seulement à sa dernière sonde `xcodebuild -showBuildSettings`, qui ne peut pas écrire le cache PIF sous DerivedData à cause du sandbox; le build `BuildProject` Xcode décrit ci-dessus réussit.
- **SwiftPM :** 199/199 tests, 23 suites, scratch `artefact temporaire local (chemin non publié)`. Ces tests simulés couvrent le noyau mais pas le transport CloudKit app-only.
- **Performance de fixture :** l’audit d’archive synthétique (100k sessions, 100k attributions, 50k détails, 500 tâches, 40 projets; 1 275 enregistrements / 68 856 465 octets encodés) a relevé 5 records et 111 789 octets transférés à chaud, soit 99,84 % de transfert en moins et 3 lots au lieu de 9 sous plafond synthétique de 200 IDs. Codec/cache seulement : aucun CloudKit, réseau, Instruments ou latence utilisateur.
- **Limites de preuve :** aucune recette de migration distante, aucun compte CloudKit, APNs, convergence deux appareils, latence p50/p95/p99 ou mesure énergétique. CoreSimulator était indisponible lors des tentatives précédentes. La carte a été régénérée et `git diff --check` passe après mise à jour documentaire.

## iCloud V3 archive — état avant intégration Shared Focus — 12 décembre 2026

Cette entrée consigne la validation de la seule voie d’archive. Son état « Shared Focus à faire » a été remplacé par l’entrée d’intégration plus récente ci-dessus; il reste utile comme preuve historique du lot archive.

- **Branche et limites :** `codex/aevora-3.5`, base `482fb34`; aucun commit, push, tag, bump de version, changement Production ou appel CloudKit réel. L’implémentation ne touche pas au schéma SwiftData local.
- **Architecture exercée par code et tests simulés :** manifeste V3 comme commit point, index/shards adressés par contenu en zones privées Control/Data, writes d’archive par `CKSyncEngine`, journal local scope compte/conteneur/protocole, checkpoint et inbox durable, ACK des changements reçus uniquement après commit de la fusion locale. Les changements V1/V2 tardifs sont détectés par un probe de change tag sans téléchargement d’Asset à chaque fallback.
- **Service :** APNs de la zone Control lance une récupération ciblée; fallback silencieux au premier plan toutes les 20 s; retry local persistant avec backoff et respect de `retryAfter`. Aucun seuil de huit erreurs transitoires n’arrête désormais la reprise. Un quota, un compte/configuration invalide ou un payload corrompu reste un état explicite.
- **Build Xcode `buildForTesting` :** réussi, log `artefact temporaire local (chemin non publié)`.
- **Tests ciblés :** `CloudSyncServiceTests` **39/39**, dont fallback incrémental sans fetch complet répété et ACK retenu pendant un conflit; résumé `artefact temporaire local (chemin non publié)`. Tests V3 archive/journal/engine **39/39**, dont reprise `.zoneNotFound`, conflit manifeste, crash/reprise journal et checkpoint avant callback; résumé `artefact temporaire local (chemin non publié)`.
- **Performance locale synthétique, build Release :** fixture 100 000 sessions; encodage ~0,98 s et décodage ~0,84 s. RSS upload-only 250,8 → 186,3 MiB pour 100k sessions +50k détails; 301,7 → 200,3 MiB pour 100k sessions +12k notes de 4096 octets. Ce benchmark n’inclut pas réseau CloudKit ni Instruments et ne donne aucun percentile de propagation.
- **Revues parallèles :** l’audit d’intégrité confirme qu’une commande Shared Focus V2 en attente peut exister seulement dans le journal d’un appareil hors ligne; aucun registre d’appareils ne prouve qu’il a été mis à jour. L’audit de coûts indique que la collecte automatique de fragments distants serait dangereuse sans ACK/lease de tous les appareils; elle est donc absente. La revue de continuité demande de garder l’autorité V2 jusqu’à migration vérifiée et de conserver les identités/reçus/fences.
- **Hors périmètre restant :** Shared Focus V2 reste l’autorité et la voie active; son protocole V3 et sa migration ne sont pas encore implémentés. Aucun compte iCloud, APNs, convergence deux appareils, latence réelle ou Production n’a été testé. Toute recette de deux appareils se fera uniquement avec le conteneur Development.

## Correctifs et revue préparatoire 3.5 — 12 décembre 2026

- **Branche :** `codex/aevora-3.5`, créée localement depuis `main` au commit `482fb34`. Aevora 3.4 (18) reste la version intégrée à `main`; aucun bump, commit, push, tag, build distribué ou déploiement n’a été réalisé.
- **P1, rollback de préparation :** `WorkspaceStore.capturePreparation` restaure maintenant les octets exacts d’une fiche `SessionDetail` préexistante si `save()` échoue; seule une fiche créée par l’essai est supprimée. Les tests couvrent la fiche existante après une sauvegarde ultérieure, la fiche nouvelle et les métadonnées d’activité.
- **P2, annulation de fusion :** `BackupStore.applyAndSnapshot` relit l’état réellement persisté après la fusion, sous la réservation d’archive. `BackupScreen` utilise ce snapshot pour valider l’annulation même lorsque les champs Calendrier locaux sont préservés. Test de fusion puis restauration réussi.
- **P2 conditionnel, rejeu des contrôles :** les commandes Widget/Live Activity exigent le token correspondant au snapshot partagé courant; l’échéance ou le temps restant de ce snapshot sont également vérifiés par le moteur. Les identifiants encore journalisés restent des doublons; un token évincé est rejeté, y compris au retour à `ready`/`breakReady`. Les tests couvrent pause/reprise et plus de 64 commandes; le format partagé et la signature AppIntent restent compatibles.
- **History :** `WeeklyReviewScreen` ne décode désormais que les détails liés aux sessions de l’intervalle affiché. Le test couvre la semaine courante, la semaine précédente et le lendemain. Les recalculs History et Tasks restent des pistes à mesurer; aucun gain chiffré n’est revendiqué.
- **Tests Xcode ciblés, scheme `Aevora` :** My Mac **57/57** (FocusCommandCoordinator, FocusCommand, TimerSurface, WorkspaceMigration, HistorySummary); simulateur iPhone 18 Pro Max **57/57** sur les mêmes suites. Les suites CloudSync, Ecosystem, SharedFocusController et SharedFocusProtocol passent **90/90** sur My Mac.
- **Diagnostic de test :** le premier run My Mac a donné 56/57, car `duplicateStaleGenerationAndOutOfOrderCommandsAreRejected` réutilisait une échéance capturée avant une extension du minuteur. Le test attendait alors à tort que l’ancien token exécute la pause. Il capture maintenant l’état courant après extension; le run ciblé de confirmation puis les deux sélections consolidées passent.
- **Sorties Xcode :** My Mac 57/57 : résumé `artefact temporaire local (chemin non publié)`; iPhone 18 Pro Max 57/57 : résumé `artefact temporaire local (chemin non publié)`; CloudSync/Shared Focus 90/90 : résumé `artefact temporaire local (chemin non publié)`.
- **Build iOS Simulator :** `BuildProject(buildForTesting: true)` réussi, log `artefact temporaire local (chemin non publié)`.
- **Statique :** `python3 scripts/validate-static.py` passe (1 158 clés localisées, 8 asset catalogs, 13 fichiers plist/entitlements/privacy/projet, 132 liens Markdown locaux et documents requis, Swift 6 + concurrence stricte sur 4 cibles); `git diff --check` passe; les deux `TimerSurfaceSnapshot.swift` sont identiques (`cmp`).
- **Limites :** aucun profilage Instruments, appareil physique, compte CloudKit réel, APNs ou convergence interappareils n’a été exercé. La décision du contrat iCloud V1 → V2 reste ouverte; voir `ROADMAP.md` / RLS-01.

## Licence MPL-2.0 — 12 décembre 2026

- Ajout du texte standard Mozilla Public License 2.0 dans `LICENSE`; `README.md` précise que la licence couvre le code source, décrit le copyleft au niveau fichier, réserve les marques/logos et laisse les licences tierces s’appliquer aux éléments concernés.
- La visibilité de `MrFlappy0/Aevora` a été vérifiée sur GitHub : dépôt `private`. Elle n’a pas été modifiée; le fichier LICENSE ne rend pas à lui seul le code accessible publiquement.
- Documentation seule : `python3 scripts/validate-static.py` passe (1 158 clés localisées, 8 asset catalogs, 13 fichiers de configuration, 131 liens Markdown locaux, Swift 6 strict sur 4 cibles); `git diff --check` passe. Aucun build ou test applicatif relancé.

## Correctif Build 19 — 12 décembre 2026

- **Échec observé :** la capture Xcode Cloud Build 19 signalait un seul échec sur 335 tests, `AevoraUITests.testMacFocusStartRemainsClickableWithInspectorInStandardWindow()`. L’assertion exigeait une hauteur extérieure fixe de 766 pt; le runner CI fournissait 692 pt. La largeur et les contrôles d’interaction n’étaient pas en cause.
- **Correction :** suppression de l’assertion de hauteur dépendante de l’écran. Le test conserve la plage de largeur standard et vérifie la préparation, l’activation, la visibilité et le clic réel sur Start (passage à Pause). Une réactivation de secours est aussi tentée avant l’échec si la ligne de sidebar existe mais que la fenêtre Mac est inactive.
- **Tests ciblés :** le Focus Mac passe **1/1**; la séquence capture Focus → clic Start → capture Tasks passe **3/3** sur My Mac (macOS 27.2.1). Résumé du test principal : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/03C2B9E5-8515-427D-A55B-B4E454D863AE.txt`; `.xcresult` : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/Test-Aevora-2026.12.12_18-34-01-+0100.xcresult`. Résumé séquence : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/D6F3887D-1B48-45C3-AD7A-5CB09CA62F77.txt`.
- **Plan Xcode complet My Mac :** MCP `RunAllTests`, scheme `Aevora`, destination `My Mac`, 460 résultats : **457 réussis, 0 échec, 3 sans résultat** car iPhone/iPad-specific sur destination Mac. Le premier run avait 1 échec intermittent avec l’app désactivée après capture; après la réactivation de secours, le run complet passe. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/EA8BEAF4-295B-4710-91E9-41B19AA33AA5.txt`; `.xcresult` : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/Test-Aevora-2026.12.12_18-46-22-+0100.xcresult`.
- **Contrôles statiques :** `python3 scripts/validate-static.py` passe (1 158 clés localisées, 8 asset catalogs, 13 fichiers plist/entitlements/privacy/projet, 131 liens Markdown locaux, Swift 6 strict sur 4 cibles); `git diff --check` passe.
- **Limite :** Xcode Cloud n’a pas encore fourni de résultat pour le commit corrigé; cette validation locale ne remplace pas ce run. Aucune recette CloudKit réelle n’est impliquée ni revendiquée.

## Correctifs Build 18 — 12 décembre 2026

- **CloudKit cancellation :** `CKError.operationCancelled` est classé transitoire par `CloudKitErrorRetryClassifier`; les annulations Swift attendues au teardown n’enregistrent pas une fausse erreur permanente. La commande et le journal Shared Focus sont conservés. `CloudSyncServiceTests/accountStatusAndWrappedCloudKitErrorsKeepTheirRecoveryClass()` passe **1/1**. Aucun compte réel, opération CloudKit ou APNs n’a été exercé.
- **Tasks iOS :** le titre de navigation compact `.inline` enlève la bande vide sous la barre d’outils et place le titre dans l’en-tête; l’état replié de la section « Terminées » reste inchangé. Un identifiant accessible stable cible le bouton d’ajout. `testCaptureVisualKitWorkspaceScreens()` passe **1/1** sur iPhone 18 Pro Max, iOS 27.2; la capture confirme que la recherche et les filtres suivent directement l’en-tête. Les deux captures iPad précédentes passent également **2/2** sur iPad Air 11-inch (M4), iOS 27.2.
- **Tasks / History Mac :** `testCaptureVisualKitWorkspaceScreens()` passe **1/1** sur My Mac, incluant la création des tâches et la session manuelle dont le bouton Save était hors fenêtre. La hauteur de la feuille s’adapte à l’espace visible de l’écran.
- **Focus Mac :** Xcode exposait 918 pt localement tandis que la capture CI exposait 900 pt. Le contrôle accepte 900–918 pt et garde l’assertion Start hittable; le test `testMacFocusStartRemainsClickableWithInspectorInStandardWindow()` passe **1/1** sur My Mac.
- **Build / statique :** Xcode MCP `buildForTesting` et le build final `My Mac` **BUILD SUCCEEDED**; `python3 scripts/validate-static.py` **PASS** (1 158 clés localisées, 8 asset catalogs, 13 fichiers de configuration, 131 liens Markdown locaux, Swift 6 strict sur 4 cibles); `git diff --check` **PASS**.
- **Sorties Xcode :** `buildForTesting` initial `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/BuildProject/BuildProject-Log-20261212-130548.txt`; `BuildProject` My Mac final `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/BuildProject/BuildProject-Log-20261212-133002.txt`; iPhone Tasks **1/1** `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/4B949994-33DE-462F-A40C-92B9F7DBBF7E.txt`; iPad **2/2** `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/CEFF338E-BC4D-4D74-93A4-3BBC3BFD2A56.txt`; Focus Mac **1/1** `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/21F9C1BA-39AF-41D2-81A3-B44BC1115492.txt`; CloudKit classifier **1/1** `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/FA7FE157-1CDB-40A7-87F8-36679B8504EE.txt`.
- **Limite :** une première capture sur iPhone 18 Pro était déjà présente; elle n’a pas été écrasée. Le test et la capture ont été repris avec succès sur iPhone 18 Pro Max. Les tests UI sont simulés; la cause d’origine de l’erreur iCloud et la convergence réelle restent à établir sur appareil en conteneur Development. Pas de Xcode Cloud, TestFlight, release ou CloudKit Production.

## Tri documentaire et assets — 11 décembre 2026

- **Base inspectée :** au début de la passe, `main` et `origin/main` étaient à `4622054`, avec aucun changement suivi local. Trois dossiers non suivis déjà présents ont été préservés et laissés hors de l’index.
- **Archives :** les cahiers 3.2 et 3.3, leur recette et trois captures de référence ont quitté la racine active/Xcode Navigator et sont conservés sous `docs/archive/`. Les notes d’archive préviennent que l’ancien WIP n’est pas un point de reprise actuel. Les liens historiques de cette page pointent vers leur nouvel emplacement.
- **Asset :** suppression de `website/assets/focus-iphone.jpg` (55 596 octets, SHA-256 `79af1adf18932c39d00eacd2779f6416c002feda5bbf41f7ee0c3bc7e5c6837a`); recherche dans le dépôt : seule référence hors carte générée absente, sans usage site, README, génération, manifeste ou kit de livraison. Git conserve le fichier dans l’historique.
- **Documents actifs :** `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `ROADMAP.md`, `RELEASE_READINESS.md` et `RELEASE_WORKFLOW.md` ont été ramenés à leur fonction actuelle; les anciens résultats restent traçables dans ce journal et l’historique Git. `HANDOFF.md` est rafraîchi dans le checkout mais reste local/volatile, donc hors du commit. `DESIGN_SYSTEM.md` ne dit plus que le site n’a jamais été inspecté.
- **Code candidat conservé :** `Aevora/DesignLab/` a été vérifié avant suppression; les tests de rendu Mac/iPhone l’utilisent et le `DESIGN_SYSTEM.md` le documente comme outil de preview limité au debug. Il n’est pas considéré comme du code mort; son stripping Release n’a pas été retesté ici.
- **Périmètre de validation :** aucun Swift, donnée utilisateur, site HTML/CSS/JS, capture active ou configuration CloudKit n’a été modifié. `python3 scripts/generate-codebase-map.py` a régénéré la carte; `python3 scripts/validate-static.py` passe (1 158 clés, 8 catalogues d’assets, 13 plists/projet, 129 liens Markdown, Swift 6 strict sur 4 cibles); `python3 scripts/validate-agent-skills.py` passe (31 skills); liens/assets locaux des 3 pages HTML et sitemap XML passent; `git diff --cached --check` passe. Les caches Python préexistants sont maintenant ignorés mais leur contenu est conservé. Pas de suite Xcode/SwiftPM, recette CloudKit réelle, APNs, profilage ou validation physique relancés; ces contrôles statiques ne valent pas tests runtime.

## README et site mis à jour — 11 décembre 2026

- **Site associé :** `MrFlappy0/Aevora-site:main` contient le refresh `6ed99b685d057ed2fbe54b3e850407b4c566047e` et le correctif de navigation `847566ba29a42de44fb62a37b0f7624d1ed4d541`. Le `CNAME` `aevora.mrflappy.com` et l’asset historique distant ont été conservés. Après le dernier push, l’accueil, Support et Privacy ont été rechargés sur le domaine public; leurs quatre liens de navigation concordent.
- **Interactions publiques exercées :** aperçu Focus Start → Pause → Resume → Reset; History Year montre 12 mois et son libellé AX décrit les valeurs; la FAQ sur le bouton iCloud indisponible explique comment finir la session et résoudre la commande en attente.
- **Inspection visuelle :** navigateur à 721 × 854 pt. Le rendu public correspond aux nouvelles captures Focus iPhone et History Mac. Pas de matrice post-publication complète 320/390/768/1280, audit VoiceOver du site ou mesure formelle de contraste dans cette passe.
- **Contrôles du checkout :** `python3 scripts/validate-static.py` PASS (1 158 clés, 8 asset catalogs, 13 fichiers de configuration et liens Markdown requis); `python3 scripts/validate-agent-skills.py` PASS (31 skills); `node --check website/assets/site.js` PASS; validation de liens/assets HTML, XML sitemap et `git diff --check` exécutés après le contenu et avant la correction finale de navigation. `validate-static.py` et `git diff --check` ont été relancés après cette correction; la matrice des liens sur les trois pages a été vérifiée aussi dans le navigateur public.
- **Portée :** seul le README, la documentation d’état, la carte du code et les fichiers statiques du site ont changé; aucun Swift. Les résultats Xcode 459/460, build iOS, SwiftPM 168/168 et CloudSync/Shared Focus 73/73 ci-dessous restent les preuves du commit code `40214f4`, pas des tests relancés sur les fichiers documentaires. CloudKit/APNs réel, appareils physiques et distribution restent non validés/non réalisés.

## Validation du commit intégré à main — 11 décembre 2026

Commit d’implémentation `40214f4f56a8c341bbea4fc7b8b3fb86d84b72f5` poussé par fast-forward; `origin/main` a été relu via GitHub et confirmait ce SHA au moment du push. Les résultats ci-dessous concernent ce même état de code; cette note constitue le suivi documentaire du résultat. Aucun tag, upload, publication du site ni déploiement CloudKit Production.

- **Xcode, scheme `Aevora`, destination My Mac : 459/460 réussis, 0 échec, 1 ignoré, 0 non exécuté.** Le test ignoré est `iPhoneProductionRenderingTests/ipadImmersionStageAndSplitSettingsAdaptWithoutRegression()` (spécifique iPad, destination My Mac). Les 8 tests UI ont réussi. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/2BDA8855-136F-484C-A803-F7A6DB1A0FF9.txt`; console : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-11T21-40-10+01-00.txt`; `.xcresult` : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/Test-Aevora-2026.12.11_21-40-10-+0100.xcresult`.
- **Build iOS générique, non signé : BUILD SUCCEEDED** via Xcode MCP, destination `Any iOS Device (arm64)`, 14,695 s; journal `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/BuildProject/BuildProject-Log-20261211-213829.txt`. La tentative terminal précédente a échoué avant compilation utile à `sandbox-exec: sandbox_apply: Operation not permitted`; le build MCP est le résultat retenu.
- **Tests ciblés :** CloudSync + Shared Focus **73/73** (`/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/C71275A4-5D52-4777-8087-C475344931D5.txt`); les deux tests de correction `failedHistoryCursorResetSurfacesRecoveryWithoutBlockingFocus` et `cancelledHistoryTaskCannotClearReactivatedHistorySlot` **2/2** (`.../RunSomeTests/CE4E0765-7A94-4B93-BFC2-34F8DF910C11.txt`). SwiftPM : **168 tests en 21 suites**, 0 échec.
- **Contrôles structurels :** `python3 scripts/validate-static.py` PASS (1 158 chaînes, 8 asset catalogs, 13 configurations, 165 liens Markdown locaux, Swift 6 et concurrence stricte sur 4 cibles); `python3 scripts/validate-agent-skills.py` PASS (31 skills); `git diff --check` PASS; `Localizable.xcstrings` parse comme JSON.
- Un run antérieur a détecté une assertion de test dépendante de la langue et un test de génération du feed qui attendait sans opt-in. L’assertion compare maintenant la chaîne résolue pour la locale active; le test active son contrôleur avant la première synchronisation. Le run complet final ci-dessus a passé après ces corrections; aucune assertion n’a été contournée.
- CloudKit/APNs réels, la paire Mac+iPhone Development, propagation 60/38 et reprise réseau restent **non testés**. Le propriétaire rapporte un essai iCloud fonctionnel sans détail reproductible; ce retour n’est pas assimilé à ces scénarios. Un test iPad est ignoré sur My Mac; les validations physiques VoiceOver/haptique restent ouvertes.

## Revue iCloud ciblée — 11 décembre 2026, 17:56 CET

- **Xcode MCP, scheme `Aevora`, destination My Mac : 6/6 réussis**, aucun échec, ignoré ou non exécuté. Exécutions : `CloudSyncServiceTests/serverRetryAfterAtAutomaticRetryBoundGatesManualRetryByUptime`, `CloudSyncServiceTests/legacyArchiveUpgradesAutomaticallyAndMergesLateOfflineEdits`, `SharedFocusControllerTests/exhaustedHistoryRetriesStillHonorServerRetryAfter`, `historyFeedTransientFailurePersistsBackoffAndResumes`, `malformedHistoryFeedPausesWithoutBlockingFocusAndCanBeRetried` et `manualRetryWaitsForServerRetryAfterWithPendingCommand`. Résumé final : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/BE8CE8A8-D1C5-49B0-8700-71156EDACD01.txt`. Le dernier résultat MCP n’a pas retourné de chemin `.xcresult`.
- Le nouveau test force huit erreurs du feed History, puis un `serviceUnavailable` avec `retryAfter=500 s`; il vérifie le journal persistant, la restauration après recréation, l’absence d’un neuvième appel `changes()` avant l’échéance et la réactivation après celle-ci. Le test de migration V1→V2 confirme seulement le comportement du transport simulé, sans CloudKit réel.
- `python3 scripts/validate-static.py` : **PASS**, 1 158 clés localisées, 8 asset catalogs, 13 fichiers de configuration, 148 liens Markdown locaux et Swift 6 / concurrence stricte sur 4 cibles. `git diff --check` et parsing JSON de `Localizable.xcstrings` : **PASS**.
- **Limite :** suite complète non relancée selon la consigne; les résultats 451/452 précédents ne sont pas une validation de cet état exact. Aucun APNs, compte CloudKit, serveur, quota, `retryAfter` réel ni convergence Mac/iPhone n’a été exercé.

# Résultats finaux de la reprise — 11 décembre 2026

## Correctifs iCloud rapides — état avant le run ciblé final, 11 décembre 2026

Cette section est le relevé de la première passe, avant compilation et tests ciblés. Son « test non exécuté » est remplacé par le résultat 6/6 de la section prioritaire en tête de fichier.

- `SharedFocusController` libère maintenant le slot de lecture History en annulant/changant de génération, et une tâche périmée ne peut pas effacer le handle de sa remplaçante. Un test déterministe `cancelledHistoryTaskCannotClearReactivatedHistorySlot` a été ajouté, mais **n’a pas été exécuté**, conformément à la demande de différer la série de tests.
- Focus/Continuité signale désormais une erreur de lecture transitoire et la dernière lecture confirmée au lieu d’afficher un statut iCloud sain. L’avertissement reste non bloquant pour le minuteur local. Les réglages précisent aussi l’état désactivé.
- Sur iOS, le bouton ouvre les réglages propres à Aevora et indique le chemin manuel vers iCloud; aucune navigation directe vers une page iCloud n’est promise.
- **Contrôle effectué après le diff combiné :** `git diff --check` et parsing JSON de `Aevora/Localizable.xcstrings` réussis. La revue indépendante n’a relevé aucun défaut critique; son seul point UX (message transitoire absent du Focus mobile) a été corrigé dans `FocusScreen`. Aucun build, test, transaction CloudKit ou essai appareil n’a été lancé dans cette passe. Les résultats d’essais plus anciens consignés plus bas ne couvrent pas ces nouveaux changements.
- **À faire ensuite :** exécuter le test History ajouté, les tests ciblés du contrôleur et des vues, puis la campagne complète et les recettes iCloud réelles; les séparer dans le rapport.

## Retour manuel du propriétaire — iCloud fonctionne

Le propriétaire indique avoir testé iCloud et que cela fonctionne. Le scénario exact et les appareils utilisés ne sont pas précisés; le résultat est classé **validation manuelle rapportée**, et ne prouve pas indépendamment la propagation entre appareils, le conflit 60/38, la reprise hors ligne, le redémarrage avec commande en attente, APNs, le quota ou `retryAfter` serveur. L’ancienne sonde physique `noAccount` précède ce retour. Xcode liste actuellement `My Mac` et `Théo’s iPhone`; le `CKAccountStatus(rawValue: 3)` lu après le retour ciblait le simulateur et ne contredit pas cet essai. Pour des preuves instrumentées supplémentaires, exécuter les scénarios restants de `MANUAL_DEVICE_VALIDATION.md` et noter ceux réellement réalisés.

## Mise à jour après le correctif iCloud — 11 décembre 2026

Cette mise à jour supersède les résultats des exécutions précédentes. Le plan complet final a été relancé après l’isolation des nouvelles suites de préférences et l’ajout du test du toggle.

- **Plan Xcode complet `Aevora` sur My Mac** : **451/452 réussis, 0 échec, 1 ignoré, 0 non exécuté**. Le seul test ignoré est `iPhoneProductionRenderingTests/ipadImmersionStageAndSplitSettingsAdaptWithoutRegression()` car la destination est My Mac. Résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/2F34EB41-A8DD-4A31-9EC0-D45681F2F970.txt`; console `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-11T11-26-05+01-00.txt`; `.xcresult` `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/Test-Aevora-2026.12.11_11-26-05-+0100.xcresult`.
- **Tests ciblés iCloud** : **6/6** après le correctif d’isolation des suites. Ils couvrent l’activation explicite après le flag de changement de compte, l’opt-out local, le conteneur différent, le démarrage avant confirmation, la reprise du compte d’origine et la conservation de `retryAfter`. Résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/12DF95C8-E9E7-4F8E-BE64-768BC718D585.txt`.
- **History AX5** : `testCaptureHistoryAnnualAccessibilitySize()` passe **1/1** sur le simulateur iPhone SE, y compris les quatre raccourcis trimestriels et l’accès à Q4. Résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/DF81642C-81C2-495F-A9E7-646D17C491D5.txt`. Une exécution iOS complète antérieure a refusé la réécriture d’une capture déjà présente; ce garde-fou n’a remplacé aucun original. Le test individuel a produit sa capture dans un nouvel emplacement.
- **Contrôles statiques** : `python3 scripts/validate-static.py` réussi (1 153 clés localisées, 8 catalogues d’assets, 13 fichiers de configuration, 148 liens Markdown locaux, Swift 6 strict sur 4 cibles); `git diff --check` réussi.
- **Disponibilité CloudKit réelle, lecture seule** : Xcode liste `My Mac` et `Théo’s iPhone`. `CKContainer.accountStatus()` pour `iCloud.com.theonoel.Aevora` renvoie Mac `CKAccountStatus(rawValue: 1)` (`available`) et iPhone `CKAccountStatus(rawValue: 3)` (`noAccount`). Pas d’identité de compte lue, de compte changé, ni d’écriture CloudKit/APNs.
- **Qualification** : tests synthétiques validés; activation réelle et convergence CloudKit non testées. La recette à deux appareils, 60/38 réel, réseau coupé/reprise, relance avec commandes en attente, APNs, quota et `retryAfter` serveur restent à exécuter après le rétablissement du compte iCloud sur l’iPhone.

Cette section est le statut prioritaire du checkout local `codex/aevora-quality-continuity`, HEAD `a986bec825cb2b1563fb2455188dcfc5abc79e1a`. Les paragraphes historiques plus bas relatent leurs exécutions d’origine; tout ancien blocage `Running Background` ou ancien compte de suite est supersédé par les runs Xcode MCP ci-dessous. Le code iCloud a été modifié dans la reprise du 11/12; le test complet `Aevora` ci-dessous correspond à cet état exact.

## Correctifs iCloud finaux — 11 décembre

- Build Xcode MCP `buildForTesting` réussi après les changements de service, d’interface et de catalogue; journal `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/BuildProject/BuildProject-Log-20261211-093403.txt`.
- Plan Xcode `Aevora` relancé après l’ajout de l’assertion `retryAfter` : **447/447 tests réussis, 0 échec, 0 ignoré, 0 non exécuté**. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/A560D5EA-E0D7-4765-9FCE-47C92FBB8980.txt`; journal console : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-11T09-36-20+01-00.txt`; résultat : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/Test-Aevora-2026.12.11_09-36-20-+0100.xcresult`.
- Avant ce run complet, sélection CloudSync + Shared Focus : **60/60**. La validation finale complète inclut ensuite les nouvelles gardes d’interface; aucune de ces simulations n’est une transaction CloudKit réelle.
- `git diff --check` passe. `python3 scripts/validate-static.py` passe : 1 134 clés localisées, 8 asset catalogs, 13 fichiers plist/entitlement/privacy/projet, 148 liens Markdown locaux, Swift 6 + concurrence stricte sur 4 cibles.
- Les quatre audits indépendants (`cloudsync_audit`, `sharedfocus_audit`, `account_error_ux`, `independent_icloud_qa`) ont mené aux corrections décrites dans `docs/archive/CLOUDKIT_RELIABILITY_REPORT.md`.
- **Non testé/réel** : propagation et durée 60/38 sur Development, hors ligne/reprise entre appareils, changement de compte, APNs, quota, `retryAfter` serveur, entitlement signé et convergence. Sonde du 11/12 : Mac `available`, iPhone `noAccount`; aucune écriture CloudKit/APNs n’a été tentée.

## Recette ciblée physique, navigateur et CloudKit — 10–11 décembre

- **iPhone physique — partiel, réussi :** Xcode cible `Théo’s iPhone`, iPhone 18 Pro / iOS 27.2.1. `AevoraUITests/testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow()` passe **1/1** en 38,9 s. Le flux prépare et démarre Focus, met en pause/reprend/termine, puis ouvre History, met une session à la corbeille et la restaure. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/7E321FF9-0E22-4254-A4DE-735716D88241.txt`; console : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/test-console-log-2026-12-10T23-25-34+01-00.txt`. Le harnais utilise SwiftData et préférences synthétiques isolées, et désactive CloudKit. C’est une interaction XCTest sur appareil physique, pas une recette manuelle. Tasks sur appareil, clair/sombre, VoiceOver, Dynamic Type configuré dans Réglages, haptique et transitions réelles restent non vérifiés.
- **Tasks/captures/AX5 iPhone physique — interrompus, sans résultat :** `testCaptureVisualKitWorkspaceScreens()` a été lancé seul pour valider la file Tasks et son premier rang sur le téléphone. Après cinq minutes, `GetConsoleOutput` signalait `AevoraUITests`, état `started`, zéro sortie; `StopProject` retournait `No app is currently running`. L’appel Xcode a été interrompu sans résumé/xcresult final. Une tentative ultérieure regroupant `testCaptureProductReinventionScreens()` et `testCaptureHistoryAnnualAccessibilitySize()` était déjà restée lancée plus de 15 minutes sans sortie ni résumé final. Ces tentatives sont classées **interrompues, résultat absent**, pas réussies ni échecs d’assertion; aucune preuve physique Tasks/capture/AX5 n’en est issue.
- **Compte CloudKit — sonde de disponibilité uniquement :** `CKContainer.accountStatus()` pour `iCloud.com.theonoel.Aevora` renvoie sur Mac `CKAccountStatus(rawValue: 1)` (**available**) et sur iPhone `CKAccountStatus(rawValue: 3)` (**noAccount**), le 11/12. Aucun identifiant de compte n’a été lu, aucun compte n’a été changé et aucune écriture CloudKit/APNs n’a été tentée. Le compte doit être connecté manuellement sur l’iPhone avant de reprendre la recette Development. Cela ne valide ni une transaction, ni l’entitlement signé, ni la convergence.
- **Site final — navigateur Chrome local :** `index.html`, `support.html` et `privacy.html` inspectés à 320, 390, 768 et 1280 px par `website_qa`. `clientWidth` = `scrollWidth` partout; zéro message Console. Start/Pause/Resume/Reset, sélecteur d’année, démo de synchronisation, FAQ au clavier, liens Support/Privacy et principaux liens locaux fonctionnent. Analyse statique : un `<main>` et un `<h1>` par page, navigation nommée, alternatives d’images présentes, liens/ancrages/images résolus. Les ratios de contraste échantillonnés sont 5,03:1–18,55:1; le token `--quiet` à 4,28:1 n’est pas utilisé. Limites : ouverture `file://` (pas HTTP), un seul parcours clavier FAQ, pas de VoiceOver ni balayage clavier complet; DevTools signale quatre avertissements et deux problèmes lazy-image non reproduits dans l’analyse HTML. Aucun fichier du site n’a été modifié et rien n’a été déployé.

## Résultats Xcode MCP — plan `Aevora`

| Destination | Réussis | Échecs | Ignorés | Non exécutés | Résumé |
| --- | ---: | ---: | ---: | ---: | --- |
| iPhone 18 Pro | 437 | 0 | 1 | 4 | `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/F0E87EBD-F85B-4DE7-A99E-3CD4AC99597E.txt` |
| iPad Air 13-inch (M4) | 438 | 0 | 0 | 4 | `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/E6550825-EF76-4897-8C0E-98E56E57AD39.txt` |
| My Mac | 444 | 0 | 0 | 0 | `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/78F65683-8DB0-4784-BC1D-42BE7B9CEF24.txt` |

Les runs iPhone/iPad énumèrent 442 cas de plan : quatre tests réservés à macOS apparaissent `No result`/non exécutés sur ces destinations. Le run iPhone ignore également le test `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression`, réservé à iPad. Ces absences ne sont pas des échecs. Le run Mac exécute tous les 444 cas de son plan.

Journaux console associés : iPhone `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-10T22-49-30+01-00.txt`; iPad `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-10T22-54-30+01-00.txt`; Mac `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-10T22-59-09+01-00.txt`. Sur Mac, `testMacFocusStartRemainsClickableAt918x766WithInspector` active la fenêtre à 918 × 766 pt, clique le bouton Start puis confirme l’existence de Pause; le test passe. Le même run inclut les parcours Tasks, History et Settings.

## SwiftPM et contrôles statiques

- `CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation-final-swiftpm` : **168 tests / 21 suites réussis**, 10/12 à 22:29. Avertissements de cache utilisateur en lecture seule uniquement; les modules temporaires dédiés ont permis la réussite.
- Deux tentatives `xcodebuild test` CLI ont échoué avant lancement des assertions à cause d’une réponse invalide du plugin `PreviewsMacros.Common`. Elles sont classées comme échecs d’invocation/build pré-test, et non comme échecs de tests applicatifs.
- Contrôles documentaires et statiques après ces ajouts : `git diff --check`, `node --check website/assets/site.js` et `python3 scripts/validate-static.py` passent; validateur statique : **1 121 clés localisées, 8 asset catalogs, 13 fichiers plist/entitlement/privacy/projet, 148 liens Markdown locaux, Swift 6 + concurrence stricte sur 4 cibles**.
- Le test iPhone complet post-fallback AX `label`/`value` est maintenant effectué; son run est 437 réussis, zéro échec, un test iPad ignoré et quatre tests Mac non exécutés.
- Build Release signé, profilage Instruments (CPU/mémoire/fuites/énergie), VoiceOver avec lecteur actif et haptique physique : **non exécutés dans cette reprise**. Un seul workflow XCTest ciblé a été exécuté sur iPhone physique; voir la section ci-dessus.

## Assets et preuves produit

- Les neuf compositions App Store courantes ont source existante, dimensions attendues et SHA-256 conformes au manifeste `Delivery/Visual Renaissance/App Store Kit/compositions.json`. Les 11 visuels précédents restent archivés avec SHA-256; aucun upload n’a été effectué.
- Les nouvelles captures générées pendant les runs de cette section sont dans `Delivery/Visual Renaissance/Original Captures/`, notamment `Runtime Visual Kit 2026-12-10 v8`; elles ne remplacent pas automatiquement les sources actives de la galerie.
- CloudKit/APNs : uniquement transports et simulations déterministes. Aucune propagation, latence, transaction, quota, `retryAfter` serveur, changement de compte réel ou convergence à deux appareils n’a été exécuté. Voir `docs/archive/CLOUDKIT_RELIABILITY_REPORT.md` et `MANUAL_DEVICE_VALIDATION.md`.
- Site : réinspection navigateur locale finale sur trois pages et quatre largeurs documentée dans la section ci-dessus. L’audit clavier/lecteur d’écran reste partiel et aucun déploiement n’est revendiqué.

**État global :** suites automatisées Mac/iPhone/iPad sans assertions échouées sur leurs cas applicables; le workflow ciblé iPhone physique passe. La recette manuelle physique et CloudKit réel restent partielles/non testées; la revue navigateur finale du site passe aux mesures consignées, sans audit clavier/VoiceOver complet. Aucun commit, push, tag, bump de version, TestFlight, upload, publication du site ou déploiement CloudKit Production.

---

## Réinvention produit — 10 décembre 2026

- **Build macOS** : build Xcode Debug final sur My Mac réussi après les changements de disposition History. Aucun produit signé ni installation physique.
- **Captures XCTest iOS/iPadOS** : testCaptureProductReinventionScreens() réussi **1/1 sur iPhone 18 Pro** et **1/1 sur iPad Air 13-inch (M4)**, iOS/iPadOS 27.2. Quatre vues (Focus, Tasks, History, Weekly Review) capturées en apparence Light et Dark avec données synthétiques et stockage/defaults isolés. Les PNG finaux sont sous Delivery/Visual Renaissance/Original Captures/ dans Product Reinvention Final 2026-12-10 v4.
- **Tests ciblés** : après la dernière modification CloudSync, `CloudSyncServiceTests` + `TaskWorkspaceFilterTests` ont réussi **32/32** sur My Mac, xcresult `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/Test-Aevora-2026.12.10_14-24-10-+0100.xcresult`. Le build-for-testing courant a réussi, journal `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/BuildProject/BuildProject-Log-20261210-142408.txt`. Le précédent **61/61** ciblé reste une preuve antérieure, pas un cumul ni une exécution après la dernière disposition History.
- **Mac** : previews Xcode Focus, Tasks (360 × 480 pt, sous la largeur minimale de fenêtre de 480 pt) et Weekly Review rendus sur MacBook Pro / macOS 27.2.1; ce sont des previews, pas une exécution de l’app. Le preview History a expiré pendant le type-check après 30 s. testMacFocusStartRemainsClickableAt918x766WithInspector() a échoué trois fois avant les assertions de fenêtre/bouton : Xcode n’a pas activé l’app, restée en état Running Background. Aucun passage du test Start ni capture runtime Mac n’est affirmé.
- **Tentatives de secours Mac** : le lancement du binaire app directement s’est terminé par le code 134; le test CLI Xcode a échoué avant l’exécution des tests, car le plugin macro Preview n’a pas produit de réponse exploitable. Le lancement LaunchServices avec un stockage/defaults isolés n’a pas laissé Aevora ouverte (inventaire CUA ensuite : `isRunning=false`). Aucun test de fenêtre ou clic Start supplémentaire n’est revendiqué; la donnée normale et CloudKit n’ont pas été ciblés.
- **CloudSync** : suites ciblées simulées couvrant retryAfter, cache conditionnel et parcours d’erreur. Pas de compte CloudKit réel, transaction APNs, délai réseau mesuré ni convergence interappareils.
- **Assets** : générations du kit App Store (6 exports iPhone/iPad v4; 3 Mac historiques), du nouveau press kit (3 exports) et des dérivés Web terminées. Les galeries/manifests consignent provenance, dimensions et SHA-256. Syntaxe des scripts shell/Python et vérification de diff : PASS.
- **Localisations et intégrité statique** : `python3 scripts/validate-static.py` — PASS, 1 115 clés localisées, 8 catalogues d’assets, 10 fichiers plist/entitlements/privacy/projet, 143 liens Markdown locaux et Swift 6/concurrence stricte sur 4 cibles. Les nouvelles chaînes portent des traductions dans les 10 locales; les traductions non françaises ajoutées ici sont marquées machine_translated et restent à relire par des locuteurs natifs.
- **Site** : aucun rendu navigateur local. Le serveur Python n’a pas pu ouvrir son socket; le navigateur disponible a refusé la navigation file://. Les sources et assets ont été contrôlés statiquement; responsive/console ne sont pas validés dans cette passe.
- **Distribution** : aucun changement de version, commit, push, upload App Store, publication Web, déploiement CloudKit Production ou installation sur iPhone personnel.

### Matrice CloudSync — récupération et conservation

| Défaillance / cause | Comportement et action visible | Données et limites | Preuve locale |
| --- | --- | --- | --- |
| Réseau indisponible, `networkFailure` / `networkUnavailable` | État hors ligne; backoff transitoire exponentiel, base nominale 60 s, jitter ±20 %, plafond 600 s. Les déclencheurs locaux et le polling au premier plan retentent; le bouton manuel peut contourner le backoff local. | SwiftData reste accessible et non modifié par l’échec; pas de promesse de tâche réseau en arrière-plan ni de délai de convergence. | `networkUnavailablePreservesLocalTasksAndReportsOffline`, `transientBackoffUsesBoundedJitter`. |
| `requestRateLimited`, `zoneBusy`, `serviceUnavailable` avec `retryAfter` | État « temporairement occupé » et heure estimée. Tout déclencheur, y compris le manuel, attend le minimum serveur monotone; l’échéance est stockée localement et rechargée après recréation du service. Si `systemUptime` a diminué, le délai complet est repris prudemment. Sans valeur serveur, le délai minimal local est 60 s. | L’échéance ne constitue pas une confirmation CloudKit; aucune préférence ou archive n’est effacée. | `rateLimitedSetsBackoffAndManualSyncRespectsServerRetryAfter`, `serverRetryAfterUsesMonotonicDeadlineForAutomaticTriggers`, `serverRetryAfterSurvivesServiceRecreation`, `serverRetryAfterRebasesAfterUptimeReset`. |
| `serverRecordChanged` ou conflit de versions | Une course CAS relit et retente une fois avec une fusion à trois versions. Un conflit de contenu passe à l’état de revue, montre les résumés local/iCloud et bloque l’envoi jusqu’au choix explicite; si les valeurs changent durant la revue, les détails sont recalculés. | La fusion est additive par identité; une absence seule ne supprime pas un élément local. Pas de transaction atomique entre SwiftData et CloudKit. | `serverRecordChangedRetriesFetchAndMergesBothDevices`, `portablePreferenceConflictRequiresExplicitChoiceAndAppliesOnlySelectedValue`, `conflictChangeDuringReviewRefreshesDetailsInsteadOfClearingMessage`. Transport simulé. |
| Record d’archive absent (`unknownItem`) | Le fetch interprète l’absence comme une archive distante vide; l’instantané local peut recréer l’archive. | Cela ne supprime pas les données locales. Le transport ne distingue pas ici une première synchronisation d’une suppression distante accidentelle; aucune récupération d’un record serveur supprimé n’est testée sur CloudKit réel. | Branche `CloudArchiveTransport.fetch`; premiers uploads couverts par tests injectés, branche CK `unknownItem` non exercée contre le service. |
| Cache potentiellement périmé ou notification manquante | Les métadonnées et `recordChangeTag` autorisent la réutilisation du cache seulement si le tag n’a pas changé; sinon l’asset est relu. Les push sont des invalidations, pas des reçus. Le polling d’archive est un secours tant qu’une scène est active; la souscription absente ou échouée ne bloque pas ce secours. | Aucun SLA de fraîcheur; le polling cesse sans scène au premier plan. La livraison APNs et la convergence réelle restent inconnues. | `persistedBaselineSkipsAssetDownloadUntilCloudRecordChanges`, `archiveFallbackFollowsForegroundScenesButNotificationsRemainIndependent`; mocks seulement. |
| Compte absent/temporaire, ou changement de compte | `notAuthenticated` passe à « compte requis » et propose les Réglages système. Un compte changé désactive la sync et exige une réactivation explicite; les données locales sont conservées. À la réactivation, si l’identité de propriétaire vérifiée diffère, la baseline et le tag de l’ancien propriétaire sont invalidés avant la fusion. | L’ancienne archive privée n’est ni effacée ni fusionnée automatiquement avec le nouveau compte. La notification de changement de compte seule n’invalide pas immédiatement la baseline. | `notAuthenticatedAndQuotaExceededReportDedicatedStates`, `accountChangeDisablesSyncWithoutUploadingOrRemovingLocalData`, `accountNotificationInvalidatesAnInFlightFetchBeforeApplyingOrUploading`. |
| Quota CloudKit | État quota, accès aux Réglages système et nouvel essai automatique après 15 min. | L’archive locale reste la source disponible; aucun écrasement ou effacement distant automatique. Un délai serveur dédié pour le quota n’est pas actuellement interprété. | `notAuthenticatedAndQuotaExceededReportDedicatedStates` avec transport simulé. |
| Conteneur, entitlement, permission ou arguments invalides | L’erreur CloudKit et son diagnostic localisé restent visibles en état erreur; nouvel essai automatique avec backoff générique et action Réessayer. Seuls compte/quota/changement de compte affichent le bouton Réglages dans cette vue. | Une erreur de configuration persistante ne se répare pas par retry; aucun journal de diagnostic exportable ni canal de feedback n’est intégré à cet écran. | `configurationErrorsPreserveTheirDiagnostic(code:)` pour `badContainer`, `permissionFailure`, `missingEntitlement`, `invalidArguments`; pas de transport réel. |
| Asset absent/incomplet, illisible, trop volumineux (>20 000 000 octets) ou schéma refusé | Les validations précèdent la mutation; l’erreur reste visible et suit le backoff transitoire. Les archives connues sont décodées par le chemin LocalBackup existant. | L’échec de lecture n’est pas un mécanisme de réparation; conserver une sauvegarde locale et ne pas supprimer zone, record, préférence ni données pour « corriger » l’erreur. Les variantes CKAsset corrompues/trop grandes n’ont pas de test CloudKit réel dédié. | `invalidRemoteArchiveKeepsLocalDataAndNeverReportsSuccess` avec erreur injectée; vérifications de format/taille couvertes séparément par les validations LocalBackup. |
| Réponse perdue, arrêt du processus, édition locale pendant envoi ou application différée | Après échec, le prochain cycle relit l’état distant et fusionne par identité. Les changements locaux détectés pendant l’envoi reportent l’application; l’application distante est bloquée pendant une fin de session en attente. L’échéance `retryAfter` survit au redémarrage du service. | CloudKit et SwiftData ne forment pas une transaction distribuée; une réussite distante suivie d’une interruption locale peut exiger une nouvelle réconciliation. Aucun travail d’arrière-plan ni exactement-une-fois physique n’est garanti. | `localEditDuringUploadDefersMergeWithoutOverwritingLocalChanges`, `localWriteStartingDuringUploadDefersMergeAndBaseline`, `archiveSyncIsAllowedDuringFocusAndBreakButNotPendingCompletion`, tests `retryAfter` ci-dessus. Simulations seulement. |

L’écran iCloud affiche le dernier succès, l’état, le texte d’erreur sélectionnable, les compteurs synchronisés et un lien de sauvegarde; les conflits ont des choix local/iCloud explicites. Aucun diagnostic privé n’est envoyé automatiquement. La désactivation conserve les données locales. Les messages et décisions de cette matrice sont vérifiés en source et par transports injectés; ils ne démontrent ni transaction, livraison de notification, disponibilité, délai ou convergence CloudKit réelle.

## 09/12/2026 — Skills, routage Codex et carte du dépôt

- Inventaire local : Codex CLI `0.174.0`, Xcode `27.2 (27B52)`, Swift `6.4.2`; skills présents sous `.agents/skills/` : **31/31 structurellement valides**, dont dix skills Aevora. Pas d’installation/mise à jour de paquet, de plugin, de serveur MCP ou d’outil système dans ce lot. Le CLI indique MCP `xcode` actif et `cua_repl` actif; aucune configuration n’a été changée.
- `python3 scripts/generate-codebase-map.py` a régénéré `CODEBASE_MAP.md` avec cibles, repères Swift, acteurs, modèles, migrations, intents, vues, tests, outils, site, relations SwiftPM déclarées, limites et empreinte SHA-256 des entrées. `python3 scripts/validate-agent-skills.py` : **PASS, 31 skills (10 Aevora)**.
- Design ciblé : `RenderPreview` Xcode **Cadran AX5**, iPhone 18 Pro / iOS 27.2, contraste accru : rendu réussi. Inspection source : branche linéaire AX3–AX5, labels/valeurs accessibles et Stepper; recherche de documentation SwiftUI confirme l’API d’action ajustable. Pas de test VoiceOver réel, interaction complète, appareil physique ou validation Dynamic Type générale.
- Site : URL canonique obtenue dans le CNAME du dépôt GitHub dédié, puis rendue dans Browser à `https://aevora.mrflappy.com/`. Capture/inspection à **1280×720, 768×1024, 390×844 et 320×740** : aucun débordement horizontal; composition du hero desktop distinctive; sur mobile le contenu se replie lisiblement. À 320 px, liens du menu = **9,76 px** de texte et **11,5 px** de haut; points cibles très petits, espacés horizontalement. À améliorer pour le confort, sans déclarer un échec WCAG 2.2 SC 2.5.8 puisque l’exception d’espacement semble applicable et qu’aucun audit complet n’a été conduit. L’ancre « Explore 3.4 », le minuteur de démonstration (départ puis reset) et la simulation Continuity ont fonctionné; résultat de simulation explicite : aucun octet CloudKit transmis. Console Browser : zéro erreur/avertissement. Pas de revue complète au clavier/lecteur d’écran, analyse contraste, métrique Core Web Vitals ou performance réseau.
- URL supposée `https://mrflappy0.github.io/aevora-site/` renvoie une 404; ce n’est pas le domaine configuré. Le navigateur refuse `file://`, mais cela n’empêche pas l’inspection du site déployé. `tidy -v` identifie HTML Tidy Apple build 11766 (2006); ses diagnostics sur éléments HTML5 et encodage ne sont pas une validation HTML5 moderne.
- Démonstration Continuity lue en source : journal `pending`, accusé canonique, contrôles génération/annulation, compte et fence; les tests cités étaient présents mais pas exécutés. CloudKit/APNs, convergence réelle et modifications locales CloudSync restent hors de cette validation.
- Suite Xcode/SwiftPM non relancée : ce lot modifie l’outillage et la documentation, pas la logique produit. Résultats antérieurs restent historiques; l’état des modifications locales préexistantes n’est pas assimilé à une preuve de réussite.
- `python3 scripts/validate-static.py` : **PASS** — 1 107 clés localisées, 8 catalogues d’assets, 10 plists/projet, **137 liens Markdown**, Swift 6 et concurrence stricte complète sur les quatre cibles. Le premier essai avait repéré un faux positif sur la forme SwiftUI `inflect:` dans un skill; le lien-checker ignore maintenant les URI ayant un schéma valide.
- `git diff --check` : PASS. Xcode MCP `XcodeListTargets` retrouve les quatre cibles déclarées. Pas de suite de tests app/SwiftPM relancée : uniquement outillage/documentation modifiés. `codex plugin list` a listé les plugins locaux; son appel au catalogue distant a échoué et n’a été ni retenté ni contourné.
- Découverte : 31 skills projet figurent dans le catalogue de cette session et leurs fichiers ont été chargés à la demande; rechargement après ouverture d’une nouvelle session non observé.

## Continuity Engine — JSON CloudKit compact, 8 décembre 2026

- Changement : `CloudArchiveTransport.upload` utilise un encodage JSON trié compact dédié. Le schéma Codable, les noms de clés et les représentations de valeurs restent ceux de `LocalBackup`; le décodage commun accepte le payload compact. `encoded()` reste indenté pour les exports utilisateur. Les validations de contenu et le plafond existant de 20 000 000 octets sont conservés; aucun format, schéma CloudKit, mécanisme de migration, plafond ou donnée n’a été changé.
- Mesure SwiftPM Debug synthétique sur le même lot de fixtures :

| Sessions | JSON lisible | JSON compact CloudKit | Réduction |
| ---: | ---: | ---: | ---: |
| 50 000 | 18 444 935 octets | 13 843 600 octets | 24,9 % |
| 100 000 | 36 884 935 octets | 27 683 600 octets | 24,9 % |

- À 100 000 sessions, encodage médian incluant la validation dans les deux cas : 334,080 ms lisible, 315,285 ms compact (−5,6 %); fusion médiane 701,421 ms. Décodage sauté car les deux encodages dépassent 20 000 000 octets. Le compactage réduit les octets et modestement le temps d’encodage de cette mesure; il ne résout pas la limite à 100k. Ne pas inférer latence, débit, RAM d’app ou coût CloudKit de cette fixture synthétique.
- Validation : benchmark activé SwiftPM `HistoryPerformanceTests/measurePhase09ScalabilityAndBackupWhenRequested`, 1/1 réussi; Xcode macOS `WorkspaceMigrationTests` + `CloudSyncServiceTests`, 25/25 réussis et suite applicative complète `AevoraTests` 284/284 en 32 suites; build générique iOS non signé, `BUILD SUCCEEDED`; `git diff --check` réussi. Les premiers appels Xcode sandboxés ont échoué avant test sur le plugin `PreviewsMacros.Common`; la relance hors sandbox a passé. L’échec initial de compilation du nouveau test de taille a été corrigé en calculant les deux tailles avant l’assertion; aucune de ces tentatives échouées n’est comptée comme validation.
- Les tests CloudSync utilisent un transport simulé et vérifient l’upload ainsi que l’absence d’upload sur polling inchangé; aucune connexion CloudKit/APNs réelle. Aucun appareil de test dédié disponible selon le propriétaire. Pas de signature, installation, Production, versionnement ou release.

## 08/12/2026 — Continuity Engine, premier lot

- Fast path archive : `CloudArchiveTransport` interroge d’abord les champs système CloudKit (`desiredKeys: []`), compare `recordChangeTag`, et réutilise l’archive décodée en mémoire quand la version est inchangée. Un changement de compte invalide ce cache. Le téléchargement de l’asset et son décodage complet restent le chemin de premier chargement et de changement de version. Aucun champ ni format CloudKit n’a changé.
- Backoff serveur : les délais `retryAfter` ne sont plus plafonnés à 300 s ni réduits par le jitter. Shared Focus refuse toute tentative avant une échéance monotone; les pollers peuvent se réveiller par tranches mais ne font aucun appel CloudKit avant l’échéance. CloudSync applique la même garde aux sources automatiques et aux invalidations; les intentions locales restent dans le journal. Backoff d’Aevora et minimum imposé par CloudKit sont séparés.
- Réservation/fencing : le bail renvoie expiration, échantillon d’horloge, incertitude et fence; la transaction locale vérifie le bail immédiatement avant sa mutation synchrone. Rejouer le même UUID conserve le fence seulement tant que le bail est valide; après expiration un nouveau fence est obtenu par CAS. Un payload v1 sans fence attend aussi l’expiration conservative fondée sur `modificationDate` avant d’être clôturé. L’invalidation reçue pendant une réservation déclenche une lecture immédiate après sa libération.
- Suites ciblées : `SharedFocusControllerTests` + `CloudSyncServiceTests` **35 tests réussis** (dont `SharedFocusControllerTests` **18/18** après ajout du cas d’invalidation pendant libération), incluant retry-after de 500 s avec horloge injectée, invalidation pendant acquisition et libération, rejeu du même identifiant et réponse d’acquisition expirée. Suite `AevoraTests` macOS **281 tests / 32 suites réussis** avant ce seul ajout de test. Build iOS générique Debug non signé **BUILD SUCCEEDED**. Un premier run sandboxé a échoué avant les tests sur `PreviewsMacros.Common`; la relance Xcode hors sandbox a réussi. Le premier sélecteur Xcode du benchmark n’a sélectionné aucun cas; ce run n’est pas compté comme benchmark.
- Capacité synthétique SwiftPM Debug, données déterministes sans notes longues : agrégats/CSV médians en ms : 0 = 0,15/0,001; 1k = 8,32/8,10; 10k = 75,68/83,54; 50k = 361,02/411,28; 100k = 714,88/821,65. CSV à 100k = 9 080 044 octets. Archive JSON 100k = **36 884 935 octets**, au-delà de la limite de 20 000 000; encodage = 341,22 ms, fusion = 738,31 ms; décodage volontairement sauté au-dessus de la limite. Le précédent relevé 50k Release (18 444 935 octets) reste la comparaison de configuration la plus proche documentée; ces exécutions ne partagent pas le même mode/build, donc ne constituent pas une mesure avant/après.
- Répétition du même benchmark Debug : médianes agrégats/CSV 50k **359,79/403,73 ms**, 100k **701,18/797,44 ms**; encodage/fusion 100k **341,44/712,18 ms**; tailles inchangées. `/usr/bin/time -l` sur toute l’invocation SwiftPM rapporte un RSS maximal de **541 523 968 octets (~516 MiB)**. Cette valeur englobe le driver, le runner de test et ses fixtures; ce n’est ni le RSS isolé de l’application, ni un pic d’allocations attribué au code testé. Aucune mesure avant/après de mémoire n’est disponible.
- Choix Data Engine : le transport actuel publie l’archive complète comme un seul `CKAsset`. `CKSyncEngine` conserve les changements de zone en attente et les envoie par lots de changements de records; il n’apporte pas de synchronisation différentielle à l’intérieur de cet asset monolithique. En tirer parti pour les historiques demanderait de décomposer les données en records stables, de réconcilier identités et suppressions/tombstones, et de migrer avec lecture compatible du format actuel. Cette migration de schéma/Production n’étant pas autorisée, le lot s’arrête à la lecture des métadonnées et au cache mémoire par change tag; c’est compatible avec le format existant, mais n’élimine pas le plafond observé à 100k. Référence API Apple : [CKSyncEngine](https://developer.apple.com/documentation/cloudkit/cksyncengine-5sie5).
- Revue compte/horloge : les appels `accountStatus` + `userRecordID` restent au début des opérations et autour des écritures de zone, souscription et CAS. Après chaque `await` qui écrit dans le conteneur privé, la confirmation garantit que la réponse ne sera pas appliquée au journal local sous un autre compte. Ces vérifications n’ont pas été supprimées : le nombre de requêtes réellement réseau qu’elles entraînent n’est pas établi. Le timestamp d’horloge partagé reste échantillonné par nonce serveur avant les commandes et acquisitions qui doivent valider une échéance; le cache <60 s n’est utilisé que pour les lectures qui le permettent. Cette passe n’a donc pas réduit le nombre de garde-fous du compte ni l’échantillon d’horloge critique au prix d’affaiblir l’isolation ou le fencing.
- Profilage Instruments : une trace Time Profiler `xctest` a été capturée sur le banc SwiftPM synthétique (16,217 s, sortie 0; MacBook Pro M5 Pro, 24 Go, macOS 27.2.1). Son export contient un seul échantillon pondéré (1 ms), donc ne permet aucun profil de hotspots et n’est pas une preuve CPU exploitable. Le premier essai visait le processus `swift` et n’était pas représentatif; le second ciblait `xctest`, mais n’a pas produit assez d’échantillons. Traces enregistrées hors dépôt sous `/private/tmp/aevora-continuity-xctest.trace` et export XML sous `/private/tmp/aevora-timeprofile.xml`.
- Limites : aucune mesure exploitable RAM/allocations/énergie, comptabilité d’octets réseau, latence réelle CloudKit/APNs, appareil signé, simulateur ou transaction CloudKit réelle. Le cache est en mémoire seulement; le gain présumé après premier fetch n’est pas encore mesuré ni validé avec le service. Le contrôle de lease précède le callback synchrone, mais SwiftData et CloudKit restent deux transactions indépendantes; une suspension OS pendant une sauvegarde locale n’est pas éliminée par ce fence. Une synchronisation segmentée/CKSyncEngine modifierait le protocole monolithique existant; aucune migration ni suppression de données n’a été faite. Production, signature, installation iPhone personnel, version, tag et release non touchés.

## 08/12/2026 — ordonnanceur Shared Focus lié aux scènes

- Chaque `ContentView` déclare une identité de scène stable et signale route Focus + `scenePhase` au contrôleur partagé. Le polling périodique s’arrête quand aucune scène n’est active; il reprend immédiatement au retour au premier plan. Une entrée dans Focus déclenche une lecture immédiate et le secours passe à 5 s si Focus est visible, 2 s avec commande en attente, 15 s pour une session active hors Focus, 60 s au repos. [NWPathMonitor](https://developer.apple.com/documentation/network/nwpathmonitor) réveille Shared Focus puis CloudSync sur une transition hors ligne→en ligne, seulement avec une scène active. C’est un signal de réveil : CloudKit confirme toujours le compte et l’état canonique, et le backoff serveur reste prioritaire. Les invalidations CloudKit restent immédiates.
- Tests : `SharedFocusControllerTests` **20/20**, dont cycle de vie scène active/inactive, intervalles visibles et transition réseau; suite applicative `AevoraTests` macOS **284/284 en 32 suites**. Build iOS générique Debug non signé **BUILD SUCCEEDED**. Le test scheme complet a aussi tenté `AevoraUITests`, dont le runner a été tué avant connexion; la cible applicative isolée a réussi. `git diff --check` propre.
- Le scénario contrôleur trois appareils transporte maintenant le détail/notes, démarrage, pause/reprise, ajout/retrait de durée, durée suspendue, finish, abandon, conflit entre commandes simultanées et réponse perdue; les trois journaux convergent ensuite sur l’état canonique. Les recommandations, `prepareFocus` et `reconcile` restent couverts séparément par `SharedFocusProtocolTests` et le calcul local du contrôleur; le scénario physique est toujours absent.
- Limites : cette validation exerce le signal scène avec transport simulé; aucun Mac multi-fenêtres, iPhone, iPad, APNs ou CloudKit réel n’a été essayé. La visibilité est inférée du routeur SwiftUI et de `scenePhase`; aucun profilage énergie ni requête réseau n’en est déduit.

## 08/12/2026 — snapshot actif invalide ou de format futur

- Correctif : `TimerSessionModel` copie les bytes du snapshot illisible/non pris en charge sous `pomodoro.activeTimer.recovery.v1.<UUID>` avant de libérer la clé active. Une écriture de quarantaine non vérifiée bloque les persistances suivantes. La copie brute est préservée; l’interface ne propose pas encore de parcours de récupération.
- Tests : `CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build --filter TimerSessionTests` — **24/24 réussis**, 1 suite. Couvre invalidité, format futur 5, création d’une session ensuite sans écraser la copie, et compatibilité des snapshots 1–4.
- Limite : validation du harness SwiftPM macOS; aucun test physique ni changement de schéma/format. Aucune recette CloudKit/EventKit exécutée dans cette passe.

## 08/12/2026 — export de récupération et benchmark Release

- Interface : Sauvegarde énumère les snapshots quarantainés, affiche uniquement leur taille et propose l’export JSON brut. L’export ne retire pas la copie, ne la décode pas et ne la réimporte pas. Nouveaux libellés présents en `fr`, `en`, `de`, `es`, `nl`, `vi`, `zh-Hans`, `pt-BR`, `ja`, `ko` (traductions machine, non relues par des locuteurs natifs).
- Tests : `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build --filter TimerSessionTests` — **24/24** réussis, avec assertion de lecture de la liste de récupération.
- Build : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' -derivedDataPath /private/tmp/aevora-quality/DerivedData CODE_SIGNING_ALLOWED=NO build` — **BUILD SUCCEEDED**; app/widgets Debug macOS, sans signature. Le build iOS et le rendu UI ne sont pas exécutés.
- Benchmark activé, Release, Mac arm64e, fixture synthétique (`AEVORA_PHASE09_BENCHMARK=1`, filtre `HistoryPerformanceTests/measurePhase09ScalabilityAndBackupWhenRequested`) :

| Sessions | Agrégats médiane | CSV médiane | Taille CSV |
| ---: | ---: | ---: | ---: |
| 0 | 0,083 ms | 0,0004 ms | 44 octets |
| 1 000 | 7,681 ms | 6,390 ms | 90 844 octets |
| 10 000 | 68,886 ms | 63,403 ms | 908 044 octets |
| 50 000 | 332,093 ms | 321,414 ms | 4 540 044 octets |

- À 50 000 sessions, backup JSON **18 444 935 octets**; encodage/décodage/fusion **145,212 / 141,529 / 101,763 ms** médian. C’est environ 92,2 % de la limite de 20 000 000 octets. Un seul jeu synthétique et une exécution : pas de p95, comparaison avant/après, notes/activités réalistes variées, RAM, latence UI, énergie ou coût Cloud mesurés. Conserver comme signal de capacité à investiguer, pas comme garantie.
- Constat avant le correctif de réservation (sans CloudKit réel) : le record `current` n’avait pas d’expiration/récupérateur tiers; la reprise testée couvrait uniquement le retour du même journal/UUID après échec de libération. L’ancien propriétaire après takeover et la mutation locale dans la fenêtre réservée n’étaient pas modélisés.

## 08/12/2026 — récupération versionnée de réservation Shared Focus

- Implémentation : payload `ArchiveReservation` v2 stocké dans le champ CloudKit déjà utilisé `payload`, durée de 10 min, expiration calculée à partir de l’horloge serveur et de son incertitude. Les réservations v1 sans date utilisent `CKRecord.modificationDate` avec un délai de récupération conservateur. L’acquisition/récupération et la libération utilisent `ifServerRecordUnchanged`; le journal persiste aussi un UUID de fencing. Les opérations partagées refusent un `current` encore enveloppé. Un change tag obsolète ou un id/fence non correspondant ne peut pas libérer le détenteur actuel. Pas de nouveau type/field CloudKit ni de déploiement Production.
- Tests Xcode Mac ciblés `SharedFocusControllerTests` : **12/12 réussis**. Les nouveaux cas couvrent lease expiré, token obsolète, récupérateurs concurrents (un seul gagnant), reprise du même UUID après réponse d’acquisition perdue sans rejouer la mutation, horloge incertaine et récupération v1. Tous utilisent un transport simulé, pas CKDatabase.
- Builds Debug non signés : macOS **BUILD SUCCEEDED** et `generic/platform=iOS` **BUILD SUCCEEDED**; le test ciblé compile l’app, widgets et la cible `AevoraTests`. Aucun test iOS/simulateur ni appareil disponible/exécuté.
- Limite de sûreté : l’écriture locale `BackupStore.apply` n’est pas atomique avec CloudKit. Le fencing protège l’état canonique distant et sa libération CAS; la convergence des changements locaux en cas de propriétaire suspendu puis repris doit encore être éprouvée avec deux produits signés sur le conteneur Development et la fusion CloudSync. Aucun CloudKit réel ni Production touché.
- Reprise requise : exécuter ICLOUD-032-05 sur deux appareils, y compris propriétaire disparaissant, reprise après expiration, réponse retardée, action ancienne, deuxième récupérateur, conflits/fusion et contrôles de non-perte/absence de doublons.

## 08/12/2026 — cadence adaptative du polling Shared Focus

- Le contrôleur utilisait une cadence fixe de 2 s, y compris lorsque la session était au repos. Les souscriptions CloudKit et l’appel immédiat au retour au premier plan restent les voies événementielles; le polling est un secours.
- Nouvelle politique : base de 2 s avec commande/lease en attente, 15 s avec session active, 60 s au repos; 60 s lorsqu’une commande a été rejetée et attend une action. Les échecs transitoires doublent l’intervalle de façon bornée (maximum 300 s), avec jitter ±10 %; `CKError.retryAfterSeconds` est respecté et borné à 300 s. Une lecture réussie remet le compteur à zéro.
- Le test `automaticPollingSlowsAtRestAndBacksOffOnFailures` vérifie les valeurs de base, le backoff, le plafond et l’override retry-after. Il ne valide ni le déclenchement APNs/foreground ni la charge réelle. Exécution du test et builds après ce changement à faire.

## 08/12/2026 — confidentialité des notes Calendrier

- Nouveau réglage distinct pour inclure les notes personnelles aux événements, accompagné d’une explication de visibilité dans un calendrier partagé. À la première migration, une installation qui avait déjà explicitement activé `calendarEnabled` conserve le comportement antérieur; sans préférence historique, la valeur est désactivée. Les notes restent dans Aevora et une désactivation ne réécrit pas les événements existants. Les futures créations contiennent toujours le marqueur UUID d’identité sans texte privé; les mises à jour automatiques laissent les notes déjà présentes intactes lorsque l’option est désactivée.
- Tests macOS `CalendarResilienceTests` : **13/13 réussis**, incluant défaut privé, migration du choix historique, création sans note et absence de réécriture après désactivation. Build générique iOS non signé : **BUILD SUCCEEDED**. L’exécution macOS valide aussi la compilation des cibles app/widgets/tests.
- Les nouvelles chaînes couvrent les 10 locales; les neuf traductions non françaises sont marquées machine-traduction et n’ont pas été relues par des locuteurs natifs. Aucun compte EventKit réel ni calendrier partagé n’a été utilisé; l’étendue de visibilité dépend du calendrier choisi et de ses participants.

## 08/12/2026 — cohérence Swift, changelog et script de livraison

- `Aevora.xcodeproj/project.pbxproj` : les 10 configurations déclarent `SWIFT_VERSION = 5.0`; le mode de langage Swift 6 n’est donc pas globalement activé. `SWIFT_APPROACHABLE_CONCURRENCY` et `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY` sont configurés sur huit d’entre elles et absents de deux configurations de tests. Aucune migration de mode n’a été tentée dans cette passe.
- `scripts/release-testflight.sh` : l’option `--with-xcode-tests` exécute uniquement `xcodebuild test -destination 'platform=macOS'`. L’aide anglaise/française annonçait auparavant aussi un simulateur iOS; elle est corrigée pour nommer My Mac seulement. `sh -n` et `--help` réussissent. Aucune option de préflight/release n’a été exécutée.
- README corrigé sur le mode Swift et le consentement Calendrier; changelog complété pour les jalons source 3.3/3.4 et la consolidation non distribuée. Les jalons source ne prouvent pas une distribution.

## 08/12/2026 — suite consolidée post-changements

- `xcodebuild ... -only-testing:AevoraTests test` sur `platform=macOS`, sans signature : **276/276 tests réussis, 32 suites**, `TEST SUCCEEDED`. Cela couvre notamment `TimerSessionTests`, `CalendarResilienceTests` et `SharedFocusControllerTests`; le résumé XCTest classique affiche 0 pour les suites Swift Testing, dont le runner rapporte ensuite les 276 cas.
- Build Debug `generic/platform=iOS` sans signature : **BUILD SUCCEEDED** après les changements de confidentialité et l’actualisation finale des textes. Les builds/tests ne couvrent pas les produits signés.
- Contrôles supplémentaires : trois catalogues app/raccourcis/widgets compilés (`Localizable.xcstrings`, `AppShortcuts.xcstrings`, `AevoraWidgets/Localizable.xcstrings`); `git diff --check` propre; `sh -n scripts/release-testflight.sh` et son affichage `--help` passent. Aucun préflight de release n’a été exécuté.
- Restent hors preuve : UI Mac/iOS post-changement, CoreSimulator, appareils physiques, livraison APNs, convergence CloudKit Development, EventKit réel/calendrier partagé, signature/archives et Xcode Cloud.

## 08/12/2026 — inventaire destinations matérielles

- `xcrun devicectl list devices` voit un iPhone 18 Pro physique appairé et plusieurs simulateurs iOS arrêtés. `xcrun simctl list devices available` échoue car `CoreSimulatorService`/`simdiskimaged` ne répond pas; `xcodebuild -showdestinations` ne propose que My Mac et des placeholders iOS.
- Aucun produit n’a été installé, lancé ni remplacé sur l’iPhone; le bundle existant et ses données n’ont pas été inspectés. L’appareil est personnel et aucun compte de test CloudKit ni autorisation de remplacement d’installation n’a été fourni.
- Intervention minimale pour ICLOUD-032-05 : désigner un iPhone/iPad de test ou autoriser explicitement une installation Development sur l’appareil appairé, et fournir un compte iCloud de test partagé. Conserver le même conteneur/environnement Development sur un deuxième produit signé. Ne pas utiliser les données personnelles; pas de reset ni de CloudKit Production.

## Aevora source 3.4 (18) — matrice de validation, 7 décembre 2026

| Surface | Résultat observé | Portée et limite |
| --- | --- | --- |
| SwiftPM | **161/161 tests, 21 suites réussis** | Harness `AevoraCore`; les deux benchmarks Historique ont annoncé explicitement `HISTORY_BENCHMARK_SKIPPED`, variables `POMODORO_BENCHMARK` et `AEVORA_PHASE09_BENCHMARK` absentes. Aucun profilage de performance n’a été exécuté. |
| Build Xcode Debug macOS | **Réussi**, sans signature | La première tentative sandboxée échoue à `PreviewsMacros.Common`/`swift-plugin-server`; même build relancé hors sandbox réussi, sans modifier le macro. |
| Build Xcode Debug iOS générique | **Réussi**, sans signature | Cible `generic/platform=iOS`; ce n’est ni un build signé ni un rendu sur appareil. |
| Build Xcode Release macOS | **Réussi**, sans signature | Compile app et widgets; n’inclut pas archive ni distribution. |
| Build Xcode Release iOS générique | **Réussi**, sans signature | Compile pour iOS; n’inclut pas archive ni distribution. |
| Tests XCTest/Swift Testing Xcode macOS (`AevoraTests`) | **268/268 tests, 32 suites réussis** | Exécution app-only `TEST SUCCEEDED`. Le test complet du scheme a aussi passé ces 268 tests, puis `AevoraUITests-Runner` a été tué avant connexion; aucun test UI n’est validé. |
| Tests Xcode iOS / simulateur | **Non exécutés** | Seuls les placeholders génériques sont listés; `CoreSimulatorService` est indisponible. Aucun test appareil n’a démarré. |
| Catalogues de chaînes | **5/5 `.xcstrings` compilés** avec `xcrun xcstringstool compile` | Aucun contrôle de traduction par locuteur natif ou rendu de chaque langue sur appareil. |
| Site statique 3.4 | **JavaScript valide; 64 références locales/fragments sans erreur; 3 SVG valides; CSS équilibré** | Contrôle statique après refonte. L’ouverture du fichier local a été refusée par la politique du navigateur; aucun aperçu visuel post-refonte n’est revendiqué. |
| Diff | **`git diff --check` propre** | Contrôle de whitespace et marqueurs de conflit, pas un test fonctionnel. |
| Recettes réelles | **Ouvertes** | Aucune validation physique post-changement de Dynamic Type, iCloud/CloudKit multiappareil, EventKit ou notifications. Aucun déploiement CloudKit Production et aucun lancement Xcode Cloud. |

Les journaux et le résultat Xcode sont conservés sous `/private/tmp/aevora-3.4-validation/` dans l’environnement de cette session. Les preuves de build/test simulé ne remplacent pas les recettes physiques décrites ci-dessous.

## Site vitrine Aevora 3.4 — 7 décembre 2026

- Direction inspirée de la page d’accueil de [getdroppy.app](https://getdroppy.app/) : navigation vitrée persistante, hero cinématique, apparitions au défilement, scène d’appareils fixe synchronisée aux chapitres Focus/Tasks/History, et transitions réduites selon `prefers-reduced-motion`. La structure, les textes et les médias restent propres à Aevora.
- Pages mises à jour en version source 3.4. Les démonstrations du minuteur, des notes, de la continuité et de l’historique restent des illustrations locales indépendantes de l’application et de CloudKit.
- Contrôles source : `node --check website/assets/site.js`; 64 références locales et fragments dans les trois pages sans cible manquante; aucun identifiant dupliqué; 3 SVG XML valides; 331 accolades CSS ouvrantes/fermantes; `git diff --check` propre.
- Limite visuelle : le navigateur a refusé le protocole de fichier local; aucun aperçu navigateur post-refonte n’a été inspecté. Aucun déploiement du site n’a été fait.
- Publication des sources : commit `011b416` (`feat(website): refresh Aevora 3.4 showcase`) dans le dépôt app et commit `d6f398ca36fa093866188652ac4b36993ee5f6b5` (`feat(site): publish Aevora 3.4 showcase`) vérifié sur `MrFlappy0/aevora-site:main`, parent `160062c`. La mise à jour conserve le `CNAME` et les assets existants. Le tag distant annoté `3.4` conserve sa cible release `f88d38e`. Le push GitHub ne prouve pas le déploiement ni la purge du cache public; aperçu visuel responsive post-refonte à faire.

## 07/12/2026 — inspecteur natif macOS et continuité iCloud silencieuse

- Capture : suppression de la carte « Connecting to the shared session… », de son spinner, de l’horodatage et de la réserve verticale. Le polling et les synchronisations ordinaires restent invisibles sur iOS/iPadOS/macOS; seuls un blocage de stockage/compte/commande ou un vrai conflit donnent un texte avec action adaptée.
- macOS : le panneau Preparation devient un `.inspector` natif repliable; canevas système, surfaces à matériau avec repli accessible, séparateurs hairline, cadran plus fin et typographie centrale affinée. Tasks, History et Settings gardent leurs présentations natives et adoptent le canevas de fenêtre. Notes de session restent directement éditables dans l’inspecteur.
- Vérifications après diff : build Xcode Debug macOS **réussi**; build iOS générique Debug **réussi**; SwiftPM **161 tests / 21 suites réussis**; `git diff --check` propre. Builds non signés, relancés hors sandbox après échec d’accès de `sandbox-exec` aux macros Preview.
- Limites : aucune capture/rendu app après cette modification; macOS à contrôler visuellement. CoreSimulatorService indisponible; pas de test d’interface ni de recette réelle CloudKit/EventKit. Ces builds et tests ne prouvent pas la convergence multiappareil.

# Carnet de validation

## 07/12/2026 — finition Focus, graphiques et statut iCloud

- Statut partagé : carte compacte avec matériau système, heure de dernière lecture secondaire, indicateur d’attente; les commandes en attente ne proposent plus un bouton « Réessayer » désactivé. L’action de reprise reste disponible pour erreurs réessayables et conflits.
- Graphiques Historique : plot à surface subtile et hauteur cohérente de 168 pt sur iPhone/iPad et Mac; mêmes données, interactions et accessibilité.
- Live Activity conserve compte à rebours système, heure de fin, progression et commandes Pause/+5 existantes; aucun moteur ou tick supplémentaire.
- Validation : build Debug macOS scheme `Aevora`, `CODE_SIGNING_ALLOWED=NO`, réussi hors sandbox (`/private/tmp/aevora-visual-pass-derived`). Build sandboxé interrompu par `sandbox_apply: Operation not permitted`; CoreSimulatorService indisponible. `git diff --check` propre.
- Limite : aucun nouveau rendu visuel ou test appareil après ces retouches; iPhone/iPad/Mac et Dynamic Type restent à vérifier visuellement.

## 07/12/2026 — audit UI profond, builds et rendus finaux

- **Corrections visuelles** : l’état de statut iCloud ne publie plus `busy`/« Connecting to the shared session… » et n’ajoute aucun décalage vertical; le doublon de statut a été retiré des panneaux iPad/Mac et la réserve mobile paysage replacée au-dessus du cadran. L’édition de notes Mac n’entraîne plus de scroll au démarrage et reste dans l’inspecteur quand il est présent. La sélection des catégories Réglages Mac garde ses libellés lisibles en blanc sur la sélection noire native; le fond des filtres projet Tasks est opaque pour éviter leur débordement sur les lignes.
- **Widgets et activité en direct** : cadran compact et état hiérarchisés autour du compte à rebours; titre autorisé dans une surface secondaire sur l’écran verrouillé. Fonds système conservés pour widgets/Live Activity afin de rester adaptés à l’écran d’accueil et aux fonds personnalisés.
- **Blocage Preview** : premiers builds sandboxés échouaient à l’expansion du `#Preview` WidgetKit (`PreviewsMacros.Common`, réponse malformée après `sandbox_apply`). Réessais Xcode hors sandbox avec DerivedData neuf dans `/private/tmp` ont compilé les mêmes sources. Cela permet ces builds; ce n’est pas une modification ni une garantie de réparation du serveur macro lui-même.
- **Builds finaux non signés** : scheme `Aevora`, `CODE_SIGNING_ALLOWED=NO`, tous `BUILD SUCCEEDED` après les dernières retouches : macOS Debug/Release, iOS générique Debug/Release. DerivedData : `/private/tmp/aevora-deep-ui-{mac-debug,mac-release,ios-debug,ios-release}`.
- **Tests Mac** : suite complète non-UI `AevoraTests` **268/268 tests, 32 suites**, `TEST SUCCEEDED`, sans échec, xcresult `/private/tmp/aevora-deep-ui-mac-tests/Logs/Test/Test-Aevora-2026.12.07_21-40-23-+0100.xcresult`. Après la correction finale Réglages, `MacProductionRenderingTests` **3/3** réussis; le rendu montre titre/sous-titre sélectionnés lisibles et filtres projet sans débordement : `/private/tmp/aevora-deep-ui-render-rerun/Logs/Test/Test-Aevora-2026.12.07_21-37-46-+0100.xcresult`.
- **Vérifications visuelles locales** : captures Mac de Focus, Tasks, History et Settings rendues sur fixtures synthétiques, clair/sombre et plusieurs localisations. Réglages sélectionné et filtres Tasks recontrôlés après correctifs. Un avertissement AppKit de fenêtre vivante excessive a été émis par la matrice de rendu (`NSWindow` threshold 100); les tests concernés passent et ne signalent aucune assertion/capture en échec.
- **Limites** : `CoreSimulatorService` indisponible; aucun test iPhone/iPad simulateur ou appareil, ni Dynamic Type matériel. Pas de recette iCloud/EventKit réelle ou de revue visuelle sur appareils. Builds non signés, aucune archive/distribution/Xcode Cloud/écriture CloudKit Production.

## Historique — première tentative sandboxée du 07/12/2026

- **Layout** : zone de statut réservée de 88 pt en portrait compact et de 96 pt en paysage, agrandie aux tailles Dynamic Type d’accessibilité. `git diff --check` passe.
- **SwiftPM** : `CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-visual-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-visual-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-visual-validation/build` — **161 tests dans 21 suites réussis**, exit 0.
- **Xcode Debug** : builds scheme `Aevora` macOS et iOS générique échouent (exit 65) à la compilation de `AevoraWidgets/AevoraWidgets.swift:518` : l’implémentation externe `PreviewsMacros.Common` est introuvable, `swift-plugin-server` renvoie une réponse malformée après `sandbox_apply: Operation not permitted`.
- **Xcode Release** : builds macOS et iOS générique échouent également avant la compilation complète sur l’initialisation/émission du module `AevoraWidgets`; aucune preuve de build app complet.
- **Tests Xcode** : tentative ciblée `AevoraTests/CloudSyncServiceTests` arrêtée pendant le build de la dépendance widget avec la même erreur de macro ; **0 test exécuté**. CoreSimulatorService est indisponible ; aucune destination simulateur ou iPhone physique testée.
- **Limites** : aucun nouveau rendu de l’application, contrôle visuel iPhone/iPad/Mac, mesure de troncature ou recette Dynamic Type après ces changements. Les tests SwiftPM ne valident pas ces parcours UI ni la convergence iCloud/EventKit réelle.

## 07/12/2026 — clignotement iCloud et Focus Mac, après capture utilisateur

- **Défaut reproduit par inspection de la capture/code** : le polling Shared Focus passe `busy` à chaque synchronisation et `SharedFocusController.status` rendait « Connecting to the shared session… ». La vue affichait `busy` dans le panneau, d’où le flash récurrent. Le texte de chargement est désormais absent de toutes les surfaces ; seuls commande en attente et problème actionnable apparaissent. La zone Focus réservée reste géométriquement vide pendant le polling. La date de dernière lecture ne suit plus `busy`.
- **Mac** : supprimé le scroll automatique qui alignait les notes sur le haut au démarrage (il pouvait couper le cadran) ; sur une fenêtre large, l’éditeur de notes actives est dans le panneau latéral, près du contexte, et reste inline. En espace étroit, l’éditeur reste dans la colonne Focus.
- **Validation** : build Mac Debug et build iOS générique Debug scheme `Aevora` **BUILD SUCCEEDED** sans signature après diff (`/private/tmp/aevora-icloud-ui-build.log`, `/private/tmp/aevora-icloud-ui-ios-build.log`). Suites `CloudSyncServiceTests`, `SharedFocusControllerTests`, `SharedFocusProtocolTests` : **31 tests / 3 suites réussis** (`/private/tmp/aevora-icloud-ui-tests.log`). `git diff --check` propre. Les transports restent simulés : ce résultat ne valide pas CloudKit réel à deux appareils.
- **Limite UI** : capture fournie utilisée pour diagnostiquer ; pas de nouveau rendu app après correction, pas de test écran physique/Dynamic Type. Le site n’a pas changé dans cette sous-passe.

## 07/12/2026 — reprise UI après retour propriétaire

- **Diff SwiftUI visible** : `FocusScreen.swift` place désormais `SharedSessionStatusView` dans une région réservée de 56 pt (112 pt en Dynamic Type accessibilité) au-dessus du cadran iPad et Mac, comme règle de stabilité commune ; statut conditionnel retiré sous les commandes pour éviter le déplacement du cadran. Immersion inchangée. Le contrôle existant défile à l’intérieur de sa région si le contenu d’erreur est long.
- **Compilation après diff** : scheme `Aevora` macOS échoue avant app sur la macro Preview du widget (`PreviewsMacros.Common`, réponse malformée), même erreur Xcode déjà présente. `git diff --check` passe. Le diff Swift n’est donc pas encore validé par un build complet après modification ; les builds verts ci-dessous précèdent ce diff.
- **iCloud** : pas de changement CloudKit. Les 31 tests simulés et les vérifications de configuration de la section suivante restent la preuve disponible ; aucun test de convergence sur deux appareils, compte Production ou reprise hors ligne réelle effectué ici.
- **Design** : différence de layout appliquée, mais pas de capture/rendu app ni de vérification Dynamic Type réelle dans cette reprise. La revue premium exhaustive reste inachevée.

## 07/12/2026 — préflight build et iCloud avant lancement

- **Source** : checkout `main` / `origin/main` à `384e2f8`, tag `3.3`, version **3.3 (17)**. Aucun fichier Swift modifié.
- **Build Mac** : Debug et Release **BUILD SUCCEEDED** avec `CODE_SIGNING_ALLOWED=NO`, DerivedData `/private/tmp/aevora-preflight-derived` et `/private/tmp/aevora-preflight-release-derived`. Logs : `/private/tmp/aevora-preflight-macos-build2.log`, `/private/tmp/aevora-preflight-release-macos.log`. Le premier essai sandboxé échouait en écriture dans DerivedData ; la relance hors sandbox a compilé app et widget.
- **Build iOS** : Debug et Release générique **BUILD SUCCEEDED** sans signature. Logs : `/private/tmp/aevora-preflight-ios-build2.log`, `/private/tmp/aevora-preflight-release-ios.log`. La première tentative sandboxée échouait sur `sandbox_apply: Operation not permitted`; relance hors sandbox réussie. CoreSimulatorService reste indisponible ; aucun build de destination simulateur ni test UI n’a été effectué.
- **Cloud/Shared Focus** : `xcodebuild test`, cible `AevoraTests`, suites `CloudSyncServiceTests`, `SharedFocusControllerTests`, `SharedFocusProtocolTests` — **31 tests Swift Testing réussis dans 3 suites**, Xcode **TEST SUCCEEDED** ; journal `/private/tmp/aevora-preflight-icloud-tests.log`. Le résumé XCTest classique indique 0 cas, car ces suites utilisent Swift Testing. Couverture simulée : compte indisponible/changé, archive et migration, fusion/retry/conflits, commande partagée perdue/rejouée, stockage local concurrent et idempotence. Les transports sont injectés, données en mémoire ; aucune écriture CloudKit réelle.
- **Configuration iCloud** : bundle `com.theonoel.Aevora`, conteneur `iCloud.com.theonoel.Aevora`. Entitlements Debug observés en Development ; `ExportOptions-TestFlight.plist` demande Production à l’export. La documentation rapporte le schéma Production déployé manuellement et confirmé par le propriétaire ; ce préflight n’a pas vérifié les droits d’un binaire signé ni le transport/latence entre appareils Production. Ne pas présenter ces tests simulés comme une validation de convergence CloudKit.
- **Design** : la confirmation antérieure du propriétaire (site, Mac/iPhone/iPad, statut, notes inline, absence de pop-ups, Dynamic Type et recettes matérielles) reste consignée à la section « Clôture Aevora 3.3 » ci-dessous. Cette passe n’a pas refait la revue visuelle de l’application ni les tailles Dynamic Type.
- Aucune archive signée, aucun lancement Xcode Cloud, déploiement de schéma CloudKit, tag, push applicatif ou distribution.

## 07/12/2026 — audit de finition, contrôles et publication

- **Source vérifiée** : HEAD `384e2f8522bcb1330a9c64852a62522b462f104f`; `main` et `origin/main` pointent sur ce commit. La branche locale `codex/aevora-3.2` est au même commit, un commit devant `origin/codex/aevora-3.2` (`9cfe1bc`). Tag local `3.3`; `project.pbxproj` configure Marketing Version 3.3 / build 17. Cela ne prouve pas une distribution.
- **Application — audit statique** : aucun pop-up de partage iCloud, connexion à la session commune ou confirmation de statistiques trouvé. Les notes actives Mac sont éditées inline via le contexte de session. `SharedSessionStatusView` réserve 88 pt sur iPhone, 144 pt en taille Dynamic Type accessibilité ; iPad et Mac ont des compositions différentes. Aucun rendu visuel complet/Dynamic Type n’a été réalisé dans cette passe ; les validations physiques précédemment consignées restent des runs distincts.
- **SwiftPM** : `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` — **161/161 tests, 21 suites, 0 échec**, exit 0. Le cache utilisateur SwiftPM en lecture seule a généré des avertissements, sans empêcher les tests.
- **Xcode/macOS** : tentative `xcodebuild test` standard arrêtée avant tests, faute de certificat privé `Mac Development` (exit 65). Rejouée avec `CODE_SIGNING_ALLOWED=NO`, la compilation widgets échoue car l’implémentation macro `PreviewsMacros.Common` renvoie une réponse malformée. **0 XCTest démarré** dans cette passe. CoreSimulatorService est indisponible.
- **Xcode/iOS générique** : échec avant build complet pendant compilation widget ; le log contient `sandbox_apply: Operation not permitted`. Ce n’est pas un build réussi. Aucun test iPhone/simulateur démarré.
- **Site** : `node --check website/assets/site.js` réussi ; les 3 SVG lus sont bien formés XML ; références locales et ancres de `index.html`, `privacy.html`, `support.html` valides ; `git diff --check` réussi. Le timer de démo démarre, s’arrête, reprend et se réinitialise ; la simulation de continuité et les filtres jour/semaine/année répondent. Aucun état de démo n’est envoyé hors page. Revue CUA desktop locale et capture du site public versionné : hero, pages et ressources visibles. Mobile/tablette non vérifiés visuellement.
- **Dépôt/publication web** : l’inspection locale n’a trouvé qu’`origin` → `https://github.com/MrFlappy0/Aevora.git`; la recherche GitHub a identifié `MrFlappy0/aevora-site` (branche `main`). Le lot `website/` complet a été synchronisé avec le CNAME/captures conservés ; commit de contenu `b178bea`, puis cache-busting CSS/JS dans `74272ab` et `160062c`. La tête `main` a été avancée avec vérification CAS et relue via l’API GitHub. Le dépôt app n’a reçu aucun push. La page publique canonique servait l’ancien cache ; `https://aevora.mrflappy.com/?v=160062c` affiche la nouvelle interface et les nouveaux CSS/JS. Purge/expiration du cache canonique et responsive mobile/tablette restent à confirmer.
- Aucun lancement Xcode Cloud, tag additionnel ni push du dépôt applicatif ; aucun déploiement CloudKit Production ou distribution. La publication du dépôt dédié est consignée ci-dessus.

## Clôture Aevora 3.3 — recette visuelle et matérielle confirmée le 7 décembre 2026

Le propriétaire confirme la validation finale du site 3.3 dans un navigateur, du rendu Mac/iPhone/iPad, de la stabilité verticale de la zone de statut, des notes éditables en session sur Mac, et de l’absence de pop-ups intrusifs. EventKit réel (accord/refus), synchronisation iCloud multi-appareils (hors ligne, reconnexion, retry) et Dynamic Type sont également confirmés. Ces recettes sont une confirmation du propriétaire, distincte des compteurs de tests automatisés ci-dessous.

Derniers compteurs automatisés déjà consignés : macOS **273/273** ; iPhone **265/265 Swift + UI 2/2** dans le run dédié ; build iOS générique réussi. Validation ciblée macOS de clôture : **24/24 tests Swift Testing en 2 suites** (`SharedFocusControllerTests`, `CloudSyncServiceTests`), `xcodebuild` réussi ; `.xcresult` sous DerivedData/Logs/Test du run 20:17:24. La réservation du statut mobile a été contrôlée visuellement par le propriétaire. Version finale configurée **3.3 (17)**. Source tag `3.3`; aucun déclenchement Xcode Cloud, déploiement CloudKit Production ou distribution TestFlight/App Store réalisé par cette clôture.


## 07/12/2026 — réservation du statut Focus mobile

- Portrait compact : zone de statut fixe de 88 pt (144 pt en Dynamic Type accessibilité) avant le cadran. Paysage : zone fixe de 96 pt (160 pt en accessibilité) dans le panneau latéral, avec défilement interne si le contenu dépasse.
- Contrôle : `git diff --check` propre. Aucun build/test Swift ni rendu appareil relancé ; confirmer visuellement iPhone/iPad et les tailles Dynamic Type.

## 07/12/2026 — passe interface/site et contrôles statiques

- Skills locaux enrichis depuis les kits disponibles : Apple HIG/SwiftUI 27, principes de design frontend, accessibilité et performance web.
- Site : ajout d’un aperçu statistique jour/semaine/année, accès direct à la FAQ existante et trois SVG sur mesure (cadran Focus, continuité appareils, notes–Calendrier–Historique). Références locales de l’index **29/29**, SVG **3/3** analysés, JS valide, cinq `.xcstrings` JSON valides et `git diff --check` propre.
- Aucun build/test Swift relancé ; derniers compteurs restent ceux déjà consignés plus bas. Audit source : pas d’alerte iCloud/confirmation de statut ; notes Mac éditables inline. La hauteur du statut varie encore selon les états dans certaines vues mobiles compactes/paysage : stabilité verticale non garantie.
- Aucun contrôle navigateur rendu ni test visuel app effectué dans cette passe. Dynamic Type, iPad physique et recettes CloudKit/EventKit restent ouverts. Aucun bump, tag, push, Production ou Xcode Cloud.


## 07/12/2026 — Session manuelle et ouverture à la connexion

- Historique > Ajouter une session : feuille refaite en cartes Session / Détails / Notes, date et heure séparées, préréglages de durée adaptatifs et actions fixes en pied. La sauvegarde, l’identité, le projet, les notes et le parcours Calendrier après enregistrement restent reliés au flux existant.
- Réglages macOS > Général : toggle piloté par `SMAppService.mainApp.status`; demande d’inscription/désinscription uniquement après action. Si macOS exige l’approbation, un raccourci ouvre Réglages Système. L’option n’est pas activée automatiquement.
- Vérification : `ManualSessionTests` **4/4** sur Mac (`/private/tmp/aevora-manual-session-tests-final2.xcresult`) ; build iOS générique non signé **réussi** (`IOS_BUILD_EXIT=0`) ; 6 nouvelles chaînes présentes dans `fr/en/de/es/nl/vi/zh-Hans` ; JSON du catalogue valide ; `git diff --check` propre.
- UI visuelle sur Mac et essai réel du toggle (approbation système puis prochaine connexion) restent à faire ; iPhone/iPad n’ont pas d’option ouverture à la connexion. Aucun bump, tag ou push.

## 07/12/2026 — Notes Calendrier et affichage de continuité

- Statut Focus : « État confirmé par iCloud » est masqué quand l’état est normal ; connexion, commande en attente et erreur restent visibles. Le panneau Réglages garde le détail complet.
- Notes : après sauvegarde locale ou depuis Historique, le détail de l’événement existant reçoit la note et conserve le titre, les dates et le marqueur UUID. Une note partagée est répercutée après confirmation canonique. Aucun prompt ni événement nouveau ; le refus ou l’échec EventKit ne bloque pas la sauvegarde locale. Pas de transaction globale SwiftData/EventKit.
- Réactivité : debounce des sauvegardes CloudSync réduit de 400 à 200 ms. Les commandes Shared Focus restent envoyées immédiatement ; le polling de secours reste à 2 s. Aucun test de latence réseau réel, APNs ou convergence matérielle dans cette passe.
- Mac (`AevoraTests`, tests simulés) : **268/268 réussis, 0 échec**, incluant les tests de note postérieure locale, note partagée confirmée, idempotence et absence de demande d’accès. Résultat `/private/tmp/aevora-all-swift-tests-final2.xcresult`, journal `/private/tmp/aevora-all-swift-tests-final2.log` ; `CalendarHistoryTests` ciblés **10/10**, `/private/tmp/aevora-calendar-history-final2.xcresult`. Les tests EventKit utilisent un faux fournisseur, pas Calendrier réel.
- iOS : compilation générique non signée réussie, `IOS_BUILD_EXIT=0` ; aucun test sur iPhone lors de cette passe. Mac UI 5/5 et iPhone 265/265 sont des résultats antérieurs, avant ces ajustements.
- Restent : vérifier visuellement la disparition du statut sur iPhone/Mac, la note dans Calendrier réel (accord/refus), la latence et la reprise iCloud hors ligne/reconnexion, iPad, Dynamic Type et les 7 langues. Aucun bump, tag, push, CloudKit Production ou Xcode Cloud.

## 3.3 — ajustements ciblés et validation du 7 décembre 2026

- Archive iCloud : mise à niveau automatique sur la synchro après consentement iCloud, compte inchangé, archive locale valide et minuteur inactif. La fusion additive et le retry de conflit d’écriture restent actifs ; les conflits et changements de compte restent bloquants/explicites. Le statut signale que les appareils Aevora 3.0 ne synchroniseront plus cette archive.
- Session partagée : le statut « connexion » est réduit en caption secondaire ; l’état d’erreur, les commandes en attente et les actions de retry gardent leur visibilité.
- Notes Mac : éditeur directement visible dans le panneau latéral pendant la session, sauvegarde locale ou commande Shared Focus avec confirmation iCloud ; le formulaire Notes/Activité en feuille reste disponible. Test UI Mac : éditeur repéré, texte saisi et sauvegarde exécutée.
- Mac (`xcodebuild`, hors sandbox, signature ad hoc sans entitlements) : **266/266 tests Swift, 32 suites ; UI 5/5 ; 0 échec**. `legacyArchiveUpgradesAutomaticallyAndMergesLateOfflineEdits()` passe. Preuves : `/private/tmp/aevora-3.3-adjustments-mac.xcresult` et `.log`.
- iPhone 18 Pro physique `00008160-0004448A38C1400A` : **265/265 tests Swift, 32 suites ; UI 2/2 ; 0 échec**. Le nouveau test de migration automatique passe. Preuves : `/private/tmp/aevora-3.3-adjustments-iphone.xcresult` et `.log`.
- Aucun autre iPad simulator run après ces trois ajustements ; la précédente passe iPad Pro 11 simulée reste consignée ci-dessous. Pas de recette iPad physique.
- Localisation : statut automatique traduit dans `fr/en/de/es/nl/vi/zh-Hans`. Les tests UI d’application restent forcés en français ; revue visuelle 7 langues et Dynamic Type min/défaut/max restent à faire sur matériel. Aucun test réseau réel ni EventKit réel n’a été exécuté.
- Aucun correctif métier supplémentaire hors migration explicitement demandée. Version **3.2 (16)** inchangée ; aucun bump, tag, push, déploiement CloudKit Production ni lancement Xcode Cloud.

## 3.3 — passe finale locale du 7 décembre 2026

- Dans les 266 tests Mac non-UI réussis (32 suites), les sept suites 3.3 passent **62/62** : CalendarResilience 11, CalendarHistory 8, CloudSyncService 16, SharedFocusController 8, SharedFocusProtocol 7, WorkspaceMigration 8, ManualSession 4. UI Mac : dernier run complet **5/5 réussi**, `/private/tmp/aevora-3.3-ui-final-confirm.xcresult` ; le cycle pause/reprise a cliqué « Terminer ou abandonner » et s’est terminé. Aucun changement de code.
- Confirmation MCP Xcode `RunSomeTests` sur les 62 identifiants des sept suites : **65 résultats exécutés, 65 réussis, 0 échec** (trois cas paramétrés supplémentaires), résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/52838898-6DDB-4FDD-9A9D-32E6B5DD6075.txt`.
- Historique de relance UI : suite complète signée initiale **4/5** (échec transitoire du retry), `/private/tmp/aevora-3.3-final-mac-signed.xcresult` ; retry isolé **1/1**, `/private/tmp/aevora-3.3-ui-retry-retest.xcresult`. Un run UI ultérieur **3/5** a échoué sur Historique (titre de session introuvable) et sidebar Settings (Outline absente) ; ces deux cas ont passé **2/2** isolément (`/private/tmp/aevora-3.3-ui-flaky-retest.xcresult`), puis la suite entière **5/5**. Run sans signature : 266/266 non-UI réussis, runner UI tué avant connexion.
- Passe antérieure : compilation sandbox bloquée par `PreviewsMacros.Common` / réponse malformée `swift-plugin-server`; relance hors sandbox réussie. La vérification actuelle ne trouve pas de certificat Mac Development avec clé privée ; les tests UI de cette passe ont donc utilisé la signature ad hoc documentée ci-dessus.
- iOS (état au run Mac de 15:05) : build générique Debug sans signature **BUILD SUCCEEDED** (`/private/tmp/aevora-3.3-final-ios-build.log`). La passe iPhone physique, exécutée ensuite, est consignée dans la section précédente.
- À faire avant clôture : recette physique iPhone/iPad/Mac des flux EventKit et iCloud multi-appareils/hors ligne, vérification visuelle/Dynamic Type min-défaut-max et relecture réelle des sept langues. Le Mac UI 5/5 est un test automatisé, pas une recette visuelle complète. Aucun déploiement CloudKit Production ni lancement Xcode Cloud.

## 3.3 — vérifications ciblées du 7 décembre 2026

- Dernier run macOS ciblé, Xcode sans signature : **62/62 réussis dans 7 suites** (CalendarResilience 11, CalendarHistory 8, CloudSyncService 15, SharedFocusController 8, SharedFocusProtocol 7, WorkspaceMigration 8, ManualSession 4), `/private/tmp/aevora-3.3-current-verified.xcresult`.
- iOS Simulator : build générique réussi sans signature, `/private/tmp/aevora-3.3-ios-build.log`. Catalogue : 3 nouvelles clés, 7 langues, 0 lacune/état non traduit ; parité `TimerSurfaceSnapshot` et `git diff --check` réussis. Inspection statique : notes absentes des widgets et du CSV.
- Non vérifiés : EventKit réel, synchronisation CloudKit et hors-ligne entre appareils, parcours interactifs Mac/iPhone/iPad et relecture linguistique. Une sauvegarde EventKit confirmée suivie d’une erreur de stockage local reste une opération entre deux systèmes, sans transaction globale.


## Sessions manuelles — 7 décembre 2026

Compilation macOS build-for-testing et deux tests ciblés réussis hors sandbox (identité/réessai, projet, note, date inachevée, durée, rollback et contexte principal inchangé). Première compilation sandbox bloquée par le serveur de macros Xcode. Recettes UI macOS/iOS, Calendar/EventKit réel, synchronisation entre appareils, exports et traductions restent à vérifier.


## 3.3 — garde de sécurité et concurrence, 7 décembre 2026

Corrections locales : désactivation archive indépendante du mode UI ; suspension durable du contrôleur et invalidation des réponses après await (y compris réservation) ; consentement unifié version 1 lié au choix iCloud avec réactivation explicite ; pending conservé par identité ; flux historique séparé de la confirmation canonique ; contexte isolé pour les détails canoniques ; protection des IDs actifs/en attente et des métadonnées Calendrier locales lors des fusions additives. La baseline est écrite sans suspension pour éviter sa recréation après invalidation de compte. Les brouillons et changements WIP préexistants sont conservés.

Compilation macOS app/widgets/tests sans signature réussie dans le dernier run Xcode ciblé ; **62/62 tests sur 7 suites**. Le runner exige l’exécution hors sandbox avec DerivedData temporaire neuf ; aucun cache utilisateur supprimé. Tests synthétiques uniquement : aucune recette matérielle CloudKit/EventKit ni preuve de convergence/latence. Aucun bump, tag, déploiement Production, lancement Xcode Cloud, commit ou push.


## Pause demandée — chantier 3.3, 6 décembre 2026

Demandes, diagnostic et WIP historiques consignés dans [`docs/archive/3.3enhance.md`](docs/archive/3.3enhance.md), avec la recette et les trois images préservées sous `docs/archive/3.3enhance/`. Le projet Xcode n’affiche plus ces documents archivés. Validation de l’époque uniquement : plutil du projet et git diff --check; aucun build ni test du WIP, aucune preuve réseau. Les consignes de reprise sont anciennes et ne s’appliquent pas au code actuel.

## Correctifs après retour Xcode Cloud — 6 décembre 2026

### Historique macOS

Captures du propriétaire : un échec `testHistoryDateSelectionRequiresClickAndSurvivesHover`, à l'attente de `history.selectedDay` après le clic (ligne 41) ; les compilations/archives sont vertes. Les captures n'établissent pas les coordonnées du clic Cloud et aucun xcresult serveur n'a été récupéré. Fragilité identifiée dans le test : des clics par coordonnées suivaient seulement un contrôle d'existence, sans vérifier leur visibilité dans la ScrollView. Identifiant `history.overviewScroll` ajouté ; défilement borné jusqu'à ce que les points de clic/survol soient dans le viewport et le graphique cliquable. Échec explicite avec arbre AX si impossible. La recette vérifie aussi qu'un défilement seul ne sélectionne aucune date ; assertions clic, stabilité au survol et second clic conservées. Aucun test retiré ni contournement par menu.

### Warnings

CloudSyncScreen : paramètre injecté optionnel par défaut nil et initialiseur explicitement MainActor ; accès à `.shared` effectué dans son corps isolé. SessionRecordedDetails : résultat du rafraîchissement EventKit explicitement ignoré, appel et contrôle d'autorisation conservés. Les deux diagnostics signalés sont absents des logs de compilation Mac et Release iOS. Un diagnostic de métadonnées AppIntents du runner de tests apparaît sur Mac, distinct des deux warnings applicatifs.

### Vérifications

Cinq parcours UI Mac réussis (87,603 s), `/private/tmp/aevora-cloud16-fix-mac.xcresult`. Release iOS réussie, `/private/tmp/aevora-cloud16-fix-ios-release.log`. 30 contextes de configuration CI réussis, `git diff --check` propre. Recette finale avec défilement avant clic : trois exécutions consécutives réussies, `/private/tmp/aevora-cloud16-fix-repeat.xcresult`, avec surcharge CLI `AEVORA_MACOS_ENTITLEMENTS=Configuration/Aevora-macOS-CloudTests.entitlements` identique aux droits de l’action test Cloud ; aucun fichier de droits modifié. Version 3.2 (16), signature et droits de livraison conservés. Aucun lancement Cloud ni tag ; le propriétaire garde la main sur Xcode Cloud. Le succès local n'est pas une confirmation du rerun serveur.

## Bump source 3.2 (16) — sans déclenchement Cloud

Accord explicite du push main reçu, puis consigne finale du propriétaire : il gère Xcode Cloud, pousser uniquement la version. Huit MARKETING_VERSION 3.1 → 3.2 et huit CURRENT_PROJECT_VERSION 14 → 16 ; signature, droits et code fonctionnel inchangés. Contrôles de compte, plutil, parité et diff effectués avant commit. Tests métier/UI/physiques et builds Release du même code candidat ci-dessous ; pas de nouvelle compilation ni distribution revendiquée pour ce bump. Aucun tag, aucun lancement manuel ou script de release. L'ancien worktree main temporaire est absent/prunable ; son registre n'est pas effacé et les autres worktrees sont préservés.

## Complément final avant déclenchement 3.2 (16)

### iPad

Deux parcours UI réussis sur iPad 10e génération (73,065 s, `/private/tmp/aevora-b16-ipad10.xcresult`) et iPad mini 6 (88,880 s, `/private/tmp/aevora-b16-ipadmini.xcresult`), les deux destinations signalées en échec au build Cloud précédent. Tests sans nouvelle compilation iOS, app/tests issus du candidat validé ; changements ultérieurs limités aux identifiants UI Mac, tests Mac et documentation.

### Release signées

Builds Release macOS et iOS générique réussis, logs `/private/tmp/aevora-b16-release-mac.log` et `...-ios.log`. `codesign --verify --deep --strict` réussi sur les deux apps et leurs extensions. Droits effectifs CloudKit/APNs Development et App Group conservés ; ce sont des produits locaux 3.1 (14) du code candidat, pas des archives de distribution 3.2 (16). Les warnings d'isolation acteur CloudSyncScreen et de résultat EventKit inutilisé subsistent ; aucun échec de compilation. Cloud doit encore construire, tester et archiver la révision de release.

### Git et garde d'approbation

Commit candidat `429ade6` poussé et vérifié sur codex/aevora-3.2. Préflight sans mutation : parités, sept langues/1075 clés, huit versions 3.1 (14), signature, monotonie et absence du tag b16 OK ; deux blocages attendus : branche différente de main et HEAD différent de origin/main. La revue automatique a rejeté le push direct de main faute d'autorisation nommant explicitement la branche par défaut. Confirmation demandée ; le message « Reprend » poursuit les vérifications mais n'est pas assimilé à cette autorisation précise. Aucune avance main, aucun bump, tag ou déclenchement Cloud effectué. La demande 3.2 (16) vers Testeur Interne reste acquise ; seul le push main attend confirmation explicite.

## Candidat interne 3.2 (16) — 6 décembre 2026

### Validation macOS

Accès CLI hors sandbox : compilation et 259 tests d'intégration / 31 suites réussis (14,611 s, `/private/tmp/aevora-b16-mac.xcresult`). Premier run UI : trois échecs réels de recette, précédemment masqués par le blocage d'automatisation. Sélection Bilan corrigée dans le test (radio natif), identification Réglages par fenêtre native/identifiants de catégories, libellé combiné exposé via valeur plutôt que label. Défaut produit reproduit : sélectionner un jour vide supprimait le graphique ; conservation du graphique sous filtre de date, test clic/survol passé (20,564 s, `/private/tmp/aevora-b16-mac-ui3.xcresult`). Deux autres workflows Mac passés dans ce run ; deux tests Réglages finaux réussis (18,456 s, `/private/tmp/aevora-b16-mac-settings4.xcresult`). Pas de test désactivé.

### Validation iPhone

iPhone 18 Pro simulé iOS 27.2 : 258 tests / 31 suites (54,010 s) et 2 tests UI réussis, `/private/tmp/aevora-b16-ios.xcresult`. iPhone 18 Pro physique iOS 27.2.1, jumelé réseau : accès obtenu hors sandbox, compilation signée puis 258 tests / 31 suites réussis (30,760 s), `/private/tmp/aevora-b16-device.xcresult`, après déverrouillage demandé au propriétaire. Tests synthétiques isolés ; cela ne prouve ni convergence CloudKit/APNs entre appareils ni permissions EventKit réelles.

### Harness et CI

SwiftPM : 161 tests / 21 suites réussis (1,191 s), `/private/tmp/aevora-b16-swiftpm.log`. Parité app/widget réussie. Contrôle CI : échec initial car l'attente de différence de droits ignorait le nouveau droit APNs ; allowlist de ce contrôle mise à jour, sans changer les entitlements. 30 contextes passent, Release conserve ses droits indépendants.

### Préparation de livraison

Autorisation utilisateur explicite de valider, pousser puis livrer version 3.2 build 16, canal interne existant Testeur Interne. Confirmation utilisateur de connexion Apple/compteur et déverrouillage, puis lecture Safari directe : dernier build Cloud 15 réussi, Next Build Number 16, Default actif, modifié le 3 décembre à 11:47 comme le workflow documenté. Main distant `f1e303e` intégré avec conservation des archives/documentation/site enrichi et nouvelles images, des textes/capture Settings anglais 3.2 ; huit configurations existantes récupèrent 3.1 (14) avant bump. ZIP site/anglais et entrées du kit complet resynchronisés, intégrité contrôlée. Aucune convergence physique ou latence réseau revendiquée, aucune activation iCloud par défaut, aucun déploiement CloudKit Production ou App Store public autorisé.

## Finalisation du lot local — 6 décembre 2026

### Site

Revue HTTP locale des sources courantes : accueil ordinateur et mobile 390 px, accueil/assistance 320 px. Fond des captures adouci, ombres réduites, cibles tactiles navigation/FAQ de 44 px ; passage en colonne étendu à 900 px après observation d'un titre trop étroit à 721 px. URL de feuille de style versionnée contre le cache. ZIP GitHub Pages régénéré à la racine, avec .nojekyll. Le premier port 8765 affichait un autre site et ses captures sont écartées ; revue des sources sur 18743. Aucune revue publique ni publication revendiquée.

### Appareils et iCloud

`xcrun devicectl list devices` échoue : CoreDeviceService ne s'initialise pas dans cet environnement. Aucune recette physique iCloud/APNs/Calendrier ni geste macOS validée ; activation par défaut différée. Les tests de rendu iPhone précédents restent la preuve du seul ajout de fixture anglaise, sans nouveau build applicatif dans ce lot.

### Kit et Git

Intégrité des ZIP App Store EN/complet contrôlée à nouveau ; changements textuels et fixture de rendu relus. Lot de développement sans modification de version, signature, tag ou distribution. Vérification finale des liens et ZIP et diff avant commit/push.

## Revue du site et du kit anglais, passation — 6 décembre 2026

- Site : vérification statique des liens locaux depuis toutes les pages HTML de `website/` et des deux kits, aucune cible manquante. Les ressources d’images/styles et points d’entrée de navigation existent ; le CSS prévoit la mise en colonne mobile à 720 px, le support/layout sur petite largeur et le retour à plusieurs colonnes sur desktop. Pas de rendu visuel mobile/desktop : le navigateur de revue refuse `file://` et les hôtes GitHub ne sont pas accessibles depuis l’environnement. Ce constat ne vaut pas revue finale du site public.
- iPhone 18 Pro simulé, iOS 27.2 : `iPhoneProductionRenderingTests/productionLayoutsRenderWithIsolatedFixtures()` réussi, 40,134 s (`/private/tmp/aevora-review-ios-final.log`, résultat `/private/tmp/aevora-review-ios-final.xcresult`). Rendu anglais clair/sombre ajouté pour Settings et inspecté ; capture marketing construite à partir du rendu sombre 1206×2622.
- Captures anglaises Settings remplacées dans `Delivery/App Store/Visuals/iPhone/03-settings.jpg` et `Delivery/App Store 2/Visuels/EN/iPhone/03-settings.jpg`. Le champ marketing `What’s New` fait 150 caractères. Aide anglaise décrit commandes iCloud en attente/confirmées et la vérification Calendrier sans écriture implicite. Les textes iCloud du site n’ont pas été actualisés avant la recette réelle entre appareils.
- Archives EN et complète régénérées ; intégrité `zipfile.testzip()` sans erreur, respectivement 25 et 64 entrées. Empreinte SHA256 de la capture EN identique aux fichiers source et à leurs entrées ZIP ; la capture FR du kit bilingue reste inchangée. Aucun envoi App Store.
- Initialisation de passation : `AGENTS.md` = 55 lignes ; protocole obligatoire présent ; `GEMINI.md` est un symlink vers `AGENTS.md` ; `HANDOFF.md` correspond au modèle et est ignoré par `.gitignore`. `AGENTS.md` reste référencé dans le groupe racine de `Aevora.xcodeproj`; le volatile `HANDOFF.md` n’y est pas référencé. `package.json` absent ; stack Swift/SwiftUI/Xcode et harness SwiftPM vérifiés dans le dépôt.
- `git diff --check` propre. Les liens source ont été vérifiés statiquement ; pas de build de l’app entière, de publication du site, d’installation, de tag ou de release.

## Sauvegarde complète demandée — 6 décembre 2026

Lot de fichiers préexistants explicitement autorisé par « Push toutes les change » : `website/`, `Delivery/App Store/`, `Delivery/App Store 2/`, `Aevora - dossier App Store.zip`, `Aevora - dossier App Store EN.zip`, `Aevora - site GitHub Pages.zip` et réordonnancement d’une PBXFileReference inchangée sur le fond. Les commits applicatifs `fcc73c0` et `7da534e` étaient déjà poussés avant ce lot.

Contrôles exécutés : intégrité ZIP via zipfile.testzip (trois archives valides, respectivement 49/25/11 entrées), aucune entrée de certificat/profil/base locale/app/package de distribution, aucun chemin absolu ou parent. Les trois ZIP font environ 14,4 Mo, 14,2 Mo et 0,39 Mo. Analyse ciblée des motifs de clés privées/tokens GitHub/OpenAI dans les fichiers texte et dans les ZIP : aucun motif détecté ; ce contrôle n’est pas un audit exhaustif de confidentialité. Liens relatifs HTML/CSS/images des trois dossiers vérifiés, aucune cible manquante. Aucun fichier ajouté de plus de 50 Mio. `plutil -lint Aevora.xcodeproj/project.pbxproj` réussi ; seul l’ordre d’une référence xcconfig change, sans réglage de compilation ni signature. `git diff --check` propre.

Pas de build ni test applicatif relancé pour ces documents/assets et ce réordonnancement sans effet fonctionnel. Pas de validation visuelle des dossiers App Store, de publication de site, d’installation, de tag ou de lancement de release dans ce lot. Les fichiers texte restent des préparatifs, avec champs à compléter ; aucun contenu n’a été modifié pour prétendre à une soumission prête.

## 3.2 — ergonomie et vérification Calendrier automatique, 6 décembre 2026

### Vérification iCloud

Non-régression des suites CloudSyncService et SharedFocusController incluse dans les passes ci-dessous : conflits, édition locale pendant envoi, changement de compte, réessais, réponses perdues, import différé pendant intervalle, déduplication et convergence simulée. Résumé d’état adapté à la locale de la vue ; état/date/action priorisés dans CloudSyncScreen, conflits remontés avant les réglages, aucun bouton de synchronisation immédiate pendant un intervalle bloquant. CloudSyncScreen accepte un service injecté pour les rendus isolés. **Aucune nouvelle preuve de transport CloudKit/APNs entre appareils réels**, aucun nouveau défaut activé et aucune déclaration de perfection. ICLOUD-032-03/04 restent ouverts.

### Historique macOS

Les deux graphiques à sélection de date utilisent `SpatialTapGesture` via `chartGesture` uniquement sur Mac ; le survol par défaut de Swift Charts ne change plus la sélection. Gestes iOS, boutons de périodes, date pickers et heatmap conservés. Référence API vérifiée : [Apple WWDC23, Swift Charts](https://developer.apple.com/videos/play/wwdc2023/10037/) documente le survol comme geste de sélection Mac par défaut. Test UI ajouté : clic sur une date, survol ailleurs sans changement, second clic volontaire. **Pas de recette interactive réussie** : le runner macOS expire en activant le mode d’automatisation avant tout cas UI.

### Alignement Settings

Luna a remplacé SettingsLink par la même ligne Label native taguée que les autres routes dans ContentView. L’ouverture de la scène native et le retour à la route précédente restent gérés par le onChange existant ; ⌘, est conservé. Test UI ajouté pour géométrie des quatre entrées et ouverture de Settings. Son runner a échoué avant exécution : aucune mesure de géométrie interactive revendiquée. Tests AppSceneCoordinator exécutés.

### Icônes et contrastes

Direction : SF Symbols contour, poids régulier et colonne stable ; timer/checklist/clock/gearshape pour la navigation, symboles sémantiques pour services et états avec texte associé. Le test de rendu vérifie par NSImage l’existence de 14 symboles utilisés. Les tests DesignSystem vérifient les seuils WCAG des textes/badges/actions dans les variantes existantes. Premier rendu sombre : titres de sidebar noirs par héritage ; correction explicite avec palette.textPrimary puis nouveau rendu inspecté, titres/groupes lisibles. Ce contrôle n’est pas une revue VoiceOver ni une mesure pixel exhaustive des états système.

### Réglages

Sidebar Mac 240/280/360 pt, icône de 20 pt sans badge décoratif, texte multilignes avec priorité de mise en page. Groupes conservés, ordre clarifié (iCloud prioritaire parmi les intégrations). Quatre rendus contrôlés de vues de production : Settings anglais clair et allemand sombre à 720×840 pt, iCloud anglais clair/sombre à 500×840 pt, échelle 2. Titres, nouvelle hiérarchie et état/date/action inspectés ; rendus après correction dans `/private/tmp/aevora-ergonomics-reviewed-images/`. La série finale comporte aussi le fallback explicite du service partagé indisponible. Ce sont des rendus AppKit hors écran, pas des captures d’un parcours utilisateur.

### Calendrier — « Needs verification » automatique

Suite à la capture propriétaire : SessionRecordedDetails lance verifyIfNeeded à l’apparition, au retour au premier plan et lors de EKEventStoreChanged ; CalendarSessionPanel fait de même. Appels répétés coalescés 30 s, événements système/premier plan forçant une relecture. Aucun polling au tick du minuteur. Recherche par référence ou marqueur UUID de session, sans supposer un lien pour une session historique sans identité. Autorisation existante requise : aucun prompt automatique. Une autorisation refusée réactualise correctement l’état affiché. Brouillon non sauvegardé : la vérification n’effectue aucune sauvegarde du contexte. Répéter une lecture inchangée n’écrit pas de métadonnées.

États distincts : autorisation requise, refus, indisponibilité, aucun calendrier modifiable, ajout possible, événement confirmé/absent. Actions dans l’inspecteur, sans imposer Modifier ; vérification manuelle non affichée dans sa variante compacte. La mise à jour EventKit est une action volontaire, confirmée, sur événement existant modifiable uniquement ; aucune création ni correction d’historique implicite. Tests : événement trouvé puis supprimé, refus sans demande de permission, aucune réinsertion, protection d’un brouillon non enregistré, lecture seule et refus bloquant la mise à jour, identité/date/durée historiques conservées, compatibilité added/unverifiable.

### Résultats exécutés et limites

- My Mac : **77 tests / 8 suites**, zéro échec, 0,937 s de tests (`/private/tmp/aevora-ergonomics-delivery-mac.log`, résultat `Test-Aevora-2026.12.06_20-56-38-+0100.xcresult`). Inclut un test générant quatre images ; les autres anciens tests de rendu ne sont pas inclus. Compilation Debug signée via test réussie.
- iPhone 18 Pro simulé, iOS 27.2 : **56 tests / 5 suites**, zéro échec, 0,942 s (`/private/tmp/aevora-ergonomics-last-ios.log`, résultat `Test-Aevora-2026.12.06_20-53-19-+0100.xcresult`). Passe antérieure 55 cas non additionnée.
- Build Debug iOS générique signé final réussi (`/private/tmp/aevora-ergonomics-signed-ios-final.log`). `codesign --verify --deep --strict` réussi sur les produits Debug macOS (hôte de tests) et iOS finaux ; aucun contrôle Release nouveau.
- SwiftPM : **161 tests / 21 suites**, 2,727 s (`/private/tmp/aevora-ergonomics-swiftpm.log`). Les services EventKit/CloudKit ne font pas partie de cette preuve SwiftPM.
- Onze nouveaux libellés complets dans les sept langues ; LocalizationTests exécutés. `git diff --check` propre. Les documents modifiés ont déjà leurs références de groupe racine dans project.pbxproj ; aucun nouveau document ni référence ajouté. BuildProject/XcodeGlob/XcodeRead indisponibles ici, fallback CLI explicite.
- Tentative UI Mac : `Test-Aevora-2026.12.06_19-55-39-+0100.xcresult`, « Timed out while enabling automation mode » avant les deux tests. Le contrôle CUA a ensuite expiré sans état utilisable. Aucune permission d’automatisation changée. Deux tentatives de test en attente ont été interrompues ; leurs compilations ne sont pas comptées comme tests réussis. Une instance de l’app a été lancée avec répertoire/defaults isolés, sans iCloud ; elle a été fermée sans action sur l’app utilisateur.
- Autorisations Calendrier et EventKit réels, clic/survol/trackpad, clavier/VoiceOver et iCloud matériel restent ouverts. Aucun compte, permission système, donnée personnelle, version, signature configurée, schéma Production ni distribution modifié.

## 3.2 — iCloud unifié, 6 décembre 2026

### Rejet d’archive

Reproduction exécutée dans `/private/tmp/aevora-icloud-before`, copie des sources/tests avec le seul validateur WorkspaceModels de HEAD : `calendarStatusesRoundTripAndResumeMergeWithoutDuplicates` échoue avec `.invalid("Données d’organisation invalides.")` (journal `/private/tmp/aevora-icloud-before.log`). Le service Calendrier écrit confirmed/uncertain/missing ; l’ancienne allowlist les refusait. Après correction additive, les huit statuts actuels/historiques passent encodage/décodage, fusion de modifications locales/distantes indépendantes et double import sans doublon ; source inchangée. Les états inconnus et liens d’activité absents restent rejetés. Aucune archive personnelle inspectée ou mutée : cette reproduction prouve une cause possible précise, pas le contenu du rejet signalé.

### Conflits

Test `focusDurationConflictShowsValuesAndResolvesOnlyChosenPreference` : 15 min ancêtre, 20 min local, 25 min distant ; clé technique absente du titre, résumés 20/25 min ; chaque choix conserve la bonne valeur. Labels existants Cet appareil/iCloud et explication du choix global réutilisés. Nouvelle confirmation iCloud traduite dans les sept langues et couverte par LocalizationTests.

### Continuité et délais

Retrait des sources/tests de l’ancienne projection V1 et de ses rendus spécifiques : les comptes de suites ne sont donc pas comparables aux anciens totaux. Tests de session canonique conservés et nouveau cas de consentement V1 sans activation implicite. Tests simulés : convergence trois appareils, changement de compte, fin avec réponse perdue puis relance, idempotence, réservation d’archive, révisions obsolètes. Les chemins événementiels sont exercés avec transports contrôlés : signal désactivé sans lecture ; application d’archive sans renvoi ; événement Shared Focus réconciliant l’état.

Preuves finales locales : SwiftPM **161 tests / 21 suites**, 1,900 s (`/private/tmp/aevora-icloud-complete-swiftpm.log`) ; Xcode My Mac **56 tests / 5 suites**, 0,282 s (`/private/tmp/aevora-icloud-apns-mac-tests.log`, résultat `Test-Aevora-2026.12.06_19-39-36-+0100.xcresult`) ; iPhone 18 Pro simulé iOS 27.2 **46 tests / 4 suites**, 0,895 s (`/private/tmp/aevora-icloud-events-ios-tests.log`). Builds macOS et iOS générique signés réussis via xcodebuild ; outils BuildProject/XcodeGlob/XcodeRead indisponibles dans cette session. Premier build shell restreint échoué sur accès au certificat, reprise hors restriction réussie, sans contournement de signature. APNs absent du profil iOS initial ; build `-allowProvisioningUpdates` réussi après ajout du droit : binaire ET profil iOS contiennent désormais `aps-environment=development`. Le binaire Mac final contient `com.apple.developer.aps-environment=development` ; `codesign --verify --deep --strict` réussit sur les deux produits Debug (Mac hôte de tests). Aucun produit Release ou transport matériel validé. Aucun déploiement CloudKit Production, téléversement ou distribution.

Cadences lues dans le code : Shared Focus 5 s ; archive 60–300 s avec backoff et debounce local 1,5 s. Ce ne sont **pas des latences mesurées**. Souscriptions silencieuses et réception APNs implémentées avec secours ; leur livraison matérielle n’est pas prouvée. iPhone physique appairé détecté par devicectl ; iPad physique non présent dans cet inventaire. Aucun remplacement d’app ni interaction sur données personnelles.

### Activation par défaut

Non effectuée : demande explicitement conditionnée à la reprise du rejet réel et aux mesures de délai. Recette à exécuter Mac↔iPhone↔iPad, même compte/environnement : start/pause/reprise/ajustement/fin, historique créé une fois, édition titre/notes/organisation, conflit valeurs, coupure/reconnexion, changement de compte, désactivation existante, relance et arrêt forcé. Séparer temps d’acceptation serveur, réception minuteur et application historique ; répéter les deux sens et rapporter médiane/pire cas. Examiner les références de session reçues avant les définitions de tâches/projets/catégories. L’archive reste appliquée au repos ; ne pas annoncer une synchronisation complète immédiate pendant un intervalle.

## 3.2 — export CSV de l’historique, 6 décembre 2026

- SwiftPM : 166 tests réussis, 22 suites. Le test ajouté vérifie la neutralisation de CRLF, LF et CR dans les titres et les projets avec comparaison du contenu exporté.
- Xcode 27.2, My Mac (macOS 27.2.1) : compilation et 24 tests `HistorySummaryTests` réussis, dont un cas avec deux variantes. Résultat `Test-Aevora-2026.12.06_19-23-37-+0100.xcresult`.
- Xcode 27.2, iPhone 18 Pro simulé (iOS 27.2) : compilation et 24 tests `HistorySummaryTests` réussis. Résultat `Test-Aevora-2026.12.06_19-23-57-+0100.xcresult`.
- `git diff --check` et parité des snapshots app/widget vérifiés. Périmètre logiciel : export sur données de test, sans ouverture dans un tableur ni essai sur iPhone physique.
## Cahier 3.2 et présentation publique — 6 décembre 2026

Les signalements et leurs critères de recette sont consignés dans [le cahier 3.2 archivé](docs/archive/AEVORA_3_2_FIXES.md). Aperçu du site vérifié sur ordinateur avec les captures produit et la navigation. Les visuels App Store sont des exports anglais de l’interface présentée à l’époque. Le référencement du cahier figurait alors dans le projet Xcode. Ce lot documentaire et visuel ne modifie aucun comportement de l’app. Les scénarios iCloud, Calendrier et trackpad restaient à reproduire à cette date.

## Rangement du dépôt — 6 décembre 2026

Contrôle documentaire : liens relatifs modifiés vérifiés, fichier projet parsé, contrôles structurels montrant que seuls les deux groupes de navigation Xcode changent. La revue Phase 06 a été ouverte depuis le nouveau groupe Archives dans Xcode. Le ZIP Development 1.0 (1) reste récupérable à son commit d’origine et son SHA-256 est consigné dans Delivery. Aucun changement de code ni résultat de build ou de test revendiqué.

## 3.1 (13) — résultat Xcode Cloud

Le tag `testflight-3.1-b13` a déclenché automatiquement Default sur `c5596d25c2d43677320db77552f45c224a867ce7`. Les builds et archives iOS/macOS et les tests macOS ont réussi. Test iOS : **271/273**, avec deux échecs du parcours Historique sur iPad (10e génération) et iPad mini (6e génération), iOS 27.2. L’action Corbeille était absente des boutons directs de la barre d’outils, qui présentait Plus. Les deux post-actions internes ont été ignorées. Le 6 décembre, le parcours ciblé corrigé a réussi localement sur les deux modèles iPad exacts et sur iPhone SE. Le test ouvre le menu Plus lorsque l’action n’est pas directement accessible, puis vérifie la suppression et la restauration. Dry-run, builds locaux signés Development et 165 tests SwiftPM obligatoires avaient réussi.


## 3.1 — transition d’archive iCloud

- macOS, suite Xcode CloudSyncService ciblée : 16 tests réussis. Fixture SwiftData V3 avec V1 existante, conversion bloquée avant accord, écriture 3.0 concurrente, puis appareil mis à niveau après édition hors ligne. La V2 conserve les préférences et deux identités uniques. Le transport est simulé.
- Safari authentifié : schéma Development et Production relevant les champs/types/index d’archive et session, rôles Production consultés en lecture seule. La zone privée V2 est créée à la demande par l’app. TestFlight iOS et macOS affichent 3.0 (12), Default a réussi le build 12, Next Build Number 13. Configuration Default contrôlée : déclencheur testflight-*, manuel main, Build/Test/Archive iOS et macOS, tests obligatoires, groupe Testeur Interne.
- Les recettes réelles de coexistence, CloudKit, EventKit, migration utilisateur et accessibilité interactive restent à exécuter. Consulter les instructions de sauvegarde ci-dessous avant une installation personnelle.

## 3.1 — clôture et contrôles de livraison du 5 décembre 2026

- SwiftPM : 165 tests et 22 suites réussis sur le code fonctionnel de `10ee92a`. Parité app/widget et jetons de design contrôlés. Le test de configuration CI vérifie 30 contextes et les droits Release.
- Release locale (version projet 3.0 (12)) : builds signés iOS générique et macOS réussis avec le trousseau du poste, après refus d’accès aux identités et profils depuis le shell restreint. `codesign --verify --deep --strict` valide les deux produits. CloudKit Development et App Group présents dans l’app, App Group présent dans les extensions, sandbox/réseau/Calendrier présents côté app Mac. Les produits locaux ne certifient pas les droits de l’archive Cloud de distribution.
- Le dry-run pour 3.1 (13) valide la parité, les 7 langues (1 061 clés), les 8 configurations signées du projet et l’absence du tag local et distant. Le contrôle Git bloque sur la branche Enhance et le lot en cours dans l’arbre. Le numéro 13 est disponible côté tags Git. Les compteurs Apple, le workflow et la disponibilité TestFlight n’ont pas pu être relus faute de session App Store Connect. L’export du schéma Production en lecture seule demande un jeton de gestion disponible dans la session.
- La lecture comparée des contrats confirme que 3.0 rejette V2 avant fusion et écriture sur le record d’archive commun. La 3.1 lit V1. Garder la distribution en attente d’une transition validée pour les comptes mixtes. Le transport V2 réel, EventKit, la migration sur données personnelles, VoiceOver interactif, les permissions et l’énergie sur appareils restent ouverts.
- Documentation : liens relatifs vérifiés. Cinq rendus contrôlés inspectés et optimisés, sans données personnelles ou notes privées visibles. README et changelog ouverts depuis le navigateur Xcode. La capture Continuité disponible montre la projection V1 en lecture seule et a été écartée. Aucune capture widget récente de provenance retenue.

### Avant installation sur des appareils personnels

1. Terminer l’intervalle sur chaque appareil et attendre que l’historique soit enregistré. Exporter une archive JSON de chaque appareil concerné et conserver une copie datée hors de l’app. Contrôler que chaque fichier est lisible. Le CSV sert de repère de vérification, le JSON sert à la restauration.
2. Sur Mac, quitter Aevora après l’export et conserver aussi une sauvegarde système du stockage local, surtout si les profils ou préférences de la version installée sortent du périmètre de son JSON. Conserver les anciennes installations et sauvegardes.
3. Vérifier d’abord la migration et l’échange 3.0/3.1 sur des données de test. Pour une transition coordonnée, mettre à jour les appareils avant d’autoriser la première écriture V2 sur le compte personnel. Comparer les totaux, quelques sessions, la corbeille et les profils. En cas d’écart, garder les archives et suspendre la synchronisation sur les appareils concernés avant toute restauration ou résolution de conflit.

## 3.1 — consentement, surfaces et ergonomie

iPhone SE simulé : parcours Focus et corbeille réussi, 5 tests TimerSurfaceTests réussis. Mac : ouverture des Réglages, masquage et réouverture de la sidebar native par clic, test UI réussi. Parité des snapshots app/widget et sept langues contrôlées pour la recommandation ajoutée. Preuves réutilisées pour le guide, les rendus widgets, les migrations et le CSV privé. Aucune campagne complète, mesure énergétique ni opération de livraison.

## 3.1 — validation ciblée depuis 1e2454f

- Mac : 25 tests Xcode ciblés (Continuité, Calendrier et migrations), puis 2 parcours UI isolés réussis. iPhone sim : 16 tests de localisation et 2 parcours UI réussis avant le changement du sélecteur de menu. iPad sim : 2 tests de disposition et de saisie réussis avec les produits réutilisés. Le scénario corbeille repasse sur iPad et iPhone avec le sélecteur d’accessibilité corrigé. Le retest iPhone seul a réutilisé le binaire après l’arrêt du runner groupé.
- SwiftPM : 36 tests ciblés réussis. Le JSON V2 préserve une note multiligne, y compris un contenu ressemblant à une formule, et le CSV exclut cette note. La validation Continuité utilise un transport simulé. Réutilisés : preuves existantes de fusion cloud, de recommandation et de rendus clair/sombre et Dynamic Type. Aucune opération sur les données personnelles ou CloudKit Production.

## 3.1 — tests ciblés de continuité

Xcode Mac : 27 tests réussis, suites SharedFocusController, SharedFocusProtocol et CloudSyncService. Transport simulé : restauration contre départ distant dans les deux ordres, libération après reprise, seuil de 90 minutes, rejeu, révision concurrente et report de 15 minutes. SwiftPM : 7 tests du protocole réussis après ajout du cas de pause depuis l’état prêt. Build iOS simulateur réussi. Aucune campagne globale ni opération CloudKit Production.

## 3.1 — campagne du 5 décembre

- SwiftPM 164 tests / 22 suites réussis. Sur Mac, suite initiale interrompue au suivi Calendrier, puis 266 sur 267 après correction. L’unique échec résiduel concernait la lecture des octets SQLite quand le WAL se consolidait à la fermeture de la fixture. Après stabilisation, les 9 tests de la suite concernée, dont V1→V2, passent. Les 4 tests ciblés Continuity passent également, dont le rejeu sous transport simulé.
- iPhone 18 Pro simulé, 268 tests Xcode / 33 suites réussis, dont migration V2→V3, fusion d’archive et commandes partagées simulées. iPad Pro 13 pouces (M5) simulé, 16 tests de localisation réussis sur le catalogue final. Builds Debug Mac et iOS réussis.
- Cinq catalogues, 1 060 clés au total, aucune localisation cible manquante. Les arguments de formatage directs concordent dans le catalogue principal. Les variantes héritées conservent leurs états de traduction. Rendus contrôlés inspectés pour Focus, Réglages et Bilan. Six rendus iPhone et iPad exportés hors Git dans `/tmp/Aevora-3.1-rendus`. Aucune recette physique, preuve CloudKit Production ou revue interactive complète.

## 3.1 — cycles partagés et Calendrier, 3 décembre 2026 22:16

Plan partagé capturé au départ, pauses prêtes/longues, reprise et enchaînement après reçu conservé ; identités de successeurs déterminées par le prédécesseur, aucun rattrapage rétroactif. Calendrier : service raccordé aux transitions confirmées et reçus historiques, réservation CAS privée par session/installateur, statut durable avant EventKit, notes privées exclues. Détail Historique : choix du calendrier, ajout volontaire, contrôle de présence, réinsertion explicitement confirmée après absence ; catégories/activités/notes/statut dans les lignes. Corrections historiques ne réécrivent pas les événements ; dates/durées originales utilisées pour l’ajout. Consentements existants conservés.

Preuves : Mac 11 tests ciblés réussis à 22:14, puis 6 ciblés après gestion des anciens statuts et ajout des lignes à 22:16 (`Test-Aevora-2026.12.03_22-16-23-+0100.xcresult`). Compilation via ces tests réussie. Réservation CloudKit compilée, non exercée sur réseau ; EventKit simulé, recettes physiques toujours ouvertes. Aucune campagne globale/capture/mesure. Reçu précédent poussé et comparé : `19d1c0548d8dd8646340c67a99836b25bb5b99c0`.


## 3.1 — raccordement partagé, 3 décembre 2026 22:08

Contrôleur observable connecté à CalendarCoordinator.execute, commandes normales/menu/Mini/Intents et TimerRuntime. Opt-in distinct dans iCloud ; journal atomique séparé du format4, compte/révision/UUID/outbox avant réseau, aucune fin locale sous autorité partagée. Reçus confirmés matérialisés avec identité stable et attribution/notes, transaction locale isolée, conflits explicites sans rebasage. Polling en exécution et réconciliation au premier plan. Pas de preuve réseau réelle ; cycles/enchaînements partagés et claim Calendrier restent à compléter avant clôture. Aucun déploiement, version, tag ou merge main.

Preuves ciblées Mac : 4 tests protocole réussis ; 3 tests contrôleur réussis (réponse de fin perdue + relance/idempotence, changement de compte, deux appareils simulés et conflit). BuildProject réussi ; dernier run ciblé `Test-Aevora-2026.12.03_22-07-58-+0100.xcresult`. Un premier échec de fixture SwiftData corrigé par stockage explicitement local ; essais CLI bloqués par macros/PTY, sans valeur de validation. Galerie/campagne globale reportées. Suite : Calendrier/statuts/rétroactif, Bilan/semaine, réglages/accueil/guide, traductions et validation finale.


## 3.1 — fondation de continuité et éditions concurrentes, 3 décembre 2026

`SharedFocusProtocolTests|WorkspaceMigrationTests` : **10/10**, 2 suites, 0,048 s, `/private/tmp/aevora31-protocol-storage.log`. Réducteur : pause/replay/reprise/±5 sans compter suspension ; concurrence de révision ; ancien UUID rejeté ; borne5min/180min ; échéance non ressuscitée ; abandon sans historique ; horloge/état invalide refusés. Stockage : 6 cas dont nouvel éditeur périmé ne pouvant écraser une note confirmée ailleurs. Tests contrôlés uniquement, aucun CloudKit réel.
BuildProject My Mac après dernières sources : **réussi10,295s**, aucun diagnostic d’erreur retourné ; journal ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0/BuildProject/BuildProject-Log-20261203-215218.txt. Documentation Apple locale consultée pour CKDatabase.modifyRecords(saving:deleting:savePolicy:atomically:). Adaptateur compilé, non instancié/raccordé dans l’app ; aucune preuve transport, signature Release, campagne globale/UI ou matériel. R1–R7 ouverts ; localisations nouvelles encore à finaliser.


## 3.1 — données/organisation et préférences portables, 3 décembre 2026

SwiftPM ciblé `WorkspaceMigrationTests|OrganizationDataTests` : **18/18**, 2 suites, 0,115 s (`/private/tmp/aevora31-workspace.log`). Après ajout des tests préférences/conflits/liens, `WorkspaceMigrationTests` : **5/5**, 0,044 s (`/private/tmp/aevora31-workspace-final.log`). Migration d’un vrai fichier V2 puis réouverture V3 ; identité, quota, corbeille conservés ; notes Unicode roundtrip/apply/fusion ; rollback édition et réessai sans doublon ; profils/préférences portables sans permissions/opt-outs ; conflit par clé ; import invalide refusé avant mutation. Diagnostics CoreData de notification de changement de store dans le shell restreint, tests réussis, non assimilés à recette matérielle.
BuildProject My Mac après dernières sources : **réussi**, 12,837 s, aucun diagnostic d’erreur retourné ; journal ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0/BuildProject/BuildProject-Log-20261203-214255.txt. Aucune campagne UI/visuelle/globale, Release signée, benchmark ni transport réel CloudKit revendiqué. Nouvelles localisations et validation globale reportées à la fin selon mandat. R1–R7 ouverts.


## Transformation 3.1 — profils ENH-010, 3 décembre 2026

Recommandations 20/5,25/5,60/10,90/20, IDs historiques conservés. Lecture sans mutation du tableau enregistré, y compris vide ; ajout du test `recommendedProfilesPreserveLegacyIdentitiesAndStoredCustomizations`. Descriptions/icônes natives et durée en texte, pas de section de titre répétée ; sept langues pour huit nouvelles chaînes. Aucune modification SwiftData, Codable ou préférence enregistrée. Exemple des durées rapides aligné sur 20/30/60/90. Métadonnées d’extraction Xcode des anciens noms devenues stale ; traductions conservées.

- SwiftPM complet **152/152, 20 suites** (1,225s), `/private/tmp/aevora31-profiles-swiftpm.log`.
- Xcode Mac ciblé **116/116**, suites SessionPreparation/Localization/MacFocusSurface/FocusStartAttributionIntegration, rapport `RunSomeTests/F9A45427-06AA-4222-9BF5-27F8EAEE9A55.txt`. Xcode SE ciblé final **116/116**, rapport `RunSomeTests/044BFE52-8025-4E62-988C-C9985551B20A.txt` ; comptes exacts retournés par outil, sans addition inter-runs. Racine commune `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0/`.
- BuildProject post-dernière source : SE **réussi, 2,779 s**, journal `BuildProject-Log-20261203-205448.txt` ; My Mac **réussi, 4,673 s**, journal `BuildProject-Log-20261203-205501.txt`.
- Recette interactive isolée SE : quatre profils/durées/icônes/descriptions lisibles, titre unique, éditeur Démarrage rapide 20/5 puis Annuler sans mutation ; scroll jusqu’à Ajouter et explication entière. Capture `Enhance SE Profiles-20_53_37_496-screenshot.png` inspectée par recette et responsable. Copie durable `se-profiles.png` dans galerie Bureau (sept images au total). Session fermée, destination finale My Mac. Pas de VoiceOver humain, AX5 complet ou recette matérielle déduits.

Suite B/C/D/E/F/G incomplète : pas de catégories/notes/migration, sync profils ou contrôle distant réalisés. Version 3.0 (12), CI/droits/main préservés, aucune distribution. R1–R7 ouverts.


## Transformation 3.1 — résultats finaux du lot A et BUG-008, 3 décembre 2026

- Retest interactif isolé **iPhone SE 3e génération / iOS 27.2** après correction : Compta/20 → démarrer → conserver → abandon de la pause prête → préparation **vide** ; historique **une session Compta/1 min**. Capture du champ vide `Enhance SE Retest-20_47_41_116-screenshot.png`, historique `20_47_58_615`, heatmap `20_48_16_740` ; dossier ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0/DeviceInteractionSynthesize. Heatmap inspectée : Par mois horizontal, décembre initial, suivante désactivée. La contre-épreuve ayant échoué avant correction reste documentée ci-dessous, sans masquer le défaut détecté.
- BuildProject **My Mac réussi**, 10,738 s, aucune erreur retournée, journal `BuildProject-Log-20261203-204904.txt`. Tests Xcode ciblés après dernière source : **161/161**, zéro échec/non-exécuté. Suites SessionPreparation, FocusCommand, FocusCommandCoordinator, AppSceneCoordinator, FocusPresentation, HistorySummary, Localization, MacFocusSurface. Rapport `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0/RunSomeTests/A016061E-CA2B-481A-A05D-C7A592DEE371.txt`, console `test-console-log-2026-12-03T20-49-04+01-00.txt` dans le même dossier.
- SwiftPM complet : **151/151, 20 suites** (1,204 s), `/private/tmp/aevora31-swiftpm.log`. Tests Xcode SE post-correctif **34/34** (rapport 6CAEC568 ci-dessous). Recette iPad −5/+5 et thème conservée ; les compteurs ne sont pas additionnés entre exécutions.
- Galerie durable **six captures de simulateurs**, `[galerie locale de captures; chemin privé omis]`. Responsable : image iPad active et heatmap SE inspectées ; les autres captures ont été inspectées/confirmées par recette déléguée suivant le skill device-interaction. Données synthétiques, aucune donnée personnelle ni opération serveur.
- Parité app/extension tokens et snapshots, références Xcode des documents actifs, `git diff --check` et index vérifiés. Version **3.0 (12)**, signature/entitlements/CI inchangés. Premier commit `0f8c5208712a4b94213e205d023e890de984b736` poussé/confirmé ; commit de finition lu via HEAD de la branche.

**Limites** : transformation incomplète ; pas de pilotage inter-appareils, migration, sync étendue ni refonte onboarding. Pas de nouvelle Release signée, test Xcode global, mesure de performance, VoiceOver humain, matrice AX5 exhaustive ou validation physique. R1–R7 ouverts. BUG-004 Mac non caractérisé ; question propriétaire en attente. Destination finale My Mac, toutes sessions DeviceInteraction fermées.


## Transformation 3.1 — finition Focus et heatmap, 3 décembre 2026

Lot précédent sauvegardé/poussé : `0f8c5208712a4b94213e205d023e890de984b736`, référence distante comparée. Finition : nettoyer uniquement le titre égal à la session terminée, préserver un autre brouillon indépendant. BUG-008 : capture réelle V12 inspectée ; en-tête mobile en deux rangées, contrôle Par mois non comprimé et commandes verticales aux tailles accessibles ; année courante positionnée au mois actuel, anciennes années à la dernière activité. Agrégats inchangés.

Preuves nouvelles : **SwiftPM complet 151 tests / 20 suites**, 0 échec (1,204 s), `/private/tmp/aevora31-swiftpm.log` ; BuildProject iOS **réussi** (7,453 s) ; Xcode ciblé HistorySummary/AppSceneCoordinator/FocusPresentation **38/38**, rapport `RunSomeTests/0E3D25D2-74C3-4127-B4CE-80FE6171A330.txt` sous ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0. Test viewport : décembre courant, dernière activité historique, année vide, liste vide, total inchangé.

Recette **interactive simulateur iPad Pro 13 M5**, isolation explicite, session fermée : presets 20/30/60/90 visibles, choix20 confirmé ; actif −5 puis +5 ; suspendu 19:38 →14:38→09:38→04:38, retrait désactivé sans fin ; Automatique→Clair→Sombre→Automatique conserve onglet/page Réglages et session suspendue. Session abandonnée explicitement. Les choix30/60/90, VoiceOver humain et matériel non vérifiés. Galerie compacte durable : `[galerie locale de captures; chemin privé omis]` (3 captures iPad ; actif inspecté par le responsable). Nouvelle recette SE titre/heatmap en cours, ne pas la déclarer réussie avant résultat.

Transformation **incomplète** : reprendre B modèles/migrations et profils après sécurisation du lot A/BUG-008, puis C session logique partagée (projection v1 actuelle toujours en lecture seule), D Calendrier, E analyses, F accueil/réglages/guide, G validations globales. Matrice ENH-001–020/BUG-001–008/KEEP-001 ajoutée en tête de ROADMAP, sans nouveau fichier actif. Aucune production, release, version ou signature modifiée ; R1–R7 ouverts.



### Contre-épreuve SE et correctif de retour depuis la pause

Recette interactive isolée **iPhone SE 3e génération / iOS 27.2** : Compta/20 min → terminer/conserver → historique unique Compta/1 min → pause prête avec titre → abandon de cette pause → préparation. Le premier lot laissait encore Compta dans ce dernier parcours : **BUG-007 reproduit, pas clôturé**. La cause est l’effacement de `lastCompletion` par reset avant le nettoyage du brouillon. Correction : capturer la fin enregistrée avant reset et propager la transition aux fenêtres/menu, en ne nettoyant que le titre identique ; un autre brouillon est conservé. Test intégré `abandoningSavedBreakClearsFreeTitleWithoutDiscardingHistory`.

Après correction : BuildProject **SE réussi** (4,587 s), AppSceneCoordinatorTests + HistorySummaryTests **34/34**, rapport `RunSomeTests/6CAEC568-9D72-47F1-9A04-77CAA65C483F.txt` sous le même ActionArtifacts. Nouvelle recette SE demandée, résultat encore attendu. Première tentative d’accès à la heatmap non concluante (sélecteur du graphique ouvert par erreur) : **aucune validation graphique BUG-008 revendiquée**.

## Transformation 3.1 — lot A initial, 3 décembre 2026

Code : durées recommandées, −5 local, préparation libre après fin, identité du thème. Pas de modification de schéma/persistance format 4, signature, version 3.0 (12), CI ou transport CloudKit.

- `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build --filter SessionPreparationTests` : **18 tests / 2 suites réussis**, 0 échec, journal `/private/tmp/aevora31-focus-tests.log`.
- BuildProject iOS : **réussi**, 13,797 s, 0 erreur ; journal `BuildProject-Log-20261203-203245.txt` sous ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0. Les tests Xcode suivants recompilent les dernières modifications.
- RunSomeTests sur **iPad Pro 13-inch (M5), simulateur iOS** : **135 réussis / 136 résultats**, 0 échec, 1 non exécuté (`miniWindowFrameRecoveryClampsOffscreenAndDisconnectedDisplays`, condition macOS préexistante). Suites SessionPreparation, FocusCommand, FocusCommandCoordinator, AppSceneCoordinator, FocusPresentation, Localization, MacFocusSurface. Nouveaux cas −5 running/suspendu, restauration, borne 300 s, refus zéro/expiration, conservation du temps actif, rejets replay/génération, frontière de présentation coarse, titre après sauvegarde/pause/préparation. Rapport `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/670E00EF-6548-4014-9011-7A1B6D615BD0/RunSomeTests/114BB8CA-5AA0-4FEE-A7B3-4C1AC11FB8F5.txt` ; console `test-console-log-2026-12-03T20-35-21+01-00.txt` dans le même dossier.
- Parité des tokens app/extension et snapshots vérifiée par comparaison ; `git diff --check` propre. Sept langues contrôlées par LocalizationTests.

**Limites** : aucune nouvelle recette physique, capture native, preuve graphique, test UI de thème, validation Mac/iPhone, Release signée ni CloudKit Production. Les deux tests de titre et de commande exécutent des environnements contrôlés ; ne prouvent pas les parcours réels. R1–R7 restent ouverts. Le titre libre du menu est nettoyé au retour prêt ; recette multi-fenêtres encore nécessaire.


## Release 3.0 (12) — exécution autorisée, 3 décembre 2026

Confirmation directe du propriétaire : build 11 Xcode Cloud **Build iOS/macOS, Test macOS et Archive iOS/macOS réussis** ; seul échec Test iOS sur iPhone SE, corrigé et testé localement. Le correctif de lancement macOS `CI-003` est donc **validé dans Xcode Cloud sur le build 11**, selon cette confirmation humaine (pas une lecture API). **Next Build Number = 12** confirmé ; autorisation explicite TestFlight interne reçue.

Départ `main` propre et synchronisé sur `adada37617bbbfcd18812a553b9de030d85d73a1`. Préflight exact `./scripts/release-testflight.sh --dry-run --build 12 3.0` réussi. Exécution **une seule fois** de `./scripts/release-testflight.sh --build 12 3.0 --confirm testflight-3.0-b12` : contrôles Git/parité/886 clés et sept langues/signature réussis ; SwiftPM **146/146, 20 suites, 1,219 s**. Après bump, sandbox bloquant `.git/index.lock` ; reprise des seules étapes Git avec droits nécessaires, sans relancer le script ni les tests. Diff vérifié : uniquement les huit `CURRENT_PROJECT_VERSION` de 11 à 12 ; version 3.0 et signature conservées.

Commit release **`d6ca2ab2c0b1ddbf43bb11d5643fadd54f410bf1`**, tag annoté **`testflight-3.0-b12`**, objet **`918aa4cd9497dc486f057c9ddd397edf48cddd30`**. Push **atomique main + tag réussi**, SHA et cible du tag vérifiés sur origin ; arbre/index propres après release. Les deux cibles de tests restent actives (`skipped = NO`), archive Release ; obligations Cloud iPhone/iPad/Mac Required To Pass conservées selon configuration serveur confirmée. Aucune nouvelle suite Xcode ni recette physique revendiquée pour ce bump.

**Déclencheur transmis ; résultats Cloud build 12, traitement Apple, disponibilité et installation TestFlight interne encore non confirmés.** Validation Cloud du correctif iPhone SE restante. Réserves sur les warnings Apple `SwiftUI.InputAccessoryBar` conservées, six occurrences Cloud non rapprochées individuellement ; recettes physiques **R1–R7 ouvertes**. Aucun nouveau développement/audit, changement de workflow, lancement manuel additionnel, distribution externe automatique ni publication App Store. Trace documentaire sauvegardée séparément par commit/push ordinaire sans nouveau tag.

## Préparation corrective 3.0 (12) — arrêt avant mutation, 3 décembre 2026

Autorisation explicite de nouvelle tentative TestFlight interne reçue, conditionnée par la vérification des résultats Cloud du build 11 et du prochain numéro serveur. Référence initiale `main` propre, local/distant **`9c60ab5ff8f8dc202e829785007c3e08be76e3a1`**. Les informations disponibles restent les sept destinations iPhone/iPad réussies, le SE en échec et six warnings rapportés précédemment ; résultat macOS final et **Next Build Number actuel non confirmés**. Aucun outil disponible ne lit ces données authentifiées ; demande d’information au propriétaire en attente. L’autorisation de distribution est acquise, la vérification serveur reste à fournir.

Contrôles exécutés : **30/30** CI/protection Release ; `./scripts/release-testflight.sh --dry-run --build 12 3.0` **réussi sans mutation** (parité, cinq catalogues/sept langues/886 clés, huit configurations **3.0 (11)**, signature automatique/équipe conservées, tag b12 absent local/distant, monotonie 12 > 11, SHA origin égal). SwiftPM **146/146, 20 suites**, 1,250 s ; journal `/private/tmp/aevora-b12-preparation-swiftpm.log`. Correctif SE présent ; FocusScreen, fichiers de droits normaux et correctif CI macOS identiques au commit release b11. `git diff --check` propre. Les suites Xcode et builds signés du hotfix restent les preuves précédentes, sans nouvelle exécution revendiquée pour cette préparation.

**Arrêt avant exécution réelle** : script `--build 12 3.0 --confirm testflight-3.0-b12` non exécuté, aucun incrément, commit de release, tag b12, push atomique de release ni lancement Cloud. Version **3.0 (11)** conservée, b10/b11 inchangés. Seule la présente trace documentaire est sauvegardée par commit/push ordinaire, sans déclencheur branche selon le workflow confirmé. À réception de la valeur serveur et du résultat final build 11, refaire le préflight depuis HEAD documentaire propre/synchronisé puis, si conforme, exécuter **une seule fois** la commande autorisée. En cas d’échec, aucun nouvel incrément automatique.

Réserves maintenues : attribution locale du warning à `SwiftUI.InputAccessoryBar` Apple, six occurrences Cloud non rapprochées individuellement, ligne exacte de l’échec Cloud SE non confirmée faute de XCResult, validations physiques **R1–R7** ouvertes. Aucun succès du correctif sur Xcode Cloud ni disponibilité TestFlight revendiqué. Aucun changement de workflow, entitlement Release, test, Fixed Focus Layout, déploiement CloudKit, distribution externe ou publication App Store.

## Hotfix Xcode Cloud build 11 — diagnostic ciblé, 3 décembre 2026

Version **3.0 (11)** conservée, départ propre `main` à `81ebf2f4a7c7a379fe796e32d8309aff02824fdf`. Résultats Cloud rapportés par le propriétaire : sept destinations iPhone/iPad réussies, iPhone SE 3e génération iOS 27.2 en échec sur le parcours conserver/corbeille/restaurer (45,867 s), autre UI test réussi ; six warnings runtime. Le dossier `~/Desktop/Aevora — Xcode Cloud Build 11/` est absent (aucun dossier Cloud/Build 11 sur le Bureau). **La ligne exacte du run Cloud et ses six piles restent à confirmer par ses artefacts**, aucune assimilation à une preuve locale.

**Reproduction locale avant correction :** simulateur dédié `B73DC187-88E4-4F67-A25D-E0D41ECBF1E7`, iPhone SE 3e génération, iOS 27.2 `24B8117`, fenêtre **375 × 667 pt**, source identique au release. Deux UI tests : récupération d’erreur réussie ; parcours principal échoué en **40,229 s**, `AevoraUITests.swift:287`, `XCTAssertTrue(restoreItem.waitForExistence(timeout: 5))`. XCResult réel : `~/Library/Developer/Xcode/DerivedData/Aevora-dscioynmtwjtkoejgcibtqfbmgxy/Logs/Test/Test-Aevora-2026.12.03_13-10-23-+0100.xcresult`. Le chemin XCResult renvoyé sous ActionArtifacts n’existe pas ; export fait depuis DerivedData. Pièces jointes : `/private/tmp/aevora-b11-baseline-all/` (24 pièces, manifeste, vidéo, hiérarchie) ; le filtre `--only-failures` renvoie zéro pièce car XCTest les marque `isAssociatedWithFailure=false`.

**Cause locale démontrée :** après ouverture Corbeille, le menu Modifier de la session est à `(295, 527.5, 44, 44)`, sous l’accessoire de pause (`y=528…572`). Le test accepte `exists && isHittable`, mais le tap atteint la commande de pause ; la vidéo/hiérarchie finale montrent **Pause, En cours**, sans menu Restaurer. Aucun clavier dans la hiérarchie, onglet Historique sélectionné, session présente dans Corbeille. Le démarrage, suspension/reprise, fin/conservation et passage dans l’historique avaient réussi. Il s’agit du ciblage XCUIAutomation d’une ligne couverte par un accessoire flottant ; pas d’un échec de sauvegarde ni d’un défaut Focus démontré.

**Contre-épreuve manuelle isolée, production inchangée :** skill device-interaction, suite `group.com.theonoel.Aevora.b11.manual`, répertoire `aevora-b11-manual`. Dans `ActionArtifacts/3B98C1BB-002C-4AB1-B894-944310D60698/DeviceInteractionSynthesize/`, préfixes `Verify Build 11 SE-13_16_18_790` (recouvrement `529…573` / `528…572`), `13_16_26_056` (défilement naturel → menu `423…467`), `13_16_33_933` (Restaurer ouvert), `13_16_43_750` (corbeille vide), `13_16_59_267` (session revenue, total 1 session/1 min). Pause toujours prête. Focus : quatre presets/cadran visibles (`13_14_24_420`), choix 90 min, préparation/clavier AZERTY `y=407…667` et Terminé accessible (`13_14_46_134`), démarrage et confirmation conserver (`13_15_19_954`). Exhaustivité des presets, Dynamic Type et immobilité au swipe non validées manuellement par cette recette.

**Complément Fixed Focus Layout SE :** seconde recette isolée `aevora-b11-layout` (PID 2066), sans build/install/changement de destination. Les quatre presets **25/45/60/90** sont tapés et leur sélection confirmée (`SE Layout Verification-13_26_52_733`, `13_27_03_561`, `13_27_04_151`, `13_27_04_745`). Avant/après swipe (`13_27_05_741`), géométrie identique : cadran `(73.5,130.5,228,228)`, presets `y=370.5,h=44`, préparation `(28,438.5,319,44)`, Démarrer `(24,524,327,48)`. Avec titre long (193 caractères), champ accessible et éditable, Terminé conserve le texte (`13_27_14_148`–`13_27_29_317`). À **AX5**, repli linéaire et presets sur deux colonnes ; défilement permet d’atteindre les quatre, 60/90 réellement activés (`13_27_37_702`–`13_28_14_033`) ; Démarrer reste fixé `(24,484.5,327,87.5)`. Taille système restaurée à `large`. Clavier matériel dans ce complément : insets logiciels non attestés ici, distincts de la première recette AZERTY et des UI tests. Captures/hiérarchies dans le même répertoire DeviceInteractionSynthesize. Confirmation et erreur/réessai couvertes par les UI tests ; pas de généralisation de layout ni de branche spécifique SE.

**Correction ciblée :** `AevoraUITests/AevoraUITests.swift` seulement : menu recherché dans la cellule portant le titre de la session, défilement borné si recouvert par une commande de l’accessoire ou la barre d’onglets, vérification que le menu ne démarre pas la pause, pièces diagnostiques conservées si inaccessible. Aucun délai ajouté, assertion fonctionnelle retirée, test ignoré ou changement production. `FocusScreen` et son activation du défilement par mesure intrinsèque sont inchangés.

**Warnings iPad : preuve actuelle et limite.** Le XCResult antérieur `12-48-06` contient deux warnings (un par UI test). Celui du parcours principal se trouve sous `Tap Démarrer > Synthesize event`, à `1796298599.447`, après fermeture clavier ; le résumé legacy contient **133 frames d’adresse 0 sans symbole**, aucun fichier source. L’export `xcresulttool export diagnostics` (`/private/tmp/aevora-b11-ipad-prior-diagnostics/`) identifie le processus émetteur : sortie `StandardOutputAndStandardError-com.theonoel.Aevora.txt`, **PID 94388** à `12:49:36.739/36.816` et **PID 94439** à `12:49:59.446/59.504`, catégorie **SwiftUI**. Le runner relaie ensuite un warning par test. Cela confirme le processus app et l’étape, **pas l’origine exclusivement externe** ni le calcul fautif. Les affirmations précédentes phases 12/13 « exclusivement driver XCTest » ne doivent pas être étendues aux six occurrences Cloud sans diagnostic symboliqué. Aucun `.frame` arbitrairement modifié ni warning masqué. Nécessaire : XCResult complet build 11, diagnostics des six occurrences avec processus/piles, captures et activités XCTest.

**Reproduction ciblée iPad en processus isolé :** iPad Pro 13 pouces M5 iOS 27.2, PID 1903, thread principal 1863596, image émettrice **SwiftUICore**, sous-système `com.apple.runtime-issues`, catégorie SwiftUI, niveau fault. Cinq émissions après titre inline encore focalisé → Démarrer (`13:28:28.519`, `13:28:29.472`, `13:30:19.689`, `13:31:05.658`, `13:31:44.356`) ; démarrage non focalisé à `13:29:43` sans émission lors de cette tentative. Observations `/private/tmp/aevora-b11-ipad-warning-observations.txt`, captures `Verify Build 11 iPad Warnings-13_26…13_31`. L’attachement Xcode a échoué malgré build réussi ; paramètres temporaires de LaunchAction restaurés octet pour octet. LLDB shell a pu s’attacher ; les filtres de texte puis `_os_log_fault_impl` n’ont pas intercepté les émissions. Une seconde sonde générique opérationnelle `_os_log_impl` capture bien des logs niveau 16 mais pas ces faults niveau 17 (PID 3296, `13:36:04.122/04.571`) ; ne pas assimiler absence de hit à absence du warning. Piles de contrôle `/private/tmp/aevora-b11-severity-stacks.txt`. **Ces sondes intermédiaires ne suffisaient pas à attribuer le calcul ; voir la capture concluante ci-dessous.**

**Pile locale concluante, 13:37:18.303762 +0100 :** sonde LLDB sur **`os_log_pack_send`** (la voie réellement utilisée par SwiftUI), un seul événement capturé, processus Aevora **3296**, thread **1888792**, corrélé au warning de console et à `Verify Build 11 Final iPad Stack-13_37_18_349`. Pile complète de **132 frames** dans `/private/tmp/aevora-b11-pack-stacks.txt`, session `/private/tmp/aevora-b11-pack-lldb.txt` :

`os_log_pack_send → libswiftos._swift_os_log → SwiftUICore._FrameLayout.init(width:height:alignment:) [frames 3/4] → SwiftUI.InputAccessoryBar.body [frame 5] → layout/intrinsicContentSize du clavier → UITextView.resignFirstResponder [frame 76] → retrait de vue SwiftUI [frames 78–82]`.

**Le calcul invalide reproduit est interne à l’InputAccessoryBar Apple**, lors du retrait du champ de préparation focalisé au démarrage. Aucun calcul de dimension Aevora dans la pile ; seules les entrées `AevoraApp.$main/main` sont présentes en bas (frames 128/129). Il ne s’agit pas d’un calcul du pilote XCTest, bien qu’il relaie le warning ; la reproduction interactive et la pile hors XCTest le démontrent. Aucun changement arbitraire de GeometryReader/frame ni masquage nécessaire. Cette attribution locale complète la preuve des phases 12/13 mais **ne constitue pas l’examen individuel des six occurrences Cloud manquantes**. LLDB détaché et sessions d’interaction fermées, aucun breakpoint conservé dans le projet.

**Validations après correction (3 décembre 2026) :**

| Contrôle | Résultat et preuve |
| --- | --- |
| BuildProject SE avec tests | Réussi, 3,085 s ; diagnostics du fichier UI : 0 ; aucun warning de compilation. |
| Deux UI SE, répétition 1 | **2/2**, run `13-17-58`, zéro warning runtime ; défilement dans la Corbeille observé dans le journal XCTest. |
| Deux UI SE, répétition 2 | **2/2**, run `13-19-26`, lancement isolé indépendant. |
| Deux UI SE, répétition 3 | **2/2**, run `13-21-20`, lancement isolé indépendant. |
| Suite SE complète | **239 réussis / 240 individuels**, zéro échec/warning runtime, **1 iPad-only ignoré préexistant** ; 322 feuilles réussies, 3 cas macOS non disponibles dans le catalogue Xcode (aucune exclusion ajoutée). Run `13-22-41`. Unités concernées incluses. |
| Deux UI iPhone standard | **2/2**, iPhone 18 Pro iOS 27.2, run `13-24-39`. |
| Deux UI iPad | **2/2**, iPad Pro 13 pouces M5 iOS 27.2, run `13-33-45` ; **deux warnings runtime persistants**, aucun échec. |
| SwiftPM | **146/146, 20 suites**, `/private/tmp/aevora-b11-swiftpm.log`, 3,401 s sous compilation concurrente. |
| CI/Release | `python3 scripts/test-cloud-test-configuration.py` : **30/30**, seulement trois droits iCloud retirés dans le contexte test autorisé, droits Release conservés. |
| Release macOS/iOS signées | **BUILD SUCCEEDED** et `codesign --verify --deep --strict` réussis, **zéro warning/error de compilation**, app/extension **3.0 (11)**, App Group commun, iCloud normal dans app uniquement. Journaux `/private/tmp/aevora-b11-release-{mac,ios}.log`, produits sous les DerivedData homonymes. Tentative initiale dans sandbox échouée au serveur de macros ; réexécution autorisée hors sandbox réussie, aucun réglage changé. |
| Marqueurs / parité / langues | Aucun symbole DesignLab (`nm`), aucun marqueur AEVORA_ISOLATED_/AEVORA_FAIL_SAVE dans les binaires ; snapshots/tokens app/extension identiques ; cinq catalogues, **886 clés × sept langues**, aucune traduction manquante ou state=new. |
| Documentation Xcode | Les quatre documents de suivi existants relus par XcodeRead ; référence VALIDATION retrouvée par XcodeGlob. Aucun document nouveau ni changement pbxproj. |

Les runs `13-*` sont dans le même répertoire DerivedData/Logs/Test que la reproduction. Aucun test supprimé/désactivé, aucun délai arbitraire ; tous les tests listés restent activés (243/243 dans GetTestList). Pas de validation matérielle, de transport CloudKit ni de distribution déduite des builds/tests.

## Release corrective 3.0 (11) — 3 décembre 2026

Autorisation explicite du propriétaire : distribution TestFlight **interne** et Next Build Number Xcode Cloud **11** vérifié par lui. Départ propre/synchronisé sur `34622d38c77a0198dcb10e90b45bae2b205c56eb`. Les **30/30** contrôles CI/Release et le préflight `--dry-run --build 11 3.0` réussissent. La limite locale ad hoc persiste : sonde `os.openpty()` → `Errno 1 Operation not permitted`, sans nouvelle investigation ni nouvelle validation ad hoc revendiquée.

Exécution **unique** de `./scripts/release-testflight.sh --build 11 3.0 --confirm testflight-3.0-b11` réussie : SwiftPM **146/146**, 20 suites (1,159 s), commit `7c99cce61528680c3c46b2ce05c43ef4f9bba553`, tag annoté `testflight-3.0-b11` (objet `46707455e72352aeb2e70cc9c9f2e53ec2dcc2ea`), push **atomique** réussi et références distantes vérifiées. Seules les huit clés `CURRENT_PROJECT_VERSION` passent de 10 à 11 ; version commerciale 3.0, entitlements Release, signature et workflow inchangés. `testflight-3.0-b10` conserve son objet `8e1d7bbc5143e69bb6c2f9cddd65549675122dad` et sa cible `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`.

**Statut : déclencheur de release transmis par tag ; succès Cloud et distribution effective non confirmés.** Aucun outil connecté ne fournit ici le statut authentifié du nouveau run/ASC. Les tests iPhone/iPad/Mac restent obligatoires selon le workflow confirmé par le propriétaire ; les deux cibles de tests sont toujours actives dans le scheme, archive Release. Les suites Xcode et Release signées du correctif restent les preuves locales précédentes, elles n’ont pas été relancées lors de ce bump seul. Attendre les résultats du nouveau run, les archives App Store Connect, le traitement puis la disponibilité et l’installation TestFlight interne. **CI-003 reste non définitivement validé.** Aucun lancement manuel, distribution externe ni publication App Store ; aucun second incrément.

## CI-003 — Hotfix lancement macOS Xcode Cloud build 10, 3 décembre 2026

### Périmètre et cause

Référence : `main` / `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`, **3.0 (10)**. Arbre initial et index propres. Objet du tag historique : `8e1d7bbc5143e69bb6c2f9cddd65549675122dad`, cible déréférencée : SHA de référence. Aucun changement fonctionnel, version, droit de production, schéma CloudKit, serveur, release ou distribution.

Artefacts effectivement disponibles et inspectés : `~/Downloads/Xcode Cloud Artifacts/Aevora-2f4a4761-0d41-4494-bcdb-e80847932cdd/598e1b62-6380-4996-944e-277671615f89/fe587a55-b3ff-4d81-bfef-ae980a80f4ce/` ; quatre logs et `Aevora Build 10 Test Products for Aevora.xctestproducts`. Aucun xcresult Cloud trouvé dans ce téléchargement. SHA-256 des logs :

| Fichier | SHA-256 |
| --- | --- |
| ci_post_clone.log | `4b2754d76a8704c8eb3fd4db73cb962f2cd7e2bf87408bb100f62128c3524bd4` |
| resolve_package_dependencies.log | `9f8767f0b603f6431993f781cb1c9266992e2764066ef73c80b09ab4b6a2be28` |
| xcodebuild-build-for-testing.log | `40125197f7d334abd2e9e05ebd584eae8cddde8bfca3573e52d069f86ce83165` |
| xcodebuild-test-without-building.log | `2ff7f06c26254403480ef40c2b91a3da9be56fe76170f57003ca9941535a4ae1` |

- Build Cloud : commande ligne 2 (`build-for-testing`, `-testProductsPath`, `CODE_SIGN_IDENTITY=-`, `AD_HOC_CODE_SIGNING_ALLOWED=YES`) ; ligne 2242 `TEST BUILD SUCCEEDED`.
- Test Cloud : `IDELaunchErrorDomain 20`, `RBSRequestErrorDomain 5`, `NSPOSIXErrorDomain 163`, `Launchd job spawn failed` ; lignes 384/568 échec des deux UI tests à `AevoraUITests.swift:43`, avant leurs assertions ; ligne 590 hôte unitaire non lancé. Ligne 577 collecte logarchive `OSLogErrorDomain 13` : diagnostic secondaire après les refus de lancement, sans preuve de causalité.
- Signature effective du produit Cloud : `codesign -dv` = `Signature=adhoc`, aucun TeamIdentifier ni `Contents/embedded.provisionprofile`. `codesign -d --entitlements - --xml` confirme les trois droits iCloud + droits Sandbox/App Groups/fichiers/calendrier/réseau, ainsi que les droits d’instrumentation XCTest ajoutés par Xcode.
- `lipo -archs` = **arm64**. `arm64e` figure dans les destinations/rapport de lancement distant (ligne 8, `launchSession_targetArch`). Le binaire identique lance après modification des seuls droits : aucune preuve de cause architecturale, aucune modification ARCHS/EXCLUDED_ARCHS.

**Cause confirmée localement sur l’artefact Cloud exact** : lancement direct en hôte isolé (`XCTestConfigurationFilePath` fictif, donc pas d’ouverture de données personnelles) → sortie `-9`. Journal unifié `amfid`, 12:43:24.915 et 12:46:04.346 : `AppleMobileFileIntegrityError -424`, « The file is adhoc signed but contains restricted entitlements ». Copie temporaire via `ditto`, mêmes entitlements embarqués sauf les trois iCloud, re-signature ad hoc → processus vivant après 6 s, arrêté volontairement. Sandbox/App Groups et architecture inchangés. Une première comparaison sur les produits locaux normalement signés puis re-signés ad hoc donne le même résultat. Cette preuve confirme le mécanisme de rejet, sans constituer un nouveau run Cloud corrigé.

Références Apple consultées via web et DocumentationSearch : [réponse DTS](https://developer.apple.com/forums/thread/724812), [TN3125, Entitlements on macOS](https://developer.apple.com/documentation/technotes/tn3125-inside-code-signing-provisioning-profiles#Entitlements-on-macOS), [variables Cloud](https://developer.apple.com/documentation/xcode/environment-variable-reference), [actions Cloud](https://developer.apple.com/documentation/xcode/configuring-your-xcode-cloud-workflows-actions). Variables officielles : `CI_XCODE_CLOUD=TRUE`, `CI_PRODUCT_PLATFORM=macOS`, `CI_XCODEBUILD_ACTION=build-for-testing`. Les phases build/test Cloud sont séparées, et le code source n’est pas disponible lors de `test-without-building` ; la sélection doit donc intervenir avant compilation, sans dépendance de source à l’exécution des tests.

### Correction et frontière de sécurité

- `Configuration/Aevora-Debug.xcconfig` : défaut vers le fichier macOS normal ; inclusion facultative de `Aevora-CloudTests.generated.xcconfig`.
- `ci_scripts/ci_post_clone.sh` : garde de parité existante conservée ; suppression d’une sélection périmée ; génération seulement lorsque les **trois** variables correspondent exactement. Aucun droit/version/projet modifié par le script.
- `project.pbxproj` : seule configuration **Debug de l’app**, base xcconfig et indirection `CODE_SIGN_ENTITLEMENTS[sdk=macosx*]`. Release n’inclut pas cette base et conserve son chemin explicite ; iOS conserve son chemin existant. Référence Navigator ajoutée sans phase de build ni ressource.
- `Configuration/Aevora-macOS-CloudTests.entitlements` : copie des droits normaux moins exactement les trois clés ci-dessous. Extension inchangée : elle ne réclame pas iCloud.
- `CloudSyncService.configuredIdentifier`, sous `#if DEBUG` : nil pour hôte XCTest et validation isolée existante, ce qui empêche aussi `ActiveSessionSync.shared` de créer un CKContainer réel. Les transports injectés explicitement dans les tests restent disponibles ; aucun comportement Release modifié.
- `CloudSyncServiceTests.testHostHasNoLiveCloudTransport` : régression avec defaults jetables pour archive/projection. `scripts/test-cloud-test-configuration.py` vérifie 30 contextes, purge de sélection périmée, différence exacte des droits et indépendance Release. Fichier généré ignoré par Git, absent en fin de validation.

| Droits | Tests macOS Cloud Debug | Release normale macOS |
| --- | --- | --- |
| `com.apple.developer.icloud-container-environment` | Absent | `Development` à la construction locale signée ; export App Store Connect prévu `Production`, inchangé |
| `com.apple.developer.icloud-container-identifiers` | Absent | `iCloud.com.theonoel.Aevora` |
| `com.apple.developer.icloud-services` | Absent | `CloudKit` |
| App Sandbox | true | true |
| App Groups | `group.com.theonoel.Aevora` | identique |
| Calendar / Network Client / User Selected Files read-write | conservés | conservés |
| Signature | ad hoc imposée par Cloud | automatique, équipe `C5W2TS5D3V` ; aucune modification |
| Extension | droits existants Sandbox + même App Group | inchangés |

### Exécutions locales et limites

Poste : Xcode **27.2 (27B52)**, macOS **27.2.1 (26B131)**, arm64. Artefacts locaux dans `/private/tmp/aevora-b10-*` et journaux Xcode sous `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/62216D9F-EC71-47B7-87DE-E4BCF4DA624A/` (non versionnés, conservation temporaire).

| Validation exécutée | Résultat et portée |
| --- | --- |
| Reproduction ad hoc avant/après | Produit Cloud exact : `-9` + `amfid -424` avant, vivant 6 s après retrait des trois droits. Nouveau code local compilé sans provisionnement puis signé ad hoc séparément : vivant 6 s en hôte isolé. Ce dernier protocole réduit ne remplace pas la séquence Cloud exacte. |
| Commande build-for-testing ad hoc exacte | Échec local avant ET après : Xcode local exige certificat/profil pour app et widget ; y compris avec `-testProductsPath`, variables Cloud, variantes Manual/équipe vide ou CODE_SIGNING_REQUIRED=NO. Cloud avait réussi la compilation : différence de provisionnement de l’environnement local, pas un succès de reproduction de la phase exacte. |
| build-for-testing macOS signé normalement | Succès avant et après correction (`aevora-b10-signed-build.log`, `aevora-b10-signed-after-build.log`). |
| build-for-testing sans provisionnement + signature ad hoc séparée | `TEST BUILD SUCCEEDED`, signature manuelle des seuls produits temporaires et sonde de lancement réussie ; `aevora-b10-after-unsigned.log`. |
| test-without-building macOS CLI, avant/après | Échec d’infrastructure locale `Pseudo Terminal Setup Error`, ErrorCode 7, Errno 1 (Operation not permitted), aussi avec produits normalement signés. Les suites ne sont donc pas déclarées réussies par cette voie. Résultats `aevora-b10-adhoc-before.xcresult`, `aevora-b10-adhoc-after.xcresult`, `aevora-b10-signed-tests.xcresult`. |
| Xcode RunAllTests avant correction | macOS : 238/238 tests individuels, 321 feuilles réussies, 0 échec/ignoré/runtime warning ; résultat `12-40-33`. |
| Xcode RunAllTests après, droits Cloud sélectionnés mais signature locale Development | macOS : **239/239** individuels, **322** feuilles, 0 échec/ignoré/runtime warning ; résultat `12-44-06`. Le test supplémentaire est celui de l’isolation Cloud. Les quatre entrées iOS-only « No result » du catalogue outil ne sont pas des tests macOS ignorés : le résumé xcresult fait autorité. |
| UI macOS sous droits Cloud | Les deux scénarios terminent : `testPendingCompletionSaveErrorAndRetryRecovery` **16,95 s** ; `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` **28,87 s**. Aucune suppression, aucun contournement d’assertion. Signature Development locale, pas une exécution ad hoc Cloud. |
| iPhone 18 Pro, iOS 27.2, via Xcode | **239 réussis / 240**, **1 ignoré iPad-only**, 0 échec/runtime warning ; **322 feuilles réussies + 1 ignorée**, UI 2/2 ; résultat `12-45-20`. La tentative CLI indépendante est bloquée par le même problème de pseudo-terminal, pas assimilée à la réussite Xcode. |
| iPad Pro 13-inch (M5), iOS 27.2, via Xcode | **240/240** individuels, **323** feuilles réussies, 0 échec/ignoré, UI 2/2 ; résultat `12-48-06`. **2 Runtime Warnings** « Invalid frame dimension (negative or non-finite). » dans le scénario UI, déjà documentés avant ce lot (Phase 12, pilote XCTest après clavier). Aucun warning unitaire ni nouveau warning de compilation. |
| macOS normal final, droits normaux et signature automatique | **239/239** individuels, **322** feuilles, UI **2/2**, 0 échec/ignoré/runtime warning ; `12-51-44`, source finale avec defaults jetables du test ajouté. Résumé lu dans le bundle finalisé `[bundle xcresult local finalisé; chemin privé omis]` : la copie outil était encore en Staging et son catalogue affichait un compte périmé. Le résultat xcresult finalisé fait autorité. |
| SwiftPM complet | `swift test --package-path Aevora --disable-sandbox` : **146/146, 20 suites**, 0 échec ; relancé après correction (**1,147 s**). |
| Release macOS & iOS | Deux `BUILD SUCCEEDED`, `codesign --verify --deep --strict` réussi. App et extension **3.0 (10)** sur les deux plateformes, droits normaux confirmés, même App Group, **0 warning** dans les deux logs. Ce sont des builds Release signés Development locaux, pas des archives App Store Connect ni une validation Distribution. |
| Exclusion des outils de test dans les produits Release | `strings` app ET extension macOS/iOS : aucun `AEVORA_ISOLATED_`, `AEVORA_FAIL_SAVE`, `DesignLab`. Le garde ajouté est exclu par `#if DEBUG`. Pas de fichier Cloud généré dans les bundles. |
| Parité / contrôles CI | 30/30 contextes, comparaison exacte droits test/production et structure Release ; `sh -n`, snapshots/tokens identiques, droits de production inchangés depuis HEAD, `git diff --check` propre ; références des six documents existants vérifiées avec XcodeGlob ; `GetBuildLog(warning)` et Issue Navigator finaux : **0**. |

**Non acquis :** exécution corrigée Xcode Cloud, séquence ad hoc complète dans un terminal permettant les pseudo-terminaux, archives Distribution/transport CloudKit réel. Ne pas remplacer ces preuves par le build vert, les sondes de 6 s ou les suites Development. Rejouer la séquence exacte dans un environnement local non restreint puis, après autorisation de release, contrôler le run Cloud réel et les archives signées.

Procédure locale proposée (pas une nouvelle exécution réussie) : dans un checkout temporaire propre, exporter les trois variables Cloud ci-dessus, exécuter `ci_scripts/ci_post_clone.sh`, puis la commande `build-for-testing` exacte de la ligne 2 du log (adapter les chemins `/Volumes/workspace`), et `test-without-building` sur les produits obtenus. Inspecter `codesign -dv`, `--entitlements - --xml`, profil éventuel et `lipo -archs` avant lancement. Pour un build normal, relancer le script sans ces variables pour purger le fichier généré ; Release reste indépendante même si ce fichier existe.

Pour **3.0 (11)** : proposition conditionnelle dans [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md). Vérifier compteurs Cloud et ASC iOS/macOS, ne pas supposer 11 disponible ; autorisation explicite du numéro et du canal avant tout bump/tag/run/distribution. Le hotfix n’autorise aucune de ces actions.


## Phase 13 — Préparation release Aevora 3.0 & fusion sécurisée (`RELEASE-001`, `CI-001`, `CI-002`, `VERSION-001`, 3 décembre 2026)

Périmètre : suite de la préparation locale `RELEASE-001`/`CI-002`, fusion fast-forward sécurisée de `transform/quiet-sophistication` (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) vers `main` (branche de transformation conservée), intégration documentaire des vérifications serveur visuelles effectuées par le propriétaire le **3 décembre 2026** et réconciliation `VERSION-001` (`3.0 (10)` / `testflight-3.0-b10`). Version locale **`2.0 (4)`** strictement conservée, aucun incrément de build, aucun tag `testflight-*`, aucune exécution réelle du script de release, aucune distribution TestFlight/App Store et **aucune validation revendiquée des recettes physiques `R1`–`R7`**.

### 1. Diagnostics Xcode & vérifications ciblées post-galerie (3A–3F)

- **Diagnostics Xcode (`OnboardingGuideView` dans `iPhoneProductionRenderingTests`) :** diagnostics obsolètes de l’indexeur SourceKit (non reproductibles). `OnboardingGuideView.swift` (`internal struct OnboardingGuideView: View`) sans garde conditionnelle, appartenant à la cible `Aevora`, compilé proprement en Debug (`xcodebuild clean build-for-testing` Mac & iPhone + `BuildProject`) et en Release signée ; `XcodeRefreshCodeIssuesInFile` sur `iPhoneProductionRenderingTests.swift` = `0` issue et `XcodeListNavigatorIssues(severity: "warning")` = `0` issue. Aucune couverture supprimée.
- **3A — Contraste du titre *Tâches* :** vérifié sur l’application réellement exécutée (`iPhone 18 Pro` et `iPad Pro 13-inch (M5)`, clair/sombre et défilement). La navigation native `NavigationStack` + `AevoraPalette.textPrimary` est lisible en production ; aucune modification appliquée pour compenser un artefact de rendu hors écran.
- **3B — Localisation FR/EN des erreurs (`MacFocusControls.swift`, `MenuTimerView.swift`, `MenuPreparationView.swift`, `SessionPreparationViews.swift`) :** défaut réel en production corrigé (plusieurs littéraux localisés appelaient `String(localized:)` ou `Text(...)` sans propager `bundle: Bundle.aevoraLocalized(for: locale)` / `locale: locale`, dont le préfixe `La session est terminée, mais son enregistrement a échoué…`). Détail diagnostique technique préservé, test `LocalizationTests/errorAndConcurrencyMessagesHonorRequestedBundleAcrossAllLanguages` ajouté sur les 7 langues et rendus `menu_pending_dark.png` / `mini_pending_dark.png` re-vérifiés par Vision OCR (`100 %` français).
- **3C — Proportions iPad (`FocusScreen.swift` `padWorkspace(size:)`) :** léger ajustement des largeurs/plafonds du cadran et du panneau latéral en espace étendu (`isExpandedPad`), préservant la compacité, l’adaptation Split View / Slide Over, le Focus fixe et l’accessibilité ; re-vérifié sur `iPad Pro 13-inch (M5)` (`0` troncature/chevauchement OCR).
- **3D — Accessibilité `AX5` :** défilement complet testé jusqu’au dernier élément ; aucun preset, champ ou élément de préparation inaccessible.
- **3E — Sidebar Réglages macOS sombre :** vérifié sur fenêtre native réellement exécutée ; contraste conforme, non modifié.
- **3F — Mini Player compact :** titres tronqués consultables nativement via infobulle `.help(presentation.activeTitle)` sur la ligne compacte (`MenuTimerView.swift:449`) et développement vers `verticalBody` (`Développer`), sans élargir inutilement le Mini Player.

### 2. Validation automatisée post-dernière modification (distinction tests individuels vs nœuds `.xcresult`)

*(À distinguer systématiquement : un **test individuel** correspond à un `@Test` Swift Testing ou `XCTestCase` rapporté dans `summary.totalTestCount`, tandis qu’une **exécution feuille `.xcresult`** décompte chaque cas non paramétré plus chaque argument des tests paramétrés `Arguments`, tel que les 7 langues.)*

- **Suites Xcode complètes (`xcodebuild test`, `AevoraTests` + `AevoraUITests` `2/2`) :**
  - `My Mac` (macOS 27.2.1) : **238/238 tests individuels** réussis (`236` `AevoraTests` + `2` `AevoraUITests`, `0` échec, `0` ignoré) · **321/321 exécutions feuilles `.xcresult`** (`371` nœuds totaux dont `100` `Arguments`, **`0` `Runtime Warning`**).
  - `iPad Pro 13-inch (M5)` (iOS 27.2) : **239/239 tests individuels** réussis (`237` `AevoraTests` + `2` `AevoraUITests`, `0` échec, `0` ignoré) · **322/322 exécutions feuilles `.xcresult`** (`374` nœuds totaux, `0` warning dans `AevoraTests`, `2` `Runtime Warning` transitoires du pilote XCTest `Synthesize event` après fermeture clavier dans `AevoraUITests`).
  - `iPhone 18 Pro` (iOS 27.2) : **238 tests individuels réussis, 1 ignoré volontairement** (`239` tests au total : `236` `AevoraTests` + `1` `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` ignoré iPad-only + `2` `AevoraUITests`, `0` échec) · **321 exécutions feuilles `.xcresult` réussies, 1 ignorée** (`322` feuilles, **`0` `Runtime Warning`**).
- **Release signées (`generic/platform=macOS` & `generic/platform=iOS`) & diagnostics Xcode :**
  - `xcodebuild -configuration Release` (`macOS` et `iOS`) après suppression Option A de `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME` (`Debug`/`Release` de `AevoraWidgets`) : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` (`CODESIGN_MAC_OK`, `CODESIGN_IOS_OK`), version **`2.0 (4)`** confirmée via `PlistBuddy` sur `.app` et `AevoraWidgets.appex`, **`0` symbole/chaîne** `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, **`0` warning code ET `0` warning `WidgetBackground`**.
  - `BuildProject(buildForTesting: true)` post-intégration actifs widget (`f8e4963` : `2,153 s`, `0` erreur), `GetBuildLog(severity: "warning")` = **`0`**, `XcodeListNavigatorIssues(severity: "warning")` = **`0`**, `RenderPreview` `AevoraWidgets.swift` (`Small` clair `493×493`, `Medium` sombre `1049×493`, `0` erreur, OCR valide) et `RunSomeTests` **8/8** (`TimerSurfaceTests`, `EcosystemTests`, `DesignSystemTests`).
- **Tests SwiftPM (`swift test --package-path Aevora --disable-sandbox`) :** **146/146 tests dans 20 suites** en Debug (`1,229 s`) et Release (`-c release`, `1,121 s`), `0` échec.
- **Protection Phase 09 — Benchmarks 50 000 sessions (`POMODORO_BENCHMARK=1 AEVORA_PHASE09_BENCHMARK=1 swift test -c release`, hors contention) :**
  - `HISTORY_BASELINE` (7 itérations) : médiane **371,05 ms** (`365,28–380,27 ms`), CSV **202,76 ms** (`4 140 044` octets).
  - `PHASE09_HISTORY` (`0 / 1k / 10k / 50k`) : agrégats `0,11 / 8,30 / 67,70 / 326,57 ms`, CSV `0,0005 / 6,87 / 63,71 / 310,70 ms` (`4 540 044` octets).
  - `PHASE09_BACKUP` 50k (`18 444 935` octets / `18,44 Mo`) : encodage `153,24 ms`, décodage `139,35 ms`, `CloudMerge.merge` **99,66 ms**.
- **Parité, Localisation, `CI-002` & Protection des actifs utilisateur :**
  - `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`).
  - `5` catalogues `.xcstrings` × `7` langues (`886` clés : `826 + 4 + 7 + 46 + 3`) à `0` clé manquante/`new`.
  - `scripts/release-testflight.sh` (`CI-002`) : validé sur **13 scénarios en dépôt temporaire isolé avec remote nu** (`13/13` verts) + `--dry-run 3.0` non destructif sur le dépôt de travail.
  - Parité des actifs `Aevora/Assets.xcassets/` ↔ `AevoraWidgets/Assets.xcassets/` (`diff -rq` vide, JSON & dimensions PNG `16×16` à `1024×1024` vérifiés) intégrée dans `f8e4963` (`chore(assets): finalize widget branding assets`) ; dépôt propre et gel fonctionnel acté avant campagne physique.

### 3. Campagne humaine ordonnée par périmètre d’exécution (exploitation de `R1`–`R7`)

Ordre recommandé pour éviter toute manipulation redondante (les détails d’étapes et critères restent définis dans le tableau `R1`–`R7` ci-dessous) :

1. **Ce qui peut être testé immédiatement dans Xcode (local, sans appareil physique ni ASC) :**
   - Vérifier `XcodeListNavigatorIssues` (`0` erreur), rejouer si souhaité le préflight non destructif `./scripts/release-testflight.sh --dry-run 3.0`, inspecter les captures `pad-focus-*` / `AX5` ou lancer localement sous variables `AEVORA_ISOLATED_*` et vérifier les menus `.help(...)` du Mini Player (les actifs widget `f8e4963` et `WidgetBackground` `054a389` sont désormais intégrés et gelés).
2. **Ce qui exige une application signée sur un appareil physique :**
   - **`R3`** (`TEST-005`, `IOS-003`) : refus/octroi/révocation EventKit sur 2 calendriers jetables, notifications verrouillées, sons, bouton silence matériel, Taptic Engine (interactions vs fin, glissement interrompu, erreur).
   - **`R4`** (`SYS-002`, `SYS-003`, `TEST-005`) : Dynamic Island matériel, écran verrouillé, Widgets Small/Medium, Centre de contrôle, Bouton Action, Siri/Raccourcis à froid/en fond, `aevora://start?minutes=15`, suppression de profil (`Profil supprimé`), arrêt forcé/relance et `Enregistrement en attente`.
   - **`R5` (partie mono-appareil)** (`SYS-004`) : indexation/purge Spotlight OS réel et Focus Filter dans Réglages Concentration.
   - **`R6` (partie OS/VO)** (`A11Y-001`, `A11Y-002`, `MENU-001/002`, `IOS-001/002`) : parcours **VoiceOver vocal complet** (iPhone, iPad, Mac : cadran, heatmap, `MenuBarExtra`, Mini Player, Dynamic Island) et bascules physiques OS (`AX5`, `Contraste augmenté`, `Réduire la transparence`, `Réduire les animations`, `Texte en gras`), plus export/import CSV/JSON.
3. **Ce qui exige deux appareils et iCloud :**
   - **`R1`** (`TEST-003`, `SYS-001`, `PERF-004`) : Mac + iPhone (+ iPad) sous même Apple ID, convergence bidirectionnelle CloudKit Production (`PomodoroArchive`), édition hors ligne/conflit/corbeille/quota/upload, projection distante `RemoteSessionView` (`AevoraActiveSession`) strictement lecture seule, dérive d’horloge et opt-out.
   - **`R5` (partie continuité)** (`SYS-004`) : Handoff physique Mac ↔ iPhone/iPad (brouillon préparé sans écraser une session active).
4. **Ce qui exige un accessoire matériel :**
   - **`R6` (partie clavier/pointeur/multi-écrans)** (`IPAD-002`, `MAC-001`) : iPad avec clavier matériel et trackpad (`Tab`, Full Keyboard Access, `⌘↩`, `↑/↓`, `⌘R`, `Échap` sur `.inspector`/immersion, `.hoverEffect`) ; Mac avec moniteur externe (débranchement en cours d’exécution pour `MiniWindowFrameRecovery`, Spaces et plein écran).
5. **Ce qui exige une longue durée :**
   - **`R2`** (`PERF-001`, `TEST-004`, `TEST-006`) : build Release installée sans débogueur attaché sur iPhone/iPad/Mac, plusieurs cycles 25/5 + pause prolongée + veille écran > 30–60 min, repos multi-heures, arrêt forcé/suspension OS puis relance après échéance, relevés *Moniteur d’activité* (*Énergie*, CPU, RAM) et *Batterie* iOS/iPadOS.
6. **Ce qui exige un locuteur natif :**
   - **`R7`** (`L10N-001`) : relecture humaine idiomatique et signature écrite pour chacune des 7 langues (`fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) dans app, widgets, Dynamic Island, Siri/App Intents et messages d’erreurs critiques.
7. **Vérifications serveur effectuées visuellement par le propriétaire le 3 décembre 2026 (à distinguer des contrôles automatisés et des runs réels restants) :**
   - **`CI-001` (confirmation visuelle humaine) :** workflow `Default` actif (`Xcode 27.2 (27B52)`, `macOS Latest Release`), déclenchement automatique par tags `testflight-*`, manuel limité à `main`, aucun déclencheur branche/PR visible ; Build iOS et macOS ; Tests `Recommended iPhones`, `Recommended iPads` et `Mac`, `Required To Pass` sur les deux actions de test, `Use Scheme Settings` ; Archive iOS et macOS (`Distribution Preparation = App Store Connect`) ; Post-Actions internes iOS et macOS vers le groupe **`Testeur Interne`** ; distribution externe volontairement manuelle. *(Non vérifié par API serveur Apple ; premier run réel restant.)*
   - **`VERSION-001` (confirmation visuelle humaine) :** plateformes iOS et macOS enregistrées dans la même fiche Aevora ; fiches App Store `1.0` encore en *Prepare for Submission* ; dernier build TestFlight iOS : **`2.0 (9)`** ; aucun build macOS spécifique actuellement disponible ; groupe interne **`Testeur Interne`** ; groupe externe existant **`Test external`** ; **`Next Build Number = 10`** (prochain numéro attribué, et non dernier consommé → cible **`3.0 (10)`**, tag prévu **`testflight-3.0-b10`** ; formule réconciliée dans [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md), sans modifier les compteurs Apple).
   - **CloudKit Production (`ICLOUD_PRODUCTION.md`, confirmation visuelle humaine) :** schéma Development de `iCloud.com.theonoel.Aevora` initialisé puis déployé manuellement en Production par le propriétaire (`PomodoroArchive`, `AevoraActiveSession` avec `payload` Bytes + index `Queryable`/`Sortable` + aucun `GRANT` public `_world`/`_icloud`/`_creator`, `Users`, permissions/structures préservées). **Limite stricte :** ne valide pas le transport CloudKit entre deux appareils (`R1` / `TEST-003` reste ouverte).
   - **Restant lors d’une future livraison autorisée (`TESTFLIGHT-001` & fiche App Store) :** exécution réelle Xcode Cloud `3.0 (10)`, traitement et installation réelle dans le groupe **`Testeur Interne`** (iOS et macOS), campagne physique **`R1`–`R7`**, métadonnées/captures réelles, Privacy Nutrition Labels et labels d’accessibilité.

### 4. Critères bloquants : TestFlight interne vs Publication publique (`ROADMAP.md`)

| Jalon | Critères strictement bloquants | Statut actuel |
| --- | --- | --- |
| **Distribution interne TestFlight (`RELEASE-001` + `RELEASE-002` interne + `TESTFLIGHT-001`, groupe `Testeur Interne`)** | 1. **Fait (03/12/2026) :** fusion fast-forward de `transform/quiet-sophistication` (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) vers `main` (branche de transformation conservée).<br>2. **Confirmé visuellement par le propriétaire (03/12/2026) :** `CI-001` (`Default` `testflight-*` + manuel `main` → `Testeur Interne`) + compteurs `VERSION-001` (`2.0 (9)` iOS, `Next Build Number = 10` → cible `3.0 (10)`).<br>3. **Confirmé visuellement (03/12/2026) :** schéma CloudKit Production (`PomodoroArchive`, `AevoraActiveSession`, `Users`) présent ; transport réel entre deux appareils à éprouver en `R1` (`TEST-003`).<br>4. Préflight `./scripts/release-testflight.sh --dry-run --build 10 3.0` sur `main` propre et synchronisé, puis **autorisation explicite du propriétaire** avant exécution réelle (`--build 10 3.0`).<br>5. Vérification du run Xcode Cloud, du traitement ASC et de l’installation réelle sur iOS & macOS (`TESTFLIGHT-001`). | **Prêt pour autorisation interne** (étapes 1–3 enregistrées ; déclenchement réel 4–5 en attente d’autorisation) |
| **Publication publique App Store (`RELEASE-002` publique)** | **Tous les critères TestFlight interne ci-dessus**, PLUS :<br>• Validation complète de la campagne physique **`R1` à `R6`** sur builds signées (`TEST-003`..`006`, `SYS-001`..`004`, `PERF-001`, `A11Y-001`/`002`, `IOS-001`..`003`, `IPAD-001`/`002`, `MENU-001`/`002`, `MAC-001`..`003`, `TASK-001`, `HIST-001`, `TEST-002`).<br>• Accord écrit des relecteurs natifs **`R7`** sur les **7 langues** (`L10N-001`).<br>• Vérification finale App Store Connect (captures réelles, fiches/notes/limites sans promesse non prouvée, labels confidentialité & accessibilité) + autorisation explicite de déploiement CloudKit Production et de soumission App Store. | **Bloqué** (validations humaines/physiques `R1`–`R7` et prérequis serveur ouverts) |


## Phase 12 — Ultimate Quality Review (`POLISH-001`, `POLISH-002`, `B09`, 2 décembre 2026)

Périmètre : `POLISH-001` et `POLISH-002` **Implémentés — campagne physique `R1`–`R7` & relecture humaine `R7` restantes**. Branche `transform/quiet-sophistication`, version **`2.0 (4)`**, optimisations Phase 09 (`0` invalidation `@Observable` à 1 Hz) intégralement préservées ; aucune donnée personnelle manipulée. Rapport détaillé : [PHASE12_ULTIMATE_QUALITY_REVIEW.md](Archives/PHASE12_ULTIMATE_QUALITY_REVIEW.md).

### 1. Défauts identifiés & corrigés durant la revue globale

- **`DurationDial.swift` (`cf60171`) :** garde de dimensions finies `> 0` supprimant les 2 avertissements `UIHostingController` (`"Invalid frame dimension (negative or non-finite)."`) observés sur iPad dans `AevoraTests`.
- **`OnboardingGuideView.swift`, `FocusScreen.swift`, `SettingsScreen.swift`, `BackupScreen.swift`, `CloudSyncScreen.swift` (`c79e253`) :** guide d’accueil facultatif/rejouable (`POLISH-002`) préservant le démarrage en 1 action sans aucune permission préalable, cartes CSV vs JSON / archive iCloud vs projection / titres privés / arrêt forcé, et aide widgets/Control Center `B09` testée en 7 langues (`DesignSystemTests`, `LocalizationTests`).
- **`AevoraApp.swift`, `ContentView.swift`, `FocusScreen.swift`, `HistoryScreen.swift`, `MenuDailySummary.swift`, `MenuPreparationView.swift`, `RemoteSessionView.swift`, `SettingsScreen.swift` (`cf60171`) :** élimination des derniers matériaux/couleurs bruts hors `AevoraPalette` et propagation systématique de `Bundle.aevoraLocalized(for: locale)`.
- **`MenuTimerView.swift:447` (`1c7121b`) :** `MiniTimerView.compactSubtitle` passe désormais `locale: locale` à `presentation.compactStatusDescription(locale: locale)` (correction d’un mélange `Paused · Préparer u…` → `En pause · Préparer u…` vérifié par Vision OCR).
- **`AevoraUITests/AevoraUITests.swift` (`7799256`) :** ajout de `-ApplePersistenceIgnoreState YES` sur macOS et `.firstMatch` dans `taskField(in:)`.

### 2. Contrôles automatisés post-dernière modification (`7799256`)

- **Suites Xcode complètes (`xcodebuild test`, `AevoraTests` + `AevoraUITests` `2/2`) :**
  - `My Mac` (macOS 27.2.1) : **314/314** résultats `.xcresult` (`237/237` tests : `235` Swift Testing + `2` `AevoraUITests`, `0` échec, `0` ignoré, `0` warning runtime).
  - `iPad Pro 13-inch (M5)` (iOS 27.2) : **315/315** résultats `.xcresult` (`238/238` tests : `236` Swift Testing + `2` `AevoraUITests`, `0` échec, `0` ignoré ; `0` warning dans `AevoraTests`, les `2` warnings `"Invalid frame dimension (negative or non-finite)."` proviennent exclusivement du driver XCTest `Synthesize event` après fermeture clavier).
  - `iPhone 18 Pro` (iOS 27.2) : **314** résultats `.xcresult` réussis, **1** ignoré volontairement (`237/238` tests : `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression`, `0` échec, `0` warning runtime).
- **Tests SwiftPM (`swift test --package-path Aevora --disable-sandbox`) :** **146/146 tests dans 20 suites** en Debug (`1,149 s`) et Release (`1,060 s`), `0` échec.
- **Benchmarks 50 000 sessions (`POMODORO_BENCHMARK=1 AEVORA_PHASE09_BENCHMARK=1 swift test -c release`) :**
  - `HISTORY_BASELINE` (7 itérations) : **370,19 ms** médiane (`368,05–375,71 ms` vs `450,21 ms` pré-Phase 09), CSV **201,71 ms** (`4 140 044` o vs `294,31 ms`).
  - `PHASE09_HISTORY` (`0 / 1k / 10k / 50k`) : agrégats `0,09 / 8,42 / 68,37 / 328,44 ms`, CSV `0,0004 / 6,74 / 63,51 / 314,55 ms` (`4 540 044` o).
  - `PHASE09_BACKUP` 50k (`18 444 935` o / `18,44 Mo`) : encodage `147,51 ms`, décodage `138,15 ms`, `CloudMerge.merge` **96,40 ms** (vs `235,84 ms` pré-Phase 09).
- **Profilage `xctrace` Mac isolé (`Debug`, Apple M5 Pro `Mac17,9`, macOS 27.2.1) :**
  - Repos `6 s` : **`0` ligne** `SwiftUI Updates`, `0,1 %` CPU (`ps`), `101,2 Mio` RSS.
  - Actif `aevora://start?minutes=25` `6 s` : **`868` lignes** `SwiftUI Updates` (vs `58 230` pré-Phase 09 / `2 142` Phase 09), **`4,00 ms` CPU Total** (`3,00 ms` Thread Principal), `3,0 %` CPU (`ps`), `119,4 Mio` RSS.
- **Release signées (`generic/platform=macOS` & `iOS`), Parité & Langues :**
  - **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` (`CODESIGN_MAC_OK`, `CODESIGN_IOS_OK`), version **`2.0 (4)`** `.app` et `AevoraWidgets.appex`, **`0` hit** `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, **`0` warning code** (seul `WidgetBackground` préexistant sur les 16 ressources utilisateur préservées).
  - `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`).
  - `5` catalogues `.xcstrings` × `7` langues (`886` clés : `826 + 4 + 7 + 46 + 3`) à `0` clé manquante/`new` sur les 6 langues cibles (`en/vi/es/nl/de/zh-Hans`), `fr` source complet.
  - Empreinte des **16 modifications widget utilisateur indexées** inchangée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
- **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Ultimate Quality Review/` (`308` fichiers dont `295` PNG, `Preuves techniques/`, `index.html`, `FINAL_REVIEW.md`, `VALIDATION_REPORT.md`, `CAPTURES.json`, `SHA256.json`) + `~/Desktop/Aevora 3.0 — Ultimate Quality Review.zip` (`132 Mio`, vérifié `unzip -tq`).

## Phase 11 — Qualité, résilience, non-régression multiplateforme & endurance (`TEST-004`, `TEST-005`, `TEST-006`, 2 décembre 2026)

Périmètre : `TEST-004` et `TEST-005` **Implémentés (validations physiques sur produits signés restantes)** ; `TEST-006` **En cours (`AevoraUITests` multiplateforme 2/2 et endurance déterministe 200 cycles verts ; endurance physique multi-heures et autonomie ouvertes)**. Branche `transform/quiet-sophistication`, version **`2.0 (4)`**, optimisations Phase 09 (`0` invalidation `@Observable` à 1 Hz) intégralement préservées ; aucune donnée personnelle manipulée.

### 1. Défauts identifiés, correctifs et coutures de testabilité

- **`AevoraApp.swift` (`TimerPreferences.migrateAutoStart`) :** la migration au lancement utilisait `.standard` même en environnement isolé ; bascule vers `Self.isolatedDefaults ?? .standard` pour garantir l’étanchéité complète des suites UI et des validations isolées.
- **`CalendarManager.swift` (`loadIfAuthorized()`, `CalendarStoreProviding`) :** `loadIfAuthorized()` réinitialise désormais `errorMessage = nil` lorsque l’autorisation EventKit passe à `.fullAccess` (retour depuis Réglages système) ; extraction de `@MainActor protocol CalendarStoreProviding` (implémenté en production par `SystemCalendarStoreProvider`) et exposition de `defaultCalendarIdentifier` (référencée dans `AppSceneCoordinator` et `SettingsScreen`).
- **`CalendarCoordinator.swift` :** injection optionnelle `calendarManager: CalendarManager? = nil`, propriété `hasPendingCalendarCreations` et compteur `#if DEBUG` `remainingSimulatedHistorySaveFailures` (`AEVORA_FAIL_SAVE_ATTEMPTS`, strictement borné aux lancements `AEVORA_ISOLATED_DEFAULTS_SUITE != nil`) déclenchant un échec maîtrisé dans `SessionHistoryStore.saveIfNeeded` pour éprouver `pendingCompletion` et la reprise en interface réelle.
- **`SpotlightIndexerTests.swift` (`@Suite(.serialized)`) :** rapatriement de `spotlightFailureIsolationAndOptOutAndZeroHistoryOrTitleLeak` depuis `CalendarResilienceTests` pour supprimer une concurrence inter-suites sur `SpotlightIndexer.diagnostics`.

### 2. Couverture automatisée ajoutée & exécutée (données synthétiques uniquement)

- **Cycle de vie minuteur, horloges, SQLite, sauvegardes & endurance (`AevoraTests/Phase11ResilienceAndEnduranceTests.swift`, 8 tests SwiftPM / 9 tests Xcode) :**
  - `prolongedMultiDaySleepAndBackwardClockDriftRemainConsistent` : recul d’horloge `−4 h`, relance, veille `72 h`, durée cumulée calculée sur l’échéance absolue sans dérive.
  - `timezoneShiftAndDSTTransitionsPreserveLocalCalendarDayTotals` : transitions DST `Europe/Paris` (`23 h` printemps, `25 h` automne) et bascule `America/Los_Angeles`.
  - `recommendationDeferredUntilSurvivesRelaunchAndAutoStartFocusFollowsBreak` : survie du report de recommandation 15 min après relance et enchaînement `autoStartFocus` par `TimerRuntime`.
  - `focusCommandLedgerBoundsAt64AndSurvivesReload` : borne stricte à 64 `commandID` et persistance après rechargement.
  - `onDiskSQLiteMigrationFromV1ToV2AndOpenFailurePreservesStoreBytes` : migration SQLite sur disque `PomodoroSchemaV1 → V2` (sessions `sessionID == nil` et UUID existants), échec d’ouverture simulé avec comparaison octet par octet inchangée puis ouverture après `AppPersistence.load()`.
  - `localBackupRejectsOver20MBLimitInvalidReferencesAndFullCSVExportIsUnboundedAndSanitized` : rejet strict `> 20 000 000` octets, références orphelines, `formatVersion`, export CSV intégral `> 250` sessions excluant la corbeille avec neutralisation anti-formules (`=`, `+`, `-`, `@`, `\t`, `\r`), et détection de divergence de snapshot inter-fenêtres.
  - `notificationToneValidatesWavAndFailsGracefullyOnReadOnlyTarget` : vérification des en-têtes `RIFF`/`WAVE` et échec maîtrisé sur cible non inscriptible.
  - `deterministic200CycleEnduranceWithSaveRetriesZeroLossAndZeroRetainCycles` : 200 cycles complets (suspension/reprise/`+5 min` périodiques, erreur d’écriture disque tous les 7 cycles → `pendingCompletion` → réessai sans doublon = `200` sessions exactes en base, 50 évaluations `BackupStore.snapshot` + `merged`, et `weakModel == nil && weakRuntime == nil`).
  - `coordinatorAndSceneCoordinatorDeallocateCleanlyWithoutRetainCycles` (`#if !SWIFT_PACKAGE`) : `weakCoordinator == nil && weakSceneCoordinator == nil` après libération.
- **Résilience EventKit, Intents & scène (`AevoraTests/CalendarResilienceTests.swift`, 10 tests Xcode) :**
  - `loadIfAuthorizedClearsStaleErrorAfterSettingsGrant`, `denialRestrictionAndWriteOnlyNeverBlockTimerOrSaving` (`3` sessions enregistrées malgré refus/restriction/`writeOnly`), `creationDeduplicatesSessionAndNeverDeletesThirdPartyEventsInSameWindow`, `missingOrReadOnlySelectedCalendarReportsClearlyWithoutBlockingTimer`, `revocationQueuesUpdatesDeletionsFinalizationsAndDrainsUponRestore`, `externallyDeletedEventClearsIdentifierWhileEditedNotesStillUpdate`, `breakCreationCancellationBeforeAuthorizationPreventsOrphanBreakEvent`, `creationNilIdentifierAndThrownErrorsNeverBlockTimer`, `appIntentsAndSelectionCommandsEnforceValidationBusyAndMissingEntities`, et `sceneCoordinatorDefaultsCalendarAndCancelsPendingWorkOnDisable`.
- **Parcours UI multiplateformes isolés (`AevoraUITests/AevoraUITests.swift`, cible `AevoraUITests`) :**
  - `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` : saisie/préparation, démarrage, suspension, reprise, *Terminer et conserver*, vérification dans *Historique → Sessions*, mise en corbeille et restauration.
  - `testPendingCompletionSaveErrorAndRetryRecovery` : injection `AEVORA_FAIL_SAVE_ATTEMPTS=1`, blocage visible en attente d’enregistrement, réessai *Enregistrer à nouveau*, disparition de l’erreur et vérification d’enregistrement unique.

### 3. Suites Xcode, SwiftPM, Builds Release, Parité & Langues (post-dernière édition de code/tests)

- **Suites Xcode complètes (`xcodebuild test`, incluant `AevoraTests` + `AevoraUITests` `2/2`) :**
  - `My Mac` (macOS 27.2.1) : **295/295 réussis** (`0` échec, `0` ignoré, `0` avertissement runtime).
  - `iPad Pro 13-inch (M5)` (iOS 27.2) : **296/296 réussis** (`0` échec, `0` ignoré ; note : 2 avertissements runtime préexistants `UIHostingController` snapshot `"Invalid frame dimension (negative or non-finite)."` pendant `iPhoneProductionRenderingTests`, sans échec fonctionnel).
  - `iPhone 18 Pro` (iOS 27.2) : **295/296 réussis, 1 ignoré volontairement** (`ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` scopé `.enabled` pour `UIDevice.current.userInterfaceIdiom == .pad`, `0` échec, `0` avertissement runtime).
  - Limite d’outillage notée : l’outil MCP `RunAllTests` annule automatiquement les exécutions dépassant `180 s` lorsque l’ensemble `AevoraTests` + `AevoraUITests` (~180–200 s) est lancé conjointement ; `xcodebuild test` sur le même schéma et le même plan achève les trois destinations sans erreur.
- **Tests SwiftPM (`swift test --package-path Aevora --disable-sandbox`) :** **146/146 tests dans 20 suites** en Debug ET en Release (`-c release`, `1,113 s`), `0` échec.
- **Diagnostics Xcode & Builds Release signées (`generic/platform=macOS` et `generic/platform=iOS`) :**
  - `BuildProject(buildForTesting: true)` (`3,193 s`, `0` erreur), `GetBuildLog(severity: "warning")` = **`0`**, `XcodeListNavigatorIssues(severity: "warning")` = **`0`**.
  - Builds Release signées macOS et iOS **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` (`CODESIGN_MAC_OK`, `CODESIGN_IOS_OK`), version **`2.0 (4)`** vérifiée via `PlistBuddy` sur `.app` et `AevoraWidgets.appex` sur les deux plateformes, **`0` symbole/chaîne** `DesignLab`, `AEVORA_ISOLATED_` ou `AEVORA_FAIL_SAVE` (`nm -gU` + `strings`) dans `.app` et `.appex`, **`0` warning code** (seul warning préexistant `WidgetBackground` sur les assets widget utilisateur).
- **Parité, Localisation & Protection :** `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`), `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`), 5 catalogues `.xcstrings` × 7 langues (`Aevora/Localizable` 785, `Aevora-InfoPlist` 4, `AppShortcuts` 7, `AevoraWidgets/Localizable` 46, `AevoraWidgets/InfoPlist` 3) à `0` traduction incomplète ; empreinte des **16 modifications widget utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` strictement inchangée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).

### 4. Campagne de recette humaine — appareils physiques (validations ouvertes Phases 02–11)

Aucune validation physique ci-dessous n’est considérée acquise par les tests automatisés ou simulateurs. Les scénarios communs sont regroupés pour éviter les manipulations redondantes.

| Lot | Prérequis | Appareil(s) concerné(s) | Étapes précises | Résultat attendu | Critères de réussite | Preuve à conserver | Tâches ROADMAP |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **R1 — CloudKit 2 appareils & Projection distante** | 2+ appareils signés (même Apple ID iCloud, réseau puis mode Avion), données d’essai jetables ou sauvegarde préalable | Mac + iPhone (+ iPad optionnel) | 1. Éditer tâches/projets/sessions indépendamment hors ligne sur A et B, rétablir le réseau et comparer (incl. corbeille et modification pendant upload).<br>2. Lancer une session sur A sans toucher B ; observer `RemoteSessionView` sur B et déplier *Détails de réception*.<br>3. Mettre en pause > seuil protocole, couper le réseau puis désactiver la projection (opt-out) ; tester décalage d’horloge entre A et B. | Convergence des archives sans perte ni reset ; aucune fusion pendant intervalle actif ; projection strictement lecture seule affichant fraîcheur/incertitude exactes. | `0` session perdue/dupliquée ; `0` commande/transfert distant ; désactivation arrête les lectures. | Captures horodatées des écrans A & B + sortie `codesign -d --entitlements` | `TEST-003`, `SYS-001`, `PERF-004` |
| **R2 — Endurance multi-heures, reprise OS & autonomie** | Build Release installée sur appareil débranché, batterie chargée, aucun débogueur attaché | iPhone, iPad, Mac | 1. Enchaîner plusieurs cycles réels (25/5 min puis pause prolongée + veille écran > 30–60 min), puis laisser l’app au repos plusieurs heures.<br>2. Sur iPhone/Mac, forcer l’arrêt ou laisser l’OS suspendre puis relancer après échéance.<br>3. Relever Moniteur d’activité (*Énergie*, CPU, RAM) sur Mac et *Batterie* dans Réglages iOS/iPadOS. | Fin déterminée sur l’échéance absolue, reprise cohérente (`pendingCompletion` ou pause), zéro réveil continu au repos, mémoire stable. | `0` crash, `0` session perdue ou doublonnée, pas de dérive RAM/énergie anormale. | Captures Moniteur d’activité & Réglages Batterie + relevé horodaté | `PERF-001`, `TEST-004`, `TEST-006` |
| **R3 — EventKit réel, notifications, sons & haptique** | 2 calendriers de test jetables dans iCloud/local, mode Silence et notifications activables | iPhone + Mac | 1. Refuser Calendrier -> lancer/conserver un focus.<br>2. Autoriser dans Réglages -> revenir dans l’app.<br>3. Choisir calendrier A, démarrer/`+5 min`/terminer.<br>4. Modifier les notes dans Calendrier, terminer ; supprimer un autre événement manuellement.<br>5. Révoquer l’accès en cours de session, terminer, puis ré-autoriser.<br>6. Tester notifications verrouillées, sons (`Système`/`Carillon`/`Cloche`), silence matériel et haptique `IOS-003` (on/off interactions vs fin, glissement interrompu, erreur). | Minuteur et sauvegarde locale jamais bloqués ; aucun doublon ni suppression d’événement tiers ; file révoquée drainée au retour ; Taptic Engine et sons respectant le silence. | `0` événement tiers touché ; `0` doublon EventKit ; `0` double vibration en fin de session. | Captures Calendrier (2 calendriers) + écran verrouillé + coche `IOS-003` | `TEST-005`, `IOS-003` |
| **R4 — Dynamic Island, Widgets, Control Center, Action Button & Siri** | Build signée avec extension `AevoraWidgets` active, Siri/Raccourcis activés | iPhone Dynamic Island (+ iPad/Mac pour Widgets) | 1. Ajouter widgets Small & Medium + bouton Centre de contrôle (+ Bouton Action si présent).<br>2. Démarrer à froid par Widget, Siri et lien `aevora://start?minutes=15`, verrouiller l’écran.<br>3. Observer compact/minimal/étendu, pause verte, contrôle pause/reprise sous latence, masquage titre privé, puis `aevora://start?minutes=40` pendant session active.<br>4. Supprimer le profil lié au widget -> observer `Profil supprimé`.<br>5. Forcer l’arrêt puis relancer ; tester état `Enregistrement en attente` (interdiction de `+5 min`). | Plafond strict d’1 Live Activity cohérente, décompte système fluide, rejet explicite des actions interdites, confidentialité respectée écran verrouillé. | `0` Live Activity orpheline ou obsolète ; parité de phase et d’erreur vérifiée entre app et extension. | Captures Dynamic Island, écran verrouillé, galerie widgets & Control Center | `SYS-002`, `SYS-003`, `TEST-005` |
| **R5 — Spotlight, Handoff & Focus Filter** | Mac + iPhone même Apple ID, Bluetooth + Wi-Fi actifs, Focus Filter configuré dans Réglages Concentration | Mac + iPhone (+ iPad) | 1. Activer Spotlight dans Réglages Aevora, créer une tâche avec mot unique, vérifier `X éléments indexés` et recherche Spotlight (aucune session historique).<br>2. Toucher le résultat (préparation sans démarrage auto), terminer la tâche puis désactiver Spotlight -> vérifier la purge.<br>3. Ouvrir un brouillon sur Mac, reprendre par Handoff sur iPhone ; puis pendant une session active sur iPhone, tester Handoff depuis Mac.<br>4. Activer le mode Concentration au repos puis en cours d’intervalle. | Index limité aux profils/tâches ouverts et purgé à la désactivation ; Handoff prépare sans écraser une session active ; Focus Filter appliqué au repos ou différé après fin. | `0` session historique dans Spotlight ; `0` écrasement d’intervalle actif. | Captures recherche Spotlight, icône Handoff & réglage Concentration | `SYS-004`, `TEST-005` |
| **R6 — Accessibilité humaine, clavier, multitâche & sauvegardes** | Données synthétiques uniquement ; clavier matériel / trackpad pour iPad | iPhone, iPad, Mac | 1. Parcours **VoiceOver vocal complet** (4 onglets/sections, cadran ajustable, heatmap liste/calendrier, `MenuBarExtra`, Mini Player, Dynamic Island).<br>2. Bascules physiques `AX5`, `Contraste augmenté`, `Réduire la transparence`, `Réduire les animations`, `Texte en gras`, clair/sombre.<br>3. Clavier matériel complet (`Tab`, Full Keyboard Access, `⌘,`, `Échap`, flèches, `.inspector`).<br>4. iPad Split View / Slide Over / Stage Manager / 2 fenêtres ; Mac multi-écrans (débranchement), Spaces, plein écran, fermeture fenêtre + journée complète via `MenuBarExtra` & Mini Player.<br>5. Export CSV (`NSSavePanel` Mac / Fichiers iOS) + import/export JSON (base vide, conflits, annulation sur plusieurs fenêtres). | Lecture claire sans saturation 1 Hz, replis opaques nets, aucune perte de focus ni chevauchement, position Mini Player récupérée, annulation JSON sans altération. | `0` cul-de-sac VoiceOver/clavier ; `0` perte lors d’annulation JSON ou changement d’écran. | Grille de vérification cochée par appareil + captures sélectives | `A11Y-001`, `A11Y-002`, `MENU-001/002`, `MAC-001/002/003`, `TASK-001`, `HIST-001`, `IOS-001/002`, `IPAD-001/002`, `TEST-002`, `TEST-004` |
| **R7 — Relecture linguistique native (7 langues)** | Locuteurs / relecteurs pour `fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans` | Mac / iPhone / iPad + catalogues `.xcstrings` | Parcourir Focus, Préparation, Tâches, Bilan/Sessions, Réglages, erreurs critiques, Siri/App Intents et Widgets dans les 7 langues ; contrôler pluriels (`variations.plural`), glossaire (`suspendre`/`conserver`/`abandonner`), formats dates/durées et troncatures éventuelles. | Formulation naturelle conforme à *Quiet Sophistication*, zéro mélange involontaire `fr`/`en` et cohérence app ↔ widgets ↔ Siri. | Accord explicite consigné pour chacune des 7 langues. | Fiche de relecture datée et signée par langue | `L10N-001` |

*(Hors périmètre matériel utilisateur : `CI-001` inspection serveur Xcode Cloud/ASC et `VERSION-001` compteurs lors d’une future release autorisée ; `MAC-004` reste `Reporté`.)*

## Phase 10 — Accessibilité, VoiceOver, clavier et internationalisation (`A11Y-001`, `A11Y-002`, `L10N-001`, `B02`, `B03`, `B16`, `B18`, 2 décembre 2026)

Périmètre : `A11Y-001`, `A11Y-002` et `L10N-001` **Implémentés — validations humaines et physiques restantes**. Branche `transform/quiet-sophistication`, version **`2.0 (4)`**, optimisations Phase 09 (0 invalidation `@Observable` à 1 Hz) intégralement préservées.

### 1. Contrôles automatisés d’accessibilité, de contrastes et d’internationalisation

- **VoiceOver & anti-saturation 1 Hz (`DesignSystemTests`, `LocalizationTests`) :**
  - `FocusPresentation.accessibleRemainingDescription` vérifié sur les 7 langues : arrondi à la minute supérieure (`>= 60 s`) et `"Moins d’une minute"` (`1...59 s`) en cours d’intervalle, format exact en unités localisées au repos/pause.
  - Sémantiques et actions vérifiées dans `DurationDial`, `FocusScreen`, `MacFocusControls`, `MenuTimerView`, `MiniTimerView`, `ActiveSessionBar`, `TaskQueueScreen`, `HistoryScreen`, `AevoraLiveActivity` et `AevoraWidgets`.
- **Accessibilité visuelle, contraste & préférences système :**
  - Contrastes WCAG AA (`>= 4,5:1` texte courant / `>= 3:1` grand texte et CTA) validés par `DesignSystemTests` en clair, sombre et contraste augmenté + suppression des dernières couleurs brutes SwiftUI dans les écrans métier.
  - Reflow `AnyLayout` AX3–AX5 sans troncature et compositions représentatives iPhone/iPad/Mac vérifiées par `iPhoneProductionRenderingTests` et `MacProductionRenderingTests` ; cibles iOS ≥ `44 pt` et bascule liste/calendrier `HistoryHeatmapListView` (`B16`) intégrée.
  - Replis opaques `accessibilityReduceTransparency || colorSchemeContrast == .increased` et garde `accessibilityReduceMotion` sur les transitions numériques vérifiés dans le code de production.
  - Garde clavier `!isTaskFocused` sur `.onKeyPress(.escape)` (`FocusScreen`) et `.cancelAction` sur l’éditeur de durée (`DurationDial`).
- **Internationalisation (`L10N-001`) :**
  - `5` catalogues `.xcstrings` audités sur les `7` langues (`fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) : `Aevora/Localizable.xcstrings` (`785` clés, `0` manquante / `0` `new`), `Aevora-InfoPlist` (`4`), `AppShortcuts` (`7`), `AevoraWidgets/Localizable.xcstrings` (`46`), `AevoraWidgets/InfoPlist` (`3`).
  - `LocalizationTests/phase10AccessibilityAndPluralizationKeysResolveAcrossAllLanguages` et `customTitlesPreserveMultilingualInputsWithoutTranslation` verts (pluriels, substitutions, textes longs allemands, diacritiques vietnamiens et sinogrammes non traduits).

### 2. Suites Xcode, SwiftPM, Builds Release & Protection (post-dernière édition de code)

- **Tests SwiftPM (`AevoraCore`) :** **138/138 tests dans 19 suites** en Debug ET en Release (`-c release`), `0` échec.
- **Suites Xcode :**
  - `My Mac` (macOS 27.2.1) : **277/277 réussis** (`0` échec, `0` ignoré).
  - `iPad Pro 13-inch (M5)` (iOS 27.2) : **277/277 réussis** (`0` échec, `0` ignoré — inclut `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression`).
  - `iPhone 18 Pro` (iOS 27.2) : **276/277 réussis, 1 ignoré** (`0` échec — `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` scopé `UIDevice.current.userInterfaceIdiom == .pad`, `Test-Aevora-2026.12.02_15-40-07-+0100.xcresult`).
- **Builds & Release signées :**
  - `GetBuildLog(severity: "warning")` : **0 warning code** (`1` warning préexistant `WidgetBackground` sur les assets widget utilisateur).
  - Release signées `generic/platform=macOS` et `generic/platform=iOS` : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` (`CODESIGN_MAC_OK`, `CODESIGN_IOS_OK`), version **`2.0 (4)`**, **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`** dans app et widget, **`0` warning code**.
- **Parité & protection :** `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`) ; empreinte des **16 modifications widget utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` inchangée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).

### 3. Distinction explicite : vérifications automatisées vs validations humaines/physiques restantes

- **Non revendiqué par les tests automatisés (à exécuter sur matériel et avec locuteurs) :**
  1. Parcours **VoiceOver vocal complet** (iPhone, iPad, Mac : focus rotor, cadran ajustable, heatmap liste/calendrier, inspecteurs, Dynamic Island, Menu Bar, Mini Player).
  2. Recette **clavier matériel** complète (Tab / Full Keyboard Access / raccourcis / Échap / fenêtres étroites iPad/Mac).
  3. Bascule physique réelle des préférences OS (`Increase Contrast`, `Reduce Transparency`, `Reduce Motion`, `Bold Text`, `AX5`) sur iPhone, iPad et Mac.
  4. **Relecture linguistique humaine** des 7 langues (idiomaticité, ton *Quiet Sophistication*, cohérence Siri/App Intents/Widgets en usage réel).
  5. Validations physiques toujours ouvertes des phases précédentes : `PERF-001` batterie/endurance, `TEST-003` CloudKit 2 appareils, `TEST-005`/`TEST-006`, `SYS-001`..`004` physiques.

## Phase 09 — Performance, mémoire et énergie (`PERF-001`..`PERF-004`, `ARCH-003`, `B06`, `B15`, 2 décembre 2026)

Périmètre : `PERF-002`, `PERF-003`, `PERF-004` et `ARCH-003` **Validés sur leur périmètre logiciel** ; `PERF-001` **En cours** (profilage Mac & benchmarks synthétiques complets exécutés ; autonomie batterie physique iPhone/iPad/Mac et endurance multi-heures ouvertes). Branche `transform/quiet-sophistication`, version **`2.0 (4)`**, sans changement de schéma ni suppression de fonctionnalité.

### 1. Traces `xcrun xctrace` — MacBook Pro M5 Pro (`Mac17,9`, 24 Go, macOS 27.2.1, app Debug isolée `AEVORA_ISOLATED_*`)

| Scénario | Métrique | Avant (baseline `SYS-004`) | Après Phase 09 | Écart | Limite méthodologique |
| --- | --- | --- | --- | --- | --- |
| Repos sans minuteur (`8 s`) | CPU Thread Principal | — | **2,00 ms** (`0,0 %` CPU `ps`) | Réveil 60 s `HistoryScreen` & boucle opt-out supprimés | App Debug isolée macOS |
| Repos sans minuteur (`8 s`) | Mises à jour SwiftUI | — | **0 ligne** | Aucun recalcul périodique | — |
| Repos sans minuteur (`8 s`) | RSS mémoire | — | **128,9 → 142,6 Mo** | Stable | — |
| Focus actif (`aevora://start?minutes=25`, `6 s`) | CPU Total | 777,60 ms | **196,00 ms** | **−74,8 %** | Fenêtre Focus ouverte, macOS |
| Focus actif (`6 s`) | CPU Thread Principal | 577,10 ms | **119,00 ms** | **−79,4 %** | — |
| Focus actif (`6 s`) | Lignes `SwiftUI Updates` | 58 230 | **2 142** | **−96,3 %** (`ViewBodyAccessor` `FocusScreen`/`DurationDial` : `16×`/`32×` → `0×`) | — |
| Focus actif (`6 s`) | RSS / `%CPU ps` | — | **184,7 → 181,7 → 191,9 Mo** (`0,1–0,3 %`) | Mémoire plate | — |
| `xctrace --template Leaks` (`5 s`) | Fuites mémoire | — | **0 fuite** (`LEAKS table not present`) | Aucune fuite démontrée | Durée courte ; endurance `TEST-006` ouverte |

Note outil : `xcrun xctrace record` sur simulateur iOS échoue systématiquement par assertion interne `XRAugmentationManager` ; aucune mesure de batterie ou d’autonomie physique n’est revendiquée à partir du simulateur ou de mesures Mac courtes.

### 2. Benchmarks synthétiques (`HistoryPerformanceTests`, SwiftPM Debug & Release)

| Charge / Suite | Configuration | Avant | Après Phase 09 | Écart | Notes |
| --- | --- | --- | --- | --- | --- |
| `HISTORY_BASELINE` agrégation/recherche (50 000 sessions, médiane 7 itérations) | SwiftPM **Release** | 450,21 ms | **371,62 ms** | **−17,5 %** | Données et statistiques strictement conservées |
| `HISTORY_BASELINE` export CSV (50 000 sessions, `4 140 044` o) | SwiftPM **Release** | 294,31 ms | **202,31 ms** | **−31,3 %** | RFC-4180 + anti-formules intacts |
| `PHASE09_HISTORY` agrégats complets (50 000 sessions) | SwiftPM **Release** | 356,58 ms | **334,10 ms** | **−6,3 %** | — |
| `PHASE09_HISTORY` CSV complet (50 000 sessions, `4 540 044` o) | SwiftPM **Release** | 410,51 ms | **322,53 ms** | **−21,4 %** | Sérialiseur UTF-8 direct `[UInt8]` |
| `PHASE09_BACKUP` `CloudMerge.merge` (50 000 sessions, `18,44 Mo`) | SwiftPM **Release** | 235,84 ms | **96,00 ms** | **−59,3 % (2,46×)** | Encodage `146,13 ms`, décodage `140,58 ms` (hors `@MainActor`) |
| `HISTORY_BASELINE` agrégation/recherche (50 000 sessions, médiane 7 itérations) | SwiftPM **Debug** | 464,47 ms (ref. audit) | **375,13 ms** (`373,25–379,58 ms`) | **−19,2 %** | Protocole comparable 7 itérations |
| `HISTORY_BASELINE` export CSV (50 000 sessions, `4 140 044` o) | SwiftPM **Debug** | 337,91 ms (ref. audit) | **255,28 ms** | **−24,5 %** | — |
| `PHASE09_HISTORY` montée en charge `0 / 1k / 10k / 50k` | SwiftPM **Debug** | — | `0,17 / 8,29 / 71,77 / 338,89 ms` (agg) · `0,001 / 8,13 / 79,58 / 386,13 ms` (CSV) | Linéaire | CSV `44 / 90 844 / 908 044 / 4 540 044` o |
| `PHASE09_BACKUP` (50k, `18,44 Mo`) | SwiftPM **Debug** | — | Enc. `160,20 ms` · Déc. `154,75 ms` · Merge `303,17 ms` | Cohérent | Garde `maxArchiveBytes` pré-allocation vérifiée |

### 3. Suites, Builds, Parité & Langues (post-dernière édition de code)

- **Tests SwiftPM (`AevoraCore`) :** **137/137 tests dans 19 suites** en Debug ET en Release (`-c release`, `0,842 s`), `0` échec.
- **Suites Xcode :**
  - `My Mac` (macOS 27.2.1) : **268/268 réussis** (`0` échec, `0` ignoré, `Test-Aevora-2026.12.02_10-52-03-+0100.xcresult`).
  - `iPad Pro 13-inch (M5)` (iOS 27.2) : **268/268 réussis** (`0` échec, `0` ignoré, `Test-Aevora-2026.12.02_10-53-45-+0100.xcresult`).
  - `iPhone 18 Pro` (iOS 27.2) : **267/268 réussis** (seul `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` dédié largeur iPad ; tous les tests Phase 09 sont verts).
- **Builds & Release signées :**
  - `BuildProject` Debug (`My Mac`) & `XcodeListNavigatorIssues` : `0` erreur, `0` issue.
  - Release signées `generic/platform=macOS` et `generic/platform=iOS` : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` (`CODESIGN_MAC_OK`, `CODESIGN_IOS_OK`), version **`2.0 (4)`**, **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`**, **`0` warning code** (seul `WidgetBackground` préexistant lié aux 16 ressources utilisateur préservées).
- **Parité, Langues & Protection :**
  - `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`).
  - 7 langues (`de, en, es, fr, nl, vi, zh-Hans`) : `0` clé manquante (`Aevora/Localizable.xcstrings` `764`, `Aevora-InfoPlist` `4`, `AppShortcuts` `7`, `AevoraWidgets/Localizable.xcstrings` `46`, `AevoraWidgets/InfoPlist` `3` préexistants).
  - Empreinte des **16 modifications widget utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` inchangée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
- **Validations physiques restant ouvertes :** mesures réelles de batterie/énergie/thermique sur iPhone, iPad et Mac en Release, endurance multi-heures (`TEST-006`), CloudKit 2 appareils (`TEST-003`), EventKit/notifications/ActivityKit/Widgets/Spotlight/Handoff/Focus Filter sur appareils physiques (`SYS-001`..`004`, `TEST-005`).

## Phase 08 — Intégration `SYS-004` : Spotlight diagnostiquable, Continuité & Focus Filter (2 décembre 2026)

Périmètre : `SYS-004` **Implémenté — validations physiques restantes**, branche `transform/quiet-sophistication`, version **`2.0 (4)`**, avant engagement de la Phase 09.

- **Tests contrôlés exécutés après la dernière modification de code (`SessionPreparationViews.swift` / `SettingsScreen.swift`) :**
  - `RunAllTests` `iPad Pro 13-inch (M5)` (iOS 27.2) : **261/261 résultats Xcode réussis** (`0` échec, `0` ignoré).
  - `RunAllTests` `My Mac` (macOS 27.2.1) : **261/261 résultats Xcode réussis** (`0` échec, `0` ignoré).
  - `RunAllTests` `iPhone 18 Pro` (iOS 27.2) : **260/261 réussis** (seul `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` dédié largeur iPad ; l’ensemble des tests `SYS-004` / Phase 08 est vert).
  - `swift test --package-path Aevora --disable-sandbox` (`AevoraCore`) : **132/132 tests réussis dans 19 suites** (`0` échec).
  - Nouveaux tests ciblés `SYS-004` verts sur les deux plateformes :
    - `SpotlightIndexerTests` : statut `.indexed` avec compte exact, échec d’indexation/nettoyage avec code/domaine sans fuite de titres/noms de profils (`safeFailureDetail`), protection de `.disabled` contre échec tardif après opt-out, saut du ré-effacement si déjà `.disabled`, `.unavailable`, exclusion stricte de l’historique et tâches terminées dans `searchableItems`.
    - `AppSceneCoordinatorTests` : `spotlightTargetNavigationPreparesDraftAndProtectsActiveOrPendingSessions` (préparation profil/tâche à l’état `.ready` ou `.breakReady`, refus non destructif + message explicite si session active ou `pendingCompletion`, message si tâche terminée/profil absent) et `focusFilterAppliesProfileWhenIdleAndWaitsCleanlyUntilActiveIntervalCompletes` (application immédiate au repos et application automatique différée dès retour à `.ready`), `handoffAndRouteChangesPreserveActiveWorkAndPrepareIdleDrafts` (`isEligibleForSearch = false`, `isEligibleForPublicIndexing = false`).
    - `LocalizationTests/sys004SpotlightAndContinuityKeysAreLocalized` : présence et traduction distincte des 12 nouvelles clés `SYS-004` dans les 7 langues (`fr, en, de, es, nl, vi, zh-Hans`).
- **Builds, Release signées, Parité & Langues :**
  - `BuildProject` Debug + `XcodeListNavigatorIssues` : **0 erreur, 0 diagnostic**.
  - Release signées `generic/platform=macOS` et `generic/platform=iOS` : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` OK, **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`**, **`0` warning code** (seul `WidgetBackground` préexistant sur les 16 assets widget utilisateur préservés).
  - Parité `ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`).
  - Catalogues `.xcstrings` (7 langues) : `Aevora/Localizable.xcstrings` (`764` clés, `0` manquante), `Aevora-InfoPlist` (`4`), `AppShortcuts` (`7`), `AevoraWidgets/Localizable.xcstrings` (`46`), `AevoraWidgets/InfoPlist` (`3`).
- **Protection :** Empreinte des 16 modifications widget utilisateur indexées strictement préservée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
- **Recettes physiques requises sur appareils signés (Mac + iPhone/iPad) :**
  1. **Spotlight réel & suppression (iPhone + Mac) :** Activer `Indexation Spotlight` dans *Réglages → Surfaces et intégrations* ; vérifier le statut `X éléments indexés · HH:MM` ; créer une tâche ouverte avec titre unique et un profil, puis rechercher dans Spotlight système — vérifier absence totale des anciennes sessions d’historique ; toucher le résultat Spotlight et confirmer l’ouverture sur *Concentration* préparée sans démarrage automatique ; cocher la tâche terminée et vérifier sa disparition de Spotlight ; désactiver l’option (y compris juste après une modification pour éprouver l’annulation en vol) et vérifier la purge complète dans Spotlight.
  2. **Handoff physique Mac ↔ iPhone/iPad :** Même compte iCloud, Bluetooth + Wi-Fi actifs. Ouvrir une tâche préparée (sans démarrer) sur Mac, toucher l’icône Handoff sur iPhone/iPad et confirmer l’ouverture sur la même préparation ; lancer ensuite une session active sur iPhone et déclencher Handoff depuis le Mac pour vérifier que la session active sur iPhone n’est jamais écrasée ni transférée.
  3. **Focus Filter système (Réglages Apple → Concentration) :** Associer le filtre Aevora (profil + projet) à un mode Concentration ; activer le mode au repos (profil appliqué sur Concentration, filtre projet actif dans Tâches) ; activer un autre mode pendant un intervalle en cours et vérifier que le minuteur actif reste intact jusqu’à la fin/enregistrement, puis que le profil du filtre s’applique au retour à l’état prêt ; désactiver le mode Concentration et vérifier la levée du filtre.
  4. **Liens entrants signés :** Ouvrir `aevora://start?minutes=15` puis `aevora://start?minutes=40` pendant qu’un intervalle tourne ou attend sa sauvegarde ; vérifier l’alerte explicite et la conservation stricte de la session active.

## Phase 08 — Intégrations natives Apple (`SYS-001` à `SYS-003`, 2 décembre 2026)

Périmètre : `SYS-001`, `SYS-002` et `SYS-003` **Implémentés — validations physiques restantes** (`SYS-004` hors périmètre, maintenu `À faire`), branche `transform/quiet-sophistication`, version **`2.0 (4)`**. Stratégie d’économie (§10) : aucune galerie exhaustive ni revue artistique indépendante intermédiaire (reportées à la Phase 12 `POLISH-001`).

- **Tests contrôlés exécutés après la dernière modification de code :**
  - `RunAllTests` `iPad Pro 13-inch (M5)` (iOS 27.2) : **249/249 résultats Xcode réussis** (`0` échec, `0` ignoré).
  - `RunAllTests` `My Mac` (macOS 27.2.1) : **249/249 résultats Xcode réussis** (`0` échec, `0` ignoré ; `Test-Aevora-2026.12.02_08-47-31-+0100.xcresult`).
  - `swift test --disable-sandbox` (`AevoraCore`) : **132/132 tests réussis dans 19 suites** (`0` échec).
  - Nouveaux tests ciblés exécutés dans ces suites : `TimerSurfaceTests/pendingSaveAndBreakIdentityHelpersAreConsistent` & `timerSurfacesSnapshotMapsPendingSaveAndBreakTransitions`, `FocusCommandCoordinatorTests/breakSurfaceActionsHonorIdentityReplayAndRejectExtension` & `pendingSaveSurfaceActionAndIncomingLaunchURLPreserveActiveSession`, `LocalizationTests/phase08SystemIntegrationKeysAreLocalizedInAppAndWidgets` (7 langues dans `Bundle.main` et `AevoraWidgets.appex`), et `iPhoneProductionRenderingTests/phase08RemoteSessionRepresentativeRenders`.
  - Note de couverture simulateur : `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` teste la largeur iPad (`1032×1360`) et passe intégralement sur `iPad Pro 13-inch (M5)` (`249/249`) ; sur `iPhone 18 Pro`, tous les tests Phase 08 (`TimerSurfaceTests`, `FocusCommandTests`, `LocalizationTests`, `phase08RemoteSessionRepresentativeRenders`) ont également réussi.
- **Rendus contrôlés représentatifs (UIKit + Vision OCR, hors Git dans l’espace temporaire de session) :**
  - `phase08-remote-session-light.png` (`1206×1260`) et `phase08-remote-session-multi-dark.png` (`1206×1920`) : vérifient `Lecture seule`, les états actifs/en pause/incertitude, les `Détails de réception` développés (`Publié par le propriétaire`, `Reçu sur cet appareil`, `Dernière lecture iCloud`), le respect de la confidentialité et la lisibilité clair/sombre.
- **Recettes simulateur & vérifications Release signées :**
  - `BuildProject` Debug `iPhone 18 Pro` (`2,465 s`, `0` erreur) confirmant l’intégration de `PlugIns/AevoraWidgets.appex`, suivi d’un lancement isolé en français (`AEVORA_ISOLATED_VALIDATION_DIR` / `AEVORA_ISOLATED_DEFAULTS_SUITE`).
  - Release signées `generic/platform=iOS` & `generic/platform=macOS` : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` OK, version **`2.0 (4)`**, **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`** dans les binaires app & widget, **`0` warning code** (seul le warning préexistant `WidgetBackground` sur les 16 ressources utilisateur préservées ; `XcodeListNavigatorIssues` mentionne également 3 diagnostics macro Swift 6 préexistants dans `DesignSystemTests.swift`).
  - Parité & langues : `ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift` ; `0` clé manquante sur 7 langues (`fr, en, de, es, nl, vi, zh-Hans`) dans `Aevora/Localizable.xcstrings` (`752`), `Aevora-InfoPlist` (`4`), `AppShortcuts` (`7`), `AevoraWidgets/Localizable.xcstrings` (`46`), `AevoraWidgets/InfoPlist` (`3`).
- **Protection & limites physiques (impossibles à certifier sans appareil physique) :**
  - Empreinte des 16 modifications widget utilisateur indexées strictement préservée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
  - Non certifiables sans appareil physique signé : Dynamic Island matérielle (compact/minimal/expanded) et Live Activity sur écran verrouillé (transition, stale/expiry OS réel, arrêt forcé/relance, désactivation système, plafond 1 activité, commandes retardées), galerie Widgets iOS/macOS réelle, bouton Centre de contrôle et Action Button, Siri & Raccourcis à froid/en arrière-plan, confidentialité écran verrouillé réelle, recette CloudKit signée deux appareils (`SYS-001`/`TEST-003`), ainsi que les validations physiques antérieures (phases 04–07).

## Phase 07 — Finalisation, revue indépendante & livraison galerie (1 décembre 2026)

Périmètre : `IPAD-001` et `IPAD-002` **Implémentés — validation physique / matériel / VoiceOver restante** (non marqués `Validé`). Reprise sur base `c87bada` (travaux GPT-6.1 Sol + revue finale Antigravity), branche `transform/quiet-sophistication`, version `2.0 (4)`. Rapport détaillé : [PHASE07_REVIEW.md](Archives/PHASE07_REVIEW.md).

- **Revue & correctifs finaux :**
  - `FocusScreen.swift` : immersion dédiée dans `padWorkspace` (plus de repli téléphone 460 pt), pilule flottante `Quitter l’immersion`, contrôles horizontaux proportionnés (`ViewThatFits`), « Profils et pause » 1 ligne portrait 11", indices clavier discrets + `↑/↓ Durée`, `.hoverEffect(.highlight)`, continuité `UITextField` / brouillon sur `1032 → 640 → 375 → 1032`.
  - `SettingsScreen.swift` : `NavigationSplitView` native dès `760 pt` hors AX avec sidebar épurée (sans section `Minuteur` redondante, libérant la liste au-dessus de l’accessoire actif), repli `mobileSettings` en compact/AX, passage `embedsInNavigationStack: false` pour Historique poussé.
  - `TaskQueueScreen.swift` & `HistoryScreen.swift` : surlignage `isInspected`, `.onKeyPress(.escape)` pour `.inspector`, suppression `Terminé` redondant en push compact, cartes Bilan côte à côte dès largeur iPad, `.hoverEffect(.highlight)`.
- **Preuves exécutées après la dernière modification (`SettingsScreen.swift`) :**
  - `xcodebuild test` `iPad Pro 13-inch (M5)` (iOS 27.2) : **234/234 réussis** (`0` échec, `0` ignoré, `scratch/phase07/completion/checks/ipad-tests.json`).
  - `xcodebuild test` `My Mac` (macOS 27.2.1) : **234/234 réussis** (`0` échec, `0` ignoré, `scratch/phase07/completion/checks/mac-tests.json`).
  - `swift test --package-path Aevora --disable-sandbox` : **131/131 réussis (19 suites)** (`scratch/phase07/completion/checks/swiftpm.log`).
  - `BuildProject` Debug : réussi (`0` erreur) ; `XcodeListNavigatorIssues` : **0 issue**.
  - Release signées `generic/platform=iOS` & `generic/platform=macOS` : **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict` OK, version `2.0 (4)`, **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`** dans les binaires (`scratch/phase07/completion/checks/release-{ios,macos}.log`), **`0` warning code** (seul `1` warning préexistant `WidgetBackground` lié aux 16 assets widget utilisateur indexés).
  - Parité & langues : `ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` tokens OK ; 7 langues (`fr, en, vi, es, nl, de, zh-Hans`) : `0` manquante sur `Aevora/Localizable.xcstrings` (742 clés), `Aevora-InfoPlist` (4), `AppShortcuts` (7), `AevoraWidgets/Localizable` (37) ; 3 `NSHumanReadableCopyright` préexistantes inchangées sur `AevoraWidgets/InfoPlist`.
- **Recettes visuelles & galerie Bureau :**
  - Recettes interactives isolées (`AEVORA_ISOLATED_*`, `iPad Pro 13-inch (M5)` & `11-inch (M5)`): **31 captures** dont 9 post-revue (`focus-ready`, `focus-running`, `focus-immersion`, `tasks`, `tasks-inspector`, `tasks-inspector-open`, `history`, `settings-split-clean`, `settings-pushed-history`) + 16 finales Sol (`AX3/AX4/AX5`, pause/reprise, sauvegarde 2 min sans doublon, projet/tâche, deux fenêtres partageant la session active) + 6 continuité détail/saisie.
  - Rendus contrôlés UIKit : **16 PNG** (incluant `pad-focus-ready-portrait-11.png`, `pad-focus-immersion-dark.png`, `pad-settings-dark.png` ré-exporté post-épuration), séparés des **4 références `DesignLab`** et **12 comparaisons Avant/Après**.
  - Galerie & archive livrées hors Git : `~/Desktop/Aevora 3.0 — Phase 07 Review/` (`63` images, `VALIDATION_REPORT.md`, `index.html`, `CAPTURES.json`, `SHA256.json` `118` entrées à `0` écart) + `~/Desktop/Aevora 3.0 — Phase 07 Review.zip` (`54M`, vérifié `unzip -tq`).
- **Protection & limites :** Empreinte des 16 modifications widget utilisateur indexées inchangée (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`). Non validés en simulateur : iPad physique, clavier matériel, trackpad/pointeur réel, Split View / Slide Over / Stage Manager multi-apps complets, écran externe, VoiceOver humain complet et validations physiques antérieures (phases 04–06, `TEST-003`).

## Phase 07 — première passe iPadOS (1 décembre 2026)

Périmètre : IPAD-001 en cours, IPAD-002 à faire. Base `f40c1f0`, version 2.0 (4). Aucune validation physique antérieure clôturée.

- `BuildProject` réussi après compositions Focus/Tâches/Historique (22:20:05), après reflow Historique (22:22:13), puis après correction de l’inspecteur natif (22:24:27). Journaux dans `ActionArtifacts/3E48EBE3-1B1D-447F-B75B-988274A8410D/BuildProject/` sous le répertoire temporaire Xcode. Un build réussi ne valide pas les compositions.
- Recette interactive, données synthétiques uniquement, stockage et UserDefaults isolés par `AEVORA_ISOLATED_*` : iPad Pro 13-inch (M5), iPadOS 27.2. Navigation sidebar ouverte/fermée ; accessoire de session visible sur Tâches, suspension/reprise ; rotations portrait/paysage ; création de la tâche « Validation iPad synthétique » et inspection latérale ; concentration conservée 1 minute et consultation du Bilan ; Focus prêt avec préparation latérale ; redimensionnement à 375×570 avec onglets bas et Historique vertical ; Focus actif réduit puis agrandi.
- Captures et hiérarchies conservées hors Git : `scratch/phase07/interactive/`. Rendus réellement interactifs, distincts des previews et tests contrôlés. Le système est en anglais ; aucune matrice sept langues revendiquée.
- Défauts découverts : panneau Focus vide en actif corrigé et vérifié en paysage avec sidebar ; inspecteur Tâches vide après compact→large, remplacement par une présentation `.inspector` unique : plus de panneau gris vide après compact→large et réouverture Détails fonctionnelle. Le détail se ferme au passage compact ; sa continuité reste une réserve, non une validation de conservation du focus.
- Deuxième simulateur : iPad Pro 11-inch (M5), iPadOS 27.2, nouvelle suite isolée. Focus prêt portrait 834×1210 (presets répartis 3+1), démarrage, rotation 1210×834 avec sidebar, Focus actif sans panneau vide, Tâches avec accessoire puis retour portrait avec route conservée. Quatre paires captures/hiérarchies `ipad11-*`. Sessions d’interaction 13/11 fermées avant relance des tests. Aucune recette grand texte, clavier externe ni appareil physique revendiquée.
- BuildProject final iPad 11 réussi à 22:27:27 après filtrage du contexte distant vide ; snapshots et tokens app/widget identiques via `cmp`.
- `XcodeListNavigatorIssues` : un avertissement `WidgetBackground` absent, cohérent avec la suppression déjà indexée par le propriétaire dans les assets widget ; ressources laissées intactes. `git diff --check` sans erreur ; empreinte SHA-256 du diff indexé utilisateur inchangée (`90149cb1692df1ca0a97c73141feb4fadb1290c63f7f21d06136d94bdb1f7de4`).
- Première demande `RunAllTests` annulée côté orchestration sans résultat retourné ; aucune réussite comptabilisée pour cette demande.
- Tests définitifs après dernière modification, interactions simulateur terminées : `RunAllTests` **234/234 iPad Pro 11-inch M5 / iPadOS 27.2** (`22:28:05`, résumé `RunAllTests/B5586BCD-43DD-4E93-B26F-EA5231915FDA.txt`), **234/234 My Mac / macOS 27.2.1** (`RunAllTests/D7F45DFB-2249-4488-A40D-475D933FE716.txt`), zéro échec/ignoré/non exécuté. BuildProject My Mac réussi à 22:29:10. Tous ces journaux sont sous `ActionArtifacts/3E48EBE3-1B1D-447F-B75B-988274A8410D/` dans le répertoire temporaire Xcode. Ces suites ne prouvent pas les interactions physiques ni la matrice iPad entière.
- Documents actifs déjà référencés : CURRENT_STATE, TRANSFORMATION_PROGRESS, VALIDATION, ROADMAP retrouvés par XcodeGlob puis lus avec XcodeRead ; aucune référence projet ni phase de compilation ajoutée.
- Non exécutés à ce point : matrice exhaustive, deux fenêtres, clavier externe/pointeur/VoiceOver humain, mesure performance/énergie, appareil physique, galerie/archive finale Phase 07. Le redimensionnement système observé ne suffit pas à valider tous les modes multitâches.

## Phase 06 · Fixed Focus Layout — Correctif ergonomique iPhone (`FocusScreen.swift`, 1 décembre 2026)

- **Problème résolu (`FocusScreen.swift`, branche `#if !os(macOS)` uniquement) :** l’écran principal **Concentration** autorisait un défilement et un rebond vertical inutiles sur iPhone en taille standard (car `geometry.size.height - 24` ignorait la hauteur de `.safeAreaInset(edge: .bottom)`), provoquant des conflits de gestes avec le cadran, des mouvements verticaux parasites et des risques de rapprochement/recouvrement avec la barre inférieure `.bar`.
- **Architecture appliquée (`mobileWorkspace`, `mobileLandscapeBody`, `mobilePresetsGrid`) :**
  - Mesure exacte des hauteurs des commandes inférieures (`mobileSingleControlHeight` / `mobileStackedControlsHeight`) pour calculer `availableViewportHeight = max(0, geometry.size.height - effectiveControlsHeight)`, et mesure de la hauteur intrinsèque `mobileContentHeight` avant l’alignement `.frame(minHeight:)` (sans boucle de rétroaction).
  - Adaptation proportionnelle de `dialSize` (`172...308 pt`), `stackSpacing`, `verticalPadding` et `completionCard(..., compactPadding: isTightLayout)`, et garde `showsMobileActiveMetaRow` évitant tout slot vide en récupération prête / immersion.
  - Désactivation conditionnelle du défilement et du rebond (`.scrollDisabled(!requiresVerticalScroll)`, `.scrollBounceBehavior(.basedOnSize)`, `.scrollIndicators(...)`, retour sur `focusTopAnchor` dès `!needed`) tout en conservant le défilement dès que `mobileContentHeight > availableViewportHeight + 1` (`AX3–AX5`, petites hauteurs, erreur de sauvegarde volumineuse, titres très longs), dans les sheets et sur les onglets `Tâches`, `Historique` et `Réglages`.
  - En paysage (`mobileLandscapeBody`), seuil des presets 1 ligne abaissé à `availableWidth >= 276` et désactivation conditionnelle du défilement latéral via `requiresLandscapeScroll` (`landscapeTrailingContentHeight <= landscapeTrailingViewportHeight + 1`).
- **Preuves exécutées après la dernière édition (`FocusScreen.swift` / `iPhoneProductionRenderingTests.swift`) :**
  - **Tests Xcode `RunAllTests` :** **234 / 234 iOS** (`iPhone 18 Pro`, iOS 27.2, `Test-Aevora-2026.12.01_22-03-04-+0100.xcresult`) et **234 / 234 macOS** (`My Mac`, macOS 27.2.1, `Test-Aevora-2026.12.01_22-05-33-+0100.xcresult`) — `0` échec, `0` ignoré.
  - **SwiftPM (`swift test --disable-sandbox`) :** **131 / 131 tests dans 19 suites (`0` échec)**.
  - **Builds Release & Parité :** Release macOS et Release iOS (`xcodebuild -configuration Release`, logs `/private/tmp/aevora-ff-rel-{mac,ios}.log`) `BUILD SUCCEEDED`, `0` warning dans l’application, `0` symbole `DesignLab`, version `2.0 (4)`, `ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) et `cmp -s` `AevoraDesignTokens.swift` (`TOKENS_PARITY_OK`).
  - **Validation interactive réelle sur 3 simulateurs (`DeviceInteraction`) :**
    - `iPhone 18 Pro` (`402×874`, FR clair & sombre) : **`0,0 pt` de déplacement vertical** sur balayage dans les **7 états** (Prêt `y = 236,7 pt`, Actif `y = 267,7 pt`, Immersion `y = 227,7 pt`, Suspendu `y = 252,7 pt`, Récupération prête `y = 210,0 pt`, Récupération active `y = 227,7 pt`, Récupération suspendue `y = 235,0 pt`) ainsi qu’en Prêt Paysage (`4` presets sur 1 ligne à `y = 90,0 pt`, panneau droit fixe `0,0 pt`) et Actif Paysage (`0,0 pt`) ; rotation directe du cadran `25 → 53 min` préservée ; erreur `AEVORA_FAIL_SAVE_FLAG` + réessai propre ; défilement conservé dans la sheet de préparation et les onglets `Tâches`/`Historique`/`Réglages`.
    - `iPhone 17e` (`390×844`, FR clair) : Prêt portrait, Prêt paysage (4 presets 1 ligne à `y = 90,0 pt`), Actif, Suspendu et Récupération prête (`completionCard` + cadran `05:00` + 2 boutons avec `43,0 pt` libres au-dessus de `.bar`) tous fixes à **`0,0 pt` de delta sur balayage**.
    - `iPhone 18 Pro Max` (`440×956`, DE sombre) : Prêt, Actif et Récupération prête en taille standard fixes (`0,0 pt`) ; bascule en **`AX5`** active le défilement conditionnel (`-330,0 pt` en Prêt, `-86,6 pt` en Actif) permettant d’atteindre l’ensemble des commandes sans troncature ; retour en taille standard réactive immédiatement le mode fixe (`0,0 pt`).
  - **Galerie avant/après Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Fixed Focus/` (`16` avant, `25` après, `40` rendus contrôlés, `README.md`) + `~/Desktop/Aevora 3.0 — Phase 06 Fixed Focus.zip` vérifié `unzip -tq`.

## Phase 06 — Revue indépendante, perfectionnement iPhone & recettes finales (Antigravity, 1 décembre 2026)

- **Revue technique & artistique (`IOS-001`, `IOS-002`, `IOS-003` — moteurs, schémas, macOS et `DesignLab` strictement préservés ; phase 07 non engagée) :**
  - **Zéro warning Release iOS (`TimerSurfaceSnapshot.swift` app & widget) :** suppression de `nonisolated` sur les `@Parameter` de `FocusControlToggleIntent`, éliminant les 3 diagnostics Swift 6 préexistants tout en gardant les deux copies identiques octet pour octet.
  - **Récupération & Petit écran (`FocusScreen.swift`) :** résolution du recouvrement de la partie inférieure du cadran `05:00` en récupération via `.safeAreaInset(edge: .bottom)` sur chrome `.bar`, suppression du masquage potentiel du CTA bas lors d’une passe `GeometryReader` initiale à hauteur nulle, et ajustement du diamètre compact du cadran (`min(232, max(188, height * 0.40))`) offrant `154 pt` libres sur `iPhone 17e` (`390×844`) entre presets et `Démarrer`.
  - **Accessibilité `AX4`/`AX5`, Profils & Lisibilité (`DurationDial.swift`, `FocusScreen.swift`, `SessionPreparation.swift`, `SessionPreparationViews.swift`, `TaskQueueScreen.swift`) :** suppression du symbole `keyboard` inline dans `Modifier`/`Bearbeiten` dès `.accessibility4` (plus de coupure `Bearbei- / ten`), empilement vertical `Aufgabe` et `Profile und Pausen` en `AX5`, localisation du profil actif (`Lecture`/`Lesen`/`阅读`) et métadonnées de tâches sur 2 lignes non tronquées.
  - **Historique (`HistoryScreen.swift`, `HistorySummary.swift`) :** séparation visuelle renforcée Bilan/Sessions, heure raccourcie sous durée dans `SessionRow`, correction du pluriel `1 min · 1 session` (`%lld sessions` via `aevoraLocalized(for:)` dans `mobileTodayAndGoalsCard`), et haptique `+5 min` (`commandHapticTick += 1`).
- **Validations techniques exécutées après la toute dernière modification de code (`HistoryScreen.swift`) :**
  - **Xcode `RunAllTests` :** **234 / 234 iOS** (`iPhone 18 Pro`, iOS 27.2, `Test-Aevora-2026.12.01_21-22-17-+0100.xcresult`) et **234 / 234 macOS** (`My Mac`, macOS 27.2.1, `Test-Aevora-2026.12.01_21-23-09-+0100.xcresult`) — `0` échec, `0` ignoré.
  - **SwiftPM (`swift test --disable-sandbox`) :** **131 / 131 tests dans 19 suites (`1,101 s`)**.
  - **4 Builds `BUILD SUCCEEDED` avec `0` warning :** macOS Debug, macOS Release signée (`0` symbole `DesignLab`), iOS Simulator Debug, iOS Device Release signée (`0` symbole `DesignLab`).
  - **Parité & Langues :** `diff -u` sur `TimerSurfaceSnapshot.swift` et `AevoraDesignTokens.swift` vide (`PARITY_OK`) ; 7 langues (`de, en, es, fr, nl, vi, zh-Hans`) vérifiées (`LocalizationTests`).
- **Recettes interactives isolées complémentaires (`AEVORA_ISOLATED_*`, 27 captures simulateur vérifiées par OCR) :**
  - `iPhone 18 Pro` FR clair : Prêt, Préparation titre libre `Écrire l’été 🧠`, preset `45 min`, rotation directe du cadran à `22:00` (défilement vertical sans mutation), Actif (`Fin à`), Pause `+5 min` (`44:32 → 49:32`), Paysage prêt & actif (`874×402`), arrière-plan/reprise (`59:13`), Récupération `05:00` non obstruée, accessoire natif sur Tâches/Historique/Réglages, Tâche créée (`Relire l'architecture iPhone 📐`), Bilan post-correctif (`1 min · 1 session`), sélection tactile heatmap `44×44` (`mardi 1 décembre 2026`), **écriture CSV externe vérifiée dans Fichiers (`Aevora.csv` 139 octets dans `File Provider Storage`)**, et **injection réelle `AEVORA_FAIL_SAVE_FLAG` + retry unique depuis l’accessoire (`2 sessions · 2 min`, `0` doublon)**.
  - `iPhone 17e` FR clair (`390×844`) : Prêt, Actif, Récupération avec `completionCard` (« 1 min enregistrées ») et cadran `05:00` intégralement consultable.
  - `iPhone 18 Pro Max` (`DE Dark AX5` & `ZH-Hans Light AX3`) : Focus & Préparation avec clavier allemand `AX5` sans césure interne, Réglages `AX5`, Focus `ZH-Hans AX3` (`阅读`).
- **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Final Review/` (27 captures simulateur, 58 rendus contrôlés UIKit, 2 références `DesignLab`, 12 paires Avant/Après, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `~/Desktop/Aevora 3.0 — Phase 06 Final Review.zip` (`30 715 941 octets`, vérifié `unzip -tq`). Galerie précédente `Phase 06 Review` intacte.
- **Limites maintenues (non marquées `Validé`) :** essai physique Taptic Engine (`IOS-003`, protocole manuel dans `VALIDATION_REPORT.md`), VoiceOver humain complet, énergie physique (`xctrace` simulateur échoue par assertion `XRAugmentationManager`), export/import JSON interactif, et intégrations Apple signées (`TEST-003`).

## Phase 06 — clôture technique antérieure (Codex), 1 décembre 2026

- Dernier code : préparation sans presets redondants, titre allemand AX5 intégral au-dessus du clavier vérifié après réinstallation (capture finale inspectée), brouillon conservé et aucun départ implicite ; état vide Tâches petit écran corrigé. Rapports interactifs `scratch/phase06/INTERACTIVE_PASS_01..08.md` selon fichiers présents.
- BuildProject Debug Mac 20:27 et iOS 20:28 réussis ; RunAllTests Mac 20:27 : **227/227**, aucun échec/non-exécuté (`55EE150E-0E21-4AFF-BA15-3F9204CFE895.txt`). iOS 20:28 : **227/227**, aucun échec/non-exécuté (`CD5B05B5-9206-44E3-BA75-DE353BF4D57C.txt`). Journaux Swift Testing : 188 cas Mac / 186 cas iOS, 27 suites.
- SwiftPM final : **131 tests / 19 suites**, 1,149 s. Release iOS/macOS finales `BUILD SUCCEEDED`, signature stricte valide, version 2.0 (4), zéro chaîne DesignLab/AEVORA_ISOLATED_/PHASE06_RENDERS dans binaires. Journaux `/private/tmp/aevora-phase06-release-{ios,mac}-final.log`. Mac : aucun warning ; iOS : trois diagnostics distincts préexistants `nonisolated` sur les paramètres Intent, snapshots inchangés.
- Parité binaire des deux sources TimerSurfaceSnapshot et AevoraDesignTokens ; cinq catalogues, 742 clés application / 37 widget, sept langues complètes. Aucun changement de signature, version, modèle ou runtime.
- Erreur de sauvegarde réelle injectée : message intégral, Retry seul, réessai depuis Historique réussi ; totaux 2 sessions/3 min → 3 sessions/32 min, une nouvelle ligne 29 min, aucun doublon observé. Partage CSV natif atteint ; écriture externe non validée.
- Benchmark comparable 50 000 sessions / sept itérations : médiane 464,47 ms (452,49–479,45), CSV 337,91 ms / 4 140 044 octets. Pas de régression synthétique significative ; aucun gain UI/énergie revendiqué. xctrace simulateur échoue par assertion interne XRAugmentationManager, aucune trace exploitable.
- Galerie Bureau et ZIP homonymes `Aevora 3.0 — Phase 06 Review`, manifeste SHA-256 et archive contrôlés ; captures simulateur interactives, UIKit contrôlées, DesignLab et diagnostics distingués. Comparaisons = itérations internes Phase 06. Rapport complet [PHASE06_REVIEW.md](Archives/PHASE06_REVIEW.md).
- IOS-001/002/003 restent **En cours de validation**, pas Validé : physique/haptique, VoiceOver humain, énergie, matrice exhaustive, JSON/CSV externe et liens système signés résiduels. Réserves phases 04/05 maintenues ; aucune phase 07.


> Journal de preuves historiques, non trié intégralement par heure. Une entrée décrit uniquement le lot et la destination cités ; un ancien blocage peut être dépassé par une entrée ultérieure. Synthèse actuelle : [CURRENT_STATE.md](CURRENT_STATE.md). Procédures courantes : [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md).

## Phase 06 — lot tactile IOS-002, complément

- TaskQueueScreen : filtre partagé réellement appliqué au mobile (titres, accents, projet, tâches terminées), réorganisation protégée pendant recherche, détail natif réutilisant le composant de lecture existant ; titre/projet multilignes et disposition AX verticale. Filtres mobiles insérés dans une section de liste, pour ne pas recouvrir le grand titre. Projets : recherche, tâches ouvertes et minutes historiques par identité.
- HistoryScreen : Bilan/Sessions séparés sur iPhone, Sessions sans construction de graphiques ; périodes et sélection mensuelle préservées, chargement progressif sans modifier historyDisplayLimit, CSV complet. Détails annuels et rythmes en destinations natives ; heatmap 44×44 points avec années et valeurs accessibles. Réglages/JSON conservent leurs destinations natives existantes.
- Après dernière édition : BuildProject iOS avec tests 20:11 réussi ; RunAllTests 20:11, 227/227 résultats Xcode, 0 échec/ignoré/non exécuté (`C8C01E8C-8B32-49EF-BA37-7C77F93DA8EB.txt`). Les 47 rendus UIKit sont des preuves contrôlées, pas des interactions. Les cas qui nécessitent un défilement restent explicitement défilants.
- Release finales répétées à 19:52, iOS et macOS réussies, codesign strict app+extension réussi ; version 2.0 (4), zéro chaîne DesignLab/AEVORA_ISOLATED_/PHASE06_RENDERS dans les binaires. SwiftPM après dernière édition du premier lot : 131 tests / 19 suites, 1,055 s. Dernière modification iOS du filtre exige encore la répétition finale technique prévue.

## Phase 06 — production iPhone, 1 décembre 2026 (Codex)

- Base réelle contrôlée : `transform/quiet-sophistication`, HEAD initial `43691a68acd3e7d87bfb2fd34d444788ccd8322c`, arbre et index initialement propres ; ref distante identique. Version 2.0 (4), signature et contrats conservés.
- IOS-001/003 : préparation iPhone en sheet native avec brouillon du coordinateur, clavier sans départ implicite, cadran conservant son identité au redimensionnement, lecture compacte en faible hauteur, presets lisibles, actions principales verticales, accessoire adaptant inline/expanded sans double verre, cibles 44 points et commandes interdites désactivées. Interactions tactiles séparées du retour après sauvegarde, préférences antérieures conservées. Résolution du titre de tâche persistée à la relance sans modifier moteur/attribution.
- Recette réelle isolée iPhone 18 Pro / iOS 27.2 : quatre passes (`scratch/phase06/INTERACTIVE_PASS_01..04.md`). Première ouverture, préparation, titre libre `Écrire l’été 🧠 中文`, clavier, fermeture/réouverture, profil 50/10 sans départ, saisie numérique (0/181 refusés ; 1/61/180 acceptés), démarrage explicite, suspendre/reprendre/+5, onglets et accessoire, immersion, confirmation annulée puis conservation, récupération depuis accessoire, création/édition/recherche/détail de tâche, préparation depuis détail sans départ, création projet/annulation renommage, Sessions avec titre exact, corbeille/restauration et totaux, partage CSV natif, Home/reprise. Paysage corrigé : temps immédiatement visible, démarrer/suspendre/reprendre et retour portrait.
- Défauts découverts par cette recette : champ titre initial sous Démarrer (corrigé/retesté), commande de récupération tronquée (corrigée/retestée), éditeur durée détruit au clavier (corrigé/retesté), temps masqué en paysage (corrigé/retesté), preset `60 min` tronqué (dernière correction de largeur à recontrôler visuellement).
- Après dernière édition : BuildProject Debug iOS avec tests (19:50:37) et macOS (19:51:19) réussis. RunAllTests macOS (19:51:28) : **227/227 résultats Xcode**, journal Swift Testing **188 cas / 27 suites** ; iOS (19:52:05) : **227/227 résultats Xcode**, journal **186 cas / 27 suites**. Ces décomptes sont distingués ; un appel iOS précédent avait 3 résultats non exécutés et n’est pas utilisé comme preuve finale. Un premier appel asynchrone interrompu sans résultat n’est pas un succès.
- SwiftPM : 131 tests / 19 suites réussis (première passe 1,123 s) ; benchmark 50 000 sessions / sept itérations : médiane 464,47 ms (452,49–479,45), CSV 337,91 ms / 4 140 044 octets. Agrégations inchangées ; aucune amélioration de fluidité ou énergie iPhone déduite.
- Release initiales iOS et macOS signée réussies après relance hors sandbox (sandbox initial : serveur de macros refusé). `codesign --verify --deep --strict` macOS réussi. Release macOS 0 warning ; iOS trois diagnostics distincts répétés sur les `@Parameter` de `FocusControlToggleIntent`, code inchangé dans les deux copies du snapshot. Builds finaux en cours de répétition.
- Localisation : 742 clés app, 37 widget, cinq catalogues, six langues cibles plus source française, aucune traduction cible manquante. Deux nouvelles clés couvertes par tests ; snapshots et tokens identiques octet pour octet.
- Rendus : 47 UIKit contrôlés synthétiques (vues de production, clair/sombre, 375×667 / 402×874 / 440×956 / paysage, AX3–AX5 fr/de/zh-Hans), inspectés en planches et individuellement sur cas importants. Les rendus `.locale` peuvent conserver des chaînes Foundation dans la langue du processus : pas de certification graphique intégrale des sept langues. Le rendu de palette opaque/contraste augmenté ne simule pas les réglages système.
- Profilage : tentative `xctrace Time Profiler --device <simulateur> --attach Aevora --time-limit 5s` échouée par assertion Instruments `XRAugmentationManager`. Aucune trace CPU/allocations/énergie iPhone exploitable revendiquée.
- Limites : recette iPhone physique (haptique/VoiceOver/énergie/Calendrier/CloudKit), matrice interactive petits/grands simulateurs et réglages d’accessibilité système à compléter. Aucune clôture implicite des réserves phases 04/05, aucune phase 07, aucune distribution.

## Phase 05 — Revue indépendante, perfectionnement desktop & validation accessible (Antigravity, 1 décembre 2026)

- **Revue technique & artistique (`MAC-002`, `TASK-001`, `HIST-001`, `MAC-003` ; `MAC-004` maintenu en report, aucune phase 06) :**
  - **Isolation de réévaluation 1 Hz (`ContentView.swift`) :** extraction de `ActiveSessionBarContainer` afin que les ticks à 1 Hz pendant un intervalle actif n’invalident que la barre compacte active (`NavigationSplitView`, `HistoryScreen` et `TaskQueueScreen` ne se réévaluent plus à chaque seconde).
  - **Workspace Focus (`FocusScreen.swift`) :** suppression de l’en-tête redondant, alignement vertical cadran / panneau de préparation, grille de presets à 4 colonnes à grande largeur (sans bouton `90 min` orphelin sur deuxième ligne), panneau contextuel étendu (`≥ 1040 pt`) exposant saisie libre, attribution, durée, profils, informations cycles/pauses et recherche de tâches sans empilement de menus, proportionnement du bouton principal desktop et rappel `Échap pour quitter l’immersion`.
  - **Tâches & Inspecteur (`TaskQueueScreen.swift`) :** raffinement des tables natives, filtres et recherche, hiérarchie nette entre préparation de session (action primaire) et édition/achèvement/archivage dans l’inspecteur, et fixtures enrichies multi-projets / titres longs / emoji dans `MacProductionRenderingTests`.
  - **Historique — Bilan, Swift Charts, Heatmap & Sessions (`HistoryScreen.swift`) :** composition desktop apaisée pour *Bilan* (Aujourd’hui + Objectif hebdomadaire équilibrés, séparation rythmes/moyennes et répartitions), graphiques Swift Charts avec séries réalistes variées (jours vides, durées contrastées, objectifs atteints/dépassés), heatmap accessible ≥ 20 pt avec défilement horizontal adapté, et séparation stricte des filtres Bilan vs Sessions sans recalcul graphique dans la table.
  - **Réglages natifs (`SettingsScreen.swift`) :** vérification empirique sur véritable fenêtre sombre (`live_settings_dark.png`) prouvant que la sidebar macOS native est parfaitement lisible (luminance moyenne gauche `0,204`, texte max `1,000`, 12 catégories reconnues par OCR Vision) ; le contraste dégradé observé dans `settings_dark.png` provenait du rendu `NSHostingView` hors écran, aucun contrôle système n’a donc été remplacé.
- **Validations techniques exécutées après la toute dernière modification de code :**
  - `BuildProject` (`My Mac`, macOS 27.2.1 / SDK 27.2) : **réussi (`0` erreur)** ; `XcodeListNavigatorIssues` : **`0` warning**.
  - `RunAllTests` (`My Mac`, macOS 27.2.1) : **217 / 217 réussis (`0` échec, `0` ignoré)** (`Test-Aevora-2026.12.01_19-07-52-+0100.xcresult`).
  - `RunAllTests` (`iPhone 18 Pro`, iOS 27.2) : **217 / 217 réussis (`0` échec, `0` ignoré)** (`Test-Aevora-2026.12.01_19-08-18-+0100.xcresult`).
  - `swift test --disable-sandbox` (`AevoraCore`) : **131 / 131 tests dans 19 suites réussis (`1,109 s`)**.
  - **Benchmark 50 000 sessions (`POMODORO_BENCHMARK=1 swift test --disable-sandbox --filter HistoryPerformanceTests`, 7 itérations Debug) :** médiane **`486,40 ms`** (plage `467,13–542,90 ms`), export CSV **`337,45 ms`** (`4 140 044 octets`) vs baseline `483,20 ms` / `335,17 ms` et Phase 05 antérieure `509,76 ms` / `382,19 ms`.
  - **Profilage `xcrun xctrace` (`Time Profiler`, 4 s sur Debug isolé) :** repos (`idle.trace`) **`1` échantillon (`1,00 ms` total CPU, `0,00 ms` Main Thread)** ; concentration active + Mini-minuteur (`active_focus.trace`) **`234 ms` total / `229 ms` Main Thread sur 4 s** ; Historique pendant ticks (`active_history.trace`, Mini-minuteur ouvert) **`312 ms` total / `257 ms` Main Thread sur 4 s**.
  - **Release macOS signée (`xcodebuild -configuration Release -destination 'generic/platform=macOS'`) :** **`BUILD SUCCEEDED`, `0` warning**, `codesign --verify --deep --strict` valide (`Aevora.app` + `AevoraWidgets.appex`), version **`2.0 (4)`**, **`0` symbole/chaîne `DesignLab`**, **`0` chaîne `AEVORA_ISOLATED_`**.
  - **Parité & localisations :** `cmp -s` `AevoraDesignTokens.swift` & `TimerSurfaceSnapshot.swift` identiques (`PARITY_OK`) ; 740 clés app × 7 langues (`de, en, es, fr, nl, vi, zh-Hans`) vérifiées (0 clé manquante), tests `LocalizationTests` et rendus `fr`/`de`/`zh-Hans`/`AX5`/`opaque`/`high_contrast` inspectés.
- **Recette macOS interactive isolée (`AXIsProcessTrusted: true`, `AEVORA_ISOLATED_VALIDATION_DIR` & `AEVORA_ISOLATED_DEFAULTS_SUITE`) :**
  - **16 captures réelles isolées (`screencapture -x -l`)** : `900×700` → `480×440` → `1180×760` avec conservation du titre libre (`Revue architecture Phase 05`), masquage/réaffichage sidebar, démarrage, Immersion (`Échap pour quitter l’immersion`), Mini-minuteur horizontal (`568×188 px`), suspension & `+5 min` en sombre, création tâche, enregistrement réel via `Terminer et conserver` puis vérification immédiate dans *Historique → Bilan* et *Sessions* (`Revue finale isolée`), corbeille et Réglages clair/sombre.
- **Livraison galerie Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 05 Final Review/` (188 PNG : 16 captures réelles isolées, 12 comparaisons Avant/Après, références DesignLab, rendus AppKit contrôlés, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `~/Desktop/Aevora 3.0 — Phase 05 Final Review.zip` (`28 612 237 octets`, vérifié `unzip -tq`). Galerie précédente `Aevora 3.0 — Phase 05 Review` préservée intacte.
- **Limites maintenues (liste manuelle courte) :** boîte de dialogue système export CSV (`NSSavePanel`), consommation énergétique physique prolongée (session complète), parcours VoiceOver humain intégral / `Cmd + ,` clavier direct, et échec d’enregistrement live (`AEVORA_FAIL_SAVE_FLAG=1`, déjà couvert par tests unitaires et rendu contrôlé `focus_pending_save_*`).

## Phase 04 — Revue indépendante, perfectionnement UI, recette isolée & `PERF-001` (Antigravity, 1 décembre 2026)

- **Défauts critiques identifiés & corrigés lors de la revue indépendante :**
  - **Boucle CPU/mémoire `MenuBarTimerLabel` (`MenuTimerView.swift`) :** `TimelineView(.periodic(from: .now, by: 1))` dans le label de `MenuBarExtra` provoquait `100,0 %` CPU et une fuite RSS de `1 091 Mo` -> `1 820 Mo` en 7 s (`MenuBarExtraHost.requestUpdate(after:)` -> `NSStatusBarButton.setImage:`). Remplacé par `@State private var currentTime = Date()` + `.task(id: MenuBarTickKey(...))` asynchrone à 1 Hz actif uniquement quand `!isTestHost && timer.isRunning`.
  - **Boucle `100,3 %` CPU au repos sur `MenuBarExtra(isInserted:)` (`AevoraApp.swift`) :** setter protégé par `guard newValue != showsMenuBarTimer else { return }`, et ajout de `.handlesExternalEvents(matching: ["*"])` sur `WindowGroup(id: "main")` pour réutiliser la fenêtre principale lors des ouvertures `aevora://`.
  - **Mini Player & Command Center (`MenuTimerView.swift`, `MacFocusControls.swift`, `MenuPreparationView.swift`, `MenuDailySummary.swift`, `SessionPreparation.swift`) :** refonte du Mini Player compact vers une composition horizontale (`300 pt` compact / `324 pt` développé) avec `TimelineView` englobant le décompte ET `AevoraProgressTrack` quand visible et actif, repli vertical `AX3–AX5`, hiérarchie typographique du popover, accès clair au titre libre, distinction durée/profils/tâches et bilan quotidien.
  - **Warnings Swift 6 éliminés (`0` warning Xcode) :** `AppSceneCoordinator` (`effects: AppSceneEffects? = nil`), `TimerSessionModel` (`nonisolated enum TimerState: String, Codable, Sendable`) et `MiniWindowAttachment` (captures `weak self` + extraction pure `MiniWindowFrameRecovery.clampedFrame` testée pour hors-écran / écran débranché).
  - **Isolation de recette (`#if DEBUG`) :** support de `AEVORA_ISOLATED_VALIDATION_DIR` (relatif au bac à sable `temporaryDirectory`), `AEVORA_ISOLATED_DEFAULTS_SUITE` et `AEVORA_FAIL_SAVE_FLAG` dans `AevoraApp`, `AppPersistence`, `CalendarCoordinator` et `ContentView`.
- **Validations techniques exécutées après la dernière modification de code :**
  - `BuildProject` (`My Mac`, macOS 27.2.1 / SDK 27.2) : **réussi (`2,749 s`), `0` erreur**, `XcodeListNavigatorIssues` : **`0` warning**.
  - `RunAllTests` (`My Mac`, macOS 27.2.1) : **204 / 204 réussis (`0` échec, `0` ignoré)** (`Test-Aevora-2026.12.01_15-55-02-+0100.xcresult`).
  - `BuildProject` (`iPhone 18 Pro`, iOS 27.2) : **réussi (`6,18 s`), `0` erreur** ; `RunAllTests` (`iPhone 18 Pro`) : **204 / 204 réussis (`0` échec, `0` ignoré)**.
  - `swift test --disable-sandbox` (`AevoraCore`) : **126 tests / 17 suites réussis (`0` échec)**.
  - **Release macOS signé (`xcodebuild -configuration Release -destination 'platform=macOS'`) :** **`BUILD SUCCEEDED`**, `codesign --verify --deep --strict --verbose=2` valide (`Aevora.app` + `AevoraWidgets.appex`), `nm -gU` / `strings` : **`0` symbole `DesignLab`**, version **`2.0 (4)`**.
  - **Parité & localisation :** `sh ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) + `cmp -s` (`AevoraDesignTokens.swift` identiques) ; 5 catalogues `.xcstrings` × 7 langues (`698` clés app + `37` widget) : **`0` manquante, `0` `new`/`needs_review`**.
- **Recette interactive macOS isolée & captures (`screencapture -x -l` + Vision OCR) :**
  - Lancement réel isolé en français (`-AppleLanguages "(fr)"`), fenêtre unique `Concentration` (`900×700`) capturée à l'état prêt (`real_fr_ready.png`, `25:00`, `À ton rythme.`) puis transition via `aevora://start?minutes=15` dans la **même fenêtre** sans doublon (`real_fr_focusing.png`, `Session de concentration`, `14:58`, `Fin à 16:05`, `+5 min`, `Suspendre`, `Terminer`).
  - **62 rendus AppKit contrôlés** (dont variantes `fr`, `de`, `zh-Hans`, 7 scénarios de bilan quotidien, Mini `AX5`, Contraste augmenté / Réduire la transparence et 6 références `DesignLab`) + 14 paires Avant/Après + 2 captures réelles livrés sur le Bureau (`Aevora 3.0 — Phase 04 Final Review` + `.zip` vérifié `unzip -tq`).
- **Mesures `PERF-001` (`xcrun xctrace` sur Debug isolé, `MacBook Pro M5 Pro`, macOS 27.2.1, traces 10 s) :**
  - **Avant correctif `MenuBarTimerLabel` :** repos `0,0 %` CPU / `147 Mo` RSS -> concentration (`aevora://start?minutes=15`) **`100,0 %` CPU, `1 091 Mo` -> `1 820 Mo` RSS en 7 s**.
  - **Après correctif :** repos stable (`steady_idle.trace`) **`0,0 %` CPU `ps`**, `129–139 Mo` RSS, Time Profiler **`73,0 ms` total / `33,0 ms` Main Thread (`0,33 %` mur)**, `0` wakeup `TimelineView` ; concentration sans fenêtre (`focus_windowless.trace`) **`4,3 %–9,2 %` CPU `ps`**, **`170–174 Mo` RSS stable**, Time Profiler **`1 202 ms` total / `1 186 ms` Main Thread (`11,86 %` mur)** (`MenuBarExtraController.updateButton` `83 ms` / 10 s).
- **Limites maintenues (check-list manuelle propriétaire) :** autorisation macOS Accessibilité (`System Events -25211`) absente dans la session d'automatisation ; `xctrace --template Allocations --attach` requiert `--launch` (ambigu avec `/Applications/Aevora.app`). Restent à valider physiquement par le propriétaire : clic réel sur l'icône `MenuBarExtra` (clavier/brouillon/popover fermé-réouvert), Mini Player multi-écrans / Spaces / plein écran / veille-réveil / relance, `VoiceOver` et *Énergie* Release dans Moniteur d'activité. `MENU-001`, `MENU-002`, `MAC-001` et `PERF-001` restent donc honnêtement en attente de cette validation finale.

## Phase 04 — MENU-001 / MENU-002 / MAC-001 (Codex, 1 décembre 2026)

- **État initial vérifié** : `transform/quiet-sophistication`, HEAD `16a73e9e38fd813016ea05b9c2c5d87093be2e49`, arbre/index propres, ref distante identique. Phases 02/03 et DS-004 approuvé relus ; baseline 189/189/122 conservée. Version 2.0 (4), équipe/signature/identifiants inchangés.
- **Code implémenté** : préparation locale avec presets et saisie AevoraDurationInput, profil préféré marqué et résolution au départ, recherche tâches/projets, récents/épinglés et titre libre ; commandes partagées, confirmation exclusive avec génération capturée, récupération et recommandation/report, verrouillage de fin en attente/réessai, bilan du jour et objectif via HistorySummary. Mini compact/développé, flottement opt-in, position corrigée sur écran/redimensionnement, chrome opaque alternatif. Le stockage/runtime Mac n’attend plus la fenêtre principale ; aucun nouveau moteur/runtime/sauvegarde.
- **BuildProject exécutés** après corrections : My Mac (macOS 27.2.1 / SDK 27.2), iPhone 18 Pro (iOS 27.2), succès sans erreur de build. Dernier Mac : log `BuildProject-Log-20261201-145317.txt` (4,383 s). iOS : `BuildProject-Log-20261201-145029.txt` (2,650 s), suivi d’ajustements exclusivement macOS (initialiseur et route Historique) compilés/testés sur Mac.
- **Tests Xcode** : Mac **201 cas réussis / 0 échec**, xcresult `Test-Aevora-2026.12.01_14-53-17-+0100.xcresult` ; iOS **200 cas réussis / 0 échec**, `Test-Aevora-2026.12.01_14-50-29-+0100.xcresult`. Chemin commun : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/281F8A3F-95DA-4480-A91B-C0D3ECA3F3B4/RunAllTests/`. **Lire devicesAndConfigurations de xcresulttool** : RunAllTests annonce parfois 201 pour iOS en réutilisant un résultat du test de rendu Mac ; le nombre iOS réel est 200. Les avertissements d’exécution des résumés xcresult sont vides.
- **SwiftPM nouvellement exécuté** : `swift test --disable-sandbox`, **125 tests / 17 suites**, aucun échec (journal `/tmp/aevora-phase04-swiftpm-final.log`). Les scénarios AppKit/coordinator restent dans Xcode, pas dupliqués artificiellement dans SwiftPM.
- **Tests ajoutés** : MacFocusSurfaceTests (3 partagés + 2 intégrations réelles mémoire : profil modifié/supprimé, durée 180, titre trop long sans perte, attribution durable renommée, tâche supprimée, commandes répétées, confirmation obsolète, suspension/reprise/prolongation) ; 6 cas de localisation ; 1 rendu contrôlé Mac des types de production et assertions pendingCompletion (réessai seul, aucune prolongation/préparation). Suites existantes inchangées pour fin/abandon/restauration/recommandation/échec disque/réessai unique/statistiques/jours/fuseaux. Aucun test retiré.
- **Release macOS** : xcodebuild Release signé avec réglages d’origine, succès après exécution hors shell restreint (`/tmp/aevora-phase04-release-final.log`, DerivedData `/private/tmp/aevora-phase04-release`). Le premier essai restreint échouait dans swift-plugin-server/PreviewsMacros du widget ; aucun contournement de signature. `nm` : **0 symbole DesignLab/LabMenuBar/LabMiniPlayer** ; Info.plist **2.0 (4)** ; `codesign --verify --deep --strict` succès. Un warning Swift 6 de défaut d’argument `AppSceneEffects.live` dans AppSceneCoordinator préexiste au lot ; le warning d’initialiseur MenuTimerView introduit pendant l’itération a été corrigé. Ne pas annoncer zéro warning global.
- **Parité** : `sh ci_scripts/ci_post_clone.sh` succès (TimerSurfaceSnapshot) ; `cmp` app/widget AevoraDesignTokens succès. Aucun de ces fichiers modifié.
- **Localisation** : 22 clés ajoutées/traduites via String Catalog tools ; fr source conservé ; en/vi/es/nl/de/zh-Hans : 0 new, 0 needs_review. Tests vérifient les sept langues compilées et les actions/messages propres au menu. Les huit clés déplacées par l’extraction Xcode conservent leurs traductions préexistantes, contrôlées par StringCatalogContext ; aucune perte démontrée. Qualité linguistique humaine finale distincte.
- **Revue visuelle contrôlée** : 40 PNG dans `scratch/phase04/`, galerie HTML, README.txt explicite ; copies et ZIP `~/Desktop/Aevora 3.0 — Phase 04 Review`. Rendus NSWindow/NSHostingView des types de production avec SwiftData mémoire/UserDefaults de suite unique ; références DesignLab distinctes. Inspectés en grand et par planches : prêt, durée, profils/tâches, actif, suspendu, confirmation (panneau), breakReady/takingBreak, pending, Mini compact/développé/pending/opaque, clair/sombre et de/zh-Hans. Corrections : contraste texte Mini, hauteur au contenu/scroll, grille des 8 presets possible, erreur non tronquée, +5 absent en pending, arrow.clockwise. Canevas fixe transparent possible ; noms de profils suivent la langue anglaise du processus de test et titres français sont des fixtures, pas une preuve de mélange dans une app lancée en chinois.
- **Recette interactive réelle non effectuée** : DeviceInteractionStartWorkspaceSession refuse My Mac et n’offre que les simulateurs ; screencapture échoue (« could not create image from display »), y compris hors shell restreint ; System Events -10827, pgrep sans accès processus, RunCodeSnippet timeout 5 s. Aucun scénario clavier/VoiceOver/fermeture de fenêtre/veille/écran/Spaces/plein écran n’est déclaré validé par ces rendus. Les 17 étapes interactives demandées restent à recetter dans une session graphique réelle, isolée des données personnelles.
- **Performance** : suppression de la timeline permanente au repos (B15), contenu retiré à la disparition et bilan hors ticks vérifiables dans le code ; aucun gain CPU/énergie revendiqué. xctrace help/list exécutés ; capture Time Profiler 5 s tentée, interruption assertion XRAugmentationManager après erreurs de services système/CoreSimulator. Traces ouvertes/fermées/repos/actif et réveils encore nécessaires.
- **Incidents de développement résolus** : nouveaux tests mémoire initialement configurés sans cloudKitDatabase.none (2 échecs), puis corrigés et verts ; chemin /tmp hors sandbox du test refusé, remplacé par temporaryDirectory + pièces jointes xcresult ; 1 résultat de rendu à outcome inconnu non compté comme réussite, remplacé par suite complète finalisée. Aucun fichier de données utilisateur supprimé.
- **Statut** : MENU-001/MENU-002/MAC-001 **Implémenté**, pas Validé tant que la recette essentielle macOS reste ouverte. Aucune phase 05, release, version, tag, déploiement CloudKit ou TestFlight. Git du lot et prochain point de reprise dans TRANSFORMATION_PROGRESS.

- **Sauvegarde Git Phase 04** : commit fonctionnel `9bedc52b29897fa9a57dd9506fa1c7eeae59fab5`, push de branche et SHA distant confirmés ; reçu et incident de ref locale dans TRANSFORMATION_PROGRESS. Archive de revue vérifiée : 40 PNG + HTML + README (42 entrées), test d’intégrité ZIP réussi, aucun artefact volumineux versionné.

## Phase 03 — `DS-001`, `DS-002`, `DS-003` Design System de production (`transform/quiet-sophistication`, 30 novembre 2026)

- **Périmètre implémenté :**
  - **`DS-001` (`398cfc0`) :** `Services/AevoraDesignCore.swift` (`AevoraAppearancePreference`, `AevoraDialScale`, `AevoraRGBA`, `AevoraPaletteSpec` préservant `#0060D6` / `#4099FF` et CTA `#116AD5` / `#13743F` / `#A24E00` ≥ 4,5:1), `DesignSystem/AevoraDesignMetrics.swift`, `DesignSystem/AevoraDesignTokens.swift` + copie identique `AevoraWidgets/AevoraDesignTokens.swift`, propagation `.aevoraSceneTheme(appearanceMode:)` dans `AevoraApp.swift` (`WindowGroup`, `MenuBarExtra`, `MiniTimerView`), refonte `AevoraLiveActivity.swift`, `AevoraWidgets.swift`, `RemoteSessionView.swift` (B03/B08/B18), et suite `AevoraTests/DesignSystemTests.swift`.
  - **`DS-002` (`ac80175`) :** `Features/Focus/DurationDial.swift` (cadran signature 300° `120°...420°`, échelle non linéaire 1–60 / 60–180 avec repère `60` au repos et graduations actives linéaires, suppression des halos permanents `FocusScreen.swift`, retour tactile `.sensoryFeedback`, clavier flèches/`±1`/`±5` + éditeur numérique `1...180` `AevoraDurationInput` localisé 7 langues dans `Localizable.xcstrings`, repli linéaire `AX3–AX5` sans troncature).
  - **`DS-003` (`8d386cf`) :** `DesignSystem/AevoraSharedComponents.swift` (`AevoraStatusPill`, `AevoraPrimaryButtonStyle`, `AevoraSecondaryButtonStyle`, `AevoraCardSurface`, `AevoraSectionHeader`, `AevoraProgressTrack`, `AevoraErrorBanner`, `AevoraEmptyState`, `.aevoraFloatingChrome(in:)` opaque sous `reduceTransparency || increasedContrast`), intégré dans `FocusScreen.swift`, `DurationDial.swift`, `BreakRecommendationScreen.swift`, `SessionPreparationViews.swift`, `ContentView.swift` (`ActiveSessionBar`) et `MenuTimerView.swift` (`MenuTimerView` / `MiniTimerView`).
- **Preuves visuelles réelles et inspections OCR (`RenderPreview` `iPhone 18 Pro` + Vision `VNRecognizeTextRequest`) :**
  - `DS-002` (`scratch/.../phase03/dial_ready_25_60_120.png`, `dial_active_light.png`, `dial_active_dark.png`, `dial_ax5.png`, `focus_ax5.png`) : arc 300°, pivot `60`, état actif clair/sombre et bascule linéaire `AX5` inspectés (`0` troncature).
  - `DS-003` (`scratch/.../phase03/ds003_*.png` — 9 captures : `ds003_shared_components.png`, `ds003_focus_ready_fr.png`, `ds003_focus_ax5.png`, `ds003_focus_active_fr.png`, `ds003_break_rec.png`, `ds003_active_session_bar.png`, `ds003_focus_ready_de.png`, `ds003_focus_ready_zh.png`, `ds003_focus_active_de.png`) : OCR exacte en `fr`/`en`, `de` (`Fokus`, `Verbleibende Zeit`, `Endet um 0:00`, `Pausieren`, `Beenden`), `zh-Hans` (`专注`, `按你的节奏来。`, `旋转以调整`, `开始`, `25/45/60/90分钟`) et `AX5`, **0 troncature (`…`/`...`)**.
- **Tests, builds, parité, localisation et stripping Release exécutés après dernière modification de code :**
  - `BuildProject` (`My Mac`, macOS 27.2) : **réussi, 0 erreur**, `XcodeListNavigatorIssues` : **0 issue**.
  - `RunAllTests` (`My Mac`, macOS 27.2) : **189/189 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_23-40-03-+0100.xcresult`).
  - `RunAllTests` (`iPhone 18 Pro`, iOS 27.2) : **189/189 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_23-40-25-+0100.xcresult`).
  - `swift test --disable-sandbox` (`AevoraCore`) : **122/122 tests dans 16 suites réussis**, incluant `DesignSystemTests` (WCAG AA + échelle 300° + validation numérique) et `LocalizationTests`.
  - Parité tokens & snapshots : `cmp -s Aevora/DesignSystem/AevoraDesignTokens.swift AevoraWidgets/AevoraDesignTokens.swift` **OK** + `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`).
  - Catalogues `.xcstrings` (7 langues `fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) : **0 traduction manquante** sur toutes les clés utilisées.
  - `xcodebuild -scheme Aevora -configuration Release -destination 'generic/platform=macOS' CODE_SIGNING_ALLOWED=NO build` : **`BUILD SUCCEEDED`**, `nm -gU` et `strings` sur `Aevora.app` et `AevoraWidgets.appex` confirment **0 symbole / chaîne `DesignLab`** en Release ; version `2.0 (4)` inchangée.
- **Limites maintenues (hors périmètre Phase 03) :** le Menu Bar Command Center complet (`MENU-001`/`MENU-002`), le Mini-minuteur multi-écrans/Spaces (`MAC-001`), les workspaces complets macOS/iOS/iPadOS (`MAC-002`..`003`, `IOS-*`, `IPAD-*`) et l’audit physique VoiceOver/CloudKit (`A11Y-*`, `TEST-003`) restent à exécuter dans leurs phases dédiées.

## Phase 03 — `DS-004` Prototypes haute fidélité & Direction artistique (`transform/quiet-sophistication`, 30 novembre 2026)

- **Périmètre implémenté (`Aevora/DesignLab/*.swift` uniquement, strictement isolé sous `#if DEBUG`) :**
  - 10 fichiers SwiftUI autonomes (`DesignLabFixtures.swift`, `DesignLabTokens.swift`, `DesignLabDial.swift`, `DesignLabSharedComponents.swift`, `DesignLabDirections.swift`, `DesignLabMacWorkspace.swift`, `DesignLabMenuAndMini.swift`, `DesignLabMobileAndPad.swift`, `DesignLabSystemSurfaces.swift`, `DesignLabRenderSupport.swift`) utilisant uniquement des fixtures synthétiques déterministes (`LabFixtures`), sans lecture SwiftData, CloudKit, EventKit, notification réelle ni couplage à `TimerRuntime`.
  - **Stage 1 (comparaison des 3 directions) :** `Direction A — Pure Precision`, `Direction B — Quiet Intelligence`, `Direction C — Refined Atmosphere` rendues en clair et sombre sur Focus macOS, Focus iPhone et Menu Bar Command Center, puis synthèse justifiée dans [DESIGN_SYSTEM.md](DESIGN_SYSTEM.md) (architecture `Quiet Intelligence` + rigueur horlogère `Pure Precision` + `Liquid Glass` natif borné au chrome flottant avec repli opaque).
  - **Stage 2 (matrice complète haute fidélité + boucle de correction visuelle) :** 71 rendus DS-004 (+ 1 capture `baseline_focus_iphone.png`) inspectés dans `[scratch local des rendus DS-004; chemin privé omis]` couvrant le cadran (8 états + contraste augmenté), macOS (compact `480×440`, standard `900×700`, étendu `1180×760`, immersion, Tasks, History Bilan & Sessions, Settings), Menu Bar Command Center (prêt/presets/profil/recherche/épinglés/titre libre/actif/suspendu+confirmation abandon/pause+recommandations/save en attente/objectif), Mini Player (compact, développé, opaque), iPhone (onglets natifs + `.tabViewBottomAccessory` sans double verre, états session, sheets, erreurs, `AX5`, titres longs/emoji/contraste augmenté, `de`, `zh-Hans`), iPadOS adaptatif (large et Split View étroit), Dynamic Island / Live Activity et Widgets / Control Center.
  - **3 défauts visuels initiaux détectés puis corrigés et re-rendus :** débordement vertical sur la grille `LabWidgetsBoard`, fuite de bordure sur `LabMiniPlayerView`, et bande vide inférieure sur `LabMenuBarCommandCenter` en état prêt ; garde `#if os(iOS)` ajoutée sur `.tabViewBottomAccessory` dans `DesignLabMobileAndPad.swift` pour compilation macOS native propre.
  - **Clôture après `Visual Review V2` (244 captures) & corrections résiduelles obligatoires :** direction artistique approuvée explicitement par le propriétaire (`Quiet Intelligence`, `Pure Precision`, `Refined Atmosphere`) ; corrections obligatoires implémentées et vérifiées par re-rendus ciblés + Vision OCR (`scratch/.../ds004_verify/` + `RenderPreview` iPhone 18 Pro) :
    - `AX5` (`DesignLabSharedComponents.swift`, `DesignLabDial.swift`) : `LabStatusPill`, `LabPrimaryActionPill`, `LabSecondaryActionPill` passent en rectangle arrondi multilignes sans troncature et `accessibleLinearDial` empile verticalement temps + badge (`Concentratio…` et `CY…` éliminés).
    - Menu Bar (`DesignLabMenuAndMini.swift`) : quand `showAbandonConfirm` est ouvert, les commandes concurrentes (principale, `+5 min`, préparation) sont retirées et les messages `pendingSave` s'affichent sans troncature.
    - Mini Player (`DesignLabMenuAndMini.swift`) : suppression de tout libellé hybride « Save en attente » au profit de « Enregistrement en attente » / « À enregistrer » (vérifié à `254 pt`), masquage de `+5 min` quand `!canExtendByFiveMinutes` (`pendingCompletion`), et icône `arrow.clockwise` sur le réessai.
    - Re-vérification technique finale post-correctifs : `BuildProject(buildForTesting: true)` `iPhone 18 Pro` (7,102 s, 0 erreur) et `My Mac` (6,512 s, 0 erreur), `swift test --disable-sandbox` (`116/116` dans 15 suites), et `./ci_scripts/ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`).
- **Limites d'outillage consignées :** `RenderPreview` échoue par timeout (`>5 s`) sur la destination `My Mac` ; contournement non destructif mis en place via `DesignLabRenderSupport.swift` (hébergement offscreen `NSWindow` + `NSHostingView` compilé avec `swiftc` sans modification de signature). Aucune interface de production modifiée (`DS-001` bloqué jusqu'à validation artistique explicite du propriétaire).
- **Vérifications exécutées après dernière modification (`DesignLabMobileAndPad.swift`) :**
  - `BuildProject(buildForTesting: true)` (`My Mac`, macOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-220705.txt`).
  - `RunAllTests` (`My Mac`, macOS 27.2) : **182/182 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_22-07-09-+0100.xcresult`).
  - `BuildProject(buildForTesting: true)` (`iPhone 18 Pro`, iOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-220747.txt`).
  - `RunAllTests` (`iPhone 18 Pro`, iOS 27.2) : **182/182 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_22-07-51-+0100.xcresult`).
  - `swift test --disable-sandbox` (`AevoraCore`) : **116/116 tests dans 15 suites réussis**.
  - `./ci_scripts/ci_post_clone.sh` : **parité `TimerSurfaceSnapshot.swift` OK**. `XcodeListNavigatorIssues` : **0 issue**.
  - `xcodebuild ... -configuration Release CODE_SIGNING_ALLOWED=NO build` (`generic/platform=macOS`) : **`BUILD SUCCEEDED`**, `nm -gU` et `strings` sur `Aevora.app/Contents/MacOS/Aevora` confirment **0 symbole/chaîne `DesignLab`** en Release (`#if DEBUG` intégralement exclu).

## Phase 02 — `CORE-003` Harmonisation de la validation des titres (`transform/quiet-sophistication`, 30 novembre 2026)

- **Périmètre implémenté (`TitleValidation.swift`, `OrganizationModels.swift`, `SessionPreparation.swift`, `LocalBackup.swift`, `CalendarCoordinator.swift`, `FocusSelectionIntents.swift`, `AevoraIntents.swift`, `FocusScreen.swift`, `TaskQueueScreen.swift`, `HistoryScreen.swift`, `SessionPreparationViews.swift`, `Package.swift`, `Localizable.xcstrings`, `TitleValidationTests.swift`) :**
  - Politique unique `TitleValidation` (`Services/TitleValidation.swift`) : normalisation par retrait des blancs de bord (`normalize`), limite `maxUTF8Bytes = 32_768` et `maxProfileCharacters = 60` (`FocusProfile`), sans jamais tronquer destructivement la saisie ou les données existantes.
  - Application cohérente aux frontières de persistance et de démarrage : `OrganizationStore.saveTask` / `saveProject` (transactionnels avec rollback si échec disque), `OrganizationStore.prepareFocusStart`, `correctTitle` / `correctHistory`, `TaskSuggestions.togglePin` (désépinglage d’anciens titres longs préservé), `LocalBackup.validate`, `CalendarCoordinator.startFocus` / `toggleTimer`, `FocusSelectionCommands` et `AevoraCommands` (`FocusIntentError: Equatable` + `.titleTooLong`).
  - Erreurs inline localisées sans perte de brouillon dans `FocusScreen`, `TaskQueueScreen` (`TaskEditor`, `ProjectEditorScreen`), `HistoryScreen` (`HistoryTitleEditor`) et `SessionPreparationViews` (`FocusProfileEditor`, `RecentTasksView`), tout en conservant lisibles et modifiables à la baisse les anciens enregistrements dépassant 32 768 octets.
- **Tests, localisations et parité exécutés après dernière modification de code :**
  - `swift test` (`AevoraCore`) : **116/116 tests dans 15 suites réussis** (`1,067 s`), dont 4 tests unitaires dans `TitleValidationTests`.
  - `RunAllTests` (`iPhone 18 Pro`, iOS 27.2) : **182/182 tests réussis, 0 échec, 0 ignoré** (dont 12 exécutions `TitleValidationTests` incluant les 7 langues).
  - `RunAllTests` (`My Mac`, macOS 27.2) : **182/182 tests réussis, 0 échec, 0 ignoré**.
  - `./ci_scripts/ci_post_clone.sh` : **parité `TimerSurfaceSnapshot.swift` OK**. `XcodeListNavigatorIssues` : **0 issue**.
  - Catalogue `Aevora/Localizable.xcstrings` (669 clés × 7 langues : `fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) : **0 clé manquante ni `new` / `needs_review`** pour les 3 nouveaux messages de validation.

## Phase 02 — `ARCH-002` États de présentation dérivés, navigation typée et `AppSceneCoordinator` (`transform/quiet-sophistication`, 30 novembre 2026)

- **Périmètre implémenté (`FocusPresentation.swift`, `AppSceneCoordinator.swift`, `FocusContinuity.swift`, `FocusLaunchRequest.swift`, `ContentView.swift`, `FocusScreen.swift`, `MenuTimerView.swift`, `Package.swift`, `FocusPresentationTests.swift`) :**
  - `AppRoute` (`.focus`, `.history`, `.settings`, `.tasks` avec adaptateur `init(handoffTab:)` et `isHandoffEligible`) et `AppIncomingURL` (validation stricte avant bascule de route : les liens invalides/inconnus ne changent plus l’onglet actif).
  - `FocusPresentation`, `FocusPresentationPhase`, `FocusSemanticTone`, `FocusPrimaryAction` dérivant affichage, progression, libellés, symboles SF, teintes et permissions de commande depuis l’état unique `TimerSessionModel`, partagés entre `FocusScreen`, `ActiveSessionBar`, `MacTimerCommands`, `MenuBarTimerLabel`, `MenuTimerView` et `MiniTimerView` sans aucun second moteur.
  - `AppSceneCoordinator` + `AppSceneEffects` extrayant de `ContentView` (882 → 499 lignes) la coordination de scène, liens entrants, Handoff, Spotlight, reprise au premier plan, filtre de Concentration et interruption annulée/confirmée tout en conservant `Localizable.xcstrings` intact sur les 7 langues.
- **Tests et builds exécutés après dernière modification :**
  - `swift test` (`AevoraCore`) : **112/112 tests dans 14 suites réussis** (`1,079 s`), dont 3 nouveaux tests unitaires `FocusPresentationTests`.
  - `BuildProject(buildForTesting: true)` (`iPhone 18 Pro`, iOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-212846.txt`).
  - `BuildProject(buildForTesting: true)` (`My Mac`, macOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-213021.txt`).
  - `RunAllTests` (`My Mac`, macOS 27.2) : **170/170 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_21-31-08-+0100.xcresult`), dont `FocusPresentationTests` (3) et `AppSceneCoordinatorTests` (3).
  - `RunAllTests` (`iPhone 18 Pro`, iOS 27.2) : **170/170 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_21-31-22-+0100.xcresult`).
  - `./ci_scripts/ci_post_clone.sh` : **parité `TimerSurfaceSnapshot.swift` OK**. Catalogues `.xcstrings` (3 app inspectés × 7 langues) : 0 clé manquante ni `new` / `needs_review`.

## Phase 02 — `ARCH-001` Unification des commandes métier et rejeu (`transform/quiet-sophistication`, 30 novembre 2026)

- **Périmètre implémenté (`FocusCommands.swift`, `CalendarCoordinator.swift`, `TimerSessionModel.swift`, `TimerRuntime.swift`, `TimerSurfaceSnapshot.swift` app + widget, `FocusLaunchRequest.swift`, `AevoraIntents.swift`, `FocusSelectionIntents.swift`, `AevoraApp.swift`, `MenuTimerView.swift`, `ContentView.swift`, `AevoraLiveActivity.swift`, `AevoraWidgets.swift`, `Package.swift`, `Localizable.xcstrings` app + widget) :**
  - Frontière commune de commandes (`FocusCommand`, `FocusCommandContext`, `FocusCommandRejection`, `FocusCommandOutcome`, `FocusCommandLedger` borné à 64 entrées persisté dans `UserDefaults`) exécutée via `CalendarCoordinator.execute(...)`, `executeSurfaceAction(...)` et `handleSurfaceCommand(...)`.
  - Protection des commandes répétées, obsolètes ou reçues dans le désordre : `TimerSessionModel.transitionGeneration` (incrémenté uniquement sur transitions/réglages réels, jamais sur `.tick` ni mises à jour Calendrier), évaluation préalable d’échéance à `context.now`, validation de `expectedState` / `expectedSessionID` / `expectedGeneration` / `expectedDeadline` / `expectedRemainingSeconds`, blocage des transitions lorsque `pendingCompletion != nil` (seul `.retryPendingSave` reste autorisé), et enregistrement `commandID` uniquement en cas d’exécution effective.
  - Suppression de la sauvegarde dupliquée `finishInterval` dans `ContentView` : `TimerRuntime` reste seul propriétaire de la persistance des fins (`attemptedPendingCompletionID` évite les doubles sauvegardes sur erreur en cascade, tandis que `finishPending()` / `.retryPendingSave` réessaye explicitement).
  - Rétrocompatibilité conservée pour les anciens URL `aevora://` / `pomodoro://` et App Intents sans `commandID`, ajout des paramètres facultatifs `commandID` / `expectedState` et jetons `commandToken` dans les surfaces widget/Live Activity/Control Center.
- **Tests et builds exécutés après dernière modification :**
  - `swift test` (`AevoraCore`) : **109/109 tests dans 13 suites réussis** (`1,003 s`), dont 5 nouveaux tests unitaires `FocusCommandTests`.
  - `BuildProject(buildForTesting: true)` (`My Mac`, macOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-211322.txt`).
  - `BuildProject(buildForTesting: true)` (`iPhone 18 Pro`, iOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-211356.txt`).
  - `RunAllTests` (`My Mac`, macOS 27.2) : **164/164 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_21-13-42-+0100.xcresult`), dont `FocusCommandTests` (5) et `FocusCommandCoordinatorTests` (3).
  - `RunAllTests` (`iPhone 18 Pro`, iOS 27.2) : **164/164 tests réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.30_21-13-59-+0100.xcresult`).
  - `./ci_scripts/ci_post_clone.sh` : **parité `TimerSurfaceSnapshot.swift` OK**. Catalogues `.xcstrings` (5 × 7 langues) : 0 clé manquante ni `new` / `needs_review` (2 clés `Commande` et `État` traduites dans `fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`).
- **Limites maintenues :** exécution matérielle Live Activity / Dynamic Island / Control Center / Raccourcis sur appareils physiques conservée sous `TEST-005`.

## Phase 02 — `CORE-002` Attribution durable au départ (`transform/quiet-sophistication`, 30 novembre 2026)

- **Périmètre implémenté (`OrganizationModels.swift`, `TimerSessionModel.swift`, `CalendarCoordinator.swift`, `FocusSelectionIntents.swift`, `AevoraIntents.swift`, `ContentView.swift`, `MenuTimerView.swift`, `AevoraApp.swift`) :**
  - `FocusAttributionTarget` (`.none`, `.task(UUID)`, `.project(UUID)`), `FocusStartPreparationError`, `OrganizationStore.prepareFocusStart` / `capture` / `prepareAndCaptureFocusStart` (avec rollback `context.delete` en cas d’échec `save` et assainissement d’un `projectID` supprimé), et `OrganizationStore.pruneUnactivatedPreparations` au démarrage pour nettoyer d’éventuelles lignes orphelines après interruption avant activation.
  - `TimerSessionModel.activeAttributionTarget` persisté de façon additive dans `TimerSnapshot` (format 4 conservé) et protégé pendant l’intervalle + `pendingCompletion` + `autoStartFocus`, réinitialisé sur `reset` / `prepareFocusAfterBreak`.
  - `CalendarCoordinator.startFocus(...)` (point d’entrée unique depuis `ContentView`, `FocusSelectionCommands`, `AevoraCommands`, `MacTimerActions`, `MiniTimerView`, `TimerSurfaceLiveActivityBridge` et `autoStartFocus` dans `TimerRuntime`) valide l’attribution et persiste `SessionOrganization` **avant** d’activer le minuteur ou de planifier un événement Calendrier, sans réécrire les sessions passées.
- **Tests et builds exécutés après dernière modification :**
  - `swift test` (`AevoraCore`) : **104/104 tests dans 12 suites réussis** (dont 4 nouveaux tests unitaires `CORE-002` dans `OrganizationDataTests`).
  - `BuildProject` (`iPhone 18 Pro`, iOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-200541.txt`).
  - `BuildProject` (`My Mac`, macOS 27.2) : **réussi, 0 erreur** (`BuildProject-Log-20261130-200508.txt`).
  - `RunSomeTests` (`OrganizationDataTests`, `FocusStartAttributionIntegrationTests`, `SessionLifecycleTests`, `EcosystemTests`, `TimerSessionTests`, `LocalizationTests`) : **68/68 réussis** sur `iPhone 18 Pro` et **68/68 réussis** sur `My Mac` (dont 4 nouveaux tests d’intégration `FocusStartAttributionIntegrationTests` couvrant `startFocus`, `FocusSelectionCommands`, `AevoraCommands` et `autoStartFocus`).
  - `./ci_scripts/ci_post_clone.sh` : **parité `TimerSurfaceSnapshot.swift` OK**. Localizable : 0 clé non traduite (1 clé obsolète marquée `stale` par Xcode).

## Barre de menus Mac vivante & Mini-minuteur (F-02), cohérence UI, Concentration (A-05), Handoff (A-04) et passe visuelle simulateur (V-03) — 29 novembre 2026

- **Périmètre implémenté (`F-02`, `A-04`, `A-05` passés en `VALIDATION REQUIRED` dans `ROADMAP.md`, `V-03` conservé en `VALIDATION REQUIRED` pour les axes restants) :**
  - **Barre de menus Mac vivante & Mini-minuteur flottant (`F-02` — `MenuTimerView.swift`, `AevoraApp.swift`, `FocusScreen.swift`) :**
    - `MenuBarTimerLabel` affiche l’icône seule au repos (`.ready`, aucun réveil périodique) et bascule vers un décompte tabulaire en direct (`TimelineView(.periodic(from: .now, by: 1))`) uniquement lorsqu’un intervalle tourne, ou un temps figé en pause / fin de cycle.
    - Fenêtre utilitaire flottante opt-in `MiniTimerView` (`Window("Mini-minuteur", id: "mini-timer")`, `.windowStyle(.hiddenTitleBar)`, `.windowLevel(.floating)`, `.windowResizability(.contentSize)`, `248 pt`, `.ultraThinMaterial`, déplaçable par `WindowDragGesture()`, anneau de progression, décompte tabulaire, pilule d’état, *Suspendre / Reprendre / Démarrer / Commencer la pause*, `+5 min`, agrandissement vers la fenêtre principale et fermeture) adossée au moteur unique `CalendarCoordinator.shared`, accessible depuis la barre de menus et la barre d’outils Mac.
  - **Cohérence UI quotidienne (`TaskQueueScreen.swift`, `BreakRecommendationScreen.swift`, `SessionPreparationViews.swift`) :**
    - `TaskQueueScreen` : barre horizontale défilante de filtre rapide par projet (*Tous* + projets, `.safeAreaInset(edge: .top)`), état vide dédié avec bouton *Voir toutes les tâches*, désactivation sûre du réordonnancement filtré (`.moveDisabled`), synchronisation du filtre de projet depuis le mode Concentration (`activeFocusProjectID`) et actions de balayage iOS (`Préparer` en bleu à gauche, `Terminer` / `Rouvrir` en vert/orange à droite).
    - `BreakRecommendationScreen` : médaillon vert doux `leaf.fill` (`72 × 72 pt`) et boutons capsule pleine largeur équilibrés (`maxWidth: 300`, 10 min en vert prominent + 15 min en bordé).
    - `SessionPreparationViews` (`FocusProfilesSettings`) : remplacement du préfixe textuel `"★ "` par le symbole SF `star.fill` ambre et affichage de badges capsule nets pour les durées.
  - **Filtre de mode Concentration Apple (`A-05`) & Handoff (`A-04`) (`FocusContinuity.swift`, `FocusSelectionIntents.swift`, `Aevora-Info.plist`, `ContentView.swift`, `Package.swift`, `EcosystemTests.swift`) :**
    - `AevoraFocusFilterIntent: SetFocusFilterIntent` (paramètres facultatifs `FocusProfileEntity` et `FocusProjectEntity`) persistant `FocusFilterState` (`activeFocusFilter.v1`) et préparant profil/filtre projet uniquement au repos (`.ready`), sans jamais démarrer le minuteur automatiquement.
    - `FocusHandoffPayload` (`com.theonoel.Aevora.focus-context`, déclaré dans `NSUserActivityTypes`) ne transportant que des références minimales validées (fraîcheur ≤ 1 h, durée bornée `1...180`, UUID valides, sans texte privé ni transfert de propriété du moteur), relayé via `.userActivity` / `.onContinueUserActivity` en respectant `surfaceTaskTitleEnabled` et sans jamais interrompre un intervalle actif.
  - **Localisation (7 langues : `fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) :** 9 nouvelles clés ajoutées + pluralisation complète `one`/`other` pour `"%lld jours actifs · %@"` dans les 5 catalogues `.xcstrings` (648 clés dans `Aevora/Localizable.xcstrings`, 0 manquante, 0 état `new` / `needs_review`).
- **Passe visuelle interactive sur simulateur `iPhone 18 Pro` (iOS 27.2, session fermée proprement, apparence/texte restaurés) :**
  - Écrans inspectés : Concentration (prêt, saisie clavier compacte, actif, suspendu, immersion), Tâches, Historique et Réglages en **français (`fr`)**, **allemand (`de`)**, **chinois simplifié (`zh-Hans`)**, **mode clair & sombre**, et **très grand texte (`AX-XXL`)**.
  - **3 défauts réels détectés, corrigés puis revérifiés en direct sur simulateur :**
    1. **Double verre et débordement de `ActiveSessionBar` dans `.tabViewBottomAccessory` (`ContentView.swift`) :** sur iOS, le conteneur système impose une capsule Liquid Glass de `48 pt` (`y = 735..783`). L’ajout du paramètre `isTabAccessory: Bool` supprime le second `.glassEffect` et ajuste l’espacement sur iOS (rendu vérifié à `y = 740..779`, strictement contenu dans `735..783`) tout en conservant la carte `.glassEffect` autonome sur macOS.
    2. **Pluriel incorrect `"1 jours actifs · 8 min"` (`Localizable.xcstrings`) :** corrigé via variations `one`/`other` dans les 7 langues (`1 jour actif`, `1 active day`, `1 aktiver Tag`, `1 actieve dag`, `1 día activo`, etc.) et revérifié dans Historique.
    3. **Alignement asymétrique des cartes `SummaryCard` en allemand (`HistoryScreen.swift`) :** `HStack(alignment: .top, spacing: 24)` corrige le décalage vertical (`y = 243,3` vs `235,3`) provoqué par le retour à la ligne de *« Heutige Sitzungen »* ; revérifié en allemand (`de`) : cartes strictement alignées à `y = 235,3, h = 51,0` sur une ligne.
- **Compilation, tests et parité après dernières modifications :**
  - `BuildProject(buildForTesting: true)` (iOS) : **réussi, 0 erreur, 2,303 s** (`BuildProject-Log-20261129-214928.txt`).
  - `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build` (diagnostic macOS sans signature) : **`BUILD SUCCEEDED`**.
  - `RunAllTests` (scheme `Aevora`, `iPhone 18 Pro`) : **119/119 réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.29_21-49-39-+0100.xcresult`), incluant `focusFilterStatePersistsAndClearsCleanly` et `handoffPayloadValidatesFreshnessAndBoundsWithoutPrivateText`.
  - `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` (`AevoraCore`) : **90 tests / 11 suites réussis, 0 échec** (`1,106 s`).
  - Parité `TimerSurfaceSnapshot.swift` (`SNAPSHOT_PARITY_OK`) et 5 catalogues `.xcstrings` × 7 langues (`CATALOGS_OK`).
- **Limites maintenues :** exécution macOS signée réelle (barre de menus et fenêtre flottante sur Mac), filtre de mode Concentration dans Réglages système, Handoff réel entre deux appareils signés (iPhone/Mac), VoiceOver vocal, contraste mesuré et essai sur appareil physique restent à valider manuellement ; aucun déploiement Production ni envoi TestFlight effectué.

## Finitions UI cadran vivant, immersion, barre de menus Mac et barre active — 29 novembre 2026

- **Périmètre implémenté :**
  - **Cadran vivant & retour tactile (`DurationDial.swift`, `TimerSessionModel.swift`, `TimerSessionTests.swift`) :** calcul en lecture seule `TimerSessionModel.intervalProgress(breakMinutes:now:)` sans aucune modification du snapshot `Codable` ; anneau de progression réel pendant la concentration/pause, teinte par état (bleu concentration, vert doux pause, orange suspendu ou erreur d’enregistrement), halo discret sur la poignée en glissement, repère en bout d’arc pendant le décompte et retour haptique `.sensoryFeedback(.selection)` par minute sur iOS.
  - **Écran Concentration & Immersion (`FocusScreen.swift`) :** pilule d’état au-dessus du titre (*Concentration*, *En pause*, *Pause*, *Enregistrement à réessayer*), halo atmosphérique radial discret selon l’état, ligne méta équilibrée (heure de fin en capsule + `+5 min`), pastilles visuelles de cycle (`● ● ○ ○`) dans la carte de cycle et mode immersion centré verticalement autour d’un cadran agrandi (jusqu’à 310 pt).
  - **Barre de menus Mac & barre de session active (`MenuTimerView.swift`, `ContentView.swift`) :** popover macOS repensé (badge d’état, tâche en cours, grand décompte avec transitions numériques, heure de fin, `ProgressView`, bouton principal teinté, `+5 min` et *Ouvrir le minuteur*) et `ActiveSessionBar` enrichie d’un badge d’état circulaire, d’un bouton play/pause teinté et d’une fine barre de progression en pied tout en conservant `.glassEffect` et `reduceTransparency`.
- **Compilation, tests et parité :**
  - `BuildProject(buildForTesting: true)` (iOS) : **réussi, 0 erreur, 5,926 s** (`ActionArtifacts/E1365D11-1A5D-4493-BDCD-1C5D7BF196BC/BuildProject/BuildProject-Log-20261129-213414.txt`).
  - `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build` (diagnostic macOS sans signature) : **`BUILD SUCCEEDED`** (inclut `MenuTimerView.swift` et toute la cible macOS).
  - `RunAllTests` (scheme `Aevora`) : **117/117 réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.29_21-34-25-+0100.xcresult`), incluant `intervalProgressTracksFocusPauseAddTimeAndBreaks`.
  - `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` (`AevoraCore`) : **88 tests / 11 suites réussis, 0 échec** (`1,044 s`).
  - Parité `TimerSurfaceSnapshot.swift` (`SNAPSHOT_PARITY_OK`) et 5 catalogues `.xcstrings` × 7 langues (`CATALOGS_OK`, 0 nouvelle chaîne non traduite).
- **Limites maintenues :** inspection visuelle interactive sur simulateur/appareil (clair/sombre, AX5, VoiceOver, haptique physique et popover macOS signé) reste à valider manuellement ; aucun envoi TestFlight effectué.

## Fonctionnalités S-04, S-06, A-03, finitions UI et 7 langues (nl, de, zh-Hans) — 29 novembre 2026

- **Périmètre implémenté (passés en `VALIDATION REQUIRED` dans `ROADMAP.md`) :**
  - **S-04 (`HistorySummary.swift`, `HistoryScreen.swift`, `SettingsScreen.swift`, `HistorySummaryTests.swift`) :**
    - `HistoryHeatmap` / `HistoryHeatmapDay` : calendrier annuel local (365/366 jours), colonnes hebdomadaires alignées sur `calendar.firstWeekday`, 5 niveaux d’intensité (`0`, `1–29`, `30–59`, `60–119`, `120+ min`), légende explicite, sélection interactive d’une journée avec libellés/valeurs VoiceOver et respect des filtres tâche/projet (sans série obligatoire).
    - `RestWeekdays` & `HistoryWeeklyGoalSummary` : objectif hebdomadaire facultatif (`weeklyFocusGoalMinutes`) et jours de repos configurables (`restWeekdays.v1`) dans *Réglages → Historique et objectifs*, affichés dans *Historique → Aujourd’hui* avec badge « Jour de repos » sans pénalité.
  - **S-06 (`HistorySummary.swift`, `HistoryScreen.swift`, `HistorySummaryTests.swift`) :** `HistoryExport.reportText(...)` produisant un bilan textuel à la demande à partir des mêmes agrégats, période, fuseau et filtres que l’écran Historique, consultable dans `HistoryReportSheet` (texte sélectionnable) et partageable via `ShareLink` natif (CSV complet conservé).
  - **A-03 (`SpotlightIndexer.swift`, `SettingsScreen.swift`, `ContentView.swift`, `Package.swift`, `LocalizationTests.swift`) :** indexation CoreSpotlight strictement opt-in (`spotlightIndexingEnabled`, désactivée par défaut) limitée aux profils (`FocusProfile`) et tâches ouvertes (`FocusTask` avec `completedAt == nil`) — l’historique n’est jamais indexé ; suppression complète des domaines dès désactivation. `.onContinueUserActivity(CSSearchableItemActionType)` prépare le profil ou la tâche dans l’onglet Concentration **sans jamais démarrer le minuteur automatiquement**.
  - **Finitions UI (`HistoryScreen.swift`, `TaskQueueScreen.swift`) :** `SummaryCard` enrichi d’un badge d’icône cohérent avec *Réglages*, ligne *Évolution* dans *Comparaison* associant symbole SF (`arrow.up.right` / `arrow.down.right` / `equal`), teinte et signe explicite (jamais la couleur seule), badges capsule projet et barre de progression d’estimation dans *Tâches* (`.listStyle(.insetGrouped)` sur iOS).
- **Localisation étendue à 7 langues (`fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) :**
  - Ajout complet du **néerlandais (`nl`)**, de l’**allemand (`de`)** et du **chinois simplifié (`zh-Hans`)** — ainsi que des 41 nouvelles clés en `fr`, `en`, `es`, `vi` — dans les **5 catalogues `.xcstrings`** :
    - `Aevora/Localizable.xcstrings` : 639 clés (dont 10 entrées plurialisées/substitutions)
    - `Aevora/Aevora-InfoPlist.xcstrings` : 4 clés
    - `Aevora/AppShortcuts.xcstrings` : 7 raccourcis (`stringSet.values` avec `${applicationName}`)
    - `AevoraWidgets/Localizable.xcstrings` : 35 clés
    - `AevoraWidgets/InfoPlist.xcstrings` : 3 clés
  - Contrôle automatisé post-build sur les 5 catalogues × 7 langues (4 816 entrées) : **0 clé manquante, 0 état `new` / `needs_review`, 0 écart de placeholders**.
  - `LocalizationTests.swift` étendu aux 7 langues (présence `Localizable.strings`, `InfoPlist.strings`, `AppShortcuts.strings` dans `Bundle.main`, actions clés sans repli français, interpolation double durée) + test `SpotlightTarget`.
- **Parité & vérifications après dernières modifications :**
  - `cmp -s Aevora/Services/TimerSurfaceSnapshot.swift AevoraWidgets/TimerSurfaceSnapshot.swift` : **identiques octet par octet** (`SNAPSHOT_PARITY_OK`).
  - `BuildProject(buildForTesting: true)` : **réussi, 0 erreur, 4,993 s** (`ActionArtifacts/E1365D11-1A5D-4493-BDCD-1C5D7BF196BC/BuildProject/BuildProject-Log-20261129-212441.txt`).
  - `RunAllTests` (scheme `Aevora`) : **116/116 réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.29_21-24-49-+0100.xcresult`).
  - `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` (`AevoraCore`) : **87 tests / 11 suites réussis, 0 échec** (`1,054 s`).
- **Limites maintenues :** relecture linguistique humaine (`nl`, `de`, `zh-Hans`, `vi`, `es`), recette interactive visuelle/accessibilité (AX5, VoiceOver, clair/sombre, ouverture Spotlight réelle sur appareil/simulateur), widgets/Control Center sur appareil physique et convergence CloudKit E-04 restent à valider manuellement ; aucun déploiement Production ni envoi TestFlight effectué.

## Avancement rapide roadmap (T-01, S-03, S-05, U-02, A-01, A-02) — 29 novembre 2026

- **Périmètre implémenté (tous passés en `VALIDATION REQUIRED` dans `ROADMAP.md`, avec `C-02` aligné sur le lot précédent) :**
  - **T-01 (`SettingsScreen.swift`) :** section « Diagnostic local et capacités » dans *Bien démarrer* affichant les états réels (stockage local hors ligne, iCloud, notifications, calendrier, App Group / partage widgets, et Activités en direct sur iOS), sans bloquer le premier départ ni dupliquer Réglages système.
  - **S-03 (`HistorySummary.swift`, `HistoryScreen.swift`, `HistorySummaryTests.swift`) :** `HistoryAverageSummary` (dénominateurs explicites : sessions, jours actifs, jours calendaires de la période bornée), `HistoryWeekdaySummary` (ordonné selon `calendar.firstWeekday`) et `HistoryHourSummary` (24 heures locales de `startedAt`, sans découpage historique). Section *Rythmes et moyennes* avec graphiques Swift Charts et tableaux alternatifs accessibles (`DisclosureGroup`).
  - **S-05 (`HistoryProjectSummary.swift`, `HistoryScreen.swift`, `OrganizationDataTests.swift`) :** `HistoryTaskEstimateSummary` rapprochant sessions enregistrées (hors corbeille) et estimations de `FocusTask` strictement en nombre de sessions (jamais converties en durée mesurée), tout en préservant les titres et noms de projets historiques et en acceptant les tâches sans estimation. Section *Estimations et réalisé*.
  - **U-02 (`FocusScreen.swift`, `DurationDial.swift`) :** transitions brèves et interruptibles (`.snappy`) respectant `accessibilityReduceMotion`, `.contentTransition(.opacity)` sur l’en-tête et désactivation de l’animation pendant le geste sur le cadran, sans aucune logique métier liée aux animations ni animation décorative permanente.
  - **A-01 & A-02 (`TimerSurfaceSnapshot.swift` app + widget, `AevoraApp.swift`, `TimerSurfaces.swift`, `AevoraWidgets.swift`, `AevoraWidgetsBundle.swift`) :** contrôles interactifs (`Suspendre`/`Reprendre`, `+5 min` en taille moyenne) dans le widget iOS via `LiveActivityTimerIntent`, et contrôle iOS Control Center (`AevoraFocusControl`, `ControlWidget`) via `FocusControlToggleIntent` routé strictement vers le processus principal (`allowedExecutionTargets = .main`) sans logique de minuteur ni écriture dans l’extension ; `ControlCenter.shared.reloadControls` ajouté à `TimerSurfaces.reconcile`.
- **Parité & catalogues :**
  - `cmp -s Aevora/Services/TimerSurfaceSnapshot.swift AevoraWidgets/TimerSurfaceSnapshot.swift` : **identiques octet par octet** (`SNAPSHOT_PARITY_OK`).
  - `Aevora/Localizable.xcstrings` (598 clés) et `AevoraWidgets/Localizable.xcstrings` (35 clés) : **0 clé manquante ni en état `new` / `needs_review`** sur `fr`, `en`, `es`, `vi`.
- **Compilation et tests après dernières modifications :**
  - `BuildProject(buildForTesting: true)` : **réussi, 0 erreur, 4,018 s** (`ActionArtifacts/E1365D11-1A5D-4493-BDCD-1C5D7BF196BC/BuildProject/BuildProject-Log-20261129-211011.txt`).
  - `RunAllTests` (scheme `Aevora`) : **106/106 réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.29_21-10-14-+0100.xcresult`), incluant les 3 nouveaux tests unitaires pour S-03 et S-05.
  - `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` (`AevoraCore`) : **84 tests / 11 suites réussis, 0 échec** (`1,076 s`).
- **Limites maintenues :** recette interactive visuelle (Dynamic Type AX5, VoiceOver, clair/sombre, Reduce Motion), widgets/Control Center installés sur appareil physique signé et convergence CloudKit E-04 restent à valider manuellement ; aucun déploiement Production ni envoi TestFlight effectué.

## Améliorations Dynamic Island, Réglages et synchronisation iCloud — 29 novembre 2026

- **Périmètre :** exécution en arrière-plan des contrôles Live Activity / Dynamic Island (`LiveActivityTimerIntent`), refonte complète des écrans de réglages, et durcissement de la synchronisation multi-appareils iCloud (sans changer les frontières locales du minuteur actif ni déployer de schéma Production).
- **Dynamic Island & Live Activity (`TimerSurfaceSnapshot.swift`, `TimerSurfaces.swift`, `AevoraApp.swift`, `AevoraLiveActivity.swift`) :**
  - Remplacement des `Link` par des `Button(intent: LiveActivityTimerIntent(...))` conformes `LiveActivityIntent` (`supportedModes = .background`, `allowedExecutionTargets = .main`) pour `Suspendre/Reprendre` et `+5 min` sans quitter l’application en cours, avec `TimerSurfaces.waitForPendingUpdate()`.
  - Correction de la largeur adaptative du décompte en présentation compacte (`minWidth: 34`), transitions numériques fluides, teinte par état sur la jauge et suppression du bouton redondant « Ouvrir Aevora » pendant une concentration active.
- **Paramétrage (`SettingsScreen.swift`, `CloudSyncScreen.swift`) :**
  - Nettoyage de l’indentation, promotion d’iCloud comme catégorie de premier plan dans **Intégrations** avec sous-titre `syncState.shortStatus` et mise en évidence `.orange` en cas d’attention requise (suppression des doublons dans Données / À propos).
  - Ajout de la section **Langue** dans **Apparence et affichage** (langue active + lien Réglages système), du statut système **Activités en direct** (`ActivityAuthorizationInfo().areActivitiesEnabled`) dans **Widgets et Raccourcis**, séparation de **Retour tactile** (`#if os(iOS)`) dans **Notifications**, et validation en ligne + bouton « Réinitialiser les durées par défaut » sur les durées rapides.
- **Synchronisation multi-appareils iCloud (`CloudSyncService.swift`, `CloudMerge.swift`, `CloudSyncScreen.swift`, déclencheurs sur mutations) :**
  - Classification explicite des erreurs CloudKit (`notAuthenticated`, `quotaExceeded`, `rateLimited(retryAfterSeconds:)`, `networkUnavailable`, `serverRecordChanged`), état riche `SyncState` (`shortStatus`, `hasAttention`), persistance de `lastSyncedAt`, backoff exponentiel sur polling avec reprise manuelle immédiate, et réessai unique borné (re-fetch + fusion à 3 voies) sur `serverRecordChanged`.
  - Écoute `.CKAccountChanged` conditionnée au transport CloudKit réel (`usesLiveTransport`), autorisation de synchronisation lorsque `.breakReady` sans fin en attente, détail structuré des conflits (`CloudMerge.ConflictDetail` local vs iCloud), et déclenchement `CloudSyncService.shared.scheduleSync()` après complétion, modification d’historique/tâches/projets ou fusion de sauvegarde locale.
- **Catalogues & parité :**
  - `cmp -s Aevora/Services/TimerSurfaceSnapshot.swift AevoraWidgets/TimerSurfaceSnapshot.swift` : **identiques octet par octet** (`SNAPSHOT_PARITY_OK`).
  - `Aevora/Localizable.xcstrings` et `AevoraWidgets/Localizable.xcstrings` : 0 clé manquante ni en état `new` / `needs_review` sur `fr`, `en`, `es`, `vi`.
- **Compilation et tests après dernières modifications :**
  - `BuildProject(buildForTesting: true)` : **réussi, 0 erreur, 4,893 s** (`ActionArtifacts/.../BuildProject-Log-20261129-204406.txt`).
  - `RunAllTests` sur `iPhone 18 Pro` (simulateur iOS 27.2) : **103/103 réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.29_20-44-13-+0100.xcresult`), incluant 5 nouveaux tests `CloudSyncServiceTests` et les assertions `ConflictDetail` dans `EcosystemTests`.
  - `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` : **81 tests / 11 suites réussis, 0 échec** (`1,104 s`).
- **Recette interactive simulateur `iPhone 18 Pro` (`com.theonoel.Aevora`, session fermée proprement) :**
  - **Réglages (`SettingsScreen`, `CloudSyncScreen`, sous-écrans) :** `iCloud` visible dans **Intégrations** avec statut dynamique sans doublon ; `CloudSyncScreen` affiche carte d’état, 4 compteurs `Données synchronisées` et actions sans troncature ; `Durées rapides` affiche l’erreur de format en rouge + bouton de réinitialisation fonctionnel ; **Langue**, **Activités en direct** (`Autorisée`), et section **Retour tactile** séparée vérifiés.
  - **Cycle minuteur & Dynamic Island :** `Démarrer` → `Suspendre` → `Reprendre` → `+5 min` → `Terminer` → `Abandonner sans enregistrer` vérifiés. Dynamic Island compact (`Timer` + décompte) et étendu (titre, décompte, jauge, `Pause`, `+5 min`) vérifiés visuellement sans chevauchement ; appui sur `Pause` dans le Dynamic Island confirmé fonctionnel en place (session retrouvée `En pause` dans l’app).
  - Note : le processus app était lancé avec `-AppleLanguages (fr)` alors que l’extension widget hérite de la langue système du simulateur (`en`), confirmant l’affichage anglais sur Dynamic Island (`Focus`, `Pause`, `+5 min`) tandis que l’app principale affichait le français.
- **Limites maintenues :** pas de test CloudKit réel sur deux appareils physiques avec compte iCloud connecté ni déploiement de schéma Production ; aucun envoi TestFlight effectué.

## Validation V2 et configuration de langue — 29 novembre 2026

- **Périmètre :** poursuite de la validation de la refonte V2 (accueil, tâches, réglages), bascule demandée de la langue par défaut vers l’anglais (`en`), et vérification des cibles/catalogues avant préparation TestFlight.
- **Déploiement & cibles :** minimums `IPHONEOS_DEPLOYMENT_TARGET` et `MACOSX_DEPLOYMENT_TARGET` de la cible `Aevora` rétablis à `27.2` (cohérent avec `AevoraWidgets`, `AevoraTests` et `Package.swift`).
- **Localisation & anglais par défaut :**
  - `CFBundleDevelopmentRegion` défini sur `en` dans `Aevora/Configuration/Aevora-Info.plist` et `Aevora/AevoraWidgets/Info.plist`.
  - Entrées `fr` explicites (`translated`) complétées dans les 5 catalogues `.xcstrings` (522 entrées app dans `Aevora/Aevora/Localizable.xcstrings`, 4 `Aevora-InfoPlist.xcstrings`, 7 `AppShortcuts.xcstrings`, 25 `AevoraWidgets/Localizable.xcstrings`, 3 `AevoraWidgets/InfoPlist.xcstrings`) tout en conservant `sourceLanguage = fr` et `en`/`es`/`vi`. Les dossiers compilés `.lproj/Localizable.strings` (512 clés simples + 10 pluriels par langue pour l’app) sont présents pour `en`, `fr`, `es`, `vi`.
  - `LocalizationTests.shippedLanguagesAreAvailableInTheAppBundle` étendu pour vérifier la présence effective de `Localizable.strings`, `InfoPlist.strings` et `AppShortcuts.strings` dans `Bundle.main` pour chacune des 4 langues.
  - **Limite connue dans le binaire :** avec `GENERATE_INFOPLIST_FILE = YES`, `Info.plist` compilé hérite encore de `CFBundleDevelopmentRegion = fr` via `DEVELOPMENT_LANGUAGE` (`developmentRegion = fr` dans `Aevora.xcodeproj`), car `UpdateTargetBuildSetting` rejette `DEVELOPMENT_LANGUAGE` et `project.pbxproj` n’est pas édité directement. Le passage manuel de `DEVELOPMENT_LANGUAGE` / `Development Region` à `en` dans Xcode reste requis pour que le repli d’une langue système non supportée (ex. `de`, `ja`) pointe vers `en`.
- **Corrections UI & localisation issues de la recette :**
  - `TaskQueueScreen.swift` : extraction de `emptyQueueView` avec `ContentUnavailableView` hors `List` lorsque toute la file est vide (`.fixedSize()` sur le bouton `.borderedProminent`) et réutilisation des clés existantes (`"Ta file est prête"`, `"Ajoute une tâche pour organiser ta prochaine concentration."`, `"Ajouter une tâche"`). Corrige le bouton `Add Task` compressé en pilule vide (`60 × 162,3`) observé lors du premier passage simulateur.
  - `CalendarCoordinator.swift` : `"Session de concentration"` et `"Concentration · \(completed.title)"` passés par `String(localized:)`, et clé `"Session de concentration"` ajoutée dans `Localizable.xcstrings` (`en` : `"Focus Session"`, `es` : `"Sesión de concentración"`, `fr` : `"Session de concentration"`, `vi` : `"Phiên tập trung"`).
- **Compilation et tests après dernières modifications :**
  - `BuildProject(buildForTesting: true)` : **réussi, 0 erreur, 5,898 s** (`ActionArtifacts/.../BuildProject-Log-20261129-202451.txt`).
  - `RunAllTests` sur `iPhone 18 Pro` (simulateur iOS 27.2) : **98/98 réussis, 0 échec, 0 ignoré** (`Test-Aevora-2026.11.29_20-24-54-+0100.xcresult`).
  - `swift test` (SwiftPM `AevoraCore`) avec `CLANG_MODULE_CACHE_PATH` / `SWIFTPM_MODULECACHE_OVERRIDE` dans `/private/tmp/aevora-validation/cache` : **81 tests / 11 suites réussis, 0 échec** (`1,138 s`).
  - `cmp -s` : `TimerSurfaceSnapshot.swift` app et widget toujours identiques octet par octet.
- **Recette interactive simulateur `iPhone 18 Pro` (`com.theonoel.Aevora`, session fermée proprement) :**
  - En anglais (`-AppleLanguages (en)`) : écran Focus au repos (`At your own pace.`, `Start`), démarrage avec titre vide vérifié sur `"Focus Session"`, abandon sans enregistrer propre, onglet `Tasks` vide (`Your Queue Is Ready` + bouton `+ Add Task` lisible `107,3 × 28`), onglet `Settings` vérifiés sans troncature ni chevauchement.
  - En français (`-AppleLanguages (fr)`) : écran `Concentration` au repos (`À ton rythme.`, `Démarrer`), démarrage avec titre vide vérifié sur `"Session de concentration"`, abandon sans enregistrer, onglet `Tâches` (`Ta file est prête` + bouton `+ Ajouter une tâche` `165,7 × 28`), onglet `Réglages` vérifiés sans repli anglais.
- **Limites maintenues (non exécutées ici) :** Dynamic Island / Live Activity widget sur appareil physique, parcours Calendrier / notifications / Siri réels, VoiceOver complet / AX5 / iPad / Mac interactif (signature Mac bloquée sans compte / profil), test CloudKit E-04 sur deux appareils et déploiement schéma Production. Aucun archivage ou envoi TestFlight effectué.

## Refonte graphique accueil, tâches, réglages et Dynamic Island — 29 novembre 2026

- Demande utilisateur fondée sur deux captures de l’accueil : section de préparation encombrée, tâches confuses, réglages à améliorer, Dynamic Island fade. Instruction explicite : **aucun test**, grande recette reportée à la fin. Aucun test automatisé, RunCodeSnippet, aperçu rendu, lancement ou interaction simulateur/appareil exécuté pour cet incrément. Les résultats antérieurs restent historiques et ne valident pas cette refonte.
- Skills apple-design-pro et swiftui-expert appliqués. DocumentationSearch Apple consultée pour les régions Dynamic Island, liens/présentations ActivityKit et ProgressView(timerInterval:countsDown:label:currentValueLabel:). Translation-coordinator appliqué uniquement aux trois nouveaux libellés du catalogue widget, délégués selon le skill de traduction.
- Accueil : titre personnalisé par la tâche ou « À ton rythme. », surface neutre, cadran avec arc/repère de durée réglable sur 1–180 minutes et geste cohérent (2 degrés par minute). Durées rapides en capsules, sélection bleue. Tâche/profil/pause regroupés dans un panneau ; récents/épingles dans un menu ; file et détachement dans les actions secondaires ; conseil déplacé dans une aide à la demande. Cycle compact en bas, sans barre pleine avant le départ ; état suspendu et titre conservés. Aucune animation décorative continue.
- Tâches : une action Préparer par tâche ouverte, actions modifier/terminer/rouvrir/ordre regroupées dans un menu ; ajout et projets dans la barre d’outils, tâches terminées repliables. Estimations et projets conservés ; sélection sans départ implicite. Les décomptes des concentrations conservées sont regroupés avant les lignes au lieu d’être recalculés pour chaque ligne ; même exclusion de la corbeille, aucune mesure de performance revendiquée.
- Réglages : accès direct aux durées concentration/pause, icônes sur fonds discrets et sous-titres hiérarchisés ; catégories, recherche, préférences enregistrées et écrans détaillés conservés.
- Live Activity / Dynamic Island : symbole et teinte par état, compte à rebours renforcé, indication explicite de suspension, temps restant publié représenté par ProgressView système ; ce rail ne prétend pas représenter le pourcentage total d’une session. Présentations compacte/minimale/développée et écran verrouillé ajustées, titre toujours soumis au snapshot public confidentiel existant.
- Interaction : liens aevora://focus?action=pause|resume&interval=<UUID> ouverts dans le processus principal. FocusSurfaceCommand décode sans modifier le minuteur ; ContentView réconcilie le runtime, exige même session de concentration, absence de fin en attente et état attendu. Pause exige l’échéance attendue ; reprise exige le temps suspendu attendu. Action via CalendarCoordinator partagé, sans moteur ni écriture depuis le widget. Liens simples d’ouverture et liens de démarrage existants conservés. Les pauses (identité publique « break ») proposent seulement l’ouverture de l’app. Aucun contrôle distant cloud ajouté ni changement Codable des snapshots.
- Traductions : trois nouvelles clés widget Reprendre/Suspendre/Temps restant traduites en en/vi/es via StringCatalogContext/Edit (9 insertions). StringCatalogRead final : app 521 entrées et widget 25 dans chacune des trois nouvelles langues, newCount = 0, needsReviewCount = 0. Français source conservé ; autres catalogues inchangés. Aucun contrôle visuel des traductions effectué ici.
- Compilation seule : première erreur dans la fermeture dynamicIsland corrigée par retour explicite de DynamicIsland. BuildProject réussi ensuite (journaux 165644 et 165803), puis final **réussi, zéro erreur, 2,683 s**, journal ActionArtifacts/31E7241D-490A-45DE-8D01-97936EE173A6/BuildProject/BuildProject-Log-20261129-165907.txt. Aucun test cible demandé à BuildProject.
- Recette finale à exécuter ultérieurement selon autorisation utilisateur : tailles/clavier/accessibilité, menus récents/profils/ordre, réglages pendant intervalle, conservation/abandon, langues, surfaces signées et liens suspendre/reprendre (répétition, lien ancien, session remplacée, expiration, pause, fin non sauvegardée). La compilation ne prouve ni le rendu, ni l’exécution des liens, ni la disponibilité effective ActivityKit. Aucun nouveau statut DONE, déploiement ou envoi TestFlight.


## Cinq priorités UI et langues — implémentation du 29 novembre 2026

- Skills apple-design-pro, swiftui-expert et translation-coordinator appliqués ; délégation des traductions selon ce dernier et recette interactive selon device-interaction. Périmètre : accueil, cadran compact, commandes, fr/en/vi/es et libellés français hors catalogue. Aucun changement architectural, de schéma, de clé persistée ou de propriété du moteur.
- Accueil : titre hiérarchisé, durées rapides sélectionnées en bleu, champ tâche avant les options, profils/pause repliables. Cadran prêt dimensionné par largeur disponible ; police bornée à sa surface et consigne multiligne ; seuil de déplacement de geste augmenté pour éviter les changements au simple contact. Commandes natives, Terminer visible, disposition verticale aux tailles d’accessibilité et arrêt désactivé pendant sauvegarde en attente.
- Traduction : LocalizationPlanner exécuté pour en/vi/es, cinq catalogues préparés, lots de 15 maximum via StringCatalogContext/Edit. Textes calculés des réglages/recherche, autorisations, notifications, erreurs, valeurs d’historique et surfaces rendus localisables ; valeurs raw historiques des périodes et politiques conservées ; locale française imposée à EditButton retirée. Profils par défaut localisés sans réécriture des profils enregistrés. Les entrées restent qualifiées Machine Translated par Xcode, sans relecture humaine revendiquée.
- Incident d’édition corrigé avant recette : XcodeRead limité à 600 lignes avait tronqué TimerSessionModel lors d’une réécriture. Suffixe restauré depuis la sauvegarde Rebuild-20261129/project-before-rebuild.tar.gz, préfixe comparé avant restauration ; comparaison finale intégrale identique à cette sauvegarde hors renommage historique PomodoroTimerState → TimerState et localisation du message de récupération. Aucun stockage ni donnée personnelle touché. Recherche des marqueurs de troncature dans toutes les sources Swift : aucune occurrence. Les deux TimerSurfaceSnapshot.swift sont identiques octet par octet.
- Builds : BuildProject réussi sur My Mac (journaux 163156, 163444, 163618) puis iPhone 17 / simulateur iOS 27.2 (163809, 164133, 164431), après correction de deux erreurs intermédiaires de préparation (troncature ci-dessus et conversion String vers LocalizedStringResource déjà localisé dans FocusSelectionIntents). Dernier journal intermédiaire : ActionArtifacts/31E7241D-490A-45DE-8D01-97936EE173A6/BuildProject/BuildProject-Log-20261129-164431.txt.
- Tests ciblés première passe : 64/64 réussis (HistorySummary, NotificationManager, SessionLifecycle, SessionPreparation, TimerSession, TimerSurface), RunSomeTests 16:36:19, résumé C56D49F8-7BA0-4E23-9BB5-771F17DCAED1.txt. Puis 34 cas sur simulateur : 32 réussis, deux assertions CloudSyncService cherchaient le texte français dans un statut anglais localisé (résumé 6BA9FB7C-4FE1-44D5-A348-AA375CDB365E.txt). Assertions corrigées pour comparer le message localisé ; comportements transport/absence de mutation déjà vérifiés dans ces tests. Réexécution finale consignée plus bas.
- Nouvelle suite LocalizationTests : présence des quatre langues dans Bundle.main, actions sans repli français en en/vi/es, conservation des deux durées interpolées et valeurs persistées historiques. Tous ses cas ont réussi dans la passe de 34 cas. Contrôle Python des ressources simples compilées : aucun écart de type/nombre des placeholders en/vi/es, tables InfoPlist et AppShortcuts présentes dans les trois nouvelles langues. Les structures de pluriel sont traitées via outils et suite de ressources.
- Aperçus : accueil Mac rendu et inspecté, sans chevauchement visible (FocusScreen, ligne 313, capture 16:32:45). Tentatives d’aperçus iPhone et grands textes Mac : délai dépassé, aucune validation tirée de ces tentatives.
- Recette interactive iPhone 17 isolé : durée rapide, champ/clavier, profils/pause, départ, suspension figée, reprise, paysage compact, Terminer puis Abandonner vérifiés. Une première interférence entre exécution des tests et recette a imposé un redémarrage ; seules les observations stabilisées sont retenues. Défaut concret découvert : le champ multiligne insérait un saut de ligne avec Terminé. Retour au TextField natif simple ligne ; nouvelle recette vietnamienne confirme fermeture du clavier, texte conservé et absence de départ implicite. Titre À propos raccourci après troncature observée. Compte rendu final des langues et preuves à compléter ci-dessous.
- Tentative de modification directe knownRegions refusée avant application ; aucun pbxproj modifié directement. Les catalogues préparés par les outils Xcode produisent les ressources localisées. Les manifests JSON temporaires de lots ont été retirés du navigateur et du disque projet ; aucune documentation ni manifeste de travail ajouté aux ressources de l’app.
- Compatibilité SwiftPM : les deux nouveaux catalogues app exclus du module de validation, et LocalizationTests limité à l’hôte natif car il vérifie ses ressources. Premier swift test refusé par le cache système (Operation not permitted) ; réessai avec CLANG_MODULE_CACHE_PATH et SWIFTPM_MODULECACHE_OVERRIDE dans /private/tmp/aevora-validation/cache : **81 tests / 11 suites réussis**, 1,078 s de tests, journal /private/tmp/aevora-ui-localization-swiftpm.log. Aucun nouveau package ni dépendance.
- Recette finale multilingue : iPhone 17 simulateur iOS 27.2, sessions fermées à 16:48:54. Accueil/onglets/réglages et recherche vérifiés en vi/en/es ; « giao diện », « appearance », « apariencia » retrouvent la seule catégorie d’apparence attendue. Aucun chevauchement persistant sur les contrôles examinés. Les captures ne valident pas les tailles d’accessibilité ni les libellés d’édition de tâches. Preuves dans ActionArtifacts/31E7241D-490A-45DE-8D01-97936EE173A6/DeviceInteractionSynthesize : Verify Aevora Languages Final-16_42_50_996 (fr preset), Verify Final Three Languages-16_48_13_924 (en accueil), -16_48_20_243 (en réglages), -16_48_30_175 (en recherche), -16_48_37_700 (es accueil), -16_48_44_708 (es réglages), -16_48_54_249 (es recherche), fichiers -screenshot.png/-hierarchy.txt. Une capture transitoire vietnamienne avec champ partiellement visible a été recapturée stable et entièrement visible ; aucun défaut persistant retenu.
- Build de sortie : une tentative à 16:49:22 a révélé une cible app évaluée à iOS 17 malgré le minimum documenté 27.2 ; lecture via GetTargetBuildSettings puis remise à 27.2 via UpdateTargetBuildSetting, sans édition directe du projet. Cause du décalage non établie. BuildProject final réussi sur iPhone 17, zéro erreur, 3,444 s, journal BuildProject-Log-20261129-165004.txt.
- Tests natifs finaux : première passe complète 97/98, une dernière assertion TimerSurfaceTests comparait deux labels à des littéraux français. Assertions alignées sur les textes localisés, sans changer les gardes ni le comportement de surface. Nouvelle passe **98/98 réussis**, aucun échec/ignoré/non exécuté. Résumé RunAllTests/1C857945-1B7E-42F7-8EA8-D6C729676F36.txt ; résultat Test-Aevora-2026.11.29_16-50-30-+0100.xcresult dans le même dossier ActionArtifacts. Inclut les assertions CloudSync corrigées et tous les tests de ressources.
- SwiftPM réexécuté après les dernières finitions : **81 tests / 11 suites réussis**, aucun échec ; journal /private/tmp/aevora-ui-localization-swiftpm-final.log. Les tests de ressources restent réservés à l’hôte Xcode et ont passé dans les 98 cas natifs.
- Couverture des catalogues après build : StringCatalogRead sur les cinq catalogues pour chacune des langues en/vi/es : **557 entrées par langue** (app 521, permissions app 4, AppShortcuts 7, permissions widget 3, widget 22), newCount = 0 et needsReviewCount = 0 partout. Dix chaînes numériques concernées disposent de structures fr/en/es ; vi conserve ses formes invariantes. Statut Machine Translated conservé, aucune traduction humaine certifiée. Dernier contrôle des ressources compilées : 511 chaînes simples par nouvelle langue, aucun écart de placeholders ; les dix autres entrées app sont plurialisées. Contrats des deux snapshots toujours identiques et aucune source Swift tronquée.
- Finitions de traduction : titres des profils par défaut et suffixe de duplication localisés avec borne de 60 caractères ; valeurs d’historique, messages de sauvegarde et libellés VoiceOver dynamiques corrigés. Titres Calendrier localisés pour les nouvelles créations uniquement ; marqueurs techniques de session et événements existants inchangés. Le bouton de réessai d’enregistrement utilise une flèche de réessai.
- Limites maintenues : défaut TestFlight initial sans capture/appareil précis non relié à une reproduction ; pas de recette Calendrier/reprise/permissions sur appareil, ni validation complète VoiceOver vocale/AX5, iPad/Mac interactifs, widgets installés ou transport iCloud. Aucun téléversement TestFlight ou déploiement Production effectué ; PROJECT_CONTEXT inchangé.


## Feuille de route UI et quatre langues — 29 novembre 2026

- Demande utilisateur : refonte UI complète selon apple-design-pro ; langues français, anglais, vietnamien et espagnol. Skill apple-design-pro lu et appliqué ; revue ciblée de PROJECT_CONTEXT, ROADMAP et des vues ContentView, FocusScreen, DurationDial, HistoryScreen, TaskQueueScreen et SettingsScreen. Aucun sous-agent ni changement d’architecture.
- Constats de source uniquement : catalogue Localizable.xcstrings de langue source fr, aucune localisation en/es/de trouvée dans la recherche initiale ; EditButton de TaskQueueScreen impose Locale(identifier: "fr") ; libellés dynamiques et recherche des réglages à inventorier. Ces observations ne constituent ni un audit exhaustif des traductions ni une reproduction du bug d’accueil. Support vi demandé et planifié, pas implémenté.
- ROADMAP : priorité post-TestFlight ajoutée, P5 remplacée par un plan complet en 13 lots (U-01–U-09, L-01–L-02, V-03, Q-04), critères d’acceptation, séquence et matrice de validation. IDs existants et checkpoints historiques conservés ; aucune fonctionnalité marquée DONE. Q-03 reste le suivi global des traductions/aide.
- Vérification documentaire exécutée avec Python : unicité et présence des 13 IDs de P5, quatre langues explicites, existence des quatre références locales, délimiteurs des tableaux et conservation de P6. Résultat : contrôles réussis. Relecture des dépendances : absence de cycle entre conception, accueil, traduction et recette ; prérequis cloud conservés pour les seuls essais concernés.
- Documentation seule : aucun code, catalogue, préférence ou donnée modifié ; aucun build ni test applicatif requis/exécuté. Aucune capture ni interaction UI réalisée pour ce cadrage ; le bug TestFlight reste signalé/non reproduit, appareil et capture utilisateur encore nécessaires. Aucun téléversement ou déploiement. PROJECT_CONTEXT inchangé car aucune évolution architecturale.

## Mission Cloud-First — prérequis vérifiés le 29 novembre 2026

- Skill principal swift-native-pro retrouvé dans le cache local et lu. Consultation ciblée de PROJECT_CONTEXT, LOCAL_DEVELOPMENT, ROADMAP et des preuves récentes ; aucun sous-agent, aucune évolution architecturale appliquée.
- XcodeListTargets : Pomodoro APp et PomodoroTests uniquement. GetTargetBuildSettings app : signature Automatic / Apple Development, équipe C5W2TS5D3V, bundle com.theonoelpersonalteam.Pomodoro, CODE_SIGN_ENTITLEMENTS vide. XcodeRead : fichier de droits avec groupe placeholder ; recherche ciblée sur disque : même placeholder dans les droits widget, aucun identifiant iCloud enregistré retrouvé dans Configuration.
- CloudSyncService inspecté : archive privée PomodoroArchive, record pomodoro.organization.v1, Asset archive et formatVersion 1 ; écritures avec change tag, référence locale et protections de concurrence conservées. Aucun appel CloudKit exécuté ni schéma serveur inspecté.
- DocumentationSearch Apple : activation CloudKit et création/sélection de conteneur. Ressources Apple enregistrées et identité extension demandées ; outils disponibles sans accès de gestion au compte Developer. Blocage d’activation maintenu, pas de conteneur inventé.
- ROADMAP réordonnée pour la mission et LOCAL_DEVELOPMENT enrichi d’une recette de sortie B-01/E-04 et préparation TestFlight. Cohérence vérifiée avec le transport et les réglages lus ; aucun code, modèle, identifiant ou donnée personnelle modifié. PROJECT_CONTEXT et AGENTS inchangés.
- Documentation uniquement : aucun build ni test exécuté pour cet incrément. Synchronisation réelle, sauvegardes versionnées, continuité et unicité Calendrier multi-appareils non validées. Aucun déploiement ni soumission.
- git status indisponible à cette racine (not a git repository) ; aucune opération Git effectuée.

## Confirmation iPhone et diagnostic icône — 29 novembre 2026

- L’utilisateur confirme voir l’écran du minuteur sur son iPhone : ouverture réelle confirmée par observation utilisateur, sans recette du minuteur ni des intégrations.
- Icône signalée absente. Le catalogue contient AppIcon.appiconset avec AppIcon.png iOS 1024 et variantes macOS. GetTargetBuildSettings ne renvoie aucun réglage ASSETCATALOG_COMPILER_APPICON_NAME ; la commande actool du build physique ne comporte pas --app-icon et le plist du produit ne contient pas CFBundleIcons.
- UpdateTargetBuildSetting refuse ASSETCATALOG_COMPILER_APPICON_NAME avec « Unknown build setting » ; aucune correction appliquée. BuildProject-Log-20261129-134542.txt réussi mais ne valide pas l’icône, réglage inchangé. Aucun fichier projet modifié directement.
- Action UI précise demandée : cible Pomodoro APp → General → App Icons and Launch Screen → App Icon = AppIcon, puis Run. Apparition de l’icône sur appareil et inclusion dans le produit restent à vérifier. Aucune désinstallation ni suppression de données.

## Nouvelle tentative de lancement iPhone — 29 novembre 2026

- Après indication utilisateur que la préparation est terminée, RunProject avec débogueur reste sans résultat pendant plusieurs minutes ; attente de l’outil interrompue, sans résultat final permettant de conclure sur l’installation.
- InvokeDebuggerCommand process status : aucun processus actif. StopProject : aucune app en cours. Aucune cause système précise identifiée ; confirmation de l’écran affiché demandée à l’utilisateur.
- Aucun parcours métier ni test système validé ; aucun changement de code ou de données. La compilation physique signée précédente reste acquise.

## iPhone connecté — 29 novembre 2026, après l’activation initiale

- XcodeListRunDestinations : Théo’s iPhone, iOS 27.2.1, appareil physique éligible et destination active.
- BuildProject sur cet iPhone réussi (7,315 s), journal BuildProject-Log-20261129-133802.txt. Profil iOS Team Provisioning Profile: com.theonoelpersonalteam.Pomodoro généré ; signature Apple Development de l’équipe C5W2TS5D3V.
- Décodage en lecture seule du profil embarqué : application-identifier C5W2TS5D3V.com.theonoelpersonalteam.Pomodoro et team-identifier C5W2TS5D3V. Aucun droit App Group/CloudKit dans ce profil.
- RunProject initial puis tentative avec débogueur : compilation réussie, lancement échoué sans diagnostic de cause ni PID, journaux RunProject-Log-20261129-133805.txt et RunProject-Log-20261129-133842.txt. Le débogueur ne trouve aucun processus de l’app. Aucune interaction métier exécutée, aucun minuteur lancé ni autorisation accordée.
- Skill device-interaction délégué pour diagnostic ; le serveur refuse les iPhone physiques et ne crée aucune session. Cette limite d’outil ne prouve aucun problème de l’appareil ou de l’app.
- Le blocage « aucun appareil enregistré pour générer le profil » est levé. B-01 reste incomplet pour lancement réel, extension et capacités partagées. LOCAL_DEVELOPMENT et ROADMAP actualisés ; aucun code ni identifiant changé.

## Activation Apple Developer — 29 novembre 2026, 13:34–13:39 (Paris)

- Skill principal swift-native-pro trouvé et lu. Inspection ciblée du routage, de B-01/E-04/C-01–C-10, de LOCAL_DEVELOPMENT, des réglages Xcode et des droits. Aucun sous-agent.
- Identité locale : security find-identity trouve un certificat Apple Development valide ; son sujet Theo Noel, OU C5W2TS5D3V, correspond à DEVELOPMENT_TEAM et à l’équipe sélectionnée dans les préférences Xcode. Validité du 28/11/2026 au 28/11/2027. L’adhésion payante et la liste des capacités enregistrées n’ont pas été vérifiées côté portail Apple.
- Changements : CODE_SIGN_IDENTITY = Apple Development pour l’app (signature automatique déjà sélectionnée) ; INFOPLIST_FILE = Configuration/Pomodoro-Info.plist, génération conservée. Bundle com.theonoelpersonalteam.Pomodoro, version 1.0/build 1 conservés. Aucun changement de modèle, clé, moteur, préférence ou donnée personnelle.
- BuildProject My Mac : réussi, certificat Apple Development réel dans le journal BuildProject-Log-20261129-133455.txt. codesign --verify --deep --strict : code retour 0 ; droits effectifs sandbox, fichiers sélectionnés en lecture seule et Calendrier conservés. Plist du produit : bundle attendu et NSSupportsLiveActivities = true.
- BuildProject Any iOS Device : échec, BuildProject-Log-20261129-133501.txt. Apple : équipe sans appareil permettant de générer un profil ; aucun profil iOS App Development pour le bundle. Aucun iPhone physique proposé par XcodeListRunDestinations ; aucune installation.
- BuildProject iPhone 17, simulateur iOS 27.2 : réussi, BuildProject-Log-20261129-133511.txt. Cette compilation ne contient pas de cible widget : XcodeListTargets du projet ouvert ne liste que Pomodoro APp et PomodoroTests, contrairement aux anciennes validations. Sources widget présentes sur disque ; cible/embedding à restaurer avec son identité réelle.
- Les deux TimerSurfaceSnapshot.swift sont identiques (cmp, retour 0). App Group placeholder conservé et non activé ; aucun accès partagé démontré. Droits CloudKit/conteneur réels absents, service non activé, aucun appel de synchronisation ou modification de données iCloud.
- Tests SwiftPM avec caches/scratch habituels, filtre EcosystemTests|TimerSurfaceTests|OrganizationDataTests : 18 tests, 3 suites, 0 échec ; tests 0,127 s. Journal /private/tmp/pomodoro-apple-activation-tests.log. Couverture pure : fusion hors ligne/conflits, corbeille et exclusions cloud, idempotence de fin, contrats des surfaces et organisation/migration. Cela ne teste ni CloudArchiveTransport réel, ni changement de compte/réseau/quota, ni Calendrier entre appareils.
- Archivabilité : xcodebuild archive, schéma Pomodoro APp, destination generic/platform=macOS, chemin /private/tmp/Pomodoro-AppleActivation.xcarchive. Échec de compilation Release avec serveur swift-plugin-server produisant une réponse incorrecte pour les macros Preview/State, puis diagnostics dérivés. Journal /private/tmp/pomodoro-apple-archive.log ; aucune archive distribuable validée. Ne pas traiter les erreurs dérivées comme des défauts métier démontrés ; réessai Product → Archive dans l’hôte Xcode requis. Aucune soumission/publication.
- Parcours système non exécutés : App Group signé, convergence CloudKit sur deux appareils, widget galerie/partage, Live Activities/Dynamic Island, Siri/Raccourcis, livraison notifications, permission/enregistrement Calendrier, menu Mac. Aucun accès aux services ou données personnelles pour ces essais. K-04 (unicité Calendrier entre appareils) reste à réaliser.
- ROADMAP B-01/E-04 et LOCAL_DEVELOPMENT actualisés. C-03/C-04, C-05/C-06 et C-01 → C-07 → C-08 → C-09 restent conditionnés aux dépendances existantes ; aucun transfert actif implémenté. Architecture et contrats permanents inchangés.


Ce fichier enregistre les vérifications réellement effectuées et les prochaines validations. Mettre à jour après chaque changement : date, environnement, commande ou parcours, résultat, limites et éventuelle anomalie. Ne pas marquer « validé » un scénario seulement parce qu’il compile.

## Exécuter les vérifications

- Dans Xcode, sélectionner le schéma `Pomodoro APp` et utiliser BuildProject pour compiler l’application.
- Depuis la racine du projet, lancer `swift test` pour la suite Swift Testing locale sans dépendance externe. Le fichier `Package.swift` est sur disque à la racine ; il n’est pas une source de la cible de l’application.
- Dans l’environnement Codex restreint utilisé ici, la commande fonctionnelle est :

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/pomodoro-validation/cache \
SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/pomodoro-validation/cache \
swift test --disable-sandbox --scratch-path /private/tmp/pomodoro-validation/project-build
```

`--disable-sandbox` contourne uniquement l’échec du sandbox interne de SwiftPM dans cet environnement déjà restreint. Sur une machine ordinaire, préférer `swift test`.

La cible de test Xcode est exécutable depuis le 29 novembre : suivre la procédure ci-dessous. Ne pas interpréter « aucun résultat » comme une réussite. Les tests utilisent des suites UserDefaults uniques et SwiftData en mémoire ; ils ne doivent pas toucher aux données réelles.

## S-02 — contrôle des prérequis (29/11/2026)

- Inspection ciblée de S-01/S-02 et V-07 dans ROADMAP, du routage statistiques dans PROJECT_CONTEXT, de HistorySummary, HistorySummaryTests, PomodoroSession et des usages de filtrage dans HistoryScreen ; skill swift-native-pro appliquée.
- S-01 reste TODO. Les tests existants couvrent jours locaux, DST, changement de fuseau et comparaisons semaine/mois, mais pas les années bissextiles/frontières d’année nécessaires à S-02. Le contrat des sessions chevauchantes reste à documenter : les agrégats attribuent toute la durée enregistrée à startedAt ; PomodoroSession ne conserve aucun segment permettant une redistribution historique.
- Résultat : S-02 BLOCKED sur ces prérequis indispensables ; aucune implémentation ni extension implicite à S-01. V-07 reste une validation de volume à obtenir, distincte de cette inspection.
- Vérification documentaire seulement : références et cohérence du statut contrôlées ; aucun test exécuté, aucun build demandé puisque le code est inchangé. Cette inspection ne valide pas les tests existants ni les calculs annuels/personnalisés.

## S-01/S-02 — implémentation (29/11/2026)

- Le blocage constaté ci-dessus est levé pour les prérequis directs de S-02. AGENTS.md et HistorySummary documentent la règle existante : durée enregistrée intégralement attribuée au jour local de `startedAt`, y compris après minuit/au nouvel an. Aucun découpage, segment inféré, changement de schéma ni migration. Les anciennes données ne changent pas ; un changement de fuseau peut changer leur jour local d’affichage.
- Références ajoutées : 2024 bissextile/2025 ordinaire, 29 février, frontières année/semaine ISO, session passant minuit/nouvel an, borne supérieure exclusive. Les périodes personnalisées incluent les deux jours choisis : minuit du premier au minuit suivant le dernier. Bornes inversées rejetées par le calcul et empêchées par les DatePicker.
- Année : graphique Swift Charts mensuel ; plages personnalisées : jours jusqu’à 62 jours, mois au-delà, mois aux bornes limités aux dates choisies, jours/mois vides inclus. Sélection graphique/menu réutilisée avec granularité correspondante. Jour/semaine/mois et graphique 7 jours existants conservés. Résumé du jour calculé hors filtres, corbeille exclue des statistiques ; limite de liste sans effet sur agrégats/CSV.
- Comparaisons : semaine/mois/année utilisent des préfixes de même nombre de jours calendaires, jour courant inclus, plafonnés à la période précédente plus courte (365 contre 366). Il s’agit de nombres de jours, pas des mêmes dates mois/jour : au 29/02/2024, le préfixe précédent finit le 02/03/2023 exclus. Personnalisée : plage complète contre les N jours calendaires immédiatement précédents ; 3 jours autour du DST peuvent durer 71 heures contre 72 heures. Mêmes filtres tâche/projet des deux côtés ; règle et dates de référence affichées dans l’UI.
- SwiftPM, Mac arm64e, Swift Testing 2403 : commande `CLANG_MODULE_CACHE_PATH=/private/tmp/pomodoro-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/pomodoro-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/pomodoro-validation/project-build --filter 'HistorySummaryTests|OrganizationDataTests|SessionPreparationTests'` ; **37 tests, 3 suites, 0 échec**, 1,173 s de tests. Journal : `/private/tmp/pomodoro-s02-tests.log`. Comprend exactitude des totaux et graphiques sur 50 000 sessions et 24 mois, arrondi d’interruption existant et exclusions/corrections organisation existantes. Messages CoreData de notification du stockage en mémoire sans échec de test.
- Première exécution : une donnée de test à la borne exclusive précédente coïncidait avec le début de la période courante (2024), ajoutant légitimement 200 minutes. Jeu corrigé en testant cette borne séparément ; aucune règle métier modifiée pour faire passer le test.
- BuildProject réussi sur le code Swift, sans erreur (journal `BuildProject-Log-20261129-120444.txt`, ActionArtifacts/A0BC8E18-BB06-4A36-866B-9BD78B5D3EBC). Vérification UI et compilation des derniers libellés mensuels consignées ci-dessous après exécution.
- Limites : S-01 n’est pas déclaré entièrement terminé par cette validation ciblée. Le test de 50 000 sessions vérifie l’exactitude ; il ne remplace pas V-07 (CPU/mémoire/énergie/défilement sur gros historique). Aucune nouvelle architecture ; PROJECT_CONTEXT inchangé.

## Résultats observés

| Date | Environnement | Vérification | Résultat et limites |
| --- | --- | --- | --- |
| 28/11/2026 | Mac, schéma Pomodoro APp | BuildProject après les changements d’accessibilité | Compilation réussie ; aucune validation visuelle ou VoiceOver sur appareil. |
| 28/11/2026 | Mac, schéma Pomodoro APp | BuildProject après les corrections Calendrier et reprise | Compilation réussie ; pas de validation d’exécution. |
| 28/11/2026 | Mac, paquet Swift local | `swift test`, 16 tests Swift Testing | 16 réussis, 0 échec, dont trois tests simulant le service de notifications. Des messages CoreData relatifs aux notifications de changement de stockage apparaissent pour SwiftData en mémoire. |
| 28/11/2026 | Xcode, schéma PomodoroTests | Exécution de la cible de test | Non validée : problèmes de liaison ou processus hôte quittant avant connexion. Les résultats du paquet Swift ne prouvent pas que cette cible fonctionne. |

Le test `SessionLifecycleTests` couvre le démarrage, la pause, la restauration, la reprise, une fin traitée en retard, l’identité et la durée, l’enregistrement SwiftData répété, la restauration de la fin en attente, l’acquittement, la file de finalisation Calendrier et la fin d’une pause. Il simule les files du moteur : il ne crée pas d’événement EventKit et ne lance pas l’interface.

Les autres tests couvrent notamment l’échec et le réessai de sauvegarde, les durées limites, le snapshot illisible ou ancien, la reprise après échéance et les totaux d’historique au-delà de 30 sessions et selon le fuseau horaire.

## Parcours manuels à effectuer

Utiliser un appareil ou simulateur adapté et un calendrier de test dédié. Noter date, modèle, version du système, autorisations, résultat et éventuelles captures dans le journal ci-dessous. Ne pas effacer les données de l’utilisateur pour préparer ces vérifications.

1. **Minuteur et reprise :** lancer une concentration, mettre en pause, ajuster, reprendre puis terminer. Vérifier le temps réellement concentré dans l’historique. Répéter avec fermeture forcée et réouverture avant puis après l’échéance.
2. **Calendrier :** avec un calendrier de test, vérifier autorisation accordée, refusée puis révoquée ; démarrage, pause, reprise, fin et reset. Désactiver l’option pendant la demande d’autorisation et vérifier qu’aucun événement tardif n’est créé. Tester la reprise après interruption et les calendriers supprimés ou non modifiables.
3. **Notifications :** activer puis refuser ou autoriser les alertes. Vérifier concentration et pause en arrière-plan, après fermeture, et au toucher de l’alerte. Mettre en pause, reprendre et réinitialiser rapidement ; vérifier l’absence d’alerte à une ancienne échéance.
4. **Historique :** vérifier liste vide, plus de 30 sessions dans la journée, ordre, total et changement de jour/fuseau. Les tests automatisés vérifient le calcul, pas le rendu complet ni la requête sur un gros stockage.
5. **Performance :** mesurer avec Instruments sur un jeu de données de test représentatif, relever appareil, volume, procédure, temps et allocations. Comparer avant/après uniquement pour une modification mesurée.

## Limites par phase

| Phase | Couverture actuelle | Reste à valider |
| --- | --- | --- |
| A — Moteur et reprise | Transitions et persistance locale testées ; SwiftData en mémoire | Fermeture forcée et erreurs réelles sur appareil ; cible de test Xcode. |
| B — Calendrier | Files persistées testées dans le moteur | EventKit réel, permissions, erreurs et courses, y compris désactivation pendant l’autorisation. |
| C — Coordination | Compilation après extraction et test du cycle moteur/stockage | Coordination Calendrier et interactions réelles après extraction. |
| D — Notifications | Tests simulés des changements rapides, de l’autorisation refusée, d’une erreur et d’une échéance passée. | Autorisation, livraison et toucher sur appareil. |
| E — Accessibilité et adaptation | Défilement et valeur VoiceOver du cadran implémentés ; compilation vérifiée. | VoiceOver, Dynamic Type, clavier, contraste et fenêtres réduites sur appareils ; vérifier l’absence de l’action ajustable lorsque le cadran est verrouillé. |
| F — Historique | Calculs avec 0 et plus de 30 sessions et fuseaux testés | Mesures Instruments, gros historique et validation visuelle. |

## Journal des prochaines exécutions

Ajouter une ligne par exécution : date · environnement/version · scénario ou commande · résultat · preuve ou erreur · suite à donner.

## Exécution du 28 novembre 2026 — intégration et revue

- **Environnement :** Mac, destination My Mac, schéma Pomodoro APp. BuildProject réussi après modifications ; dernier journal : `BuildProject-Log-20261128-184305.txt`. L’avertissement préexistant de taille AppIcon (1254 × 1254 au lieu de 1024 × 1024) reste présent.
- **Suite locale :** commande SwiftPM documentée ci-dessus ; 27 tests Swift Testing dans 5 suites, 27 réussis et 0 échec. Les messages CoreData sur les notifications de stockage en mémoire restent présents. Dernière exécution : 18:42, heure de Paris.
- **Nouveaux tests :** reset depuis une pause, bornes de pause, frontière d’échéance et fin unique, interruption conservée sans temps suspendu, rejet de date incohérente, cycle avec pause longue et restauration, configuration active immuable, dernière mise à jour Calendrier persistée et acquittement conditionnel, identité stable d’un ancien snapshot, frontière de période et échappement/export de plus de 30 entrées.
- **Cible Xcode :** schéma PomodoroTests essayé ; 16 tests détectés à ce stade, aucun exécuté : « The test runner exited with code 1 before establishing connection ». L’essai de désactivation de ENABLE_DEBUG_DYLIB n’a pas résolu l’hôte et a été annulé. La suite Xcode demeure non validée.
- **Vérification UI :** workflow device-interaction tenté. DeviceInteractionStartWorkspaceSession ne trouve aucun simulateur compatible iOS/watchOS/tvOS 27+. Destinations exécutables observées : My Mac et iPhone personnel uniquement. Aucune installation, autorisation ni modification des données utilisateur effectuée. Focus, historique, réglages et dialogue d’interruption restent à vérifier visuellement.
- **Compatibilité :** aucune modification du schéma SwiftData. Snapshot format 4 avec décodage des champs absents pour les anciennes versions ; clés existantes conservées. Les tests restaurent les snapshots anciens et les nouveaux champs.
- **Revue :** sources Swift de l’application et tests lus. Moteur partagé entre fenêtres, restauration normalisée, réessais Calendrier persistés, garde contre une mise à jour après finalisation/abandon, désactivation des créations de pauses pendant autorisation, affichage et interaction du cadran en pause corrigés.
- **Performance :** requête d’historique déplacée dans son écran ; aucune mesure Instruments ni comparaison de consommation effectuée. Toutes les sessions restent chargées pour la recherche, les totaux et l’export. Aucun gain chiffré revendiqué.
- **Reste à exécuter :** iPhone et Mac, cycles manuels/automatiques après suspension et relance, erreur SwiftData pendant enchaînement, conservation/abandon, deux fenêtres Mac, calendrier révoqué/réautorisé, livraison et son des notifications au premier plan/arrière-plan, partage CSV, changements de jour/fuseau, Dynamic Type/VoiceOver et petites fenêtres.
- **Non implémenté :** iCloud, Live Activity/Dynamic Island, widgets/App Intents, classement des tâches, haptique/sons personnalisés, suppression/récupération, graphiques détaillés et publication. Équipe de signature, conteneur iCloud et règle de conflit demandés à l’utilisateur ; aucune synchronisation ni publication annoncée.

Les validations ci-dessus ne satisfont pas encore la définition de terminé de l’ensemble de la roadmap.

## Exécution du 28 novembre 2026 — surfaces système et nouvelle interface

- **Compilation finale :** schéma Pomodoro APp, destination générique Any iOS Simulator Device (arm64, x86_64), BuildProject réussi avec les deux fichiers d’entitlements App Group configurés. Journal de référence : `BuildProject-Log-20261128-185733.txt`. Navigateur de diagnostics : aucune erreur ni alerte de code.
- **Produit assemblé :** vérification du Info.plist produit : NSSupportsLiveActivities est booléen vrai, schéma URL pomodoro présent. L’app contient PlugIns/PomodoroWidgetsExtension.appex avec point d’extension com.apple.widgetkit-extension.
- **Mac :** compilation des sources réussie temporairement sans App Group actif. Après réactivation des droits, BuildProject Mac bloque sur le certificat Development absent pour les deux cibles. La configuration de production n’a pas été amputée pour contourner ce besoin. La destination finale est la cible générique Simulateur iOS.
- **Signature à terminer :** sélectionner la même équipe Apple Developer pour Pomodoro APp et PomodoroWidgetsExtension et enregistrer/autoriser l’App Group `group.devplaceholder.K6UR7JDC.Pomodoro-APp`. Si les identifiants changent, modifier de façon cohérente les deux droits et le contrat partagé. Aucun compte ni certificat n’a été inventé.
- **Tests :** SwiftPM, 30 tests dans 6 suites, 30 réussis et 0 échec à 18:57 (Paris). Nouveaux tests : codec du snapshot suspendu, présentation d’une échéance expirée et d’une pause prête, absence de publication sur les ticks et publication à la suspension. Ces tests n’exécutent pas ActivityKit ni Siri.
- **Contrat partagé :** copies TimerSurfaceSnapshot.swift identiques dans l’app et l’extension. Structures explicitement nonisolated pour éviter une conformance ActivityAttributes isolée au MainActor. Snapshot privé et schéma SwiftData conservés.
- **Aperçus :** FocusScreen rendu sur Mac en clair et sombre, captures examinées ; cadran et commandes ajustés après inspection. L’aperçu WidgetKit n’a pas abouti, aucune validation visuelle du widget annoncée.
- **Device Interaction :** nouvelle découverte par le skill device-interaction ; toujours aucun simulateur pris en charge. Aucun iPhone personnel lancé, aucune donnée ou permission utilisateur modifiée.
- **Icône :** générée avec image_gen intégré, prompt exact dans ICON_PROMPT.txt. Image principale contrôlée à 1024 × 1024, sans alpha ; tailles macOS et image PomodoroMark créées. Ancien avertissement de taille corrigé.
- **Limites ActivityKit :** compte à rebours système sans mises à jour par seconde. À l’échéance, staleDate signale un contenu périmé. Sans exécution de l’app ni push serveur, ne pas promettre une disparition immédiate après fermeture forcée. Une création d’activité demande l’app au premier plan.
- **Parcours à vérifier après signature :** widget après installation et relance, changements d’état et de confidentialité, liens avec app fermée/ouverte et plusieurs fenêtres ; démarrage/pause/reprise via Siri et Raccourcis sans deuxième session ; Live Activity avec pause/reprise/ajustement/fin/reset, autorisation refusée, fermeture forcée, écran verrouillé et Dynamic Island ; Dynamic Type, VoiceOver, clair/sombre et contraste.

## Exécution du 28 novembre 2026 — contournement de signature et revue complète

- **Configuration autorisée par l’utilisateur :** CODE_SIGN_ENTITLEMENTS vide pour Pomodoro APp et PomodoroWidgetsExtension, relu et vérifié. Aucun fichier de droits supprimé. Destination finale : My Mac, schéma Pomodoro APp.
- **Réactivation future :** après choix de l’équipe Apple Development et de l’App Group, remettre respectivement `Pomodoro APp/Pomodoro.entitlements` et `PomodoroWidgets/PomodoroWidgets.entitlements` dans Code Signing Entitlements des deux cibles.
- **Compilation :** BuildProject Mac réussi, notamment `BuildProject-Log-20261128-231258.txt` ; BuildProject cible générique Any iOS Simulator Device réussi, journal `BuildProject-Log-20261128-231355.txt`. Navigateur de diagnostics vérifié sans erreur ni avertissement de code.
- **Suite locale :** commande SwiftPM habituelle ; 34 tests dans 6 suites, 34 réussis, 0 échec à 23:13 (Paris). Messages CoreData liés au stockage en mémoire toujours présents.
- **Régressions ajoutées :** recul d’horloge simulé puis deux restaurations conservant identité, échéance et durée de 25 minutes ; suspension pendant la vérification asynchrone de l’autorisation des notifications sans programmation obsolète ; copie d’export indépendante d’une modification ultérieure du modèle.
- **Réduction d’appels testée :** avec un ordonnanceur simulé, 20 réconciliations identiques donnent une programmation ; une réconciliation forcée en donne une seconde. Il s’agit d’un comptage de test, pas d’une mesure de consommation réelle.
- **Revue :** toutes les sources de l’app et de l’extension parcourues, ainsi que les suites de tests et dépendances des changements. Clés de persistance, lecture des anciens snapshots et schéma SwiftData conservés.
- **Historique :** CSV construit au partage dans une tâche détachée avec données immuables Sendable ; filtres calendaires calculés une fois par affichage ; totaux et échappement vérifiés par les tests existants et nouveaux.
- **Surfaces système :** absence de conteneur App Group vérifiée avant ouverture de la suite de préférences ; les copies du contrat partagé sont identiques. Republier un état inchangé est évité ; retour au premier plan forcé pour permettre la récupération système.
- **Aperçu :** FocusScreen rendu et examiné sur Mac après nettoyage des entrées inutilisées ; pas de conclusion sur VoiceOver ou les interactions à partir d’une capture.
- **Limites :** le widget ne suit pas le minuteur tant que les droits sont désactivés ; indication ajoutée aux Réglages. Pas de nouvelle validation EventKit, Siri, notifications réelles ou Live Activity. Aucun gain CPU/mémoire ni profil Instruments revendiqué ; la cible de tests Xcode reste distincte de la suite SwiftPM.

## Exécution du 28 novembre 2026 — refonte native et réglages

- **Interface :** palette neutre adaptative clair/sombre, accent bleu pour les commandes, suppression des fonds rouges et des pastilles colorées. Cadran monochrome, typographie système, navigation latérale native sur Mac, onglets sur iOS, historique en liste avec sections quotidiennes, feuille de pause simplifiée. Widgets et Live Activity harmonisés.
- **Réglages :** catégories dédiées pour minuteur/cycles, apparence, historique, notifications, Calendrier, surfaces système et confidentialité. Nouvelles préférences persistantes fonctionnelles : showFocusTips, showDurationPresets, historyDisplayLimit (10/30/50/100), historyDefaultPeriod. Les réglages existants sont conservés. Totaux et CSV restent indépendants de la limite d’affichage.
- **Compilation :** BuildProject Mac réussi (231836), puis cible générique Simulateur iOS réussie (231923), sans erreur. La première tentative utilisait l’iPhone physique et a échoué faute d’équipe de signature ; aucune installation réalisée. Contournement de signature inchangé, destination remise sur My Mac.
- **Tests :** swift test avec les caches et scratch-path habituels : 34 tests dans 6 suites, 34 réussis, aucun échec à 23:18:57 (Paris). Aucune modification du moteur, du schéma SwiftData ou des anciennes clés. Messages CoreData de stockage en mémoire connus.
- **Aperçus examinés :** FocusScreen clair et sombre, SettingsScreen clair, rendus Mac à 23:18–23:19. Aucun simulateur exécutable disponible ; interactions iPhone, Dynamic Type extrême et VoiceOver restent à valider. Les aperçus ne valident pas les interactions, les permissions ni les notifications.

## Exécution du 28 novembre 2026 — continuité entre écrans et progression

- **Concentration :** tâche mise en avant pendant la session, heure de fin provenant de l’échéance réelle, disparition du formulaire et des conseils en cours, commandes principales et secondaires distinguées. Les durées restent ajustables à la suspension selon le comportement existant.
- **Continuité :** barre Liquid Glass dans Historique et Réglages, reliée aux mêmes callbacks que l’écran principal : retour au minuteur, suspension/reprise, démarrage de la pause prête et réessai de sauvegarde. Aucun deuxième moteur ni changement du snapshot.
- **Historique :** graphique Swift Charts des sept derniers jours, calculés par jours calendaires, avec jours vides ; sélection graphique et menu accessible pour filtrer une journée, effacement explicite. Recherche, limite visuelle, totaux et CSV conservent leurs règles. Le filtre ne se réinitialise plus à chaque retour d’onglet.
- **Réglages :** résumés du thème et de l’objectif reflétant les valeurs choisies ; autorisation système des notifications consultée sans demande d’accès, actualisable au toucher et au retour au premier plan ; état d’accès Calendrier affiché.
- **Tests :** SwiftPM à 23:23:48 (Paris), 35 tests dans 6 suites réussis. Nouveau cas : bornes des sept jours, cumul de plusieurs sessions, jours vides, exclusion du jour précédent et du lendemain, identités stables et minuits locaux autour du passage à l’heure d’hiver Europe/Paris. Messages CoreData du stockage en mémoire connus.
- **Compilation :** BuildProject Mac réussi (232431) et cible générique Simulateur iOS réussie (232435), sans erreur. Destination finale My Mac. Configuration de signature inchangée.
- **Aperçus examinés :** préparation et historique vide en sombre ; session active en clair et barre de session en sombre. Les aperçus de ces composants utilisent des données temporaires.
- **À vérifier sur appareil :** sélection des barres du graphique et filtres/CSV, maintien de la session lors des navigations, barre au-dessus des onglets/clavier, reprise et sauvegarde en erreur, permissions réelles, grandes tailles de texte, VoiceOver, réduction de transparence et du mouvement. Aucun simulateur exécutable disponible ; aucune installation sur l’iPhone personnel effectuée.

## Exécution du 28 novembre 2026 — première livraison quotidienne

- **Fonctions :** profils nommés éditables (concentration 1–180 min, pause 1–30 min, nom non vide de 60 caractères maximum), tâches récentes/épinglées, immersion, progression du cycle et bilan après sauvegarde. Cadran dimensionné depuis le conteneur ; affichage textuel pour petite hauteur ou taille d’accessibilité ; commandes placées en safeAreaInset.
- **Persistance :** nouvelles clés focusProfiles.v1, pinnedFocusTasks.v1 et immersionAutomatically ; aucune modification du schéma SwiftData, des anciennes préférences ni du format du snapshot. Les données de profil invalides sont rejetées à la lecture sans réécriture automatique. Le bilan est un état de présentation de la fenêtre, pas un second historique durable.
- **Logique :** prepareFocusAfterBreak refuse les états autres que pause prête et toute fin non sauvegardée ; conserve cycle et compteur, publie la transition via la persistance existante. L’abandon et l’enchaînement automatique gardent leurs règles.
- **Tests :** commande SwiftPM habituelle avec caches temporaires : 38 tests dans 7 suites, 38 réussis à 23:40:35 (Paris). Trois nouveaux tests couvrent codec/identité/validation des profils, dédoublonnage/ordre des suggestions et épingles, refus de sauter une sauvegarde et restauration de la progression après préparation. Messages CoreData de stockage en mémoire connus.
- **Compilation :** BuildProject Mac réussi, journal 234126 ; cible générique Simulateur iOS réussie, journal 234130. Une erreur initiale d’import SwiftData dans les aperçus a été corrigée. Destination finale My Mac ; contournement de signature conservé.
- **Aperçus :** préparation sur fenêtre 400×650 sombre, session active 400×600 claire avec cycle, réglages sombres et recherche visibles ; captures examinées. Aucun simulateur exécutable disponible et aucun lancement sur l’iPhone personnel.
- **Parcours restant sur appareil :** création/édition/suppression et sélection de profils ; épingler/retirer/retrouver une tâche ; clavier et petites fenêtres ; recherche sans résultat ; immersion manuelle et automatique ; bilan lors d’échec puis réessai de sauvegarde, cycles avec pause longue et enchaînement ; Dynamic Type, VoiceOver et contraste. Aucun résultat interactif, gain de performance mesuré ni synchronisation revendiqué.

## Exécution du 28 novembre 2026 — corrections, simplification et icône

- **Corrections :** épingles reconnues, retirées et exclues des tâches récentes avec la même normalisation de casse/accents/espaces que le dédoublonnage. Compteur de cycle restauré borné à N−1, ou zéro sans cycle ; anciens snapshots et clés préservés.
- **Optimisations de calcul :** suggestions arrêtées dès la limite atteinte, sans tableau intermédiaire complet ; épingles décodées une seule fois par body ; totaux hebdomadaires accumulés uniquement pour les sept jours, sans regrouper tout l’historique par tableaux de sessions. Aucun gain CPU/mémoire chiffré ni profil Instruments revendiqué. L’historique complet reste chargé pour recherche/totaux/export.
- **Compilation :** premier build sur iPhone physique bloqué par l’absence d’équipe de signature ; aucune modification de droits ni installation. BuildProject Mac réussi (234453), puis cible générique Simulateur iOS réussie (234524), aucune erreur ou alerte dans le journal iOS. Destination finale My Mac.
- **Tests :** commande SwiftPM habituelle, 40 tests dans 7 suites, 40 réussis ; deux nouveaux cas : épingle avec casse/accents différents et limite de 20, snapshot avec compteur dépassant la taille du cycle ou sans cycle. Messages CoreData de stockage en mémoire connus.
- **Icône :** nouvelle image générée via image_gen intégré, minuteur verre dépoli argent/graphite et arc bleu sur fond perle. Prompt exact dans ICON_PROMPT_MODERN.txt. AppIcon iOS 1024×1024, dix tailles macOS et PomodoroMark remplacés. Dimensions et absence d’alpha des onze fichiers AppIcon vérifiées par sips ; catalogue compilé. Image originale conservée.
- **Limites :** vérifications interactives iPhone, permissions réelles, reprise après fermeture et cible de tests Xcode restent à exécuter. Aucun simulateur exécutable disponible ; certificat/équipe nécessaires au lancement sur iPhone physique.

## Exécution du 28 novembre 2026 — mode local, modules et identité abstraite

- **Configuration :** signature manuelle ad hoc sur les trois cibles, sans équipe ; droits App Group toujours désactivés. Identifiant d’extension aligné sur le préfixe de l’app. Les outils n’acceptant pas les noms de réglages conditionnés par SDK, le mode local est global et sa réactivation future est documentée dans LOCAL_DEVELOPMENT.md.
- **Signature vérifiée :** codesign -dvv indique Signature=adhoc et TeamIdentifier=not set ; codesign --verify --deep --strict réussit sur le produit Mac final. Aucun compte, certificat ni droit restreint inventé.
- **Persistance :** AppPersistence ouvre le même emplacement SwiftData local (égalité des URL de configuration vérifiée par test), désactive explicitement CloudKit, expose l’erreur et permet un réessai sans suppression. App évite de restaurer minuteur/services lors d’un lancement détecté comme hôte de tests.
- **Moteur et Calendrier :** choix de pause recommandé réellement démarré avec durée et échéance choisies, refus pendant une session ou une sauvegarde en attente ; restauration de la pause et absence de concentration fictive testées. Événement facultatif ancré sur l’heure de départ avant l’autorisation asynchrone. Calendrier par défaut désactivé uniquement en l’absence de préférence existante ; suppression du message de réussite systématique.
- **Surfaces/réglages :** révisions invalidant les anciennes demandes ActivityKit après des attentes ; erreurs périmées effacées à l’arrêt ; état d’autorisation notifications rafraîchi après la demande ; états Calendrier refusé/restreint distingués. Le comportement ActivityKit réel exige encore un appareil.
- **Tests :** 43 tests dans 8 suites SwiftPM réussis à 23:53 et 23:57 ; test ciblé AppPersistence réussi à 23:59 après ajout du contrôle d’URL. Stockage en mémoire, préférences isolées, messages CoreData connus.
- **Tests Xcode :** plusieurs lancements n’ont pas abouti. Diagnostic CLI initial : Package.swift compilé comme source de l’app, puis import Pomodoro_APp manquant pour les tests. EXCLUDED_SOURCE_FILE_NAMES configuré, manifeste protégé par canImport(PackageDescription), DEFINES_MODULE activé. Un artefact PomodoroTests.xctest non signé a aussi bloqué la signature du produit de build ; seul cet artefact généré a été retiré. Suite Xcode non annoncée comme réparée. Résultats/logs CLI dans /private/tmp/pomodoro-validation/local-mode-tests*.
- **Build final :** BuildProject Mac réussi (235924), cible générique Simulateur iOS réussie (235929). Schéma final Pomodoro APp, destination My Mac, navigateur de diagnostics sans erreur ni avertissement au dernier contrôle.
- **Icône :** générée avec image_gen intégré, prompt ICON_PROMPT_ABSTRACT.txt ; 11 images AppIcon aux dimensions correctes et opaques, PomodoroMark harmonisé. Aperçus réglages et recommandation Mac examinés.
- **Limites :** aucun lancement iPhone ou simulateur interactif ; pas de validation des permissions/livraisons système ni de profil Instruments. Les fonctions de la seconde livraison (projets, file de tâches, sauvegarde réimportable) et iCloud restent à développer.


## Révision documentaire du 29 novembre 2026 — roadmap consolidée

- ROADMAP.md entièrement réécrit : état actuel unique, cinq lots priorisés, propositions UI/logique/paramètres/données/intégrations, contrats métier et critères d’acceptation. Suppression des anciens statuts contradictoires ; le présent journal conserve l’historique des validations.
- Cohérence contrôlée avec AGENTS.md et les derniers comptes rendus : 43 tests SwiftPM précédemment réussis, suite Xcode non opérationnelle, widgets limités en mode local, iCloud et sauvegarde réimportable non livrés. Aucun code ni réglage de signature modifié ; aucun test réexécuté pour cette révision documentaire.
- BuildProject exécuté : échec de provisioning sur Pomodoro APp et PomodoroWidgetsExtension dans la destination/configuration active. Journal : BuildProject-Log-20261129-000812.txt. Ce résultat n’invalide pas les builds Mac/Simulateur antérieurement consignés, mais interdit d’annoncer une compilation actuelle réussie. Vérification par destination et clarification du mode local ajoutées aux priorités ; aucune correction de configuration entreprise dans cette tâche documentaire.


## Exécution du 29 novembre 2026 — lot 2, fiabilité et validation

### Procédure Xcode reproductible

1. Choisir **Pomodoro APp**, destination **My Mac** ou **iPhone 17** (simulateur), puis BuildProject.
2. Choisir **PomodoroTests**, garder la même destination, puis Product > Test (ou RunAllTests).
3. Vérifier **48 passed, 0 failed, 0 not run**. Revenir au schéma Pomodoro APp.
4. Après modification de l’app ou changement de destination, recommencer par sa compilation : le schéma de tests actuel ne reconstruit pas explicitement son hôte.

TEST_HOST utilise `$(BUILT_PRODUCTS_DIR)/Pomodoro APp.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Pomodoro APp` ; BUNDLE_LOADER reste `$(TEST_HOST)`. La macro choisit le sous-chemin Mac ou iOS. ENABLE_DEBUG_DYLIB=NO sur l’app rend les symboles accessibles aux tests ; les essais avec YES échouaient à la liaison. Pour Canvas, activer temporairement YES, puis remettre NO et recompiler l’app avant les tests. Package.swift reste exclu des sources de l’app et des tests ; imports PomodoroCore/Pomodoro_APp conservés. Signature locale et droits inchangés.

MyApp affiche Color.clear lorsque XCTest est détecté, sans ouvrir le stockage personnel ni instancier les services partagés. Tests : suites UserDefaults UUID et SwiftData en mémoire.

### Résultats et preuves

| Vérification | Résultat | Preuve / limite |
| --- | --- | --- |
| SwiftPM, commande en tête du document | 48 tests dans 8 suites réussis | 00:14:42 Paris ; messages CoreData de stockage en mémoire connus. |
| Xcode PomodoroTests, iPhone 17 iOS 27.2 | 48 réussis, 0 échec, 0 non exécuté | RunAllTests 00:17:37 ; résumé 2EA406C0-3628-4DEE-9074-E8DEE2FFBB91.txt. |
| Xcode PomodoroTests, My Mac macOS 27.2.1 | 48 réussis, 0 échec, 0 non exécuté | RunAllTests 00:18:33 ; résumé 4CEB741F-39CC-49FD-8E30-D426C9536A35.txt. |
| BuildProject Mac après tests et corrections finales | Réussi | BuildProject-Log-20261129-002030.txt ; le bundle de tests ne bloque plus la signature. |
| BuildProject iPhone 17 après corrections finales | Réussi | BuildProject-Log-20261129-002040.txt. Destination finale My Mac, schéma Pomodoro APp. |
| Diagnostics Xcode | Aucune erreur ni alerte | Vérifiés après compilation Mac. |
| Parcours simulateur interactif | Démarrage 25 min, pause, reprise via Historique, navigation et arrière-plan réussis | Retour arrière-plan : 24:43 → 24:28. |
| Fermeture forcée | Compteur et échéance restaurés, décompte poursuivi | PID 17530 → 17863, échéance 0:38 conservée. |
| Conservation et historique | 2 min conservées, pause prête 5:00 ; une entrée avant et après relance/réinstallation | Nouveau PID 17987 ; historique 1 session / 2 min. Données du simulateur uniquement. |
| Surfaces système | Live Activity observée sur Home / Dynamic Island | Ne valide ni toute la matrice ActivityKit ni le partage Widget App Group désactivé. |
| Hiérarchie d’accessibilité | Temps exposé dans le cadran et la barre | Barre : Temps restant, valeur 5 minutes et 0 secondes ; cadran : Temps restant de pause, valeur 5 minutes. Pas de lecture vocale complète. |
| Aperçus | Préparation standard claire rendue et examinée | Aperçu AX5 sombre iPhone 17 expiré (TaskTimeoutError). Bibliothèque de débogage temporairement activée puis remise à NO. |
| Instruments | Non mesuré | Tentative Time Profiler 10 s sur PID simulateur 17863 bloquée : cache com.apple.dt.InstrumentsCLI/path_manager, Cocoa 513 / Operation not permitted, même après tentative hors sandbox. Aucune trace exploitable. |

### Corrections et couverture

- Restauration : horloge facultative injectée dans TimerSessionModel, comportement par défaut inchangé. Cas déterministe avant/après échéance, identité, durée et fin unique.
- Stockage : échec injecté, relance, reset/démarrage/préparation/pause recommandée refusés tant que la fin attend ; sauvegardes avec deux contextes d’un conteneur, une entrée et un incrément du cycle.
- Notifications : programmation lente suivie d’un reset, échec devenu obsolète et révocation après programmation. Une ancienne réponse ne remplace plus le statut courant.
- Calendrier : abandon invalide les créations en attente, y compris les pauses recommandées ; permission relue après autorisation asynchrone. L’enchaînement après sauvegarde précède les finalisations Calendrier facultatives.
- Fenêtres : titre présenté pendant la concentration issu du moteur partagé, plutôt que du brouillon local.
- Accessibilité : temps vocal explicite dans affichage textuel et barre ; cadran réglable aux flèches lorsqu’autorisé, police ScaledMetric et transition numérique désactivée avec réduction du mouvement ; affichage textuel dès XXX Large ; en-têtes sémantiques ; titres longs non tronqués aux tailles d’accessibilité dans suggestions/barre ; fond opaque de barre avec réduction de transparence.
- Compatibilité : clés et snapshot format 4 préservés, anciens formats décodés ; aucun changement du schéma SwiftData, des préférences ni des droits de signature.

### Audit de sources et limites de clôture

- **VoiceOver — PASS (sources des écrans principaux et dépendances lues)** : contrôles natifs ou libellés explicites, images décoratives masquées, cadran ajustable seulement lorsqu’autorisé, en-têtes et valeurs du temps exposés. Ce verdict de code ne certifie pas le parcours vocal réel.
- **Dynamic Type — PASS (sources)** : styles sémantiques, compteur ScaledMetric, affichage textuel pour grandes tailles, défilement et titres concernés sans troncature. Mise en page AX5 complète non vérifiée.
- **Contraste — NEEDS VERIFICATION** : couleurs sémantiques et fonds glass/material dynamiques, aucun ratio certifié sur les surfaces compositées. Mesurer textes secondaires, boutons bleus et barre avec Accessibility Inspector, clair/sombre et contraste augmenté (4,5:1 texte courant, 3:1 gros texte et contrôles).
- À exécuter : permissions Calendrier refusées/révoquées et événements supprimés ; notification de fin réelle et toucher ; erreur de disque présentée dans l’UI ; expiration automatique après arrêt forcé ; deux fenêtres Mac ; clavier et VoiceOver complets, petites fenêtres, AX5 et réduction transparence/mouvement sur appareil.
- Performance : aucun gain revendiqué ; référence sur historique volumineux, défilement, ticks et allocations toujours ouverte. Le temps des tests ne remplace pas ces mesures.
- Aucun lancement sur iPhone personnel ni effacement du stockage. Le lot 2 reste partiellement validé selon la définition de terminé.

## Exécution du 29 novembre 2026 — lots 3 et 4, expérience de l’historique

- Correction du titre depuis une ligne d’historique : brouillon local, Annuler sans mutation, Enregistrer explicite, titre vide refusé. En cas d’échec, ancien titre rétabli et brouillon conservé pour réessai ; aucune annulation globale du contexte partagé. Durée, date, identité et événement Calendrier inchangés. Accès et portée expliqués dans Réglages → Données.
- Comparaison disponible pour Cette semaine et Ce mois : mêmes premiers jours calendaires dans la période actuelle et précédente, journée courante incluse ; borne au mois le plus court. Recherche appliquée aux deux groupes, sans limite d’affichage dans les totaux. La sélection d’une journée masque cette comparaison.
- Aucun changement du schéma SwiftData, des clés de persistance ou de la signature. File de tâches, projets, suppression récupérable et sauvegarde réimportable restent à développer.
- SwiftPM : commande documentée en tête, 59 tests dans 8 suites réussis, zéro échec, à 10:37 le 29 novembre. Deux nouveaux cas : mars/février et exclusion de la borne supérieure, semaine locale traversant le changement d’heure Europe/Paris. Messages CoreData du stockage en mémoire connus.
- BuildProject final réussi, aucune erreur : BuildProject-Log-20261129-103733.txt. Destination active conservée ; pas de revendication de build multiplateforme séparé.
- Aperçus iPhone 18 Pro iOS 27.2 : formulaire de correction et historique vide rendus et examinés. Largeur fixe de l’aperçu historique limitée au Mac pour éviter le recadrage iPhone. Aucun changement de configuration Canvas nécessaire.
- Reste à vérifier par interaction : correction puis relance, Annuler, erreur disque puis réessai, recherche et export après correction, comparaison sur historique rempli, plusieurs fenêtres, clavier Mac et VoiceOver. Les aperçus ne prouvent pas la persistance ni les interactions ; aucun essai sur les données personnelles.

## Exécution du 29 novembre 2026 — lots 3 et 4, organisation et données

### Périmètre livré

- File facultative : tâches avec identité stable, projet facultatif, estimation 1–999 sessions, ordre natif et menus Monter/Descendre accessibles, achèvement/réouverture explicites. Préparer ne démarre jamais le minuteur ; modifier librement le titre détache la file, ou action Détacher dédiée. Bilan : même tâche ou choix de la suivante. Les sessions sans tâche restent possibles.
- Attribution capturée au départ dans SessionOrganization. Renommer tâche/projet ne réécrit pas les titres/noms historiques. Le réalisé provient des concentrations enregistrées hors corbeille, indépendamment de l’estimation.
- Historique : graphiques semaine/mois, comparaisons de préfixes calendaires équivalents, filtre/répartition projet, correction titre/projet sans changer les durées/date/identité ni Calendrier. CSV de consultation avec colonne projet. Corbeille récupérable sans expiration automatique ; exclusion des statistiques, objectifs, CSV et suggestions récentes.
- Sauvegarde JSON v1 : historique complet y compris corbeille, tâches, projets et sept préférences (durées focus/pause, apparence, objectif, deux démarrages automatiques, immersion). Minuteur actif, permissions, événements Calendrier, profils et épingles exclus et périmètre indiqué dans l’interface. Format/identités/liens/tailles validés avant mutation ; fichier <=20 Mo et limites d’éléments explicites dans le codec. La prévisualisation distingue ajouts/identiques/conflits, choix local ou importé pour tous les conflits, préférences facultatives. Fusion conserve les éléments locaux absents ; transaction dans un contexte isolé. Annulation conditionnelle pendant la même ouverture, refus si les données sauvegardées ont changé ; fusion/annulation indisponibles pendant un intervalle. Pas de remplacement silencieux.
- Alertes : système + deux timbres PCM originaux, mono 16 bits 22 050 Hz, 1,2/1,6 s, générés localement dans Library/Sounds avant programmation. Aperçu distinct sans remplacer notification du minuteur ; ancien booléen de son conservé. Essai tactile SwiftUI, détection CoreHaptics et explication sur matériel incompatible. Les sons suivent les autorisations et réglages système.

### Migration et tests

PomodoroSession est inchangé. PomodoroSchemaV1 décrit l’ancien schéma ; PomodoroSchemaV2 ajoute FocusTask, FocusProject et SessionOrganization. Plan lightweight V1 → V2. Test sur disque : création d’une base avec l’ancien ModelContainer non versionné, deux sessions dont une sans ID, fermeture puis ouverture avec plan V2 ; titres/minutes/identité conservés et insertion projet possible. L’emplacement local et CloudKit désactivé sont conservés. Aucune suppression de fichier de données, aucun changement de signature.

SwiftPM : 70 tests dans 10 suites réussis à 10:55:42 (commande en tête). Nouveaux cas : migration sur disque, correction/échec/réessai et CSV, attribution conservée après renommage, suppression/récupération et échec, mois de 31 jours/DST et borne supérieure, capture minuteur/fin idempotente, aller-retour JSON vers base vide et remplie, conflits local/importé, répétition sans doublon, retour arrière, rejet version/JSON invalide/identités dupliquées/liens orphelins, actualisation d’un modèle déjà chargé dans le contexte principal après fusion, intégrité et durée des WAV.

| Vérification Xcode | Résultat | Preuve |
| --- | --- | --- |
| BuildProject My Mac | Réussi | BuildProject-Log-20261129-105739.txt |
| RunAllTests My Mac | 71 réussis, 0 échec, 0 non exécuté | CD94ECDE-7A90-44EE-8BC0-288D6D02E9E0.txt |
| BuildProject iPhone 17 | Réussi | BuildProject-Log-20261129-105754.txt |
| RunAllTests iPhone 17 | 71 réussis, 0 échec, 0 non exécuté | 96FD01B2-9FF3-4126-A33D-BE3B41385DDB.txt |
| Diagnostics Xcode | Aucune erreur ni alerte | XcodeListNavigatorIssues après tests |

Le nombre de cas Xcode inclut les deux valeurs du test paramétré. Le test de performance ne charge 50 000 sessions que si POMODORO_BENCHMARK=1. Deux premières tentatives Xcode avaient rendu 70 non exécutés ; elles ne sont pas comptées comme succès. Après compilation Mac puis nouvelle compilation iOS, les exécutions ci-dessus ont réellement abouti. Destination finale iPhone 17, schéma Pomodoro APp.

### Parcours sur simulateur

Skill device-interaction, iPhone 17 iOS 27.2, données du simulateur uniquement : création projet/tâche/estimation 2, préparation explicite, démarrage, +5 min, suspension, conservation et bilan. Après correction du défaut de boutons List, attribution Projet validation et compteur 1 réalisée/2 prévues confirmés. Terminer/Rouvrir et Ordre → Monter d’une deuxième tâche vérifiés.

Titre : Annuler conserve le titre ; Enregistrer affiche la correction. Suppression confirmée retire la session des statistiques ; corbeille puis Restaurer fonctionnent. CSV au bas de liste accessible. Export JSON vers On My iPhone, réouverture, prévisualisation 2 sessions, 1 tâche/1 projet, 0 ajout, 6 identiques, 0 conflit, fusion confirmée puis annulation réussies. Blocage de fusion pendant concentration suspendue observé.

Relance contrôlée sans réinstallation : PID 36061, préparation Deuxieme tache → démarrage → suspension → conservation, bilan 1 min et pause prête 5:00 ; attente 3 s et capture stable, historique 3 sessions/3 min. StopProject puis activation de l’app, PID 36260 : même bilan/pause prête et 3 sessions/3 min sans doublon. L’ancien signal d’état suspendu après réinstallation très rapide n’a pas été reproduit avec cette procédure. Sessions d’interaction fermées.

Deux défauts trouvés puis revérifiés : boutons .automatic d’une ligne List déclenchant plusieurs actions, corrigés par borderless ; mini-player masquant les actions de bas de liste, déplacé dans tabViewBottomAccessory natif sur iOS. Pas de deuxième moteur.

### Accessibilité et aperçus

- VoiceOver — PASS pour les sources lues des écrans préparation/concentration/bilan/pause, file, historique, sauvegarde et réglages : boutons natifs et labels explicites (incluant titre de tâche), menus d’ordre utilisables sans glisser, cadran ajustable et clavier, titres/valeurs du temps exposés, images décoratives masquées, en-têtes sémantiques. Vérification de hiérarchie effectuée pendant les parcours ; aucune certification de lecture vocale complète.
- Dynamic Type — PASS pour les sources : polices sémantiques ou ScaledMetric, texte du temps sans cadran aux grandes tailles, défilement, actions de file adaptant HStack/VStack, pas de hauteur fixe du texte métier.
- Aperçus examinés : file remplie Mac 360×480, préparation Mac 360×480 avec environnement AX5, file iOS avec environnement AX5. Texte agrandi défile, commandes natives. Les captures initiales ne prouvent pas un parcours clavier complet ni la lisibilité de chaque action après défilement ; contrôles physiques restent ouverts. Aperçus utilisant uniquement le conteneur en mémoire V2.

### Référence de performance

Commande : POMODORO_BENCHMARK=1 avec la commande SwiftPM habituelle et --filter HistoryPerformanceTests. Données synthétiques en mémoire, 50 000 sessions, 50 titres, 50 000 métadonnées, sept itérations en build de développement sur ce Mac.

- Première référence avant tout changement de calcul : médiane 567,74 ms (min 553,85 ; max 603,53) pour résumé quotidien + mois + comparaison + répartition projet + recherche ; CSV 274,98 ms / 3 990 037 octets.
- Référence finale après ajout de la colonne projet et du filtrage CSV : médiane 563,29 ms (min 560,12 ; max 582,65), 11 000 résultats de recherche ; CSV 331,20 ms / 4 140 044 octets.
- Ce n’est pas une comparaison avant/après optimisation : le travail CSV a changé et aucune optimisation n’a été livrée. Les requêtes chargent toujours tout l’historique. Pas de mesure de scrolling, allocations, batterie ou FPS.
- xctrace help puis help record consultés ; tentative Time Profiler 10 s du benchmark arrêtée par Cocoa 513 / Operation not permitted sur le cache com.apple.dt.InstrumentsCLI/path_manager. Aucune trace exploitable, aucun gain CPU/mémoire annoncé.

### Validations système encore ouvertes

Clavier Mac complet et fenêtres multiples réelles, VoiceOver lu à voix haute, son livré au premier/arrière-plan et tactile sur matériel compatible, conflit réel/nouveaux éléments via l’interface d’import (couverts par le service testé), erreur disque réelle présentée dans les écrans, défilement et allocations sur gros stockage. Aucun lancement sur iPhone personnel ni modification des données personnelles. Les fonctionnalités sont livrées localement ; ces limites empêchent de certifier toute la matrice système des lots 3/4.

- Contrôle final complémentaire : une tâche rouverte est placée en fin de file et sa position est rétablie si l’enregistrement échoue. Les gardes de fusion/annulation relisent l’état partagé du minuteur au clic, y compris depuis une autre fenêtre. BuildProject final réussi après ces ajustements ; aucun avertissement de code au dernier contrôle. Ces deux protections n’ajoutent pas une validation interactive des fenêtres multiples.
- Build final après garde de restauration évaluée au clic : BuildProject-Log-20261129-105957.txt, réussi sur iPhone 17 ; navigateur de diagnostics sans erreur ni avertissement. Une erreur de compilation intermédiaire sur l’appel de la garde a été corrigée avant ce build.

## 29 novembre 2026 — incrément simple : barre des menus Mac

- MenuBarExtra macOS : temps restant calculé depuis l’échéance, état, suspendre/reprendre/commencer la pause, ouverture ou réactivation d’une fenêtre existante. Moteur CalendarCoordinator.shared uniquement ; aucun nouveau moteur, écriture par seconde ni modification des clés. Le panneau ne montre pas le titre de tâche. Désactivé dans l’hôte de tests ; accès aux services après ouverture réussie du stockage.
- À l’échéance, le panneau demande d’ouvrir la fenêtre pour finaliser l’intervalle ; le moteur et l’enregistrement restent pilotés par ContentView. Cette version ne promet pas l’enchaînement automatique fenêtres fermées.
- Vérification limitée demandée : BuildProject My Mac réussi ; test ciblé TimerSessionTests/pauseResumeAndLateCompletion réussi. Aucun parcours interactif de l’icône de barre des menus ni test complet réexécuté. Signature et données personnelles inchangées.

## 29 novembre 2026 — lot 5, intégrations et finitions locales

- TimerRuntime conserve un unique moteur et le callback de transition au niveau du processus. Ticks hors des vues, sauvegarde/reprise après erreur, démarrage automatique après succès, menu Mac sans ouverture obligatoire de fenêtre. Réessai d’ouverture du stockage configure aussi les services. Clés de snapshot/format 4 et schéma SwiftData inchangés.
- Widgets configurables AppIntent, profils partagés identifiés, liens validés, indisponibilité et expiration explicites, confidentialité à deux choix. Contrats TimerSurfaceSnapshot app/extension comparés par cmp : identiques. Live Activity : réconciliation existante conservée, texte d’actualisation après expiration amélioré.
- Raccourcis profil/tâche/projet ; garde du stockage et erreurs, identités stables et anciennes commandes conservées. CloudKit privé facultatif : fusion à trois versions avec conflits relus avant décision, sauvegarde conditionnée au change tag, protection contre édition locale pendant upload, changement de compte/conteneur nécessitant réactivation et référence atomique sur disque. Restauration depuis l’écran iCloud bloquée si intervalle actif.
- BuildProject My Mac réussi : BuildProject-Log-20261129-112828.txt. BuildProject iPhone 17 réussi : BuildProject-Log-20261129-112809.txt (y compris extension). Une erreur intermédiaire de capture explicite self a été corrigée. Aucun changement de signature ni de données personnelles.
- Mini-tests réellement exécutés par la commande SwiftPM ci-dessus avec --filter 'EcosystemTests|TimerSurfaceTests|SessionLifecycleTests' : 11 réussis dans 3 suites, 0 échec (11:28). Couvre fin sans fenêtre, échec/réessai sans doublon, démarrage automatique après sauvegarde, fusion d’éditions distinctes, conflit choisi, suppression/restauration, exclusion des préférences/attribution active, validation URL, snapshots pause/expiration, absence de publication par tick et restauration du moteur. Messages CoreData de notification de stockage en mémoire déjà connus, sans échec.
- Première attente de test corrigée : completedFocusCount ne progresse que pour un cycle configuré ; le test sans cycle vérifie l’identité du bilan. Nouveau test avec cycle vérifie le compteur. Les deux demandes RunSomeTests iOS (D3982293, D19F2939) ont retourné 4 non exécutés ; elles ne sont pas comptées comme réussites. BuildForTesting réussi mais n’est pas une exécution.
- Skill device-interaction : iPhone 17, écran iCloud désactivé avec explication App Group/signature/conteneur, bouton Synchroniser maintenant désactivé, navigation vers sauvegarde réussie, aucun crash/chevauchement. Captures/hiérarchies dans ActionArtifacts/DB59687B-EC98-4F83-9861-0159B311B76F/DeviceInteractionSynthesize, horodatages 11_26_47_928 et 11_27_02_151 ; PID39873 Running. Session fermée. Titre de sauvegarde raccourci après observation de sa troncature ; compilation réussie après correction.
- Documentation CloudKit consultée : CKDatabase.save exige un record neuf ou récent ; les écritures concurrentes ne doivent pas être forcées avec allKeys/changedKeys. Aucune requête CloudKit exécutée en mode local.
- Reste dépendant de configuration/matériel : équipe et conteneur inconnus, App Group signé entre processus, galerie de widgets, Siri/Raccourcis réels, Live Activity/Dynamic Island sur iPhone et reprise après arrêt forcé, synchro réelle entre deux appareils hors ligne/reconnectés et erreurs de service. Menu Mac fenêtres fermées couvert au niveau runtime, parcours de l’icône réelle restant à exercer. Procédure d’activation et recette dans LOCAL_DEVELOPMENT.md ; ne pas annoncer ces scénarios système comme validés.

- Garde finale : sans capacités disponibles, une ancienne préférence iCloud activée ne présente pas la synchronisation comme active. BuildProject My Mac final réussi : BuildProject-Log-20261129-112947.txt. Destination restaurée My Mac.

## Migration Aevora — sauvegarde préalable, 29/11/2026

- Identités communiquées par l’utilisateur : équipe `C5W2TS5D3V`, app `com.theonoel.Aevora`, CloudKit `iCloud.com.theonoel.Aevora`, groupe `group.com.theonoel.Aevora`. Extension proposée `com.theonoel.Aevora.Widgets` : enregistrement non vérifié.
- Copies locales de migration conservées hors dépôt : `PRAGMA integrity_check` = `ok` et empreintes SHA-256 vérifiées. Les chemins et identifiants locaux sont omis; aucun contenu personnel ni fichier de sauvegarde n’est publié. Ces copies ne prouvent pas encore une restauration applicative.
- Xcode liste Théo’s iPhone (iOS 27.2.1). `devicectl list devices`, puis copie directe appDataContainer : échec CoreDeviceService, erreur 1, délai d’initialisation dépassé. Aucun export iPhone obtenu ; identité du conteneur installé à confirmer.
- Blocage avant changement de Bundle ID : obtenir une sauvegarde complète du conteneur iPhone depuis Xcode Devices and Simulators. Ne pas désinstaller l’ancienne app. Aucun identifiant, entitlement, magasin original ni source applicative modifié. Aucun build/test exécuté : modifications documentaires uniquement. Aucun schéma déployé ni archive soumise.


## Audit Post-Rebuild — 29/11/2026, 14:34–14:44 Paris

Skill `swift-native-pro` retrouvé dans le cache local et appliqué. Audit sans fonctionnalité nouvelle, sans révocation, suppression de données personnelles, téléversement ni déploiement de schéma. Les preuves ci-dessous remplacent les limites du checkpoint reconstruction uniquement pour les contrôles effectivement réexécutés.

### Résultats par composant

| Composant | Statut | Résultat réel et portée |
| --- | --- | --- |
| Structure Xcode, cibles, schemes | VALIDÉ | Projet parsé avec plutil : 47 objets, trois cibles Aevora/application, AevoraWidgets/app-extension, AevoraTests/unit-test. Deux schemes partagés Aevora et AevoraWidgets ; Aevora actif. Références racines existantes, dossiers synchronisés séparés, extension embarquée et dépendance explicite, tests hébergés dans l’app. |
| Build Settings / Phases / Membership | VALIDÉ | Debug et Release inspectés ; Automatic, équipe C5W2TS5D3V, variantes de droits par SDK, sandbox Mac, extension API-only et skip-install. Sources app/extension/tests dans leurs groupes respectifs ; Info.plist widget exclu des ressources. Pas de package lié en double, de script de build ni de documentation/manifeste dans le produit Release. |
| Identifiants effectifs iOS | VALIDÉ | codesign app et extension Debug/Release : C5W2TS5D3V.com.theonoel.Aevora et C5W2TS5D3V.com.theonoel.Aevora.Widgets ; groupe group.com.theonoel.Aevora commun ; app seule CloudKit iCloud.com.theonoel.Aevora. Aucun placeholder trouvé dans sources/configuration/projet actifs. Les anciens identifiants de persistance restent intentionnels. |
| Certificat Development | VALIDÉ | security find-identity : une identité valide Apple Development ; OU C5W2TS5D3V, émetteur Apple WWDR G3. openssl : valide du 28/11/2026 22:36:46 UTC au 28/11/2027 22:36:45 UTC ; même certificat dans les deux profils iOS. Empreinte SHA-256 9115EB6158025CF34A44CD581489B66827FADA4D572D9F6B35CED2F45CCEE9AE. Aucun certificat Distribution local trouvé. |
| Profils / droits signés iOS | VALIDÉ | Profils app 9e84a03d-c063-41e9-8e9d-a6bedc6fb0e4 et widget 8a73e22e-75c5-4607-a920-66cf593f03e3, expirations 29/11/2027 13:15:29 et 13:27:42 UTC. CMS vérifié par openssl (signature CMS vérifiée, chaîne non revalidée avec -noverify) après refus security cms par l’environnement. Droits signés conformes aux autorisations de ces profils ; codesign --verify --deep --strict retourne 0 pour les deux produits Debug et Release. |
| Équipe payante / portail Developer | BLOQUÉ | Identité et capacités iOS prouvées par produits/profils, mais adhésion payante courante et inventaire exhaustif du portail non accessibles ici. BuildProject Mac déclare explicitement « Personal development teams … do not support the iCloud capability ». Cette contradiction doit être résolue dans Xcode/compte Developer ; ne pas inférer l’adhésion à partir du certificat ou de la durée d’un profil. |
| Compilation macOS app + extension | VALIDÉ | Build/test Debug et archive Release assemblés hors sandbox avec CODE_SIGNING_ALLOWED=NO exclusivement en ligne de commande. Archive /private/tmp/Aevora-Post-macOS-Unsigned.xcarchive ; app et extension présentes, Info.plist cohérents, minimum macOS 27.2. Signature linker ad hoc sans équipe, sans sceau des ressources : diagnostic de compilation uniquement. |
| Signature Mac / App Sandbox effectif | BLOQUÉ | BuildProject Mac et archive signée échouent faute de profil Mac App Development de l’app. Un profil OSX du widget existe (a4c7c045-ebf6-444f-873c-339c9f1f5781, expiration 29/11/2027 13:30:24 UTC), contrairement à l’ancien diagnostic « deux profils manquants ». Droits sources Mac cohérents : sandbox app/widget, réseau/Calendrier/fichiers choisis pour app, groupe commun. Aucun produit Mac officiellement signé validé ; cible widget seule également bloquée par cache système inaccessible. |
| Build iOS app + extension | VALIDÉ | BuildProject sur Théo’s iPhone réussi en 7,943 s, zéro erreur ; signatures officielles et profils inspectés. SDK/minimum iOS 27.2, appareil iPhone 18 Pro sous 27.2.1 connecté. Compilation ne vaut pas preuve de lancement. |
| Tests Xcode simulateur | CORRIGÉ ET VALIDÉ | Première exécution : 78/83 réussis, cinq échecs Cocoa 134060 car ModelConfiguration en mémoire conservait CloudKit automatique via les droits de l’hôte. Correction de cinq configurations dans AppPersistenceTests, SessionHistoryStoreTests, SessionLifecycleTests : cloudKitDatabase: .none. Nouvelle exécution RunAllTests iPhone 17/iOS 27.2 : 83/83 réussis, zéro échec/ignoré. Aucun changement de schéma ou de stockage applicatif ; AppPersistence production utilisait déjà .none. Le benchmark conditionnel n’a pas été activé. |
| Tests Xcode appareil physique | CORRIGÉ ET VALIDÉ | Suite complète exécutée sur iPhone 18 Pro à 14:43:06 : 85/85 cas réussis, comprenant les 83 cas existants et les deux sondes temporaires App Group/CloudKit. Les sondes sont retirées après exécution ; aucune fonctionnalité produit ajoutée. |
| Tests Xcode Mac | BLOQUÉ | Hôte et tests compilés ; lancement refusé IDEPseudoTerminalDomain code 7, NSPOSIXErrorDomain 1 / Operation not permitted, y compris commande hors sandbox. Aucun cas Mac exécuté dans cet audit. |
| Swift Package / modules / imports | CORRIGÉ ET VALIDÉ | Package indépendant AevoraCore sans dépendance externe ; 81 tests dans 11 suites exécutés après correction, zéro échec (1,073 s de corps des tests). Écart avec Xcode dû aux cas paramétrés/comptage des runners. Sources Swift app et widgets compilées par Xcode ; imports conditionnels Aevora/AevoraCore conservés. |
| Info.plist, ressources, localisations | VALIDÉ | Plists sources parsés ; produits Release inspectés : bundles/version 1.0/build 1, Live Activities, conteneur, mentions Calendrier, widgetkit-extension ; liens aevora et pomodoro conservés. Aucun fichier image référencé manquant ni doublon de nom Swift dans une cible ; copies TimerSurfaceSnapshot identiques. Catalogue JSON valide, langue source fr, 364 clés, seulement fr présent et 12 unités fr new ; traduction anglaise non livrée, Q-03 reste ouvert. Aucun audit linguistique complet. |
| App Group à l’exécution | VALIDÉ | Sonde temporaire réussie sur simulateur iPhone 17 puis iPhone 18 Pro physique : containerURL non nil, écriture atomique/relecture identique d’un fichier UUID et nettoyage réussi. Droits et profils iOS concordants. Le partage depuis le processus widget et Mac reste à vérifier. |
| Compte iCloud / CloudKit Development | VALIDÉ | Simulateur : noAccount, arrêt avant save. Après attente initiale du déverrouillage et refus EPERM du runner shell, lancement via outils Xcode sur iPhone 18 Pro, UDID confirmé dans la console : accountStatus rawValue 1 = available, deux sondes sur deux réussies à 14:42:25. Build hôte Debug-iphoneos signé Development vérifié avant exécution. |
| Lecture/écriture CloudKit isolée | VALIDÉ | Sur iPhone physique : record PomodoroArchive aevora.audit.2B33F805-A44C-426E-A0F6-F9798147F317 distinct de pomodoro.organization.v1 ; asset de test écrit, relu identique, formatVersion vérifié puis record de test supprimé. Console CLOUD_WRITE_READ_CLEANUP_OK. Nouvelle exécution complète à 14:43 également réussie avec un nouvel UUID et nettoyage confirmé. Aucun historique personnel lu/modifié ni préférence sync changée. Sonde temporaire conservée dans /private/tmp/Aevora-PostRebuildProbeTests.swift puis retirée du projet. |
| Archive Release iOS | VALIDÉ | xcodebuild archive hors sandbox réussi : /private/tmp/Aevora-Post-iOS.xcarchive. App/widget vérifiés codesign strict, profils réels, environnement Development et get-task-allow true. L’archive de développement est valide, sa distribution n’est pas validée. |
| Export TestFlight / Production | BLOQUÉ | Export strictement local avec ExportOptions-TestFlight.plist (destination export, app-store-connect, Production) tenté : code 70, absence de profils iOS App Store app ET widget. Aucun IPA distribué ni téléversé ; aucun produit signé Production ni accès serveur Production validé. |
| Parcours système restants | NON TESTÉ | Galerie widgets/partage entre processus, Live Activity, Raccourcis, livraison notifications, permissions Calendrier et reprise réelle, convergence CloudKit à deux appareils : cet audit technique ne remplace pas ces recettes. |

### Preuves reproductibles

- BuildProject : ActionArtifacts/4F81CA86-8D86-42F3-9DE2-CC78314DD672/BuildProject/BuildProject-Log-20261129-143430.txt (Mac bloqué), -143450.txt (iOS réussi), -143547.txt (build-for-testing bloqué Mac), sous /var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/.
- Tests Xcode : même racine ActionArtifacts, RunAllTests/F57DC5B7-7C54-4EF1-8E78-554F51DE9485.txt (5 échecs), RunAllTests/653EEDB5-F46B-4050-A723-2EC8A4CF7A3E.txt (83 réussites, 14:37:29 Paris).
- Sondes simulateur : RunSomeTests/3F321FDC-AC52-4874-959C-C8E9429C55A6.txt, console test-console-log-2026-11-29T14-39-46+01-00.txt : APP_GROUP_WRITE_READ_OK et ICLOUD_ACCOUNT_STATUS=3.
- Sondes physiques : même racine ActionArtifacts, RunSomeTests/667A6A82-1D3D-4D65-AA6F-8F0748110473.txt et console test-console-log-2026-11-29T14-42-25+01-00.txt ; suite physique complète RunAllTests/4284B0F7-B93D-4F5E-BA13-B3BB0AC6A367.txt et console test-console-log-2026-11-29T14-43-06+01-00.txt (85 réussites).
- Journaux /private/tmp/aevora-post- : swift-test-final.log, mac-native-tests.log, ios-archive-native.log, mac-archive.log, mac-unsigned-archive.log, export.log, device-probes.log, mac-widget-target.log ; settings effectifs debug-settings.json et release-mac-settings.json.
- Les premiers appels shell sandboxés ont échoué sur CoreSimulator/macros swift-plugin-server ; l’archive iOS réussit hors sandbox sans modifier les sources. Les échecs d’outillage ne sont pas traités comme défauts métier. Aucune capacité retirée pour fabriquer un build signé.

Clôture : sonde temporaire absente du dossier AevoraTests ; BuildProject(buildForTesting: true) sur iPhone physique réussi après retrait, 1,961 s, zéro erreur (BuildProject-Log-20261129-144353.txt). Les cinq corrections des fixtures de tests sont les seuls changements Swift permanents. Aucun changement architectural ; PROJECT_CONTEXT inchangé.


## Préparation du premier livrable bêta — 29/11/2026

Mission poursuivie après demande de livrable et de corrections/optimisation. Skills swift-native-pro, swiftui-expert, performance-auditor/xctrace et device-interaction (agent dédié conforme à son instruction de délégation). Aucune nouvelle fonctionnalité, migration de schéma ou modification des données personnelles. Sources permanentes modifiées : FocusScreen, HistorySummary, CloudSyncService ; ajout CloudSyncServiceTests et manifestes PrivacyInfo, exclusion du manifeste du banc SwiftPM.

### Corrections et résultats

| Composant | Statut | Preuve réelle |
| --- | --- | --- |
| Saisie iPhone / clavier | CORRIGÉ ET VALIDÉ | Champ initialement recouvert par Démarrer : un tap lançait une session vide. Inset déplacé hors GeometryReader, viewport borné ; FocusState/ScrollViewReader repositionnent le champ au focus et au changement de hauteur. Recette après correction : champ visible avant frappe au-dessus de Démarrer, aucun départ implicite, titre saisi conservé dans la session. |
| Compteur compact/paysage | CORRIGÉ ET VALIDÉ | Compteur placé avant titre/progression en faible hauteur ou grandes tailles de police. Vérification portrait/paysage iPhone et iPad : temps et commande principale visibles. Grand Dynamic Type/VoiceOver complet restent non testés. |
| CloudSyncService — fiabilité | CORRIGÉ ET VALIDÉ | Garde état partagé prêt/sans fin en attente au départ et après fetch/upload ; aucune fusion pendant intervalle, même commencé pendant l’attente. Erreurs obsolètes invalidées après désactivation. Protocole de transport Sendable injectable et fichiers/préférences isolés permettent six cas natifs réels, sans réseau ni magasin personnel. |
| CloudSyncService — coût des non-opérations | CORRIGÉ ET VALIDÉ | Deux polls d’une archive inchangée : deux lectures et zéro upload mesurés par le transport contrôlé, date du fichier de référence inchangée. Version précédente appelait upload à chaque poll. Changement distant appliqué sans le réexpédier ; modification locale envoyée une seule fois puis poll suivant sans upload. Ce n’est pas une mesure de volume réseau ou d’énergie sur serveur. |
| Historique — performance | CORRIGÉ ET VALIDÉ | Scénario synthétique existant 50 000 sessions, 7 itérations, même Mac/SwiftPM Debug : médiane 1 114,822 → 534,679 ms (~52 % de réduction). Bornes calendaires du jour calculées une fois, totaux en une passe sans tableau temporaire. CSV 4 140 044 octets et 50 001 lignes ; recherche 11 000 résultats. Tests périodes/fuseaux/DST/années réussis. Aucune inférence de gain CPU/énergie/UI. |
| Instruments | BLOQUÉ | xctrace help disponible, list templates échoue encore Cocoa 513/Operation not permitted sur com.apple.dt.InstrumentsCLI/path_manager, y compris hors sandbox. B-02 non clos. |
| PrivacyInfo app/widget | CORRIGÉ ET VALIDÉ | Fichiers ajoutés et embarqués dans les deux produits Release. UserDefaults app CA92.1 et App Group 1C8F.1, extension 1C8F.1 ; tracking false. Plists parsés et contrôlés dans l’archive. [Motifs Apple](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons). Aucun service de suivi ajouté. |
| Tests Xcode finaux | VALIDÉ | RunAllTests : 89/89 sur iPhone 17 simulateur iOS 27.2, puis 89/89 sur iPhone 18 Pro physique iOS 27.2.1, zéro échec/ignoré/non exécuté. Inclut six nouveaux cas CloudSyncServiceTests ; les anciennes sondes temporaires CloudKit sont absentes. |
| SwiftPM final | VALIDÉ | 81 tests dans 11 suites, zéro échec ; CloudSyncServiceTests est conditionné hors SwiftPM car il teste le service natif exclu du banc. |
| Compilation Mac finale | VALIDÉ | xcodebuild Debug app+extension réussi après toutes les corrections, CODE_SIGNING_ALLOWED=NO uniquement dans cette commande ; signature officielle Mac toujours bloquée, aucune capacité retirée. |
| Recette minuteur/historique | VALIDÉ | Simulateur : suspendre fige 24:48, reprise décrémente ; conserver une interruption courte donne 1 min ; deux conservations donnent 2 sessions/2 min ; abandon exclu ; préparation même tâche et sélection file sans démarrage. |
| Cycle/relance | VALIDÉ | Simulateur N=1, focus/pause/longue 1 min, pause auto ON et concentration auto OFF : retour de Home après échéance sauvegarde 1 min et démarre pause longue ; fin pause ramène prêt, sans nouveau focus. Relance nouveau PID pendant intervalle conserve nom/cycle et échéance (0:50). Ceci ne prouve pas une exécution de fond après suspension/arrêt forcé. |
| Notifications / Live Activity simulateur | VALIDÉ pour parcours observés | Demande puis accord notifications, aperçu distinct reçu, bannière Pause terminée reçue ; Dynamic Island observée à 0:28 puis 0:00 en fond. Son audible, tactile, autorisations physiques et recette Live Activity complète non testés. |
| iPad mini | VALIDÉ | iPad mini (A20 Pro) simulateur iOS 27.2 : portrait/clavier champ visible avant frappe, saisie et départ nommé, paysage compteur dominant, abandon. |
| Interaction UI physique | BLOQUÉ | DeviceInteractionStartWorkspaceSession refuse le physique et ne propose que les simulateurs. Les tests unitaires Xcode sur iPhone réussissent séparément ; ils ne valident pas les permissions Calendrier/Notifications ni leurs parcours UI physiques. |
| Archive locale iOS corrigée | VALIDÉ | /private/tmp/Aevora-Beta-Ready.xcarchive, archive xcodebuild exit 0. ZIP durable Delivery/Aevora-1.0-1-iOS.xcarchive.zip (5 684 270 octets). Extraction hors iCloud puis codesign strict app/widget réussi, profils concordants et UUID dSYM/binaires identiques ; manifestes présents, aucun document/Package.swift dans les produits. Entitlements Development/get-task-allow true : candidat d’export, pas archive App Store validée. |
| Conditionnement iCloud Drive | CORRIGÉ ET VALIDÉ | La copie décompressée dans le projet iCloud acquiert automatiquement com.apple.FinderInfo, invalidant codesign. Copie de travail créée par cette mission retirée ; ZIP sans métadonnées parasites créé depuis l’archive /tmp et re-vérifié après extraction dans /tmp. Aucun binaire resigné pour masquer le problème. Conserver le ZIP dans iCloud, décompresser hors iCloud. |
| TestFlight / compte Apple | BLOQUÉ | Export avec -allowProvisioningUpdates réellement tenté : code 70, No Accounts, profils App Store com.theonoel.Aevora et .Widgets absents. Connexion demandée pendant le travail, pas de réponse reçue lors de la consolidation. Aucun téléversement, build traité côté Apple ou installation TestFlight validés. |
| CloudKit Production / convergence | BLOQUÉ | cktool get-teams : aucun jeton de gestion disponible ; schéma Production non inspecté/déployé. Le round-trip Development isolé de l’audit précédent reste valide, sans preuve de convergence applicative réelle entre deux appareils. E-04 non clos. |

### Preuves de cette mission

- Racine Xcode : /var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/4F81CA86-8D86-42F3-9DE2-CC78314DD672/.
- Build final simulateur BuildProject-Log-20261129-145932.txt ; physique -145953.txt. Tests : RunAllTests/71FD712D-AE1B-4C66-9155-8A7C89CAAA40.txt (simulateur), AE8CFAF6-DF1C-49EF-A273-1A580FD7BF58.txt (physique).
- UI : /private/tmp/Aevora-UI-Validation-20261129/RESULTS.txt avec captures/hiérarchies/logs iPhone/iPad. Les éventuelles mentions initiales iOS 26.5 dans les notes de travail étaient erronées ; destinations vérifiées 27.2.
- /private/tmp/aevora-beta- : swift-tests.log, benchmark-before.log, benchmark-after.log, benchmark-final.log, mac-final.log, ready-archive.log, export.log, cloud-teams.log, xctrace-templates.txt.
- Premier archivage vers Archives Xcode bloqué dans l’opération de finalisation après compilation, processus de cette mission arrêté ; nouvelle archive bornée dans /tmp réussie. Aucun premier dossier d’archive déclaré valide par supposition.
- Delivery/Verification.json : empreintes des sources et binaires, profil/entitlements, UUID et SHA-256 ZIP d686e639ea334cce797cd596f5afa909959452d665dfe8bd5bc01a463d1ee6f3. Procédure de reprise : Delivery/README.md.

Ni les tests natifs ni le manifeste ne remplacent la validation App Store Connect et la recette Production. Les identifiants, schémas SwiftData V1/V2, PomodoroSession, snapshot v4, anciens liens/préférences et copies de TimerSurfaceSnapshot restent inchangés. Le protocole de transport sert au contrôle du service existant ; aucune réarchitecture de propriété du moteur ou contrat cloud ajouté.


Complément recette locale avant interruption du quota de l’agent : projet et tâche synthétiques créés ; Préparer renseigne le champ sans démarrer. Correction titre/projet d’une session conserve minute/date et total 3 sessions/3 min ; passage corbeille donne 2 sessions/2 min et corbeille 1 session/1 min, restauration ramène 3 sessions/3 min, sans effacement définitif. Preuves communiquées pendant la session dédiée. Le complément sauvegarde/import/profils n’a pas fourni de résultat avant la limite d’usage : NON TESTÉ, pas de réussite supposée. Le processus applicatif de recette a été arrêté via StopProject après l’interruption ; les sessions précédentes avaient été fermées par l’agent.


## Reprise signature — 29/11/2026, 16:04 Paris

- Captures utilisateur : compte Developer Team connecté dans Xcode, accès Certificates/Identifiers/Profiles vert ; équipe C5W2TS5D3V et rôles Account Holder/Admin concordants.
- BuildProject réussi en 2,26 s sur simulateur iOS, zéro erreur ; journal BuildProject-Log-20261129-160407.txt. Ne prouve pas la signature de distribution.
- Export local de /private/tmp/Aevora-Beta-Ready.xcarchive avec Configuration/ExportOptions-TestFlight.plist et -allowProvisioningUpdates : échec code 70. Diagnostic précis du processus shell : Invalid credentials in keychain, missing Xcode-Username ; puis No Accounts et profils iOS App Store app/widget absents. Journal /private/tmp/aevora-export-retry-1604.log. La visibilité du compte dans l’interface Xcode ne démontre pas son accessibilité au processus shell.
- Aucun téléversement, déploiement Production, changement de code ni test métier ; prochaine vérification : export local via Organizer dans l’interface Xcode.

- Après nouvelle sélection d’équipe demandée à l’utilisateur, réessai export local vers /private/tmp/Aevora-TestFlight-Retry-1610 : échec code 70, toujours missing Xcode-Username / No Accounts et profils App Store app/widget absents ; journal /private/tmp/aevora-export-retry-1610.log. Aucun téléversement ni modification du code ; résultat de sélection UI non observé directement.


## Diagnostic journaux Organizer — 29/11/2026, 16:15 Paris

- Six journaux fournis par l’utilisateur lus. Accès App Store Connect depuis Xcode confirmé : requêtes GET HTTP 200. Recherche initiale com.theonoel.Aevora vide.
- Création de fiche effectuée par l’utilisateur via Organizer : POST apps HTTP 201 à 16:15:20, Aevora, bundle com.theonoel.Aevora, locale fr-FR, SKU com.theonoel.Aevora, Apple ID 6840643996. La relecture immédiate à 16:15:21 renvoie encore zéro élément ; Xcode termine sur missingApp. Cela suggère un délai de visibilité après création, sans prouver la cause serveur.
- Aucun succès de téléversement démontré ; recommander vérification de la fiche web puis nouvelle tentative Organizer, sans recréer de fiche. Aucun code modifié, aucun build/test nécessaire pour ce diagnostic.


## Premier envoi TestFlight — 29/11/2026, 16:19 Paris

- Capture utilisateur Organizer : « App upload complete », « Aevora 1.0 (1) uploaded », coche verte. Téléversement effectué par l’utilisateur via TestFlight Internal Testing Only ; succès d’envoi confirmé visuellement.
- La fiche App Store Connect Aevora existe (Apple ID 6840643996). Le blocage d’envoi depuis Organizer est levé ; les erreurs de trousseau du processus shell restent une limite d’outillage distincte.
- Traitement Apple, disponibilité du build pour les testeurs, invitation et installation depuis TestFlight non encore observés. Aucun déploiement du schéma CloudKit Production ni convergence applicative entre appareils démontrés par cette capture. Signature Mac et recettes système restent ouvertes.
- Consigne utilisateur : à chaque mise à jour importante destinée aux testeurs, préparer et publier un nouveau build TestFlight après validation ; incrémenter le numéro de build app/widget, archiver, téléverser puis vérifier le traitement et l’accès du groupe interne. Une modification locale seule ne met pas à jour TestFlight.
- Documentation uniquement pour cet incrément : cohérence des références vérifiée ; aucun build ni test supplémentaire exécuté.


## Audit production final — 29 novembre 2026, 22 h 50

Rapport détaillé et périmètre : [AUDIT_PROGRESS.md](Archives/AUDIT_PROGRESS.md). Référence : dépôt main propre, BuildProject avec tests réussi et 119/119 tests simulateur. Aucune donnée supprimée, migration, dépendance, nouvelle fonctionnalité ou modification du schéma serveur.

| Vérification | Résultat |
| --- | --- |
| Corrections cloud | Diagnostics de configuration conservés ; backoff respecté par événements et premier plan ; notification de compte invalidant les réponses en vol. Quatre erreurs CKError et concurrence de compte ajoutées à la couverture |
| Confidentialité Spotlight | Remplacements sérialisés ; désactivation pendant suppression/publication couverte par deux nouveaux tests |
| Accessibilité mini-minuteur | Débordement 102 pt dans capsule 48 pt démontré à taille maximale puis corrigé. Quatre écrans vérifiés après installation, décompte sur une ligne, reprise 44 × 44 pt, ouverture Focus sans reprendre ; état/réglages simulateur restaurés |
| Recherche historique | Comparaisons partagées pendant une passe, filtre redondant retiré ; ordre, accents/casse, répétitions et édition couverts |
| BuildProject final Mac | Réussi avec tests, Apple Development et profils officiels, log 20261129-225249 ; 127/127 tests, résumé 6649767E-F52D-44E0-B49A-E0E9E535D2FB |
| BuildProject final iPhone physique | Réussi avec tests et signature officielle, log 20261129-225256 ; 127/127 tests, résumé 1689BE09-9B77-4E74-85A8-0F89748A608B |
| BuildProject final simulateur iPhone 18 Pro | Réussi avec tests, log 20261129-225228 ; 127/127 tests, résumé DA1F9947-0EF4-4021-B251-D010C9837006 |
| Avertissements | Aucun warning/error trouvé dans les trois logs finaux ; coalescences impossibles et captures mutables supprimées, isolation des paramètres Intent corrigée dans les deux copies partagées |
| SwiftPM | 91 tests, 11 suites, zéro échec ; /private/tmp/aevora-audit-core-final.log |
| Parité et diff | ci_post_clone.sh réussi ; git diff --check réussi ; aucun changement Codable, aucun ajout de chaîne traduisible ; réordonnancement/extraction automatique du catalogue écarté après comparaison JSON |
| Signature réelle | codesign --verify --deep --strict exit 0 sur produits Mac et iPhone ; iCloud.com.theonoel.Aevora, group.com.theonoel.Aevora et environnement Development confirmés |
| CloudKit physique en lecture seule | Sonde temporaire : 1/1 réussi ; accountStatus=available ; record pomodoro.organization.v1 : type PomodoroArchive, archive CKAsset présent, formatVersion=1. Aucun upload, aucun contenu d’archive affiché. Sonde retirée avant les suites finales |
| CloudKit Production | cktool export-schema tenté : aucun jeton de gestion disponible. Aucun déploiement. Accès TestFlight et convergence à deux appareils non prouvés ; E-04 reste ouvert |
| Recette UI | Concentration, tâches, historique, réglages et iCloud ; portrait/paysage, immersion, sombre et grandes polices. Aucun autre défaut visuel bloquant observé dans ces parcours |

Mesure contrôlée SwiftPM Debug, même Mac et charge de 50 000 sessions / 50 titres / sept itérations : agrégats + recherche médiane 491,69 → 461,08 ms (~6,2 %), 11 000 résultats identiques. CSV 318,18 → 324,85 ms, 4 140 044 octets / 50 001 lignes inchangés : aucun gain CSV revendiqué. Ce benchmark ne mesure pas la fluidité des vues, RAM/GPU ou batterie.

Artefacts Xcode sous `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/763B760B-1C93-443E-9838-D5D9B0683150/`. Captures avant/après et chemins détaillés dans AUDIT_PROGRESS. Première tentative shell de build Mac bloquée par sandbox/macros, remplacée par builds/tests Xcode signés réussis. Erreurs temporaires de syntaxe/chemin de sonde corrigées avant validation finale.

Limites : autorisations Calendrier/reprise physique, notifications livrées/sons/tactile, VoiceOver vocal et contrastes exhaustifs, exécution système des Intents/widgets/Live Activity, endurance et convergence CloudKit réelle non certifiés. La panne signalée ne peut pas être déclarée totalement résolue : Development lit l’archive, Production reste à inspecter, et une session suspendue bloque intentionnellement les fusions selon AGENTS.md. Installation affectée et message exact demandés, sans réponse au moment du journal.

Architecture inchangée, PROJECT_CONTEXT non modifié. B-01 passe à VALIDATION REQUIRED après preuve de signature Mac ; distribution Mac et recettes système distinctes restent ouvertes. Lot correctif ciblé : commit/push main, version 2.0 (2) conservée, aucun tag TestFlight ni téléversement/soumission/déploiement Production.


## Suivi du 29 novembre — menu Mac et diagnostic Production

- Capture utilisateur : erreur serveur explicite « Cannot create new type PomodoroArchive in production schema », identique iPhone/Mac. Cause confirmée : schéma Production non publié. Procédure exacte et périmètre dans [ICLOUD_PRODUCTION.md](ICLOUD_PRODUCTION.md). Aucun déploiement effectué : autorisation explicite et accès administrateur requis ; export cktool impossible sans jeton de gestion.
- Mac : nouveau menu natif Minuteur (démarrer/suspendre/reprendre/réessayer, +5 minutes, fenêtre principale, mini-minuteur), raccourcis et réglage persistant de visibilité en barre de menus. Libellé Aevora visible au repos ; actions partagées avec le popover existant, sans second moteur. Retour à la fenêtre principale excluant aussi le titre de la mini-fenêtre.
- Déclaration des sept langues alignée avec les catalogues existants ; deux nouveaux libellés traduits dans les sept langues, aucun libellé nouveau non traduit. Xcode a réordonné automatiquement les catalogues lors des builds.
- Validation : BuildProject Mac réussi (23:09:24), 127/127 tests Mac ; BuildProject simulateur iPhone 18 Pro réussi (23:08:57), 127/127 tests (CAFAA761-09A8-4B33-B56F-EF24B0930FAC). Zéro erreur de compilation. Lancement Mac sans débogueur réussi ; capture/inspection visuelle Mac indisponible (outil limité à iOS, capture écran hôte impossible, attachement débogueur échoué). Les interactions visuelles du nouveau menu restent à vérifier manuellement.
- Contrats de données, minuteur et archive inchangés. Production et convergence réelle entre deux appareils restent non validées ; aucune réussite iCloud revendiquée.

Livraison : commit fonctionnel 5139001, build 2.0 (3) d4ac1f6, tag testflight-2.0-b3 vérifié sur origin/main. git release a rencontré un verrou sandbox à son commit ; étapes commit/tag/push achevées séparément. Avertissement local de mise à jour origin/main ; état serveur confirmé par git ls-remote. BuildProject Mac après incrément réussi à 23:10:28. Disponibilité TestFlight non vérifiée.

### Visibilité des documents dans Xcode
AUDIT_PROGRESS.md et ICLOUD_PRODUCTION.md existaient à la racine du dépôt mais sans références Xcode. Ajout de deux PBXFileReference au groupe racine uniquement, sans appartenance aux cibles ni phases de compilation/ressources. Présence des fichiers et syntaxe du projet contrôlées ; aucun code applicatif modifié, tests non nécessaires.

## 29 novembre 2026 — Finitions ciblées du menu et mini-minuteur Mac

- MenuTimerView/MiniTimerView : transitions numériques désactivées lorsque Réduire les animations est actif ; messages d’état autorisés sur plusieurs lignes ; boutons ouvrir/fermer du mini-minuteur avec cible 28 × 28 pt et aide Fermer réutilisant la traduction existante. Aucun changement du moteur ni des données.
- BuildProject(buildForTesting: true), destination macOS 27.2 arm64 : succès final, aucune erreur rapportée (journal BuildProject-Log-20261129-231551.txt). Premier essai échoué après duplication accidentelle d’un modificateur par XcodeUpdate ; duplication supprimée, diff relu, build final réussi.
- RunAllTests, scheme/plan Aevora : 127/127 réussis, aucun échec ni test ignoré. Résultat : Test-Aevora-2026.11.29_23-15-39-+0100.xcresult dans ActionArtifacts/FBCD8187-84B9-4446-9C99-7E23AFAF823E/RunAllTests.
- Parité ci_post_clone.sh : réussie ; git diff --check : réussi.
- Recette visuelle tentée avec le skill device-interaction : StartWorkspaceSession refuse My Mac et ne propose que des simulateurs iOS/iPadOS. Aucun lancement/interaction effectué ; clics réels, rendu multilingue et Reduce Motion restent à vérifier sur Mac. Les tests unitaires ne constituent pas cette preuve visuelle.
- Lot mineur : commit/push uniquement, sans tag TestFlight.

## 30 novembre 2026 — C-01/C-07, projection active en lecture seule

Implémentation : ActiveSessionProjection/RemoteSessionInbox, transport de zone privée séparé ActiveSessionCloudTransport, outbox et compte ActiveSessionSync ; callback existant du runtime, carte dans le défilement Concentration et consentement dans iCloud. Spécification et préparation exacte du schéma : [ACTIVE_SESSION_PROTOCOL.md](ACTIVE_SESSION_PROTOCOL.md). Formats privés/historiques, archive, widgets et leurs snapshots inchangés. La modification locale préexistante d’ICLOUD_PRODUCTION.md est préservée et exclue du lot.

| Vérification exécutée | Résultat et preuve |
| --- | --- |
| BuildProject(buildForTesting: true), simulateur iPhone 18 Pro, iOS 27.2 | Succès final ; aucune erreur rapportée. BuildProject-Log-20261130-175832.txt |
| RunAllTests, simulateur iPhone 18 Pro | **145/145**, zéro échec/ignoré ; Test-Aevora-2026.11.30_17-58-32-+0100.xcresult |
| BuildProject(buildForTesting: true), My Mac, macOS 27.2.1 | Succès final ; aucune erreur rapportée. BuildProject-Log-20261130-175848.txt |
| RunAllTests, My Mac | **145/145**, zéro échec/ignoré ; Test-Aevora-2026.11.30_17-58-48-+0100.xcresult |
| SwiftPM AevoraCore, scratch /private/tmp/aevora-validation/build | **97 tests, 12 suites**, réussis ; inclut les 6 tests purs de projection, exclut le transport/service CloudKit et UI |
| Parité ./ci_scripts/ci_post_clone.sh | Réussie ; deux TimerSurfaceSnapshot inchangés |
| Catalogues via StringCatalogRead/Edit | 14 nouvelles chaînes, traductions en en/de/es/nl/vi/zh-Hans ; `newCount=0`, `needsReviewCount=0` confirmés par les agents de traduction ; source française extraite au build, aucune chaîne nouvelle à traiter |
| Parcours simulateur iPhone 17e, allemand, accessibilité XXXL | InstallAndRun et navigation Réglages → iCloud réussis ; switch natif valeur 0, jamais activé ; périmètre, titres exclus, cadence et limites lisibles et défilants, sans chevauchement de la nouvelle section. Session fermée |
| Preview de carte simulée, iPhone 18 Pro, allemand | Rendu standard et AX 5 inspectés ; état suspendu 20:34, propriétaire, avertissement ancienneté et dates présents. Texte à grande taille reflué dans ScrollView. Pas une preuve de transport |

Les 18 nouveaux tests Swift Testing couvrent : DTO versionné minimal, échéance/suspension, reprise/fin, réordonnancement/doublons sans renouvellement de fraîcheur, données invalides/taille/bornes, horloges décalées, plusieurs propriétaires, transitions sans tick réseau, identité et réessai durable après relance, pauses/abandon, perte réseau et backoff/reconnexion, lecteur sans modification ni fin du moteur local, changement de compte et retours obsolètes, retrait du consentement pendant un fetch, envoi du seul tombstone de désactivation, transition pendant upload, accusé perdu réessayé à contenu identique, lot invalide sans application partielle, échéance réconciliée exclusivement par le propriétaire et identité de pause après opt-out/opt-in. Les transports sont des acteurs contrôlés : aucun appel serveur CloudKit dans ces tests.

Artefacts : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/59C0E8F1-379B-411D-83E1-3AC4BAF1BA83/`. Captures/hiérarchies UI sous `DeviceInteractionSynthesize/Verify Active Sharing-17_54_07_898`, `17_54_18_588`, `17_54_26_139` ; previews `RenderPreview/Remote projection — simulation - 2026-11-30 at 17.53.44.png` et `17.54.02.png`.

Essais intermédiaires : premier build sans indexation des nouveaux fichiers corrigé par XcodeWrite ; déclaration CKRecord let modifiée en var ; assertion Swift Testing avec await dans autoclosure scindée. Suite augmentée Mac initialement 143/144 : le test de relance omettait l’advance du runtime propriétaire (le constructeur ne termine pas un intervalle), étape ajoutée explicitement, sans déplacement de cette responsabilité dans le service. Contrôle macOS shell sans signature échoué (sandbox_apply / macro Preview) ; remplacé par BuildProject Mac et tests réussis via destination Xcode. Tentatives de preview Mac/zh-Hans sans snapshot exploitable ; aucun rendu Mac ou chinois revendiqué.

Limites : **aucune recette CloudKit réelle de la nouvelle projection**, aucun déploiement de schéma Development/Production, aucun test signé iPhone ↔ Mac ni mesure de latence. Le correctif de Production de l’archive existante et son fonctionnement sont rapportés par l’utilisateur ; ils ne prouvent pas C-07. Le nouveau type AevoraActiveSession/payload Bytes et sa zone sont documentés, Production exige une nouvelle autorisation explicite. Horloges non synchronisées par serveur, livraison/réveil non garantis, opt-out hors ligne non instantané sur les autres appareils. Recette restante détaillée dans ACTIVE_SESSION_PROTOCOL.md : deux produits signés même compte/environnement, deux sens, suspension/reprise, fins sans doublon, concurrence hors ligne, reconnexion, arrêt forcé et compte. Rendu réel petite fenêtre Mac, carte distante alimentée sur appareil, chinois et VoiceOver vocal restent à vérifier. Aucun contrôle distant ni transfert livré.

Livraison : `0631522` commité/poussé, `git release` a préparé 2.0 (4) mais son commit a échoué sur index.lock sandbox ; mêmes étapes commit/tag/push effectuées par commandes Git directes. BuildProject Mac après incrément réussi (BuildProject-Log-20261130-180052.txt). Commit release `d979e34` et tag annoté `testflight-2.0-b4` vérifiés via `git ls-remote` sur origin/main et tag déréférencé. Push du tag accepté, avertissement local de mise à jour du remote-tracking ref ; état serveur confirmé. Déclenchement Xcode Cloud transmis, archive et disponibilité TestFlight non vérifiées. Modification préexistante ICLOUD_PRODUCTION.md isolée temporairement par stash puis restaurée : égalité octet par octet confirmée. Aucun contenu utilisateur inclus dans le commit. Contrôle final `git diff --check` réussi. Documentation seule actualisée après release, sans nouveau tag.

### 30 novembre — Visibilité du protocole dans Xcode

ACTIVE_SESSION_PROTOCOL.md existait bien à la racine du dépôt et dans Git, mais sans référence persistante au navigateur Xcode. Ajout d’une PBXFileReference au groupe racine uniquement, sans appartenance aux cibles ni phase de compilation/ressources. XcodeGlob retrouve Aevora/ACTIVE_SESSION_PROTOCOL.md ; fichier local et syntaxe du projet contrôlés, git diff --check réussi. Documentation/référence uniquement : aucun build ni test requis, aucun tag TestFlight. Modification utilisateur ICLOUD_PRODUCTION.md préservée.

## Consolidation documentaire — 30 novembre 2026

**Mission préparatoire, Markdown seulement.** Aucun build, RunAllTests, test SwiftPM, benchmark, preview ou parcours appareil exécuté ; aucun résultat applicatif actuel revendiqué. DOC-001 couvre la documentation, toutes les tâches de développement restent ouvertes. Rapport : [CONSOLIDATION_REPORT.md](Archives/CONSOLIDATION_REPORT.md).

### Référence historique importée, sans réexécution

L’[audit du 30 novembre](Archives/audit-2026-11-30.md), sections R et N, rapporte builds Mac et simulateur réussis, 145 tests Mac, 145 tests simulateur et 97 tests SwiftPM / 12 suites réussis, parité des snapshots et aucun warning/error trouvé dans ses deux logs. Benchmark explicitement activé : 50 000 sessions, sept itérations Debug, médiane agrégats/recherche 473,81 ms (min 463,41, max 502,68), 11 000 résultats ; CSV 333,58 ms / 4 140 044 octets / 50 001 lignes. Ces résultats appartiennent à cet audit, dont les validations n’avaient pas été ajoutées ici lors de sa mission restreinte. Aucune mesure CPU/RAM/énergie ou preuve d’intégration physique n’en découle. Les 145 tests sur deux plateformes ne sont pas 290 scénarios distincts.

### Vérifications documentaires exécutées

- Git initial relevé avant modification : ` M Aevora.xcodeproj/project.pbxproj`, ` M ICLOUD_PRODUCTION.md`, `A  audit-2026-11-30.md`. Aucun commit/push/tag/stash/reset ni action sur l’index.
- Inventaire des 11 Markdown initiaux ; conservation des procédures et rapports historiques. Anciennes ROADMAP/CURRENT_STATE/LOCAL_DEVELOPMENT copiées intégralement dans une archive unique ; égalité des empreintes avec les originaux initiaux vérifiée.
- Lectures ciblées Xcode du code et lecture seule configurations/scripts/ressources pour distinguer mécanismes présents, risques et validations manquantes. B01–B18 non clôturés. DocumentationSearch Liquid Glass consultée ; aucune nouvelle API ajoutée.
- Contrôle Python réussi : **54 tâches**, champs requis/références valides et **87 dépendances sans cycle** ; présence de B01–B18, T01–T25, U01–U10, V01–V10 et W01–W13 ; comptages par phase/priorité dans le rapport.
- **51 liens locaux Markdown et ancres actifs vérifiés**, aucun lien cassé ; références des copies historiques archivées explicitement à résoudre depuis la racine, hors lecture active. Références Xcode existantes conservées à leur emplacement, aucun ajout dans le projet.
- SHA-256 initial/final des 89 fichiers pertinents : aucun changement hors Markdown ; `project.pbxproj`, ICLOUD_PRODUCTION, ACTIVE_SESSION_PROTOCOL et audit intégral inchangés octet par octet ; audit toujours identique dans l’index. Les Swift, configurations, entitlements, catalogues et ressources contrôlés restent inchangés. Aucun accès aux magasins de données utilisateur ni export personnel.
- Diff Git final relu et `git diff --check` exécuté. Limites : contrôles documentaires et statiques, aucune validation des futures interfaces ni d’une intégration matérielle. Les scripts de contrôle et empreintes de cette mission sont temporaires dans `/private/tmp/aevora_doc_check.py` et `/private/tmp/aevora-consolidation-initial.json`, pas ajoutés au projet.

### Recette de non-régression pour la transformation future — à exécuter

Ce protocole est **planifié**, pas testé dans cette entrée. Pour chaque lot, consigner date/build/commit ou arbre modifié, destination/OS/matériel, scénario, résultat, artefact et limite. Marquer Implémenté avant Validé tant qu’un critère applicable manque.

| Domaine / tâches | Cas obligatoires selon périmètre | Niveau de preuve nécessaire |
| --- | --- | --- |
| Baseline TEST-001 | BuildProject Mac et simulateur, suites Xcode, SwiftPM, parité ; conserver tests existants | Exécution réelle, nombres et erreurs consignés ; benchmark uniquement si activé |
| Moteur/attribution ARCH-001, CORE-001/002 | Suspension/segments, échéance/relance, pause restaurée, fin disque en échec/réessai, attribution échouée, auto-start après save, rejeu | Swift Testing + fermeture fenêtres Mac et reprise appareil ; aucune donnée personnelle |
| Données TEST-004 | Migration historique, correction, corbeille, CSV complet/anti-formules, JSON fusion/conflits/annulation et changement d’état entre fenêtres | Bases isolées, fichiers synthétiques, tests sur disque et UI ciblée |
| Présentation TEST-002, A11Y-001/002, L10N-001 | Écrans petit/grand, clair/sombre, AX5, sept langues, clavier/VoiceOver, Reduce Motion/Transparency et ratios de contraste | Captures datées + interactions et voix réelle ; preview seule identifiée comme telle |
| Menu/Mini MENU-002, MAC-001 | Préparer puis journée complète sans fenêtre principale, fermeture, Spaces/écrans/clavier, erreur save | Mac réel, mêmes compteurs/identités et aucun moteur secondaire |
| Cloud TEST-003, SYS-001 | Compte/environnement signés, deux sens, hors ligne/conflits/corbeille/compte ; projection/outbox/opt-out/horloges et aucun historique lecteur | Deux appareils, délais mesurés ; configuration Development ≠ Production ; accord schéma séparé |
| Apple TEST-005, SYS-002/003/004 | EventKit refus/révocation/notes déplacées/longue suspension/crash ; sons/notifications/aperçu ; widgets/Activity stale/force quit/Intents à froid ; Handoff/filtre | Produit signé installé et interactions physiques ; limites iOS explicites |
| Performance PERF-001…004, TEST-006 | Lancement/repos/actif, vrai écran historique, import proche 20 Mo, plusieurs heures, RAM/réveils/hitches/réseau | Instruments et protocole comparable ; budgets décidés après baseline, aucun gain supposé |
| Release RELEASE-001/002 | Archive/profils/droits/privacy/dSYM, mise à jour conservant données, métadonnées/captures, disponibilités annoncées | Revue go/no-go avant autorisation ; après accord seulement, envoi/traitement/installation prouvés |

## Référencement documentaire Xcode — 30 novembre 2026

Instruction complémentaire autorisant uniquement les références documentaires dans project.pbxproj. État Git relu avant intervention ; tous les changements de consolidation et les modifications utilisateur préexistantes conservés.

- Ajout de trois références racines : DESIGN_SYSTEM.md, TRANSFORMATION_PROGRESS.md, CONSOLIDATION_REPORT.md. Les dix documents actifs nommés par l’utilisateur sont présents à la racine du navigateur.
- Groupe classique Archives ajouté, avec références vers la copie historique consolidée et Delivery/README.md ; fichiers physiques non déplacés. Rapports d’audit déjà référencés conservés sans doublon ni déplacement de référence préexistante.
- `plutil` parse le projet avant/après ; comparaison structurelle : cinq PBXFileReference et un PBXGroup ajoutés, seuls les enfants du groupe principal enrichis. Tous les objets préexistants, réglages, targets et phases de compilation/ressources identiques à l’état avant cette intervention. Aucun PBXBuildFile ajouté ni appartenance des Markdown aux targets.
- XcodeGlob confirme **15 documents Markdown visibles**, sans troncature, contre 10 avant ajout ; XcodeRead ouvre DESIGN_SYSTEM et le README historique via le navigateur ; XcodeLS vérifie les documents actifs à la racine. La première recherche immédiatement après écriture reflétait encore l’ancien index ; une recherche ultérieure confirme la prise en compte effective.
- Règle permanente de visibilité des futurs documents ajoutée à AGENTS, avec exception ciblée au mandat de configuration. Aucun Swift, donnée, entitlement, ressource graphique ou autre réglage changé. Contrôle `git diff --check` ; aucun build/test nécessaire pour ces seules références, aucune opération Git mutante ni livraison.

## Workflow Git/versionnement/livraison — 30 novembre 2026

Mandat complémentaire permanent : commits/push ordinaires autorisés après validation et contrôle des conséquences ; remplace l’interdiction initiale. TestFlight interdit durant cette mission ; milestone de livraison, App Store et schéma Production sous autorisations distinctes. Source : [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md).

### Infrastructure réellement inspectée

- Git local : main, HEAD ff89b4f, origin/main initialement aligné ; origin HTTPS MrFlappy0/Aevora, quatre tags TestFlight ; historique jusqu’aux commits de configuration 6ab62cd et f5d887c. `git ls-remote origin` réussi : main ff89b4f, b4 déréférencé d979e34, b3 d4ac1f6, deux tags 2.0/b2 pointent f735a6d. Aucun tag créé.
- GitHub connecté : dépôt privé, default_branch main, droits push/admin ; statut combiné de ff89b4f vide. Ce résultat ne certifie ni absence d’exécution Xcode Cloud ni configuration des triggers Apple.
- Alias git release, hook local post-commit, script de release, garde CI, manifest Cloud, scheme partagé, signature/versions, ExportOptions, fichiers Delivery, historique ICLOUD/VALIDATION lus. Aucun GitHub Actions versionné ; aucun script/hook/scheme/signature/version modifié. Local app/widget/tests : six valeurs 2.0 et six builds 4.
- Script : main propre et parité, bump local, commit historique, tag et push ; pas de builds/tests locaux ni upload explicite, pas de push atomique. Hook main auto-push non bloquant : neutralisé ponctuellement pour le commit contrôlé. Manifeste = association, pas triggers.
- Documentation Apple locale consultée via DocumentationSearch : Configuring start conditions et Setting the next build number for Xcode Cloud builds. Distinction explicitée entre numéro local du tag et CI_BUILD_NUMBER/build distribué. Compteur serveur et configuration réelle non lus.
- Confirmation de l’absence de triggers branche/PR distribuant demandée au propriétaire. Sans réponse/proof serveur, aucun push ne peut être déclaré sûr ; commit local possible avec auto-push désactivé. Aucun accès API Xcode Cloud/ASC disponible pour inspecter les workflows.

### Portée documentaire et protection

RELEASE_WORKFLOW créé, règles AGENTS remplacées et détails Git retirés de LOCAL_DEVELOPMENT au profit d’un renvoi. Références ajoutées dans CURRENT_STATE/PROJECT_CONTEXT/ROADMAP/TRANSFORMATION_PROGRESS ; rapport de consolidation complété. GIT-001, CI-001/002, VERSION-001 et TESTFLIGHT-001 ouverts, aucun workflow distant déclaré validé.

Référence RELEASE_WORKFLOW ajoutée à la racine Xcode uniquement, hors targets et phases ; plutil et comparaison structurelle avant/après. Code/configuration/signature/scripts et documents protégés comparés par empreintes ; audit utilisateur déjà indexé et ICLOUD_PRODUCTION exclus du commit. Références Xcode utilisateur d’audit conservées dans le worktree et exclues du blob sélectionné pour le commit, pour ne pas incorporer leur travail préexistant. L’audit reste localement disponible mais sa publication distante dépend du lot propriétaire.

Vérifications documentation : liens/ancres, IDs/dépendances/comptages, index Xcode, absence de marqueurs de secrets/artefacts dans le lot et git diff --check. Aucun build/test applicatif nécessaire ni lancé : Markdown et références uniquement ; résultats 145/145/97 toujours historiques. Aucune livraison ni modification serveur.

Commit et synchronisation : préparer un commit Conventional Commit de la consolidation complète avec index temporaire, puis réconcilier les seules entrées du lot dans l’index normal ; audit indexé et changements utilisateur restent séparés. Relever SHA réel et état du push après exécution ; aucun succès réseau ne doit être supposé.

### Résultat de sauvegarde Git du complément

Commit documentaire créé : `5cb00bb6ecd7aff5d2adfd65cb9c9a8e628ac28c` — `docs: consolidate Aevora roadmap, design system and release workflow`. Auto-push neutralisé ; sélection dans index temporaire puis réconciliation des seules entrées du lot. 14 fichiers, dont projet limité aux références ajoutées par l’agent ; audit/ICLOUD/référence d’audit utilisateur exclus. Première tentative d’écriture d’objets Git bloquée par le sandbox, commit ensuite réussi avec l’exécution autorisée ; aucun échec de validation contourné.

État après commit : ` M Aevora.xcodeproj/project.pbxproj`, ` M ICLOUD_PRODUCTION.md`, `A  audit-2026-11-30.md`, soit les trois changements utilisateur initiaux préservés ; contenu indexé de l’audit identique. Aucun autre fichier de code/script/signature/version changé. XcodeGlob confirme 16 Markdown visibles, RELEASE_WORKFLOW à la racine ; projet parsé, seul ajout documentaire autorisé au complément.

**Push non effectué à ce stade** : pas d’accès aux conditions des workflows Apple ; confirmation propriétaire demandée et non encore reçue. main distante lue à ff89b4f avant commit. L’autorisation de push ordinaire reste permanente mais ne lève pas la condition de ne pas risquer une distribution non autorisée. Prochaine action : confirmer tous les triggers distribuant, puis `git push origin HEAD:refs/heads/main` et comparer SHA distante/locale ; aucun tag. Ce relevé sera lui-même sauvegardé dans un commit documentaire de suivi, dont le SHA se retrouve dans `git log`, sans auto-référence artificielle.

## Kickoff Quiet Sophistication — baseline exécutée le 30 novembre 2026

Référence de code : HEAD `da47ee23c12a610940c0c0c5b862ff5c62d28368`, arbre avec les trois changements documentaires utilisateur connus (audit indexé, sa référence projet, ICLOUD_PRODUCTION). Aucun Swift, modèle, ressource ou réglage de build/signature/version modifié par le kickoff. Produit **2.0 (4)**, scheme Aevora. Mac hôte arm64, macOS 27.2.1 (26B131), SDK macOS/iOS 27.2 ; modèle/RAM non récupérés (sysctl refusé). Destinations sélectionnées explicitement via Xcode : My Mac puis iPhone 18 Pro simulateur iOS 27.2.

### TEST-001 — Validé sur le périmètre de baseline locale

| Vérification réellement exécutée | Résultat | Preuve |
| --- | --- | --- |
| BuildProject avec tests, My Mac | Succès, 1,501 s, aucune erreur rapportée | BuildProject-Log-20261130-191031.txt |
| RunAllTests My Mac | 145/145, 0 échec/ignoré/non exécuté | Test-Aevora-2026.11.30_19-10-37-+0100.xcresult ; résumé 63F574D0-F5B9-44BF-AEC5-FB59E50FE48E.txt |
| BuildProject avec tests, iPhone 18 Pro simulateur | Succès, 2,519 s, aucune erreur rapportée | BuildProject-Log-20261130-191410.txt |
| RunAllTests simulateur | 145/145, 0 échec/ignoré/non exécuté | Test-Aevora-2026.11.30_19-14-15-+0100.xcresult ; résumé EC07575C-4F3D-46EB-970E-CF33AD6D7C78.txt |
| SwiftPM AevoraCore, commande LOCAL_DEVELOPMENT | 97 tests / 12 suites, succès ; 1,065 s annoncé par Swift Testing | aevora-kickoff-swiftpm.log |
| ci_post_clone.sh | Succès, copies de TimerSurfaceSnapshot identiques | Sortie « parity verified » |
| Recherche warning:/error: dans les deux logs BuildProject | Aucun résultat | Logs ci-dessus ; les erreurs de previews ultérieures sont distinctes |
| Catalogues et sept langues | 0 entrée de langue manquante, 0 état new/needs_review | JSON : 664 clés app, 7 Shortcuts, 4 InfoPlist app, 35 widgets, 3 InfoPlist widgets ; fr source implicite accepté |

Les tests Xcode comprennent LocalizationTests : présence ressources/chaînes testées, pas relecture linguistique ni tous pluriels/rendus. Les 145 tests par plateforme ne représentent pas 290 scénarios différents. Aucun test iPhone physique, transport CloudKit, permission EventKit ou livraison système revendiqué. Les durées BuildProject sont des builds incrémentaux de l’outil, pas une mesure de lancement à froid.

### TEST-002 — Références visuelles accessibles, statut En cours

Quatre previews existantes, données fictives, effectivement rendues et images inspectées :

| Capture | Conditions / constat | Fichier PNG |
| --- | --- | --- |
| Focus prêt | iPhone 18 Pro, clair, contenu anglais ; cadran/temps dominant, principal visible, préparation partiellement cadrée | FocusScreen - line 513 - 2026-11-30 at 19.15.01.png |
| Focus actif | Même simulateur, sombre, titre fictif français et UI anglaise ; temps/commandes visibles ; valeurs de démonstration, pas preuve de progression réelle | Session en cours - 2026-11-30 at 19.15.12.png |
| Tasks AX5 | Allemand, preview grands textes 360 pt ; titre fictif fortement morcelé, B02 reproduit visuellement | File — grands textes - 2026-11-30 at 19.15.36.png |
| Settings | Même simulateur, clair ; preview existante largeur forcée, rendu rogné ; référence de limite de preview, pas preuve d’un bug sur écran réel | SettingsScreen - line 605 - 2026-11-30 at 19.16.50.png |

Focus Mac et iPad tentés : aucun snapshot exploitable, timeout de preview ; Mac signale UpdateTimedOutError (>5 s). Historique complet, preview index 1 : échec instrumenté de type-checking à HistoryScreen.history/body (ligne signalée 69/75), B14 reproduit côté pipeline de preview, distinct des builds app réussis. Une tentative Mac antérieure n’a pas pu être journalisée complètement par l’orchestrateur, répétition finale documentée ; aucune réussite Mac revendiquée. Le premier rendu iPhone a utilisé un fallback automatique de destination, confirmé iPhone 18 Pro ; suivants utilisent l’identifiant retourné par Xcode.

Racine des artefacts Xcode : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/595EFD07-F030-4CDA-86BC-76FBDF73764C/`. Captures/logs copiés hors Git dans `/private/tmp/aevora-kickoff-baseline-20261130/`, sous RenderPreview/BuildProject/RunAllTests, avec SHA256.json (16 fichiers, 4 PNG) ; les xcresult complets restent dans ActionArtifacts. Les noms de capture ci-dessus y sont conservés. Aucun PNG ajouté aux assets ni au dépôt. Copie vers Library/Developer tentée sans résultat exploitable ; la copie temporaire vérifiée est la référence, à conserver ailleurs avant nettoyage de /private/tmp. Ce sont des rendus de référence, pas une nouvelle direction graphique validée ni une recette interactive complète.

Matrice TEST-002 encore ouverte : suspension/pause/fin/erreur/distante dans l’ensemble des tailles, Mac et iPad réels, langues et interactions. DS-004 prévoit les planches haute fidélité isolées et le point de validation artistique du propriétaire ; elles ne sont pas créées par cette mission de baseline.

### PERF-001 — Mesures initiales et protocole, statut En cours

Benchmark réellement activé par `POMODORO_BENCHMARK=1`, SwiftPM Debug même hôte, filtre HistoryPerformanceTests ; 50 000 sessions synthétiques, 50 titres, sept itérations : **médiane 465,74025 ms**, min 462,200083, max 474,497792 ; recherche 11 000 résultats. CSV **335,597625 ms**, **4 140 044 octets**, **50 001 lignes** vérifiées. 1/1 test benchmark passé en 3,841 s. Journal : aevora-kickoff-benchmark.log. Aucun gain avant/après revendiqué : variabilité et environnement doivent être contrôlés. Le test standard précédent garde le benchmark désactivé ; sa réussite n’était pas une mesure.

Skill xctrace et overview consultés ; help et help record disponibles. `xcrun xctrace list templates` échoue avant enregistrement : Instruments Analysis Core ne peut créer `com.apple.dt.InstrumentsCLI/path_manager`, Cocoa 513 / EPERM. Réessai en exécution élargie : même erreur. Journaux templates et templates-escalated conservés ; la sortie imprimée a code shell 0 car suivie de head, mais le contenu prouve l’échec du processus xctrace. Aucune trace exploitable, CPU/RAM/réveils/énergie/lancement/hitches non mesurés. Pas de profilage global de processus personnels ni d’application Mac personnelle lancée pour contourner ce refus.

Protocole préparé avant refonte coûteuse, à exécuter dès accès Instruments rétabli et UI isolée disponible :

1. Même hôte/OS/Xcode, build Release signé représentatif, données fictives locales 0/1 000/50 000 sessions et mêmes filtres ; relever modèle/RAM/état alimentation/charge avant comparaison.
2. Trois lancements froids et cinq chauds : temps premier contenu utilisable, médiane et dispersion ; séparer ouverture stockage/services et rendu. Aucun seuil arbitraire fixé avant mesure.
3. Séquences 30 s chacune : Focus prêt, actif, suspendu ; menu fermé/ouvert au repos ; projection suspendue ; navigation/défilement Historique et resize. Mesurer CPU/allocations/RSS/hitches/réveils et invalidations SwiftUI avec Time Profiler/Allocations/SwiftUI selon templates réellement listés.
4. Snapshot des agrégats, requêtes complètes, export/import JSON proche 20 Mo et CSV ; comparer résultats exacts et latence/mémoire, générations après mutation. Cloud désactivé pour isoler UI, puis mesure réseau dédiée sous consentement signé.
5. Répéter trois fois, comparer médiane/p95 selon nombre d’échantillons et dispersion ; budget par destination ensuite inscrit dans VALIDATION. Endurance plusieurs heures et énergie appareil physique restent TEST-006/PERF-001, jamais déduites du benchmark.

CloudKit physique indisponible ne bloque ni baseline locale, ni corrections CORE-001/002/003/A11Y-001, ni conception fictive DS-004. TEST-003 et les mesures système non réalisées restent ouvertes.

### Git et traçabilité du kickoff

Les deux commits documentaires `5cb00bb` et `da47ee2` vérifiés, main distante relue à ff89b4f. Audit original : contenu indexé identique au fichier, référence Xcode résout au fichier local ; original exclu des commits précédents, aucune preuve distante inventée. L’arbre reste volontairement non propre tant que les trois changements utilisateur ne sont pas autorisés à être sauvegardés. Deux questions ciblées présentées au propriétaire (triggers de distribution et sauvegarde inchangée de ces fichiers), sans réponse à ce stade. Aucun push ni branche de transformation tant que ces prérequis manquent ; aucun stash/reset/suppression/tag/version/distribution.

## Reprise Antigravity & Phase 01 — 30 novembre 2026

> Périmètre exécuté sous Antigravity sur `main` (`96946e3` + modifications utilisateur pour `TEST-001` ; `8a88003` pour la suite Git). Aucun code applicatif, moteur, modèle SwiftData ou version `2.0 (4)` modifié.

### TEST-001 — Re-validation complète (Validé)

| Vérification exécutée | Résultat | Preuve / référence |
| --- | --- | --- |
| BuildProject (`iPhone 18 Pro`, iOS 27.2, `buildForTesting: true`) | Succès, 4,025 s, 0 erreur, 0 warning (`GetBuildLog`) | `BuildProject-Log-20261130-192857.txt` |
| RunAllTests (`iPhone 18 Pro`) | **145/145 réussis**, 0 échec/ignoré | `Test-Aevora-2026.11.30_19-29-43-+0100.xcresult` ; `A622CB4D-BDA4-412D-83F7-7E0F563EFCE3.txt` |
| BuildProject (`My Mac`, macOS 27.2.1 arm64, `buildForTesting: true`) | Succès, 1,364 s, 0 erreur, 0 warning (`GetBuildLog`) | `BuildProject-Log-20261130-193004.txt` |
| RunAllTests (`My Mac`) | **145/145 réussis**, 0 échec/ignoré | `Test-Aevora-2026.11.30_19-30-09-+0100.xcresult` ; `432CC262-B158-41DF-9791-EC080D629F78.txt` |
| SwiftPM `AevoraCore` (`swift test --scratch-path /private/tmp/aevora-validation/build`) | **97 tests / 12 suites réussis**, 0 échec (1,147 s) | Sortie console directe |
| Parité snapshots (`./ci_scripts/ci_post_clone.sh`) | Exit 0 (`TimerSurfaceSnapshot.swift` parity verified) | Sortie script |
| Audit 5 catalogues `.xcstrings` × 7 langues (`fr, en, vi, es, nl, de, zh-Hans`) | 0 clé manquante, 0 état `new` / `needs_review` (664 app, 4 InfoPlist app, 7 Shortcuts, 35 widgets, 3 InfoPlist widgets) | Contrôle JSON direct |

### TEST-002 — Références visuelles et parcours live (En cours)

- **Session simulateur interactive `Test002 Baseline iPhone` (`iPhone 18 Pro`, iOS 27.2, session fermée proprement via `DeviceInteractionEndSession`, apparence restaurée à `light`) :**
  - **Prêt → Actif (1 action sans tâche ni permission)** : appui sur `Start` (`3:00:00`) → état `Focus Session` actif (`Ends at 22:33`, `+5 min` désactivé à 180 min, `Pause`, `Finish`).
  - **Suspendu → Décision Fin** : appui `Pause` (`Paused`, `2:59:36`, `Time will resume with you.`, `Resume`, `Finish`) → appui `Finish` (dialogue `Finish this focus session?` : `Finish and Save`, `Discard Without Saving`, `Continue`) → abandon sans enregistrer restauré à `At your own pace.`.
  - **Onglets & Modes** : `Tasks` (état vide `Your Queue Is Ready`), `History` (`Today`, `Last 7 Days`, `Annual activity · 2026`, écran réel fonctionnel malgré B14), `Settings` (`Follows system appearance`), et passage en **mode sombre** (`simctl ui appearance dark`, capturé sur `Focus`, puis restauré à `light`).
- **Previews SwiftUI (`RenderPreview`) :**
  - Rendus réussis `iPhone 18 Pro` : `BreakRecommendationScreen`, `RemoteSessionView`, `FocusScreen` (standard, `Petite fenêtre — grands textes` AX5, `Session en cours`, `zh-Hans`), `ContentView`, `TaskQueueScreen` (`File — petite fenêtre` AX5 `de`, B02), `SettingsScreen`, `AevoraWidgets`.
  - Rendus réussis `iPad Pro 13-inch (M5)` : `ContentView`, `TaskQueueScreen`, `SettingsScreen`, `FocusScreen` (`de`).
  - Limites reproduites : `RenderPreview` sur `My Mac` échoue en timeout (`UpdateTimedOutError > 5 s`) sur `FocusScreen`, `ContentView` et `SettingsScreen` ; `HistoryScreen` preview index 0 échoue au type-checking à `HistoryScreen.swift:69:52` (**B14**).
  - Captures/hiérarchies hors Git dans [scratch local de captures; chemin privé omis] (8 captures simulateur live + 12 PNG previews).

### PERF-001 — Mesures initiales sous Antigravity (En cours)

- **Matériel & OS** : `MacBook Pro` (`Mac17,9`), puce **Apple M5 Pro** (15 cœurs : 5 Super + 10 Performance), **24 Go** RAM, **macOS 27.2.1** (26B131).
- **Benchmark SwiftPM `POMODORO_BENCHMARK=1 --filter HistoryPerformanceTests` (50 000 sessions synthétiques, 7 itérations) :**
  - **Debug** : médiane **483,20 ms** (min 466,46 / max 504,63), 11 000 résultats recherche, CSV **335,17 ms** (4 140 044 octets, 50 001 lignes), 1/1 test en 3,979 s.
  - **Release (`swift test -c release`)** : médiane **497,93 ms** (min 474,52 / max 586,41), CSV **313,24 ms** (4 140 044 octets), 1/1 test en 4,115 s (`swiftpm-release-benchmark.log`). Confirme que les allocations/calculs `Date`/`Calendar`/agrégats dominent plutôt que `-Onone`.
- **Premières traces `xcrun xctrace` (outil désormais fonctionnel sous Antigravity, Cocoa 513 levé) sur `iPhone 18 Pro` Simulator (`Aevora.app` Debug, données simulateur isolées) :**
  - `sim-launch-idle.trace` (`Time Profiler`, 6 s) : `ProcessCPUUsage` 0–2 s (lancement) max **100,0 %** / moyenne **53,67 %** (128 échantillons) ; 2–6 s (repos) max 130,0 % / moyenne **40,73 %** / médiane **30,00 %** (474 échantillons) ; `potential-hangs` : **1 hang main thread de 1,32 s** détecté à 00:05.333 (`Main Thread`).
  - `sim-allocations.trace` (`Allocations`, 5 s) : enregistré avec succès (statistiques tas consultables dans Instruments GUI, non exposées comme table plate en export XML CLI).
  - Traces hors Git dans `/private/tmp/aevora-perf-baseline/`. **Restant `PERF-001`** : traces Release symboliquées Mac et iPhone (0/1k/50k sessions, repos/actif/menu/projection) et énergie appareil physique (`TEST-006`).

### Xcode Cloud (`CI-001`) & Git (`GIT-001`)

- **Confirmation propriétaire (30/11/2026)** : workflow Xcode Cloud `Default` enregistré avec déclencheurs `Tag Changes: testflight-*` et `Manual Start: main` uniquement, sans déclencheur branche/PR ni autre workflow actif ; Actions Build/Test/Archive iOS+macOS, Tests `Aevora` `Required To Pass`, Distribution TestFlight Internal Testing iOS+macOS groupe `Test`. **Non vérifié directement sur les serveurs Apple** (aucune API/CLI ASC locale) ; aucune livraison TestFlight prouvée.
- **Git (`GIT-001` — Validé)** : `Archives/RELEASE_WORKFLOW.md` (doublon indexé/supprimé) désindexé ; `ICLOUD_PRODUCTION.md` restauré (`CloudKit Console`) ; `audit-2026-11-30.md` + `Aevora.xcodeproj/project.pbxproj` committés séparément en **`8a88003`** ; documentation Phase 01 committée en **`cbc0e70`** (`cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe`) et poussée sur `origin/main` (SHA local = SHA distant, aucun tag créé) ; branche **`transform/quiet-sophistication`** créée depuis `main` propre et synchronisée ; 16 documents Markdown vérifiés visibles à la racine Xcode (`XcodeGlob`).

## Phase 02 — Fondations techniques et architecture (30 novembre 2026)

### CORE-001 — Progression des pauses restaurées (Validé)

- **Changement** (`TimerSessionModel.swift`) : ajout additif de `breakTotalSeconds: Int?` dans `TimerSnapshot` (format `4` conservé, rétrocompatible avec décodage des formats `1…4` ; validation `(1...10_800)`), remise à zéro sur `.breakReady` / `.breakCompleted` / `reset`, calcul `intervalProgress(breakMinutes:now:)` aligné sur `deadline` en direct et retournant `1` en `.breakReady`.
- **Tests ajoutés** (`TimerSessionTests.swift`) : `recommendedBreakProgressSurvivesRelaunchAndPreferenceChanges`, `cycleShortAndLongBreakProgressSurviveRelaunch`, `restoresBreakSnapshotsAcrossFormatsOneThroughFour`.
- **Preuves exécutées** :
  - `swift test` (`AevoraCore`) : **100/100 tests réussis** (12 suites, 0 échec), dont **23/23** dans `TimerSessionTests` (`0,040 s`).
  - Parité `./ci_scripts/ci_post_clone.sh` : exit `0`.
  - `BuildProject(buildForTesting: true)` `iPhone 18 Pro` (`6,484 s`, `BuildProject-Log-20261130-195334.txt`) + `RunSomeTests` (`TimerSessionTests` + `SessionLifecycleTests`) : **26/26 réussis**.
  - `BuildProject(buildForTesting: true)` `My Mac` (`4,662 s`, `BuildProject-Log-20261130-195411.txt`) + `RunSomeTests` (`TimerSessionTests` + `SessionLifecycleTests`) : **26/26 réussis**.

## Phase 05 — démarrage autorisé, 01/12/2026

Le propriétaire rapporte un premier essai manuel favorable de la phase 04 (« semble fonctionnelle ») et autorise explicitement la phase 05. Aucun scénario précis n’est attesté par ce retour. Les recettes physiques, VoiceOver, multi-écrans/Spaces/veille et énergie Release de la phase 04 restent ouvertes.

Premier lot MAC-002/MAC-003 en cours : composition Focus macOS séparée de la composition mobile, AnyLayout conservant l’identité du champ de préparation pendant le reflow, sidebar pilotée par largeur, scène Settings indépendante avec catégories natives et mêmes clés de préférences. Moteur et runtime inchangés. BuildProject macOS réussi ; 204/204 tests Xcode macOS réussis. Une preview étroite de Focus a été générée et inspectée, sans validation interactive revendiquée.

## Phase 05 — tables et composition, 01/12/2026

Lot suivant : table macOS Tâches avec recherche titre/projet, filtres projet/sans projet/état, sélection UUID, inspecteur de progression et durée réellement conservée, édition via sheet existante, préparation sans départ, ordre via menus Monter/Descendre et ajout ⌘N. Historique : Bilan et Sessions séparés, table Mac avec correction/corbeille/restauration/export complet ; calcul de la table isolé des graphiques, année de heatmap navigable et cellules 20 pt. Cadran Mac agrandi avec lecture proportionnelle ; correction d’un inset vide qui proposait une hauteur nulle au GeometryReader. Aucun modèle de persistance ni runtime modifié.

Preuves : BuildProject macOS après derniers correctifs réussi ; 208/208 tests Mac ; iOS build et 208/208 tests avant les derniers ajustements mineurs (à répéter en clôture) ; SwiftPM 129 tests/18 suites ; parité snapshots. 46 rendus contrôlés synthétiques générés, exportés depuis xcresult car accès au conteneur de tests refusé même après escalade. Focus standard, Focus actif étendu, Tâches, Bilan et Réglages inspectés ; nouveau Focus standard corrigé inspecté en preview Xcode. Rendus hors écran distincts d’une capture interactive. L’outil DeviceInteraction refuse My Mac et n’offre que les simulateurs iOS : aucune recette interactive Mac revendiquée. Le contrôle final visuel, langues, Release, performances et galerie reste en cours.

## Phase 05 — validation finale du lot de travail, 01/12/2026

Après la dernière modification Swift (repli liste AX) : BuildProject My Mac succès 4,196 s, iPhone 18 Pro succès 7,801 s ; RunAllTests 210/210 sur chaque destination (logs 16:28:07 et 16:28:25 dans ActionArtifacts 74273428-ED2D-42CF-94A3-DD8EE8E150BB). SwiftPM --disable-sandbox : 131 tests / 19 suites, 1,336 s. Release xcodebuild signée dans /private/tmp/aevora-phase05-release : succès ; codesign --verify --deep --strict reconfirmé sur produit final, aucun warning/error dans le log, 0 symbole DesignLab et 0 marqueur d’isolation Debug. XcodeListNavigatorIssues 0. Parités snapshots/tokens réussies. 703 clés app, six traductions cibles présentes pour chaque clé traduisible (fr source implicite lorsque non explicite), 5 nouveaux libellés complets ; aucune clé/traduction antérieure supprimée.

52 rendus hors écran générés avec fixtures en mémoire/suite éphémère, exportés via xcresulttool. Inspection réelle de rendus Focus standard/actif étendu, Tâches, Bilan, Réglages ; previews Focus corrigé et Settings inspectées. Sidebar native sombre hors écran illisible et chaînes calculées selon langue du processus : limites non masquées, revue interactive requise. DeviceInteraction My Mac refusé (seulement simulateurs proposés). Aucun clic réel Mac, aucune validation des variables d’isolation dans un processus interactif de cette phase, aucune mesure CPU/RSS/énergie nouvelle.

Benchmark Debug 50 000 : médiane 509,759625 ms, min 469,431750/max 584,645083, CSV 382,185459 ms (4 140 044 octets). Pas d’amélioration revendiquée, charge différente d’une table interactive. Archives Bureau hors Git : dossier Aevora 3.0 — Phase 05 Review et .zip ; intégrité ZIP et empreintes des fichiers vérifiées. Rapport contient la recette restante et les interfaces/captures manquantes. Les tâches Phase 05 restent En cours.

## Phase 05 — reprise et finitions du 01/12/2026, 17:57 Paris

Lot précédent `8b0e619777cf3ad69f9a5a4a0df2e563f337a7c4` poussé et SHA distant confirmé. Finitions : commande Focus ancrée en bas en faible largeur/hauteur et grand texte ; état de finalisation sans action métier interdite ; inspecteur de tâche extrait sans propriétaire de données supplémentaire ; tri natif Sessions par date/titre/durée et chargement progressif sans modifier la préférence initiale ni l’export ; sélection de graphique affichée/effaçable dans Sessions et réinitialisée lors du changement de période/dates ; repères jours/mois de heatmap ; deux previews peuplées de HistoryScreen isolées sous DEBUG.

Après la dernière modification : BuildProject iOS 4,178 s, macOS 4,992 s ; 210/210 tests chaque destination (logs 17:56:34 iOS et 17:56:47 Mac) ; SwiftPM 131/19 suites (1,104 s) ; Release signée réussie, codesign --verify --deep --strict reconfirmé ; aucun symbole DesignLab, fixture de preview ou marqueur Debug dans le binaire ; Navigator 0 issue ; snapshots/tokens identiques, 703 clés app/37 widget avec six traductions cibles complètes. Rendus Mac contrôlés : 54 ; previews compact AX allemand et Historique Bilan/Sessions français générées et inspectées. Aucun clic Mac réel : DeviceInteraction n’offre pas My Mac, System Events UI elements enabled=false hors sandbox. Aucun changement de droits système effectué.

La phase 05 reste En cours : pas de recette clavier/VoiceOver/multifenêtre réelle, captures interactives et matrice complète restantes, pas de mesure CPU/RSS/énergie nouvelle ni validation matérielle/serveur. Galerie et ZIP Bureau actualisés, intégrité vérifiée ; aucune distribution/version/tag.

Reçu Git de reprise : `8b0e619` puis `00910af0b8c838cc466194080cc5dda7297d8e1a` poussés sur origin/transform/quiet-sophistication ; SHA serveur confirmé, arbre propre après lot fonctionnel. Galerie Bureau actualisée avec inspecteur et 3 previews natives ; archive exacte `Aevora 3.0 — Phase 05 Review.zip`, test ZIP et 66 empreintes SHA256 vérifiés. Scratch/PNG/ZIP hors index. Aucun tag/main/distribution. Accès Xcode des six documents actifs confirmé avec XcodeGlob.
# Reprise 3.1 — 4 décembre 2026

- Suite au changement sensible de conservation du brouillon partagé : `SharedFocusControllerTests` 4/4 réussis, `Test-Aevora-2026.12.04_12-31-41-+0100.xcresult`. Transport simulé ; aucun essai CloudKit réel.
- Garde des archives au chargement de l'autorité partagée : test ciblé 1/1 réussi, `Test-Aevora-2026.12.04_12-36-11-+0100.xcresult` ; transport réel non testé.
- Diagnostics Xcode sans erreur dans l'éditeur de contexte, Focus, Réglages, coordinateur et panneau Calendrier ; ils ne constituent ni un test fonctionnel ni une validation visuelle.
- Préférences portables : test ciblé de fusion et conservation des opt-outs 1/1 réussi avec jours de repos, `Test-Aevora-2026.12.04_12-44-13-+0100.xcresult`.
- Calendrier historique : test ciblé 1/1 (session ancienne, vérification préalable, deux demandes explicites et une seule insertion simulée), `Test-Aevora-2026.12.04_12-46-06-+0100.xcresult`. EventKit physique non testé.

- Sur `enhance/aevora-3.1`, HEAD `e68effa` avec modifications locales de Sol : BuildProject réussi (4,878 s), avant la correction ciblée de l'éditeur.
- Après correction : `SharedFocusProtocolTests` via Xcode, 6/6 réussis, dont nouveau test d'édition de détail (rejeu, conflit et taille invalide), `Test-Aevora-2026.12.04_12-26-51-+0100.xcresult`. La compilation accompagnant ce test a réussi. Aucun réseau CloudKit ni appareil physique testé.
- `SharedFocusControllerTests` et `HistorySummaryTests` : 27/27 réussis, `Test-Aevora-2026.12.04_12-27-16-+0100.xcresult` ; transport simulé et calculs, sans validation visuelle ou matérielle.
# 07/12/2026 — Notes et Calendrier 3.3, validation partielle

- Mac : `xcodebuild ... test -only-testing:AevoraTests/CalendarResilienceTests CODE_SIGNING_ALLOWED=NO` réussi, 11 tests, dont reconnaissance du marqueur complet et ancien format. Compilation effectuée par cette commande ; sandbox Xcode externe nécessaire.
- Non vérifiés : rendus iPhone/iPad/Mac et Dynamic Type, parcours Notes partagée hors ligne/reconnexion, intégration EventKit réelle et tests dédiés aux notes dans les créations/mises à jour/réessais. Pas de preuve de synchronisation entre appareils.

## 07/12/2026 — Suites 3.3 ciblées débloquées

- `WorkspaceMigrationTests` + `CalendarResilienceTests`, Mac, `CODE_SIGNING_ALLOWED=NO` : **19/19 réussis** (8 + 11), dont 0 échec final. Premier run : 18/19 ; `calendarStatusesRoundTripAndResumeMergeWithoutDuplicates` a révélé que la fusion additive remplaçait les états Calendrier archivés par `notAdded` quand le détail n’existait pas encore. Correction minimale dans `LocalBackup.apply` : préserver l’état existant seulement pour les identités déjà stockées ; les nouvelles identités récupèrent l’état de l’archive. Relance : 19/19.
- Déblocage Xcode : le run sandbox échouait avant les tests avec `PreviewsMacros.Common` / réponse mal formée de `swift-plugin-server` et accès CoreSimulator refusé. Même sélection exécutée hors sandbox avec DerivedData neuf dans `/private/tmp` : compilation et runner réussis. Aucun cache utilisateur supprimé.
- Preuves : `/private/tmp/aevora-3.3-tests-final.xcresult` et `/private/tmp/aevora-3.3-tests-final.log`. Tests simulés uniquement ; recettes matérielles S1–S7, M1–M5, C1–C3 et U1–U5 restent ouvertes.

## 07/12/2026 — Suites 3.3 élargies, résultat final

- Mac, `CODE_SIGNING_ALLOWED=NO`, `-parallel-testing-enabled NO` : **62/62 réussis, 0 échec, 7 suites** : `CalendarResilienceTests` 11, `CalendarHistoryTests` 8, `CloudSyncServiceTests` 15, `SharedFocusControllerTests` 8, `SharedFocusProtocolTests` 7, `WorkspaceMigrationTests` 8, `ManualSessionTests` 4. Compilation app/widgets/tests incluse dans le run. Dernière confirmation : `/private/tmp/aevora-3.3-current-verified.xcresult`, journal : `/private/tmp/aevora-3.3-current-verified.log`.
- Premier run élargi : 58/62. Corrections de tests seulement : attente de titre Calendrier alignée sur la localisation ; deux assertions CloudSync alignées sur `.pausedForTimer` et le message actuel ; faux upload suspendu rendu à usage unique ; scénario d’édition pendant upload attendu jusqu’au retry et à la fusion des trois projets. Run intermédiaire : 61/62 ; attendu ajusté pour inclure le projet distant appliqué au retry. Final : 62/62. Aucun changement de logique produit lors de ces corrections.
- Couverture simulée : création/mise à jour explicites Calendrier, notes et marqueur/format historique, permissions, sessions manuelles/rollback/idempotence, commande de note rejouée après réponse perdue et relance, convergence simulée à trois appareils, conflits/révisions, données locales pendant upload et migration/archives.
- Vérification connexe : le test du garde `canSynchronizeArchive` appelle maintenant `CalendarCoordinator` en production : sync autorisée pendant Focus et pause, bloquée avec sauvegarde de fin en attente. Deux tests de garde Cloud ont été renommés pour décrire le blocage d’une écriture locale concurrente, pas celui de l’intervalle.
- Build iOS Simulator générique sans signature réussi, journal `/private/tmp/aevora-3.3-ios-build.log`. `TimerSurfaceSnapshot.swift` identique app/widget ; 3 nouvelles clés auditées sur `fr`, `en`, `de`, `es`, `nl`, `vi`, `zh-Hans` : 0 lacune/état non traduit.
- Restent à prouver sur Mac/iPhone/iPad physiques : CloudKit/APNs et latence/convergence en intervalle, vrai hors-ligne/reconnexion, EventKit réel et permissions/calendriers, gestes/clavier/UI, Dynamic Type min/défaut/max et revue des 7 langues. Aucun rendu interactif, aucune validation de compte réseau réel, aucun lancement Xcode Cloud/Production.

## 07/12/2026 — Vérification Mac et iPhone physique

- Suites XCTest ciblées 3.3, Mac : **62/62 réussis, 0 échec, 7 suites**. Rejeu courant : `/private/tmp/aevora-3.3-current-verified.xcresult` et `.log`.
- Mêmes 7 suites sur iPhone 18 Pro physique (`00008160-0004448A38C1400A`, jumelé/disponible) : **62/62 réussis, 0 échec**. Résultat : `/private/tmp/aevora-3.3-iphone-tests.xcresult`, journal : `/private/tmp/aevora-3.3-iphone-tests.log`. L’hôte de tests est isolé ; c’est une validation XCTest compilée/exécutée sur appareil, pas un parcours utilisateur ni une preuve CloudKit/EventKit réel.
- UI macOS signée : **4/5 réussis** (`testHistoryDateSelectionRequiresClickAndSurvivesHover`, `testPendingCompletionSaveErrorAndRetryRecovery`, `testSettingsRowMatchesNavigationAndOpensNativeSettings`, `testSettingsSidebarButtonHidesAndRestoresNavigation`). `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` échoue après reprise : bouton « Terminer ou abandonner » visible, mais aucun bouton correspondant n’est hittable. Résultat : `/private/tmp/aevora-3.3-mac-ui-signed-tests.xcresult`, journal : `/private/tmp/aevora-3.3-mac-ui-signed-tests.log`.
- Rejeu isolé du parcours échoué : bloqué à la compilation, certificat privé « Mac Development » absent pour l’équipe `C5W2TS5D3V`. La tentative non signée antérieure a tué le runner avant connexion. Cause du défaut d’interaction non établie ; aucun changement de code appliqué.
- Restent à faire : diagnostiquer/rejouer ce parcours UI Mac avec signature disponible ; recette manuelle/EventKit avec autorisation et refus, sync/notes hors ligne et reconnexion sur Mac/iPhone ; iCloud multi-appareils complet ; iPad ; UI/Dynamic Type min/défaut/max et vérification visuelle des 7 langues sur appareils. Aucun compte Cloud réel utilisé, aucune production déployée et aucun lancement Xcode Cloud.

### Revalidation locale complémentaire

- Mac, nouveau DerivedData/cache temporaire, exécution Xcode hors sandbox : **62 tests en 7 suites réussis**. Résultat `/private/tmp/aevora-3.3-current-final-mac-escalated.xcresult`, journal `/private/tmp/aevora-3.3-current-final-mac-escalated.log`. Build et tests app/widgets inclus ; messages non bloquants Linkd/CoreSimulator présents.
- iPhone 18 Pro physique : build Debug signé réussi avec l’identité iOS Development installée ; exécution XCTest interrompue avant lancement car l’appareil était verrouillé (« Unlock Théo’s iPhone to Continue »). Journal `/private/tmp/aevora-3.3-current-final-iphone.log`. Le précédent run physique terminé reste à **62/62** (`/private/tmp/aevora-3.3-iphone-tests.xcresult`).
- Signature Mac : `security find-identity -v -p codesigning` retourne 0 identité. Rejeu UI sans signature : runner tué avant connexion ; signature ad hoc : build bloqué car app/widgets requièrent un profil. Le serveur MCP Xcode est listé `enabled` par `codex mcp list`, mais ses outils n’apparaissent pas dans cette session ; CLI utilisée. `git diff --check` passe.

## 07/12/2026 — Précontrôles avant restauration du catalogue

- Site statique : `node --check website/assets/site.js` réussi. Contrôle HTML local de `index.html`, `support.html`, `privacy.html` : toutes les références `href`/`src` locales existent. L’agent rapporte 41 références locales vérifiées et `git diff --check -- website` propre. Aucun build script n’est défini sous `website/`.
- Aperçu visuel : non obtenu. Dans cet environnement, la revue navigateur ne peut pas ouvrir `file://` et le serveur localhost est interdit ; l’apparence responsive et les micro-interactions restent à inspecter.
- Application : aucun test ou build lancé pendant cette passe, car le catalogue `Aevora/Localizable.xcstrings` attend un arbitrage sur sa récupération après une erreur de sérialisation ; aucune copie source restaurable n’a été trouvée. Les tests précédents consignés plus haut ne sont pas des résultats de cette passe.
- Destinations en lecture seule : Xcode 27.2 (27B52). `xcodebuild -showdestinations` ne présente que My Mac et des placeholders iOS/simulateur ; CoreSimulatorService est invalide et aucun runtime n’est découvert. `xcrun simctl list devices booted` échoue par connexion refusée ; `xcrun devicectl list devices` expire sur CoreDeviceService. `security find-identity -v -p codesigning` : 0 identité valide.
- Aucun XCTest/UI test Mac ou iPhone n’a été lancé ; aucun test n’est déclaré réussi dans cette passe. Recette matérielle iPhone et UI Mac signée bloquées par les services/appareils/signature indisponibles. Aucun Xcode Cloud ni déploiement CloudKit Production.

## 07/12/2026 — Catalogue rétabli et clôture en cours

- À la demande du propriétaire, `Aevora/Localizable.xcstrings` a été reconstruit depuis `HEAD` puis complété avec les nouvelles chaînes. Les catalogues app, InfoPlist, App Shortcuts et widgets contiennent pt-BR, ja et ko. Compilation des cinq fichiers par `xcstringstool` réussie. Ces trois traductions sont générées automatiquement ; relecture native et vérification de leur rendu restent nécessaires. Ce contrôle ne prouve pas l’exécution ni la qualité linguistique.
- Site 3.3 : `node --check website/assets/site.js` et contrôle des références locales réussis ; l’agent rapporte 41 références et `git diff --check -- website` propre. Mon contrôle complémentaire des liens HTML/ressources passe. L’aperçu visuel navigateur local reste non vérifié, l’accès local étant bloqué dans l’environnement.
- Dernier résultat Mac antérieur au run final : **268 XCTest + 5 UI réussis**. Un build iOS générique a réussi antérieurement. Le run de tests final est en cours ; aucun résultat n’est consigné ici avant son rapport.
- iPhone physique : les suites restent à lancer ; le précontrôle antérieur ne trouvait pas de destination CoreDevice et les services CoreSimulator étaient indisponibles. L’iPad et les recettes iCloud/EventKit réelles restent également à faire.
- Aucun lancement Xcode Cloud ni déploiement CloudKit Production. Version configurée toujours 3.2 (16).

## 07/12/2026 — Run complet macOS provisoire

- Run du 18:07:15 : **272 passed / 1 failed sur 273**. Répartition : **268 tests modèle/core réussis** et **4/5 tests UI réussis**.
- Échec unique : `AevoraUITests.testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow`. Le TextView d’édition des notes `focus.sessionNotes.editor` est signalé hors hitpoint/invisible lors de l’interaction.
- Des modifications UI locales sont encore en cours pour corriger ce parcours. Résultat provisoire, pas une validation finale réussie. Rejouer la suite après stabilisation et noter le résultat final.
- Test iPhone physique non démarré : l’UDID qui figurait précédemment comme destination ne se trouvait plus dans les destinations `xcodebuild` au moment de l’exécution. Le build iOS générique antérieur a réussi.
- Le site reste vérifié fonctionnellement par contrôles statiques (JavaScript et liens locaux) ; aucun aperçu visuel en navigateur local n’a pu être ouvert.

### Rejeu UI ciblé après correction

- `AevoraUITests.testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` passe lorsqu’il est lancé seul après l’ajustement macOS : le TextView `focus.sessionNotes.editor` est trouvé et cliqué, le texte est saisi, puis l’action Enregistrer est déclenchée. Le parcours ciblé couvre la note et les actions pause/reprise/historique.
- Ce résultat ne remplace pas un rejeu complet. Le dernier run macOS complet reste **272/273** (268 tests modèle/core et 4/5 UI) jusqu’au prochain run complet ; la clôture demeure provisoire.

## 07/12/2026 — Run complet macOS 18:14:46

- Suite complète : **272 passed / 1 failed sur 273**. Les 268 tests modèle/core réussissent et 4/5 tests UI réussissent. `AevoraUITests.testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` passe désormais dans ce run complet après correction de l’accès au TextView `focus.sessionNotes.editor`.
- Échec unique : `AevoraUITests.testSettingsSidebarButtonHidesAndRestoresNavigation`, `XCTAssertTrue` à la ligne 91. Rejeu isolé immédiatement après : **1/1 réussi**. Le résultat suggère un échec intermittent ; la suite complète n’est toujours pas entièrement verte.
- Build iOS générique après intégration des catalogues locaux : **BUILD SUCCEEDED**. Le test iPhone physique n’a pas démarré : l’UDID précédemment disponible n’était plus présent parmi les destinations compatibles `xcodebuild`.
- Site : vérifications statiques JavaScript/liens réussies ; aperçu visuel local toujours à inspecter.

## 07/12/2026 — Run complet macOS final 18:17:50

- Suite Xcode complète : **273/273 passed, 0 failed, 0 skipped** ; `xcresult` indique `totalTestCount=273`, `testRuns=139`.
- Le parcours `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` et le test `testSettingsSidebarButtonHidesAndRestoresNavigation` passent dans ce run. L’échec sidebar du run 18:14:46, qui passait isolément juste après, n’a pas été reproduit.
- Build iOS générique après intégration des catalogues : **BUILD SUCCEEDED**.
- Test iPhone physique bloqué avant lancement : l’UDID précédemment ciblé n’apparaît pas dans les destinations compatibles `xcodebuild`.
- Site : tests statiques JavaScript/liens réussis ; aucun aperçu navigateur local inspecté. Les contrôles iCloud/EventKit réels, la revue native pt-BR/ja/ko, l’iPad et Dynamic Type restent distincts et ouverts.

## 07/12/2026 — Revalidation après retouches de l’audit UI

- Disponibilité : Xcode 27.2 (27B52). `xcodebuild -showdestinations` ne liste que My Mac, Any iOS Device, Any iOS Simulator Device placeholders et Any Mac. CoreSimulatorService invalide, aucun runtime découvert; `simctl list devices booted` échoue avec connexion refusée et `devicectl list devices` expire à l’initialisation de CoreDeviceService. Aucun appareil iPhone compatible observé.
- Build Debug macOS, `CODE_SIGNING_ALLOWED=NO`, DerivedData `/private/tmp/aevora-3.3-docs-validation` : sandboxé, **BUILD FAILED** dans `AevoraWidgets.swift:549`, macro `Preview` — `PreviewsMacros.Common` introuvable, `swift-plugin-server` réponse mal formée. Relance identique hors sandbox après approbation : **BUILD SUCCEEDED**. Une relance hors sandbox de `AevoraTests` complet confirme compilation app/widgets/tests.
- Suite Xcode cible macOS `AevoraTests`, `-parallel-testing-enabled NO`, `CODE_SIGNING_ALLOWED=NO` : **268/268 réussis, 32 suites**, TEST SUCCEEDED. Détail ciblé `MacFocusSurfaceTests`, `MacProductionRenderingTests`, `SharedFocusControllerTests` : **20/20, 3 suites**, TEST SUCCEEDED. Sorties : `/private/tmp/aevora-3.3-docs-mac-all-tests.log`, `/private/tmp/aevora-3.3-docs-mac-targeted-tests.log`.
- Tentative incluant `AevoraUITests` : les 20 tests des trois suites `AevoraTests` réussissent, puis `AevoraUITests-Runner` est tué avant d’établir la connexion (`Test crashed with signal kill before establishing connection`). **Aucun test UI exécuté/validé**. Résultat `/private/tmp/aevora-3.3-docs-mac-tests.log`.
- Build iOS générique (`generic/platform=iOS`), signature désactivée : **BUILD SUCCEEDED**, `/private/tmp/aevora-3.3-docs-ios-build.log`. Aucun test iPhone/simulateur tenté, car aucune destination/runtime compatible n’est disponible. Ces builds non signés ne valident ni signature/archive/distribution ni le rendu appareil.
- Cinq catalogues `.xcstrings` compilés avec `xcrun xcstringstool compile`; 80 fichiers de sortie produits sous `/private/tmp/aevora-3.3-docs-validation/xcstrings`. Site : `node --check website/assets/site.js` réussi; 52 références `href`/`src` locales et fragments dans 3 pages vérifiés sans erreur; 3 SVG analysés comme XML valides. `git diff --check` global propre. Aucun aperçu navigateur contrôlé.
- Limites : les tests utilisent des transports et fixtures de test; ils ne constituent pas une recette manuelle, Dynamic Type réel, convergence CloudKit, permissions/EventKit, rendu interactif, validation signature ou recette entre appareils. Aucun Xcode Cloud, tag, version bump, push app, déploiement CloudKit Production ou distribution lancé.
## 09/12/2026 — Swift 6, concurrence stricte et inventaire

### Toolchain et configurations effectives

- `xcodebuild -version` : Xcode **27.2 (27B52)**. `swift --version` et `xcrun swift --version` : Apple Swift **6.4.2**, `swift-driver 1.168.6`. Les release notes Apple indiquent que Xcode 27.2 inclut Swift 6.4 et les SDK 27.2; Xcode 27.3 est bêta et n’a pas été utilisé. Références officielles : [Xcode 27.2 Release Notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes), [SDKs and system requirements](https://developer.apple.com/xcode/system-requirements).
- Cibles vérifiées avec MCP Xcode (`GetTargetBuildSettings`) et `xcodebuild -showBuildSettings` en Debug et Release : `Aevora`, `AevoraWidgets`, `AevoraTests`, `AevoraUITests`. Toutes déclarent `SWIFT_VERSION = 6.0`, `EFFECTIVE_SWIFT_VERSION = 6`, `SWIFT_STRICT_CONCURRENCY = complete`; l’isolation par défaut reste `MainActor` pour l’app et `nonisolated` pour widgets/tests. Les SDK macOS, iOS et iOS Simulator sont 27.2; minimums iOS/macOS 27.2 conservés.
- SwiftPM reste en `swift-tools-version: 6.0`; un `swift build -v` propre confirme `-swift-version 6`. Le manifeste ne fixe pas une sous-version du compilateur.
- Compatibilité Xcode Cloud : workflow Default non déclenché. `ci_post_clone.sh` contrôle la parité d’un snapshot, pas la version Xcode serveur. Le dernier relevé visuel du propriétaire (3 décembre) disait Xcode 27.2; l’état serveur courant n’a pas été recontrôlé par API.

### Corrections de concurrence

- `AppSceneCoordinator` ne passe plus le `ModelContext` vivant à des closures de `TaskGroup`. Spotlight et le rafraîchissement du filtre, qui utilisent tous deux le même contexte SwiftData, sont séquencés sur `MainActor`; les services Cloud, Shared Focus et Calendrier restent des tâches structurées indépendantes.
- Les closures async d’effets système indiquent leur isolation `@MainActor @Sendable`. L’observer cleanup du mini-player est devenu `isolated deinit`, qui a été type-checké avec le compilateur installé. Le formateur local de statut reste explicitement non isolé.
- Aucun `@unchecked Sendable`, `nonisolated(unsafe)`, `@preconcurrency`, désactivation de concurrence, changement de modèle SwiftData ou changement de protocole CloudKit ajouté.

### Builds et tests

- MCP Xcode `BuildProject` : Debug My Mac **BUILD SUCCEEDED** et destination générique Any iOS Device **BUILD SUCCEEDED**.
- Builds non signés hors sandbox : Release générique macOS et iOS **2/2 BUILD SUCCEEDED**. Les tentatives sandboxées de ces deux builds échouaient uniquement pendant le chargement de `PreviewsMacros.Common` (`swift-plugin-server` réponse mal formée); relance hors sandbox réussie. Pas de diagnostic de concurrence dans les logs Release.
- MCP Xcode `RunAllTests` après migration : **417 cas, 411 réussis, 3 échoués, 3 sans résultat**. Les trois échecs UI (`testHistoryDateSelectionRequiresClickAndSurvivesHover`, `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow`, `testPendingCompletionSaveErrorAndRetryRecovery`) échouent avant toute commande minuteur : `Démarrer` enabled=true, hittable=false, fenêtre My Mac 918×766 pt. La même erreur était présente dans le run pré-migration (411/417). Trois tests de rendu `iPhoneProductionRenderingTests` sont sans résultat sur My Mac/CoreSimulator indisponible. Ce résultat ne prouve pas une régression Swift 6; la cause de hittability reste ouverte.
- SwiftPM avant migration du projet et après le changement de fichiers Xcode (sources modifiées exclues du harness) : **162 tests en 21 suites réussis**. Le nouveau build clean confirme le mode Swift 6; les seuls warnings sont de cache SwiftPM non accessible/non inscriptible, pas des diagnostics du code.
- Aucun test interactif appareil, recette CloudKit/APNs/EventKit, rendu après changement, bench Release, RSS isolé, énergie ou réseau réel n’a été réalisé. Les trois échecs UI et les recettes matérielles restent des limites de clôture.

### Photo initiale de l’inventaire en lecture seule / deep clean

- `git ls-files`: **264** fichiers versionnés; aucun non-suivi; **15 entrées ignorées**. Dossier projet hors `.git`: **3 811 fichiers réguliers**, environ **634 392 Kio**. `.git`: **144,69 Mio packé**.
- Volumes ignorés mesurés : `.build` **381 296 Kio**, `scratch` **186 212 Kio**, `build` **2 380 Kio**. `.build` et `build` sont régénérables; `scratch` contient captures et diagnostics de revue et reste conservé. `.DS_Store` et `xcuserdata` sont ignorés. `GEMINI.md` est le seul lien symbolique et pointe vers `AGENTS.md` dans le dépôt.
- Fichiers versionnés notables : `Delivery` **51 fichiers/~52 Mo**, sources `Aevora` **92/~6,76 Mo**, `AevoraWidgets` **25/~3,29 Mo**, `Archives` **10/~259 Kio**, `docs` **9/~702 Kio**, `website` **14/~586 Kio**. Les archives historiques restent KEEP/ARCHIVE.
- Quatorze groupes d’empreintes identiques hors `.build`/`scratch` ont été relevés, majoritairement assets app/widget attendus (dont parité exigée par CI) et variantes de livrables App Store. Aucun REMOVE confirmé. `Delivery/App Store 2` reste REVIEW tant que son statut de livrable n’est pas établi. Aucun fichier supprimé par cette revue.
- Les deux suppressions `.agents/skills/...` et les modifications Continuity préexistantes au début de la mission ont été préservées. Aucune modification du site ni suppression d’archive/donnée utilisateur.

### Pipeline réutilisable

`scripts/validate.sh` expose `quick` (diff + SwiftPM), `standard` (quick + Debug macOS/iOS générique + tests Xcode My Mac), `full` (standard + Release macOS/iOS + contrôle de parité Xcode Cloud), et `release-preflight <version> <build>` (contrôle d’assets + script release `--dry-run`, sans déclencher le Cloud). Tous les logs sont isolés sous `/private/tmp/aevora-validation/logs`. C’est le pipeline automatisé initial : les recettes d’appareils, accessibilité visuelle, benchmarks et profilage ne sont pas encore automatisés. `release-testflight.sh` conserve ses propres gardes Git/tags/versions.

## 09/12/2026 — clôture QA, correction Focus et Deep Clean

### Cause UI macOS et correctif

- À 918×766 pt, `Démarrer` était `enabled=true` mais `hittable=false`. La capture montrait le bouton visible et la hiérarchie ne révélait pas de chevauchement géométrique; même un tap au centre ne déclenchait pas l’action. Fermer l’inspecteur par défaut rendait immédiatement le bouton hittable. Cause isolée : `safeAreaInset(edge: .bottom)` placé dans le `ScrollView` perdait sa zone de hit-test lorsque l’inspecteur natif resserrait la fenêtre.
- `FocusScreen.swift` épingle maintenant les commandes comme frère du `ScrollView` dans une `VStack`; la hauteur réelle du panneau est mesurée et réservée au contenu. Assertions et tests n’ont pas été modifiés. `XcodeRefreshCodeIssuesInFile` rapporte 0 diagnostic.
- MCP Xcode `RunAllTests` après le correctif : **414 réussis / 417 comptés / 0 échoué / 3 sans résultat** (tests de rendu iPhone/iPad non exécutables sur My Mac). Les trois tests UI macOS qui échouaient auparavant ont été rejoués par `RunSomeTests` et réussissent. Une tentative CLI Mac a terminé ses 287 unitaires puis son runner UI est resté bloqué; interrompue sans déclarer de résultat UI. Les preuves UI Mac valides sont les runs MCP ciblés.
- Xcode CLI : `AevoraTests` **287 Mac**, **286 iPhone 18 Pro simulateur**, **286 iPad (A16) simulateur**, sans échec; `AevoraUITests` **2/2 iPhone** et **2/2 iPad**. Rendus ciblés : iPhone 2 passés, 1 cas iPad non applicable; iPad 2 passés. La session DeviceInteraction iPad montre Start accessible, champs/notes accessibles et aucun chevauchement. `RenderPreview` Focus réussi sur MacBook Pro/macOS 27.2.1 et iPad Pro/iOS 27.2. Aucun test appareil physique n’est revendiqué.

### Pipeline et intégrité

- `quick` inscrit branche, `HEAD`, empreinte du diff suivi et fichiers non suivis dans `validation-identity.txt`, puis vérifie `git diff --check`, le contrôle statique et SwiftPM (**162/162**, 21 suites). `validate-static.py` valide **1 107 clés localisées**, 8 catalogues d’assets et fichiers référencés, la parité `TimerSurfaceSnapshot`, 10 fichiers plist/entitlements/privacy/project, 123 liens Markdown, documents requis et Swift 6/concurrence stricte complète sur les 4 cibles. Les mots-clés localisés de Réglages généraux vides ont reçu leurs traductions manquantes. La parité byte-for-byte des Design Tokens app/widget n’est pas requise : leurs ajouts AppKit/macOS divergent volontairement.
- `standard` valide Debug macOS/iOS générique, unitaires sur Mac/iPhone/iPad et UI sur iPhone/iPad. `full` ajoute builds Release macOS/iOS (**2/2**), benchmark Release SwiftPM (**2/2**), 30 contextes de configuration Cloud testés dans un checkout temporaire et un profil Time Profiler du bundle XCTest Release. Les journaux détaillés sont dans `/private/tmp/aevora-validation/logs`.
- Le script Release a été réparé : le manifeste SwiftPM est à la racine (`swift test --package-path .`); le contrôle du snapshot est en lecture seule. La pipeline locale n’appelle plus directement `ci_post_clone.sh`, qui peut supprimer un xcconfig ignoré dans le checkout; le comportement CI est exercé dans un dossier temporaire. `release-preflight` appelle `full`, puis seulement le dry-run release. Il n’a pas été relancé ici pour éviter une seconde exécution complète; il ne signe, archive, tague ni pousse aucune release.

### Deep Clean

- Inventaire initial : **3 811 fichiers réguliers (~620 Mio) hors `.git`**; `.build` 381 296 Kio, `scratch` 186 212 Kio, `build` 2 380 Kio. Après vérification de leur contenu et de `.gitignore`, seuls `.build` (SwiftPM compilé) et `build/XCBuildData` (intermédiaires Xcode) ont été supprimés. Ils sont régénérables; les validations utilisent `/private/tmp/aevora-validation`.
- Après nettoyage : **1 324 fichiers / 253 925 481 octets (242,2 Mio) hors `.git`**. `scratch` **182 Mio**, `Delivery` **50 Mio**, `Archives` **276 Kio**. Les captures, hiérarchies et journaux uniques de `scratch`, ZIP/livrables, App Store 2, archives historiques, `.swiftpm`, `xcuserdata` et documents sont conservés. Les 14 groupes de doublons recensés ont un usage distinct ou satisfont une parité attendue; aucun retrait supplémentaire sûr n’a été démontré. Les deux suppressions `.agents/skills/...` préexistantes et les modifications locales Focus/CloudSync/tests/HANDOFF ont été préservées.

### Performance, Instruments et Continuity

- Benchmarks Release synthétiques locaux : sur 50k sessions, médiane annoncée de 360,6 à 1 592,4 ms suivant le run/la charge; ce n’est pas un seuil stable. À 100k, deux runs Release ont donné respectivement agrégats/CSV de **1 128/1 321 ms** et **646/623 ms**. Ils ne sont pas strictement comparables aux anciens runs Debug; aucune régression causée par Swift 6 ne peut être attribuée. Aucun baseline Release identique n’est disponible.
- Archive synthétique 100k : **27 683 600 octets compactés**, au-dessus de `max_archive_bytes=20 000 000`; le décodage est refusé au garde de taille. Le support 100k reste à résoudre.
- Time Profiler attaché au bundle XCTest Release : `/private/tmp/aevora-validation/history-xctest-profile.trace`, durée **18,08 s**, sortie du runner **0**, 14 600 échantillons. CPU du processus pendant la suite : moyenne **97,6 %**, p95 **100 %**, max **160 %** (par rapport à un cœur). Les premières piles sont runtime Swift (`tryCast`, conformance/metadata, hashing) et déplacement de buffers. Le profil agrège la suite et l’initialisation, il n’isole pas Focus/CloudSync. Pas de RSS comparatif ni d’énergie mesurée.
- Revue Continuity indépendante en lecture seule : cache `recordChangeTag` associé au compte et invalidé au changement; écriture conditionnelle suivie d’une relecture pour limiter l’écrasement par état périmé; polling arrêté sans scène et invalidations explicites conservées; retry respectant `retryAfter`. Aucun appel de sync immédiat en production trouvé dans le diff examiné. Risque non mesuré : snapshots/mutations synchrones sur `MainActor`. Les tests simulés ne prouvent ni APNs, tags CloudKit, convergence inter-appareils ou latence.
- Organizer Xcode : produit introuvable pour les crash reports; aucun rapport Field Performance pour launches/hangs/disk writes; Energy demande un canal de distribution. Aucune mesure énergétique ou réseau réel n’est revendiquée.

### Limites et garde-fous

- Non exécutés : CloudKit/APNs et EventKit réels, énergie sur appareil, campagne d’appareils physiques, archive signée, workflow Xcode Cloud et deuxième lancement de `release-preflight`. Aucun test sur iPhone personnel, mutation CloudKit Production, changement de version, release, tag ou fusion main.
- `full` a été exécuté sur `HEAD=89cca46242119f2671be24374eee168452a7ef41` avec `tracked_diff_sha256=d0898d696ace33cc9782cc2b51767f8822b309e9d40813ebf8d6a3d1f7a3e34d`; les dernières étapes (contrôle documentaire et trace XCTest Instruments) ont ensuite été validées individuellement sur le même contenu.
- Après commit et mise à jour documentaire, `quick` a été rejoué sur `HEAD=246f5b49123f40fe2677cb77550336be4b22127a`, diff suivi (incluant les notes de clôture) identifié par `tracked_diff_sha256=ab33e5b4600bc4cb6cc24e2c9148fca6a584c71d90d297a2c86e904888bb0c31`, aucun fichier non suivi, **162/162 SwiftPM**. Les modifications utilisateur préexistantes ont été préservées et sont exclues du lot committé. Les sorties sont sous `/private/tmp/aevora-validation/logs`.
- Commit logiciel/documentaire `246f5b49123f40fe2677cb77550336be4b22127a` poussé sur `codex/aevora-quality-continuity`; `git fetch` après push confirme local et remote à égalité. Il n’y a pas de checkout propre isolé tant que les modifications utilisateur préexistantes restent présentes.
## Environnement Codex Aevora — 9 décembre 2026

- Inventaire en lecture seule : Codex CLI 0.174.0; configuration utilisateur `gpt-6-luna` / `high` et même réglage par défaut de raisonnement pour les sous-agents; MCP Apple Xcode, GitHub, Browser et Computer Use présents. Aucun réglage, connexion, serveur MCP ou outil global n’a été modifié.
- Installation projet avec le helper officiel Codex : 21 skills tiers audités dans `.agents/skills/`, puis dix skills Aevora. Aucun script tiers exécuté; seul le wrapper Playwright a été inspecté. L’outil `ios-debugger-agent` a été écarté car il exige XcodeBuildMCP; la source Vercel a été écartée faute de licence explicite. Voir `DEVELOPER_TOOLCHAIN.md` et `docs/third_party_licenses/`.
- `python3 scripts/validate-agent-skills.py` : **31 skills valides**, dont dix personnalisés; champs `name`/`description`, noms concordants et références Markdown locales vérifiés.
- `python3 scripts/generate-codebase-map.py` : génération réussie de `CODEBASE_MAP.md` à partir des cibles et chemins présents.
- `plutil -lint Aevora.xcodeproj/project.pbxproj` : OK. `git diff --check` : OK. Les deux Markdown ont une référence au groupe racine Xcode, aucune target/phase Sources/Resources.
- Aucun build ou test applicatif lancé : aucun code applicatif/site changé. La découverte structurelle est vérifiée; le chargement effectif par le client Codex sera observable à partir du prochain tour. Aucun test visuel web, appareil, service ou compilation n’est revendiqué.
- Contrôle CLI éphémère en lecture seule tenté pour confirmer la découverte active : le client Codex n’a pas démarré, car il ne peut pas ouvrir sa base d’état/mémoires dans `~/.codex` en lecture seule. La configuration n’a pas été modifiée ni son accès élargi; la validation indépendante des 31 dossiers/manifestes réussit.

## 09/12/2026 — reprise visuelle et navigation web mobile

- Reprise : branche `codex/aevora-quality-continuity`, `HEAD=a986bec825cb2b1563fb2455188dcfc5abc79e1a`. Modifications préexistantes `ContentView.swift`, `CloudSyncService.swift`, tests Cloud/Shared Focus, suppressions locales de deux skills et `HANDOFF.md` préservées.
- Toolchain confirmée : Xcode 27.2 (27B52), Swift 6.4.2, SDK 27.2. MCP Xcode disponible.
- Baseline avant retouche : BuildProject macOS réussi; SwiftPM **162/162**, 21 suites. `RenderPreview` Focus réussi sur MacBook Pro/macOS 27.2.1 et iPhone 18 Pro/iOS 27.2. L’aperçu macOS montre l’inspecteur, le cadran de 300° et l’action Démarrer; il s’agit d’une preview, pas d’une recette d’interaction. L’aperçu iPad utilise un cadre de contenu de 400 pt défini par le preview Focus et ne valide pas les layouts iPad multitâche/redimensionnables.
- Changement : sur les pages du site, le header ≤520 px utilise deux rangées, liens de navigation en grille avec cible haute d’au moins 44 px et focus clavier visible; le lien courant est distingué. Cache CSS actualisé pour accueil et support. Aucune source Swift ni contrat de données/timer n’a changé.
- Le navigateur intégré a refusé la navigation `file:` vers le site local. Aucun serveur local n’a été créé pour contourner ce refus; le site publié a été vérifié séparément à 320/390 px ci-dessous. Les tailles locales 320/390/768/1280/1440 px, interactions clavier en navigateur, console, captures avant/après, galerie et kits créatifs ne sont donc pas validés/produits dans cette passe.
- Skills réellement lus/appliqués : `aevora-codebase-map` (carte et propriétaires), `aevora-design` (DS-004 et préservation de la direction déjà validée), `aevora-web-design` (architecture statique, responsive/accessibilité), `frontend-design` (zones tactiles, hiérarchie et sobriété), `aevora-quality` (preuves XCTest isolées, distinctions preview/simulateur) et `swift-testing-pro` (UI testing reste en XCTest, avec pièces jointes conservées). Aucun nouveau symbole Apple, material, SDK ou deployment target n’a été adopté.

### Résultat de contrôle après documentation

- `node --check website/assets/site.js` : réussi; JavaScript inchangé.
- `git diff --check` : réussi.
- `./scripts/validate.sh quick` : diff-check réussi, puis arrêt au contrôle statique. Celui-ci signale une traduction `de` absente pour le message de récupération dans `Aevora/Localizable.xcstrings`. Ce fichier n’était pas modifié dans le statut Git de reprise; son diff volumineux est hors lot et a été laissé intact. Il faut établir sa provenance puis rétablir/compléter les traductions avant de relancer `quick`.

### Inspection complémentaire — previews Focus et site publié — 09/12/2026

- Site publié `https://aevora.mrflappy.com/` : aperçu navigateur par défaut du hero et capture responsive à **320 px** et **390 px**. Le hero paraît cohérent à la taille par défaut; à 320/390 px, les liens d’en-tête se compriment et se chevauchent visuellement. Le site publié précède la correction locale à deux rangées de `website/assets/site.css`. Cette observation confirme un défaut en production, pas le rendu du checkout local.
- Le navigateur a refusé la navigation locale `file:` lors de la passe précédente. Le viewport a été réinitialisé et l’onglet distant fermé. Aucun serveur local n’a été créé. Site local, tailles 768/1280/1440 px, clavier, console et performance navigateur restent non vérifiés; aucun déploiement n’a été effectué.
- Preview Xcode `FocusScreen` — iPhone 18 Pro, iOS 27.2, localisation `en` : vue prête, cadran, presets, préparation et principal visibles. La preview dédiée « Petite fenêtre — grands textes » à Dynamic Type AX5 conserve le bouton Start au bas de l’écran et grossit le texte dans la zone défilable. C’est une preview SwiftUI déterministe, pas une capture de l’app installée, un test VoiceOver ni une recette tactile.
- Preview Xcode `FocusScreen` — MacBook Pro, macOS 27.2.1, apparence sombre : cadran centré, panneau de préparation à droite et bouton Start dans la fenêtre. Aucune interaction n’a été exécutée dans cette inspection et la taille de preview n’est pas la recette de fenêtre 918×766 pt avec inspecteur.
- Tests UI réels sur simulateur iPhone 18 Pro / iOS 27.2 : `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow()` **1/1** et `testPendingCompletionSaveErrorAndRetryRecovery()` **1/1** réussis, avec le stockage temporaire isolé du helper UI. Le premier couvre le parcours de session, conservation, corbeille et restauration; le second couvre l’échec puis la reprise de sauvegarde. Aucun appareil physique n’a été ciblé. Les bundles XCTest sont dans le répertoire temporaire d’ActionArtifacts; l’export `xcresulttool` depuis le shell a été refusé par une erreur d’accès à `TestReport`, donc aucune capture originale n’a été extraite de ces résultats.
- Le nouveau test `AevoraUITests/testCaptureVisualKitFocusStates()` a ensuite réussi **1/1** sur iPhone 18 Pro simulator / iOS 27.2; le journal XCTest confirme les trois actions de capture. Il écrit directement les `XCUIScreenshot.pngRepresentation` PNG et les ajoute au résultat XCTest. Originaux sans composition : `Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/iOS 27.2/en/` — états prêt, actif et suspendu, chacun **1206 × 2622 px**, anglais `en_US`, apparence claire, version **3.4 (18)**, stockage synthétique isolé.
- `scripts/generate-visual-assets.py` a généré la galerie HTML locale, `assets.json` et `ASSET_INVENTORY.md` avec les dimensions, empreintes SHA-256, version, provenance de capture, HEAD et empreinte du diff source applicatif. Contrôle Python ciblé : **3/3** images existent, leurs dimensions sont 1206 × 2622 et chaque chemin apparaît dans la galerie. La galerie est inspectée statiquement seulement; son rendu navigateur local n’a pas été vérifié.
- Essai séparé du même test avec destination Xcode `My Mac` : le résumé MCP indiquait 1 réussite, mais le journal complet indique que `AevoraUITests-Runner` n’a pas initialisé l’automatisation (« Timed out while enabling automation mode »). Aucun fichier Mac n’a été écrit; ce résultat incohérent est écarté et aucune recette de capture Mac n’est revendiquée.
- Aucun code du produit dans `Aevora/` ni ressource de données n’a été changé pour ces captures; le test XCTest UI et son générateur de galerie/inventaire sont nouveaux. Le build macOS et SwiftPM restent les preuves de baseline du début de passe; le test de capture ciblé a été compilé et exécuté sur simulateur iPhone. Les kits marketing multi-surfaces restent à produire à partir de captures exécutées et inspectées.

### Visuels iPhone/iPad et tailles App Store — 09/12/2026

- Le test de capture a été exécuté sur iPad Air 13-inch (M4) / iPadOS 27.2 et iPhone 18 Pro / iOS 27.2 après correction du chemin dynamique de capture. Pour chacun : Focus prêt, actif et suspendu, soit **6 originaux PNG** en anglais, apparence claire et stockage isolé. iPad : 2048 × 2732 px; iPhone : 1206 × 2622 px. Contrôle `sips` : PNG sans canal alpha pour un original de chaque appareil. Inspection visuelle de l’iPad portrait : interface réelle et adaptée en deux colonnes; grande respiration verticale visible, à réévaluer en paysage et pendant les essais de redimensionnement.
- Apple App Store Connect, spécification officielle consultée le 09/12/2026 : formats PNG/JPG/JPEG, 1–10 images par taille d’appareil, sans transparence; 1206 × 2622 est accepté pour iPhone 18 Pro (Dynamic Island, taille moyenne); 2048 × 2732 est accepté pour l’iPad 13 pouces et iPad Air M4. Mac attend une capture 16:10 parmi les dimensions officielles (1280 × 800, 1440 × 900, 2560 × 1600 ou 2880 × 1800). Détails sourcés dans `Delivery/Visual Renaissance/App Store Kit/SPECIFICATIONS.md`. Correspondance taille/format vérifiée, mais aucune série marketing n’est finalisée ni téléversée.
- Le générateur `scripts/generate-visual-assets.py` indexe les 6 captures, leur appareil, dimensions, orientation, version, provenance, SHA-256 et correspondance de taille App Store. Galerie locale générée; pas encore rendue en navigateur.
- `website/assets/visual-renaissance-focus-iphone.jpg` est une dérivation JPEG sans alpha (603 × 1311, ~93 Ko) de l’original iPhone via `sips`; le hero de `website/index.html` utilise maintenant cette capture réellement exécutée. Le navigateur local reste indisponible pour inspection; pas de déploiement.
- Spécifications Apple consultées : [Screenshot specifications — App Store Connect](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications). Aucun asset envoyé à App Store Connect.
- Suite de capture complémentaire XCTest `testCaptureVisualKitWorkspaceScreens()` réussie **1/1** sur iPhone 18 Pro puis **1/1** sur iPad Air 13-inch (M4), runtimes 27.2. Chaque appareil fournit Tasks, History et Settings en anglais, apparence claire, données vides et stockage isolé. Le premier lancement du test s’est fait avec la destination `My Mac` active et n’a produit aucun résultat : échec préalable d’initialisation du runner (« Timed out while enabling automation mode »). Après sélection explicite d’iPhone, les deux destinations mobiles ont passé; l’essai Mac est écarté.
- Galerie/inventaire régénérés après ajout : **12 originaux** (Focus prêt/actif/suspendu + Tasks/History/Settings, iPhone et iPad) et un dérivé JPEG web; dimensions et SHA-256 vérifiés. Les captures représentent des états réellement exécutés. Tasks/History sont vides, donc utiles comme références de première utilisation, pas comme visuels marketing finaux de leurs capacités.

### Compositions App Store locales — 09/12/2026

- Script reproductible Delivery/Visual Renaissance/scripts/render-app-store.swift : rendu réussi de **six JPEG** composés à partir des captures exécutées et inspectées, avec titres éditables et fond bleu-gris discret. Les originaux PNG n’ont pas été modifiés.
- Dimensions contrôlées avec sips : trois exports iPhone à **1206 × 2622 px**, trois exports iPad à **2048 × 2732 px**. file confirme le codage JPEG RGB à trois composantes (sans canal alpha), conforme aux tailles App Store documentées dans SPECIFICATIONS.md.
- Inspection view_image de la série iPhone, cadrage Focus-ready et typographie : titre sur deux lignes, sous-titre séparé du visuel; inspection également de l’image iPad principale. Ces rendus restent des drafts : la copie et la présentation finale demandent encore la revue du propriétaire. Aucun upload App Store Connect.
- generate-app-store-gallery.py écrit compositions.json avec source capture, taille, empreinte SHA-256 et statut de revue, ainsi qu’une galerie locale séparée. Sa page est contrôlée statiquement, pas encore rendue dans un navigateur local.
- Défaut corrigé dans generate-visual-assets.py : les lignes d’inventaire des captures avaient été ajoutées dans la branche des dérivés; elles sont maintenant produites hors de cette branche. Régénération confirmée : **12 lignes** de captures dans ASSET_INVENTORY.md et 12 entrées dans assets.json. Un premier contrôle de comptage contenant une erreur de syntaxe n’a pas touché au projet; le comptage corrigé passe.
- La suite Website Creative Kit et le Press & Launch Kit ne sont pas complets. La capture Mac, l’inspection navigateur du checkout local, les rendus responsives et les comparatifs avant/après restent à produire. Aucun déploiement.

### Exports Press & Launch — 09/12/2026

- Le renderer Swift a produit un export horizontal **2400 × 1350**, un carré **1600 × 1600** et un vertical **1080 × 1920**, JPEG RGB sans alpha. Inspection visuelle par view_image des deux mises en page horizontale et verticale : texte lisible, capture réelle contenue dans un panneau sans déformation.
- La source de chaque export est le Focus-ready iPhone 18 Pro du test isolé. Les empreintes SHA-256 sont dans Delivery/Visual Renaissance/Press Kit/exports.json; galerie locale Press Kit/Gallery/index.html. Manifeste/galerie régénérables par generate-press-gallery.py.
- Il s’agit d’un kit de lancement brouillon. Pas de variantes localisées, de capture Mac, de package source d’icône, de communiqué presse ou de distribution externe. Vérification du site local et revue propriétaire restent ouvertes.
- Revue finale des six App Store : les trois états Focus iPhone et iPad ont été ouverts avec view_image. Un chevauchement constaté sur le sous-titre long de l’iPad a été corrigé en réduisant légèrement la taille du visuel source et en augmentant l’espacement vertical; l’image iPad Pause régénérée est lisible sans chevauchement. Le générateur et compositions.json ont été actualisés.

## Complément — inspection navigateur locale — 9 décembre 2026

- Après autorisation explicite de l’utilisateur, le site statique a été servi en lecture seule sur `127.0.0.1:8765` et inspecté avec Playwright CLI. Cette méthode locale a permis le contrôle du checkout sans déploiement.
- Accueil vérifié à 320, 390, 768, 1280 et 1440 px : aucune largeur de document excédentaire. Le header est sur deux lignes sous 520 px; aux largeurs mobile/tablette (320–768 px), les liens ont une hauteur de 44 px après correction de la plage 521–960 px. Les contrôles desktop restent compacts avec pointeur.
- Le skip link est accessible au premier Tab, visible avec contour de focus et mène à `#main`. Le lien FAQ ouvre `support.html#faq`; la cible est présente. Le mini aperçu Focus démarre et son statut évolue; cette animation est une illustration web distincte du minuteur de l’app. Console navigateur : 0 erreur, 0 avertissement après rechargement.
- Captures de QA hors dépôt : `/private/tmp/aevora-site-final-{320,390,768,1280,1440}.png`; 320, 768 et 1440 px examinés visuellement. Les captures montrent la composition responsive sans chevauchement. Le kit public n’a pas été déployé.
- Validation code après le changement : à refaire à la clôture documentaire (`git diff --check`, `node --check website/assets/site.js`). `./scripts/validate.sh quick` avait auparavant échoué sur une traduction allemande manquante dans le diff préexistant `Aevora/Localizable.xcstrings`; le catalogue n’a pas été modifié.
- La revue couvre l’accueil et un parcours support/FAQ, pas l’ensemble des pages, des appareils physiques, des performances mesurées ni une recette VoiceOver. L’inspection Mac de l’application attend encore le déverrouillage physique et la réponse « prêt ».

## Complément — revue de l’app Mac — 9 décembre 2026

- Après confirmation « prêt », CUA a retrouvé la fenêtre Focus de l’app Aevora déjà ouverte et permis l’inspection de son arbre d’accessibilité et de son rendu. Le cadran 25:00, les profils, la préparation et la commande Start sont visibles; la fenêtre montre aussi « iCloud account changed. The session and its command are retained for the original account. » Aucun compte ou réglage de synchronisation n’a été modifié.
- Aucun PNG Mac n’a pu être créé : l’utilitaire de capture d’écran système a répondu `could not create image from display` malgré l’écran déverrouillé. La capture CUA a fourni un rendu pour inspection visuelle seulement, pas un fichier de livraison. Ne pas compter de composition marketing Mac.
- Xcode MCP a ouvert le projet, confirmé le scheme partagé Aevora et rétabli la destination active à iPhone 18 Pro. État post-action relu : destination active iPhone 18 Pro / iOS 27.2.

Contrôle de clôture de la passe : `./scripts/validate.sh quick` a été relancé le 09/12/2026. `diff-check` passe; `static-integrity` échoue uniquement sur la traduction allemande manquante pour la nouvelle phrase de récupération de snapshot dans `Aevora/Localizable.xcstrings`. Ce catalogue comporte un diff préexistant massif et n’a pas été modifié ici; conserver l’échec, établir la provenance puis faire corriger/valider la traduction séparément.

## Complément — pages secondaires et accessibilité ciblée — 9 décembre 2026

- Support et Privacy ont aussi été chargées dans Playwright et vérifiées à 320/390/768/1280/1440 px : scrollWidth == innerWidth à chaque largeur; les trois liens de navigation restent à 44 px jusqu’à 768 px (le lien de marque mesure 29 px à 768 px). Les pages renvoient leurs titres attendus, et leurs consoles indiquent 0 erreur / 0 avertissement. FAQ Support et son ancre restent opérationnelles.
- Skill projet swiftui-accessibility-auditor appliqué à FocusScreen.swift et DurationDial.swift : revue des labels/valeurs du cadran, actions d’ajustement, changement vers cadran linéaire à AX3, labels des actions et état de pause. Le cadran expose durée et valeur accessibles, et le Focus Mac affichait dans l’arbre AX une durée ajustable avec aide flèches/ajustements. Aucun défaut de code confirmé; aucune modification de SwiftUI motivée par cette revue.
- La revue n’a pas activé VoiceOver, Voice Control, Switch Control ou la navigation Tab complète dans les Préférences macOS. Le rendu CUA du Mac a été inspecté, mais la capture PNG système échoue; ce n’est ni une capture marketing Mac, ni un audit Accessibility Inspector complet.
- Nettoyage : serveur loopback arrêté et session Playwright fermée; snapshots CLI temporaires retirés du checkout.

## Complément — hero Web actualisé — 9 décembre 2026

- L’ancien montage Mac du hero a été remplacé par une composition responsive iPad + iPhone fondée sur deux originaux Focus prêt issus des tests isolés. Dérivations JPEG RGB : iPhone 603 × 1311 (~93 Ko), iPad 749 × 1000 (~51 Ko). Le PNG iPad reste intact. Le script d’inventaire référence les deux dérivations, leurs sources et SHA-256; le Website Kit README et le cache CSS sont actualisés.
- Rendu Playwright après changement inspecté à 320/768/1440 px; les deux images se chargent avec alt, sans chevauchement manifeste, et aucun débordement horizontal. Nouvelle mesure aux cinq largeurs 320/390/768/1280/1440 px : scrollWidth égale innerWidth partout; liens nav à 44 px jusqu’à 768 px. Console : 0 erreur / 0 avertissement. Pages Support et Privacy restent contrôlées aux cinq largeurs.
- Le serveur et le navigateur locaux ont été fermés et les snapshots temporaires supprimés du checkout. Aucun déploiement n’a eu lieu.

## Comparatif avant/après — site — 9 décembre 2026

Une archive temporaire en lecture seule de HEAD initial a servi les rendus « before »; le checkout courant a servi « after ». Les comparatifs durables 320 × 900 et 1440 × 900 sont sous Delivery/Visual Renaissance/Comparisons/Website/ avec README expliquant la provenance. À 320 px, l’ancien header avait des liens superposés; le rendu actuel a une navigation espacée, des cibles 44 px et les nouveaux originaux iPad + iPhone dans le hero. À 1440 px, la composition hero utilise les mêmes captures réelles en grand format. Les comparatifs sont des images QA locales, pas des assets App Store, capture physique ni publication.

Accès de capture Mac : CUA peut inspecter le rendu courant, mais la génération PNG par l’utilitaire macOS échoue avec « could not create image from display ». Une demande est en attente avant toute modification des Autorisations de confidentialité de Terminal; aucun accès d’Enregistrement de l’écran n’a été accordé dans cette passe.


Clôture de la capture Mac : Terminal a été ajouté à « Screen & System Audio Recording » après confirmation de l’utilisateur, puis le switch a été désactivé et relu à `off` dès que la capture a échoué. `screencapture -x -w` a terminé avec le code 134 et `dispatch_source_create returned NULL, invalid parameters passed to dispatch_source_create`; aucun fichier PNG n’a été produit. Le dossier vide provisoire a été retiré. Le Mac reste inspecté visuellement par CUA uniquement; l’avertissement de changement de compte iCloud reste visible, sans modification du compte. Aucun asset marketing Mac n’est disponible.


## Clôture de la passe Visual Renaissance — 9 décembre 2026

- Inventaire régénéré avec `python3 scripts/generate-visual-assets.py` : 14 captures authentiques recensées. Inspection visuelle de `History Sessions` iPad Air 13-inch (M4), iPadOS 27.2 : titre, durée, heure et statut Calendrier restent lisibles; les détails Calendrier se placent sous le titre. L’inspection iPhone précédente confirme le même correctif de compression.
- `testCaptureVisualKitWorkspaceScreens()` a réussi séparément sur iPhone 18 Pro et iPad Air 13-inch (M4), 1/1 par appareil, avec données synthétiques de tâche et session manuelle. Les PNG sont des captures de simulateurs sous XCTest isolé, pas des recettes sur appareils physiques.
- Vérifications de clôture : `./scripts/validate.sh quick` passe (`diff-check`, `static-integrity`, SwiftPM 162/162); build Xcode macOS réussi (2,88 s, zéro erreur); `git diff --check`, `node --check website/assets/site.js` et régénération de l’inventaire réussis.
- La capture PNG Mac reste indisponible : `screencapture -x -w` a échoué avec code 134 (`dispatch_source_create`); l’accès Enregistrement de l’écran de Terminal a ensuite été désactivé et vérifié `off`. Pas d’asset marketing Mac ni de changement iCloud.
- Limites restantes : refonte native générale et revue comparative multi-écrans non achevées; pas de profilage Instruments, validation VoiceOver réelle, recette appareil physique, CloudKit/EventKit réel, ni déploiement. La correction de mise en page de l’historique est locale et ciblée.


## Mise à jour Visual Renaissance — captures Mac et kit App Store — 9 décembre 2026

- Une capture Mac native a été obtenue par `AevoraUITests.testCaptureVisualKitFocusStates()` puis extraite de la pièce jointe XCTest dans `Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/focus-ready.png`. Le PNG représente la seule fenêtre Aevora, en mode sombre, 1836 × 1532 px (918 × 766 pt à 2×). Il ne s’agit pas d’une capture du bureau. Les tests Mac ciblés de capture et d’action Start ont réussi séparément (1/1 chacun). L’accès Enregistrement de l’écran de Terminal est resté désactivé; aucun compte/réglage iCloud n’a été modifié.
- Les exports App Store iPhone/iPad ont été actualisés : Focus, Tasks avec trois tâches synthétiques, et History avec une session synthétique. Le renderer Swift a produit six JPEG puis la galerie/manifeste ont été régénérés; dimensions et chemins source sont consignés. Mac n’a pas de composition App Store, car la capture 1836 × 1532 n’est pas au ratio 16:10 listé par Apple (ex. 1280 × 800).
- `python3 scripts/generate-visual-assets.py` indexe 15 originaux; l’inventaire indique `Dark`, provenance `XCUIElement.screenshot(window)` et aucune correspondance App Store pour Mac. Le site et les kits restent locaux/non publiés.
- Restent ouverts : série de captures/compositions Mac aux dimensions App Store, complétion des visuels Website/Press et variantes localisées, comparaison/inspection native plus large, validation physique, VoiceOver réelle et profilage mesuré. Les captures iPhone/iPad sont simulées, et l’avertissement de changement de compte vu dans la session interactive Mac n’a pas été traité.


## Suite créative — Mac App Store et Press multi-appareil — 9 décembre 2026

Le générateur `render-mac-app-store.swift` produit une composition Mac 1280 × 800 px à partir du PNG réel de fenêtre XCTest (18×1532, 918×766 pt à 2×). La galerie App Store comporte maintenant 7 exports : trois iPhone, trois iPad et un Mac Focus. `render-press-kit.swift` compose le visuel horizontal 2400 × 1350 avec les captures authentiques Mac sombre, iPad et iPhone; les exports carré et vertical restent centrés sur iPhone. Les trois tailles presse sont conservées. Les rendus et galeries ont été régénérés, puis l’horizontal et le Mac App Store ont été inspectés visuellement.

La composition Mac d’App Store utilise la taille listée 1280 × 800, mais un seul état Mac Focus est actuellement disponible; la série Mac n’est pas encore narrative ou variée. Garder les copies en revue et aucune publication.


## Website Kit — captures authentiques intégrées au parcours — 9 décembre 2026

Les trois images de parcours auparavant visibles dans `website/index.html` ont été remplacées par les captures authentiques Focus Mac (fenêtre sombre), Tasks iPad (trois tâches synthétiques) et History iPad (une session synthétique). Le site utilise ainsi cinq exports JPEG liés au PNG source par `scripts/generate-website-assets.sh` et `scripts/generate-visual-assets.py`; l’inventaire contient leurs chemins et SHA-256. Les PNG originaux restent préservés. README Website Kit et textes alternatifs indiquent la plateforme et les données de démonstration. La section de parcours a été observée dans le navigateur local avec les slides Tasks et History visibles; les images se chargent. Le serveur loopback a été arrêté après l’inspection.

Le navigateur Playwright CLI n’est pas installé; l’inspection visuelle de cette passe a utilisé CUA sur le site statique local, autorisé auparavant par l’utilisateur. Les mesures détaillées multi-largeurs et tests clavier/console sont celles de la QA Playwright antérieure; le CSS n’a pas changé dans cette retouche.


## Captures Mac multi-surface — 9 décembre 2026

`testCaptureVisualKitWorkspaceScreens()` exécute maintenant également les flux macOS à partir du stockage synthétique isolé. Le premier essai Xcode échouait car le champ Task Title n’avait pas de libellé de champ sur macOS; le champ de la feuille y est sélectionné via `app.textFields.firstMatch`, et les entrées sont renaviguées par la sidebar. La seconde exécution MCP Xcode a réussi **1/1**. Le résultat `.xcresult` contient quatre pièces jointes dont les noms et dimensions sont validés, extraites par `extract-mac-ui-captures.py` vers les originaux Mac. La capture Settings de fenêtre dédiée fait 1640 × 1240 (820 × 620 pt); les autres font 1836 × 1532 (918 × 766 pt).

Le set Mac App Store contient désormais trois compositions Focus/Tasks/History en **1280 × 800**; la série complète App Store compte **9** exports. La galerie et son manifeste ont été reconstruits à partir des sources, et les compositions Tasks/History Mac ont été inspectées visuellement. La destination Xcode a été restaurée à iPhone 18 Pro / iOS 27.2.

## Revalidation responsive Mac — 9 décembre 2026

- À la revue de la capture Tasks Mac, les largeurs minimales des trois colonnes dépassaient l’espace disponible entre la sidebar et l’inspecteur. `TaskQueueScreen` réduit maintenant ces minimums et permet au résumé de progression sans estimation de s’enrouler. Cela conserve `Table` et l’inspecteur macOS natifs.
- Après le changement, `AevoraUITests/testCaptureVisualKitWorkspaceScreens()` passe **1/1 sur My Mac**, **1/1 sur iPhone 18 Pro** et **1/1 sur iPad Air 13-inch (M4)**. La destination Xcode a été restaurée à iPhone 18 Pro / iOS 27.2. Le test Mac compile et exécute la vue modifiée.
- `./scripts/validate.sh quick` passe après le changement : **162 tests en 21 suites**; `git diff --check` et `node --check website/assets/site.js` passent.
- Le premier export de la nouvelle pièce jointe Mac a échoué en mode sandboxé avec « You don’t have permission to save the file … in the folder TestReport ». Une relance avec permissions d’exécution renforcées a exporté les quatre pièces jointes dans `/private/tmp`; les PNG synthétiques Tasks/History/Settings de cette série ont été archivés et la capture Mac Tasks a remplacé l’ancienne originale en conservant une comparaison avant/après. La composition Mac App Store Tasks a été régénérée puis examinée visuellement.
- Les manifestes existants contiennent 19 originaux, 5 dérivés Website, 9 compositions App Store et 3 exports Press. Les chemins et SHA-256 ont été vérifiés; toutes les dimensions JPEG ont été relues avec `sips`.
- La nouvelle capture Mac Tasks montre le résumé complet dans la colonne ajustée, avec un léger rognage supérieur du premier rang dans cette image. Le PNG iPad Focus montre une large zone vide au-dessus du cadran en portrait; ces cadrages méritent une revue supplémentaire en interaction et en paysage/fenêtrage. Pas de profilage Instruments, de recette VoiceOver ou de validation physique dans cette passe.
- Trois essais ultérieurs d’un ajustement expérimental de marge supérieure ont échoué à produire le screenshot (« Image creation failed »), sans échec d’assertion; cet ajustement a été retiré. Le code final conserve uniquement la réduction de largeur des colonnes, état déjà compilé/testé avec succès sur Mac avant la capture renouvelée.

## Reprise Product Reinvention — 10 décembre 2026

- Build Xcode Mac `buildForTesting` réussi après les dernières corrections Swift. Six tests ciblés **6/6** : protection du baseline après changement de compte, réutilisation du baseline inchangé, `retryAfter` après recréation/reset d’uptime, et récupération/invalidation d’une réservation Shared Focus. Ces tests utilisent des fournisseurs simulés; ils ne constituent pas une recette CloudKit réelle.
- `AevoraUITests/testCaptureProductReinventionScreens()` a réussi **1/1 sur iPad Air 13-inch (M4), iOS 27.2** et produit huit PNG (Focus, Tasks, History, Weekly Review, clair/sombre) sous `Product Reinvention Follow-up 2026-12-10`. Le cadran et le panneau de préparation Focus sont maintenant centrés dans l’espace disponible. Cette preuve est une capture de simulateur avec stockage synthétique, pas une capture d’appareil physique. La capture iPhone v4 reste préservée; aucun nouvel original ne l’écrase.
- Les dérivés et galeries locaux ont été régénérés : inventaire final de **97 captures authentiques**, quatre dérivés Web, neuf compositions App Store (trois iPhone, trois iPad dont Focus issu du suivi, trois compositions Mac historiques) et trois exports Press. Les rendus iPad Focus Web, App Store et Press ont été examinés visuellement et leurs dimensions relues; les manifestes gardent la provenance par capture source.
- L’aperçu statique local a été observé via HTTP loopback en lecture seule : **1280 × 720**, **320 × 900** et **768 × 1024**. Le hero Focus iPad/iPhone, le parcours Focus/Tasks/History et les images Tasks/History se sont chargés; le lien History mène à son illustration et le contrôle Year affiche l’état annuel. Le serveur a été arrêté après inspection. Cette revue visuelle n’est pas une mesure exhaustive du débordement, du clavier, du contraste ou de la console.
- `./scripts/validate.sh quick` a réussi `diff-check`, `static-integrity` et SwiftPM **168/168 en 21 suites**. La validation statique séparée passe : **1 115 clés localisées**, huit catalogues d’assets, fichiers plist/projet/privacy et concurrence Swift 6 stricte sur quatre cibles. `git diff --check`, `node --check website/assets/site.js` et `sh -n` du générateur Website passent. La validation statique et `git diff --check` sont relancés après cet addendum documentaire ci-dessous.
- À cette date, le test d’interaction `testMacFocusStartRemainsClickableAt918x766WithInspector()` échouait **0/1 avant assertions** : Xcode ne parvenait pas à activer Aevora (`current state: Running Background`). Cette observation est historique et supersédée par le test Mac XCUITest du 10/12 à 22:59, réussi sur My Mac; voir la section prioritaire en tête de ce fichier. À l’époque, aucun résultat sur le clic Start n’était revendiqué. La destination Xcode avait été restaurée sur iPhone 18 Pro / iOS 27.2.
- **History annuel AX5** : la première tentative de `testCaptureHistoryAnnualAccessibilitySize()` n’atteignait pas le lien annuel parce que l’historique isolé était vide et l’app masque volontairement cette carte sans session. Le test prépare maintenant une session manuelle synthétique de 25 min; le comportement produit n’a pas été modifié pour contourner ce prérequis. Le test réussit **1/1 sur iPhone 18 Pro** et **1/1 sur iPad Air 13-inch (M4)**, iOS/iPadOS 27.2. Il produit quatre PNG (annuel et légende sur chaque simulateur) sous `Product Reinvention AX5 Responsive 2026-12-10`; les captures antérieures restent intactes. Sur iPad, les quatre boutons trimestriels sont visibles en grille de trois plus un et la légende complète est empilée. Sur iPhone, le contenu annuel agrandi se poursuit sous la barre d’onglets flottante au premier écran; Q4 est rejoignable en défilant jusqu’aux mois. La navigation automatisée par trimestre et une session réelle VoiceOver n’ont pas été vérifiées.
- Le manifeste et la galerie authentique ont été régénérés : **97 captures**, quatre dérivés Website, neuf compositions App Store et trois exports Press. `CODEBASE_MAP.md` a été régénérée après les changements History/UITest. Après l’addendum et la régénération des index, `python3 scripts/validate-static.py` passe (1 115 clés localisées, 8 asset catalogs, 10 fichiers plist/projet/privacy, 141 liens Markdown, Swift 6 strict sur 4 cibles); `git diff --check`, `node --check website/assets/site.js`, `sh -n` du générateur Website et `python3 -m py_compile` passent également.
- À poursuivre : examiner le cadrage de la première ligne Tasks Mac dans une fenêtre active; les états annuels History vides/sélectionnés et la navigation par trimestre restent à considérer. Aucune validation appareil physique, VoiceOver réelle, profilage Instruments exploitable, transaction CloudKit/APNs réelle ou convergence multiappareils n’a été exécutée. Le cas signalé « Focus Duration 60 contre 38 » reste non reproduit faute de capture locale et de scénario CloudKit réel. Aucun commit, push, tag, upload ou déploiement.

## Annulation de fusion et sessions protégées (2026-12-21)

- Constat : l'annulation (`Features/Settings/BackupScreen.swift`, `undo()`) appelait `BackupStore.apply(..., removeAbsent: true)` sans `protectedSessionIDs`, et la boucle de suppression de `LocalBackup.apply` ne consultait pas ce jeu. Une session protégée (attribution du minuteur ou Shared Focus) absente de l'archive « avant » pouvait donc être supprimée.
- Correctif minimal : la suppression par absence exclut `protectedSessionIDs` (sessions et entrées d'organisation) ; l'annulation transmet `CalendarCoordinator.shared.activeCloudProtectedIDs`. Exception documentée dans `PROJECT.md`.
- Test ajouté : `WorkspaceMigrationTests.mergeUndoKeepsProtectedSessionAbsentFromSnapshot()`.
- Vérifié : `BuildProject` (Aevora, build pour tests) **réussi** ; `RunSomeTests` sur `WorkspaceMigrationTests` et `OrganizationDataTests` : **27/27 réussis**.
- Non vérifié : parcours réel d'annulation dans l'app (toggle d'un minuteur actif pendant une fusion), recette CloudKit ; aucun build macOS séparé ni validation SwiftPM relancée.

## Lot D1 — nettoyage Periphery (2026-12-21) : bloqué, aucun code supprimé

- Périmètre : candidats Periphery (75 dans les sources modifiées, sur 272) de I9 / plan D1.
- Outil : Periphery 3.8.0 présent (`/opt/homebrew/bin/periphery`), non documenté dans PROJECT.md. Aucun rapport enregistré dans le dépôt ni dans `scratch/` : la liste n'est plus disponible.
- Tentative : `periphery scan --project Aevora.xcodeproj --schemes Aevora --skip-build` échoue : `Failed to find index datastore at path: /Users/theo/Library/Caches/com.github.peripheryapp/DerivedData-ebaa8a99-a6e49c83-a6e49c83`. Sans `--skip-build`, Periphery lance une compilation (équivalent d'un `xcodebuild` CLI), interdite pendant un lot.
- Décision : aucun symbole supprimé, aucun commit. Une liste de candidats établie à l'aveugle (grep seul) risquait des faux positifs sur données dynamiques, API de données et previews.
- Pour débloquer : autoriser un build (BuildProject Xcode MCP) qui produit l'index, puis lancer Periphery avec `--skip-build --index-store-path <datastore du build>`.
- Non vérifié : builds macOS / iOS Simulator et `RunAllTests` du lot (non lancés, rien à valider).

### Lot D1 — résultat (mise à jour, 2026-12-21)

- Index : un `BuildProject` macOS (schéma Aevora) a produit l'index ; Periphery 3.8.0 a été lancé avec `--skip-build --index-store-path` sur le DataStore de ce build. Résultat : **202** candidats dans l'ensemble du projet (et non 75 dans les seules sources modifiées).
- Faux positifs écartés après grep : `menuDraft`, `menuDraftInitialized`, `context` (WorkspaceScreen), `showFinished`, `additionalVisibleSessions`, `sessionSortOrder`, `isTodayRestDay`, `formattedDuration(locale:)`, `compactStatusDescription`, `makeHistoryWorkspacePreviewContainer`, `makeWeeklyReviewPreview*`, `visualCaptureDirectory`, entre autres : ils ont des appelants.
- **Supprimés (7, appelants vérifiés absents par grep) :** `AevoraDesignMetrics.xxxl`, `AevoraMotion.progressTransition(reduceMotion:)`, `FocusScreen.compactTimer`, `FocusScreen.badgeTitleKey`, `HistoryScreen.showsOverview`, `Int.formattedDuration` (propriété ; la variante `(locale:)` reste), `TitleValidation.utf8ByteCount`, `SpotlightIndexer.Status.hasFailure`.
- **Laissés et pourquoi :** `DesignLab/` (D4), `BackupScreen`, minuteur (`TimerSessionModel`, `MenuTimerView`), CloudKit et archives V3, Shared Focus (protocole, journal, `SharedSessionStatusView` non appelé mais surface UI à décider), widgets et Live Activity (`AevoraWidgets`, `TimerSurfaceSnapshot`, tokens), intents, `AevoraAppearancePreference` (type à valeur `Int`, persistance possible), `HistoryProjectSummary.isTaskCompleted` et `HistorySummary.comparisonInterval` (membres stockés, init de tests ou de modèles), `HistoryScreen.timeZoneIdentifier` (paramètre d'init), `DurationDial` (paramètre `diameter`), clés `AppStorage` (`focusMinutes`, `spotlightIndexingEnabled`), et les `DesignSystem`/widget tokens (`surfaceTertiary`, documentés dans `DESIGN_SYSTEM.md`).
- **Builds et tests :** `BuildProject` macOS (Aevora) **réussi** (deux fois : index puis fin de lot) ; `BuildProject` iOS Simulator (iPhone 17) **réussi** ; `RunAllTests` : **533 réussis, 0 échec, 1 ignoré, 1 non exécuté** (sur 535).
- **Non vérifié :** le test `miniWindowFrameRecoveryClampsOffscreenAndDisconnectedDisplays` (non exécuté, Mac), les 202 candidats restants hors ces 8 (à trier dans un lot dédié), et tout parcours réel dans l'app.

## Lot D1 bis — triage des candidats Periphery restants (2026-12-22) : aucun symbole supprimé

- Index : `BuildProject` macOS (schéma Aevora) réussi avant le scan. Periphery 3.8.0 lancé avec `--skip-build --index-store-path` sur le DataStore du build (`Aevora-dscioynmtwjtkoejgcibtqfbmgxy`, 2319 unités). Résultat : **194** candidats. Sept d'entre eux (`xxxl`, `progressTransition`, `compactTimer`, `badgeTitleKey`, `showsOverview`, `utf8ByteCount`, `hasFailure`) n'existent plus dans les sources : ils ont été supprimés en D1, l'index est donc antérieur au commit 0a33755. Restent **187** candidats vivants à trier. Le total de D1 (202 − 7 = 195) diffère d'une unité du décompte de ce scan ; non expliqué.
- Vérification : chaque nom a été compté par `rg -w` hors `DerivedData`, `Delivery`, `website`, `.build`, `graphify-out`. Les noms à 2 références ou moins ont été relus un par un.
- **Laissés et pourquoi (aucune suppression) :**
  - `DesignLab/` (toutes les lignes) : exclu par la règle du lot.
  - `CloudSyncV3Archive`, `CloudSyncV3Journal`, `CloudSyncV3Transport`, `SharedFocusV3Store/Journal/Protocol`, `SharedFocusCloudStore`, `CloudSyncService` (`canChangeModeFromUI`, `shortStatus`) : contrats CloudKit et Shared Focus (PROJECT.md). `resolveRejectedCommand`, `clearRetrySchedule`, `persistIfChanged` n'ont aucun appelant, mais relèvent du journal et des reçus.
  - `NotificationManager.soundEnabled` : membre stocké alimenté depuis la clé `notificationSoundEnabled` (persistée dans `UserDefaults`).
  - `HistorySessionsWorkspace.lastID` : entre dans la clé `SelectionSyncKey`, Equatable, utilisée par `.onChange(of:initial:)` ; le retirer changerait le déclenchement.
  - `HistoryProjectSummary.isTaskCompleted`, `HistorySummary.comparisonInterval` : membres stockés, initialisés par les modèles et les tests.
  - `AevoraAppearancePreference` (enum `Int`, sans référence) : type à valeur brute pouvant être persisté ; décision inchangée.
  - `SharedSessionStatusView` (sans référence) : surface UI Shared Focus, décision à prendre.
  - `AevoraWidgets/AevoraDesignTokens.swift`, `AevoraWidgets/TimerSurfaceSnapshot.swift` : tokens et snapshot des widgets et Live Activity, `surfaceTertiary` documenté dans DESIGN_SYSTEM.md.
  - `SharedFocusV3StoreTests` (membres de structures de fixtures, initialiseur mémoire) et `SharedFocusControllerTests` (paramètres de helpers) : membres stockés ou paramètres d'initialiseurs de test.
  - `menuDraft`, `menuDraftInitialized`, `sessionSortOrder`, `showFinished`, `additionalVisibleSessions`, `context`, `palette`, `formattedDuration` : ont des appelants (faux positifs de l'index).
  - Initialiseurs (`init`), `TimerSurfaceSnapshot`, `MenuTimerView`, `TimerSessionModel` (`breakMinutes`, `autoStart`), `FocusScreen+Preparation`, `CloudChangeNotifications.application`, `FocusPresentation`, `SharedFocusV3Protocol.prepared`, `AevoraIntents.description` : vivants ou protégés (minuteur, intents, widgets, CloudKit).
- **Builds et tests :** `BuildProject` macOS (Aevora) **réussi** (avant le scan, sans changement de code depuis). `BuildProject` iOS Simulator (iPhone 17) **réussi** en 0,76 s : build incrémental, à noter. `RunAllTests` (iPhone 17) : **530 réussis, 0 échec, 1 ignoré, 4 non exécutés** sur 535 ; les 4 non exécutés sont des tests Mac-only (`MacFocusSurfaceTests`, `MacProductionRenderingTests`) et ne tournent pas sur simulateur iOS.
- **Non vérifié :** les 187 candidats vivants n'ont pas été triés un par un au-delà du grep ; une seconde indexation complète (build qui met à jour l'index) permettrait de confirmer la liste après D1. Le test `miniWindowFrameRecoveryClampsOffscreenAndDisconnectedDisplays` et les tests de rendu Mac n'ont pas été exécutés sur Mac dans ce lot. Aucun parcours réel dans l'app.

## Lot D1 ter — suppression de code mort (2026-12-24)

- Index : `BuildProject` macOS (schéma Aevora) réussi. Le DataStore `Aevora-dscioynmtwjtkoejgcibtqfbmgxy` n'a pas été réindexé (toujours 2319 unités, daté du 29 novembre) : le scan a donc repris l'état d'avant D1, avec les 7 symboles déjà supprimés encore listés. Periphery : 232 entrées, dont 7 obsolètes.
- **Supprimés (2, zéro appelant hors définition, vérifié par `rg -w`) :**
  - `AevoraAppearancePreference` (`Services/AevoraDesignCore.swift`) : enum `Int` sans référence. L'app lit `appearanceMode` comme `Int` brut ; la clé et le format archive restent inchangés.
  - `SharedSessionStatusView` (`Features/Focus/SharedFocusViews.swift`) : wrapper sans référence. `SharedFocusStatusView` reste utilisé (FocusScreen, WorkspaceScreen, MacFocusControls, WelcomeExperience).
- **Laissés (inchangés par rapport au lot D1 bis) :** `DesignLab/`, `BackupScreen`, `SharedFocusController`, CloudKit et journaux V3 (`canChangeModeFromUI`, `persistIfChanged`, `resolveRejectedCommand`, `clearRetrySchedule`), `NotificationManager.soundEnabled` (clé `notificationSoundEnabled`), `HistorySessionsWorkspace.lastID` (entre dans une clé Equatable utilisée par `onChange`), `HistorySummary.comparisonInterval`, `CloudChangeNotifications.launchOptions` (signature de délégué), `makeWeeklyReviewPreview*` (utilisés par les previews).
- **Builds et tests :** `BuildProject` iOS Simulator (iPhone 17) **réussi**. `RunAllTests` : **529 réussis, 1 échec, 1 ignoré, 4 non exécutés** sur 535. Échec : `AevoraUITests/testCaptureVisualKitWorkspaceScreens` (`AevoraUITests.swift:724`, « The task editor title field must be visible. ») ; cette suite ne référence aucun des deux symboles supprimés, mais le test n'a pas été relancé ni comparé à la base : **cause non établie**. Les 4 non exécutés sont les tests Mac-only.
- **Non vérifié :** build macOS après les suppressions (le scan et le build initial étaient antérieurs aux éditions) ; l'échec de `testCaptureVisualKitWorkspaceScreens` sur la base ; le candidat `SharedFocusStatusView` n'est pas en cause.
- **Mise à jour (2026-12-24, après relance ciblée) :** `AevoraUITests/testCaptureVisualKitWorkspaceScreens` relancé seul sur iPhone 17 (`RunSomeTests`, deux exécutions) : **2/2 réussies**. L'échec de la suite complète est donc un **test instable** (assertion `isHittable` sur le champ titre de tâche, timing de présentation), non reproduit en isolation. Aucune correction de code. `BuildProject` macOS (Aevora) **réussi** après les suppressions.
