# État actuel d’Aevora — Guide de reprise pour les prochaines sessions

> **Dernière mise à jour :** 30 novembre 2026  
> **À lire en premier** en début de session pour connaître immédiatement la version en cours, les fonctionnalités livrées, les commandes utiles, le pipeline Git / Xcode Cloud / TestFlight et les pièges à éviter.

---

## 1. Identité, version actuelle et dépôts

| Élément | Valeur |
| --- | --- |
| **Application** | Aevora (iOS / iPadOS / macOS — SwiftUI + SwiftData + WidgetKit + ActivityKit) |
| **Version actuelle** | **2.0 (build 4)** dans `Aevora.xcodeproj/project.pbxproj` |
| **Dernier tag TestFlight** | `testflight-2.0-b4` pointant sur `d979e34` |
| **Dépôt GitHub** | `https://github.com/MrFlappy0/Aevora.git` (branche principale : `main`) |
| **E-mail Git local (obligatoire)** | `240461765+MrFlappy0@users.noreply.github.com` (protection GitHub `GH007`) |
| **Équipe Apple / App ID** | `C5W2TS5D3V` / Apple ID App Store Connect `6840643996` |
| **Bundle IDs** | App : `com.theonoel.Aevora` · Extension : `com.theonoel.Aevora.Widgets` |
| **Capacités partagées** | App Group : `group.com.theonoel.Aevora` · CloudKit privé : `iCloud.com.theonoel.Aevora` |
| **Cibles SDK / déploiement** | iOS 27.2 / macOS 27.2 (Xcode 27.2) |
| **Derniers résultats de tests** | **145/145** tests Xcode sur simulateur et Mac pour C-07 (iPhone physique non retesté) · **97/97** tests SwiftPM (`AevoraCore`, 12 suites) · BuildProject simulateur iOS/macOS : **aucune erreur rapportée** ; transport nouveau sur deux appareils signés non vérifié |

---

## 2. Ce que contient Aevora 2.0

### Minuteur, accueil & immersion
- **Moteur unique partagé** (`TimerSessionModel`, `TimerRuntime`, `CalendarCoordinator.shared`) : échéance souveraine, suspension figeant le temps restant, conservation arrondie à la minute supérieure (min 1 min), abandon sans enregistrement, identité de fin stable jusqu’à sauvegarde réussie, cycles personnalisés (N = 1…12), démarrages automatiques pause/concentration indépendants, recommandation de pause après 90 min (+ report 15 min), `+5 min`.
- **Cadran vivant (`DurationDial.swift`, `FocusScreen.swift`)** : progression réelle en lecture seule (`intervalProgress(breakMinutes:now:)` sans changement de snapshot), teinte par état (bleu concentration, vert doux pause, orange suspendu/erreur), halo de glissement, retour haptique `.sensoryFeedback(.selection)` par minute sur iOS, transitions `.snappy` respectant `accessibilityReduceMotion`.
- **Écran Concentration & Immersion (`FocusScreen.swift`)** : pilule d’état, halo atmosphérique radial discret, heure de fin + `+5 min`, pastilles de cycle (`● ● ○ ○`), mode immersion centré autour d’un cadran agrandi (jusqu’à 310 pt).
- **Pause longue & Profils (`BreakRecommendationScreen.swift`, `SessionPreparationViews.swift`)** : médaillon vert `leaf.fill` + boutons pleine largeur 10/15 min ; profils favoris avec symbole SF `star.fill` ambre et badges capsule de durée.

### Expérience macOS dédiée (`F-02`)
- **Barre de menus vivante (`MenuTimerView.swift`, `AevoraApp.swift`)** : `MenuBarTimerLabel` affiche l’icône et Aevora au repos (aucun réveil périodique), le décompte tabulaire en direct pendant un intervalle actif (`TimelineView(.periodic)`), et un temps figé en pause / fin de cycle. Popover repensé avec jauge, heure de fin et actions directes.
- **Fenêtre Mini-minuteur flottante opt-in (`MiniTimerView`)** : fenêtre utilitaire flottante `Window("Mini-minuteur", id: "mini-timer")` (`248 pt`, `.windowLevel(.floating)`, `.ultraThinMaterial`, déplaçable par `WindowDragGesture()`, anneau de progression, décompte, Suspendre/Reprendre, `+5 min`, retour fenêtre principale), adossée au moteur unique.

### File de tâches & Projets
- **`TaskQueueScreen.swift` & `OrganizationModels.swift`** : tâches facultatives, projets, estimations en sessions (`1…999`), attribution figée au départ (`OrganizationStore.capture`), barre horizontale de filtre rapide par projet (*Tous* + projets, état vide dédié, `.moveDisabled` sous filtre), gestes de balayage iOS (*Préparer* à gauche, *Terminer / Rouvrir* à droite).

### Historique, Statistiques & Exports (`S-02` à `S-06`)
- **`HistoryScreen.swift`, `HistorySummary.swift`, `HistoryProjectSummary.swift`** :
  - Périodes Jour, Semaine, Mois, Année et bornes personnalisées inclusives + comparaisons calendaires.
  - **Rythmes et moyennes (`S-03`)** : moyennes avec dénominateurs explicites, graphiques Swift Charts par jour de semaine et par heure locale de `startedAt` + tableaux alternatifs accessibles.
  - **Heatmap annuelle & objectifs (`S-04`)** : grille annuelle 365/366 jours (5 intensités), sélection interactive VoiceOver, objectif quotidien + objectif hebdomadaire facultatif + jours de repos sans pénalité (`restWeekdays.v1`).
  - **Estimations vs réalisé (`S-05`)** : suivi par tâche strictement en nombre de sessions.
  - **Bilans partageables (`S-06`) & CSV** : rapport textuel partageable (`HistoryReportSheet` + `ShareLink`) basé sur les mêmes agrégats que l’UI + export CSV complet sécurisé contre les formules + corbeille sans expiration.

### Intégrations écosystème Apple (`A-01` à `A-05`)
- **Live Activity & Dynamic Island (`AevoraLiveActivity.swift`, `TimerSurfaces.swift`)** : contrôles interactifs `Suspendre/Reprendre` et `+5 min` en arrière-plan via `LiveActivityTimerIntent` (`supportedModes = .background`, `allowedExecutionTargets = .main`).
- **Widgets interactifs (`A-01`, `AevoraWidgets.swift`)** : actions directes sans logique de minuteur dans l’extension.
- **Control Center iOS (`A-02`, `AevoraWidgetsBundle.swift`)** : contrôle système `AevoraFocusControl` via `FocusControlToggleIntent`.
- **Spotlight opt-in (`A-03`, `SpotlightIndexer.swift`)** : indexation désactivée par défaut, limitée aux profils et tâches ouvertes (jamais l’historique), suppression complète à la désactivation ; ouvre la préparation sans démarrer le minuteur.
- **Handoff (`A-04`, `FocusContinuity.swift`, `Aevora-Info.plist`)** : `NSUserActivity` (`com.theonoel.Aevora.focus-context`) transportant uniquement des références minimales validées (fraîcheur ≤ 1 h, durée `1...180`, UUID valides, sans texte privé ni transfert de propriété du moteur).
- **Filtre de mode Concentration Apple (`A-05`, `FocusSelectionIntents.swift`)** : `AevoraFocusFilterIntent` (`SetFocusFilterIntent`) associant un mode Concentration iOS/macOS à un profil et/ou un projet Aevora (applique au repos uniquement, sans démarrage automatique).
- **Siri / Raccourcis, Calendrier EventKit, Notifications & sons PCM** (`AevoraIntents`, `CalendarManager`, `NotificationManager`, `NotificationTone`).

### Données, sauvegarde locale, iCloud & Réglages
- **SwiftData local durable** (`AppPersistence.swift`), **sauvegarde/fusion JSON v1** ≤ 20 Mo (`LocalBackup.swift`, `BackupScreen.swift`), **synchronisation CloudKit privée** à 3 voies avec gestion d’erreurs, backoff, détail des conflits (`CloudMerge.swift`, `CloudSyncService.swift`, `CloudSyncScreen.swift`).
- **Réglages (`SettingsScreen.swift`)** : iCloud mis en avant dans *Intégrations*, diagnostic local & capacités (`T-01`), statut *Activités en direct*, sélecteur *Langue*, section *Retour tactile* iOS, validation en ligne des durées rapides.

### Localisation — 7 langues complètes
- **`fr` (source), `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`** sur les **5 catalogues `.xcstrings`** (`Aevora/Localizable.xcstrings` : 648 clés, `Aevora-InfoPlist.xcstrings`, `AppShortcuts.xcstrings`, `AevoraWidgets/Localizable.xcstrings`, `AevoraWidgets/InfoPlist.xcstrings`) — **0 clé manquante, 0 état `new` / `needs_review`**, pluriels complets vérifiés par `LocalizationTests.swift`.

---

## 3. Commandes essentielles

### Build, tests et parité
- **Build Xcode iOS (MCP)** : `BuildProject(buildForTesting: true)`
- **Tests complets Xcode iOS (MCP)** : `RunAllTests` (scheme `Aevora`, `iPhone 18 Pro` → 119/119)
- **Build diagnostic macOS (sans signature)** :
  ```sh
  xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' -derivedDataPath /private/tmp/aevora-mac-dd CODE_SIGNING_ALLOWED=NO build && rm -rf /private/tmp/aevora-mac-dd
  ```
- **Tests SwiftPM `AevoraCore`** :
  ```sh
  CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build
  ```
- **Contrôle de parité `TimerSurfaceSnapshot.swift`** :
  ```sh
  ./ci_scripts/ci_post_clone.sh
  ```

### Git & auto-push sur `main` (OBLIGATOIRE)
- **Consigne permanente (voir `AGENTS.md`)** : **tout agent qui modifie le code doit** commiter avec un message clair et pousser sur `origin/main` dès que build + tests sont verts.
- **Hook local actif** : `.git/hooks/post-commit` pousse automatiquement chaque commit fait sur `main` vers `origin/main` (non bloquant hors ligne ; `AEVORA_SKIP_AUTOPUSH=1` pour sauter ponctuellement).
- **Important** : les push simples sur `main` **ne déclenchent PAS** Xcode Cloud ni TestFlight.

### Publier une nouvelle version sur TestFlight (bientôt App Store)
Le workflow **Xcode Cloud (`Default`)** est configuré sur **Start Conditions : `Tag Changes → Any Tag`**, **Actions : `Archive - iOS` (*TestFlight Internal Testing Only*)**, **Post-Actions : `TestFlight Internal Testing`**.

- **Consigne permanente** : déclencher **`git release`** (script [`scripts/release-testflight.sh`](scripts/release-testflight.sh)) **dès qu’une modification apporte une optimisation importante ou une implémentation majeure** (et après build + tests verts + contrôle `./ci_scripts/ci_post_clone.sh`), ou sur demande directe de l’utilisateur.
- **Ne pas** créer de tag pour de la documentation seule ou des micro-ajustements sans impact utilisateur.
- **Soumission App Store publique & CloudKit Production** : restent soumis au feu vert explicite de l’utilisateur tant que le canal App Store public n’est pas ouvert.
```sh
git release              # même version, build +1 (ex: 2.0 (2) -> 2.0 (3), tag testflight-2.0-b3)
git release 2.1          # passe en 2.1, build +1 (tag testflight-2.1-b3)
git release v3           # normalisé en 3.0, build +1 (tag testflight-3.0-b3)
git release --dry-run v3 # aperçu sans rien modifier ni pousser
```
Ce que fait `git release` : vérifie branche `main` + dépôt propre + parité `TimerSurfaceSnapshot.swift`, met à jour `MARKETING_VERSION` et `CURRENT_PROJECT_VERSION` sur les 6 configurations de `project.pbxproj`, commite `Release TestFlight <version> (<build>)`, crée le tag annoté et pousse `main` + tag → déclenche Xcode Cloud → TestFlight interne.

---

## 4. Règles d’or & pièges connus

1. **Tags Git = livraison TestFlight immédiate** : Xcode Cloud écoute `Any Tag`. Utiliser **`git release`** pour pousser sur TestFlight lors d’**optimisations importantes ou d’implémentations majeures** (build + tests verts obligatoires), et ne jamais créer de tag sur de la doc seule ou un micro-changement.
2. **Parité stricte de `TimerSurfaceSnapshot.swift`** : les fichiers `Aevora/Services/TimerSurfaceSnapshot.swift` et `AevoraWidgets/TimerSurfaceSnapshot.swift` doivent rester identiques octet par octet (`ci_scripts/ci_post_clone.sh` échoue sinon).
3. **E-mail GitHub `GH007`** : ne jamais remplacer l’e-mail local `.git/config` (`240461765+MrFlappy0@users.noreply.github.com`) par un e-mail privé, sinon GitHub rejette le push.
4. **`.tabViewBottomAccessory` sur iOS 27** : le conteneur système fournit déjà une capsule Liquid Glass de **48 pt**. Ne jamais imbriquer un second `.glassEffect` ni dépasser 48 pt (`ActiveSessionBar` utilise `isTabAccessory: true` sur iOS et garde la carte `.glassEffect` sur macOS).
5. **Ajout de fichiers Swift** :
   - Les dossiers `Aevora/`, `AevoraWidgets/`, `AevoraTests/` sont synchronisés automatiquement par Xcode (`PBXFileSystemSynchronizedRootGroup`) — ne pas éditer `project.pbxproj` pour ajouter un fichier source.
   - Si le nouveau fichier est de la logique pure `Foundation` testée par `AevoraCore`, l’ajouter manuellement dans `sources:` de `Package.swift`.
6. **Outils Xcode MCP** : ne jamais lancer deux `XcodeUpdate` en parallèle sur le même fichier.
7. **Contrats immuables** : ne pas casser `pomodoro.activeTimer.v1` (format 4), `PomodoroSession` (V1/V2), `LocalBackup` JSON v1, ni le moteur unique `CalendarCoordinator.shared` sans migration explicite et testée.
8. **Qualité visuelle / langues** : toute nouvelle chaîne UI doit être traduite dans les **7 langues** des catalogues `.xcstrings` (y compris pluriels `one`/`other`) et vérifiée sur les langues longues (`de`) et compactes (`zh-Hans`).

---

## 5. Ce qui reste ouvert (prochaines priorités)

- **Recettes réelles / appareils signés (`VALIDATION REQUIRED` / `BLOCKED` dans `ROADMAP.md`)** :
  - `B-01` : signature Mac Apple Development et tests natifs désormais validés ; terminer la recette des fenêtres/barre de menus et surfaces système (`F-02`).
  - `E-04` : convergence CloudKit réelle entre **deux appareils** (hors ligne, conflits, corbeille).
  - Essais système sur matériel réel : Filtre Concentration (`A-05`) dans Réglages système, Handoff (`A-04`) entre iPhone et Mac, widgets/Control Center physiques (`A-01`/`A-02`/`E-01`/`E-02`), notifications/EventKit/haptique réels (`V-04`/`V-06`), VoiceOver vocal (`V-03`).
- **Audit production** : corrections de concurrence iCloud/Spotlight, backoff et diagnostics cloud, mini-minuteur accessible, recherche historique mesurée ; avertissements locaux nettoyés. CloudKit Development lu sur iPhone sans mutation ; Production non inspectable sans jeton de gestion. Rapport : `AUDIT_PROGRESS.md`, preuves : `VALIDATION.md`.
- **Évolutions futures roadmap** : `F-01` (raffinement cadran), `F-03` (raccourcis clavier globaux Mac), `C-01`/`C-07` (projection active codée, recette signée requise), `C-08`/`C-09` (commandes/transfert non implémentés), `K-01..K-05` (Calendrier avancé).

---

## 6. Carte de la documentation du projet

| Fichier | Rôle |
| --- | --- |
| **`CURRENT_STATE.md`** *(ce fichier)* | Point d’entrée rapide : version actuelle, inventaire 2.0, commandes, pipeline Git/TestFlight, pièges connus. |
| **`AGENTS.md`** | Contrats métier, persistance, compatibilité, règles d’architecture et politique Git/TestFlight. |
| **`PROJECT_CONTEXT.md`** | Propriétaires, architecture des services, fichiers et suites de tests. |
| **`ROADMAP.md`** | Backlog structuré par phases (`P0`–`P7`) et statuts honnêtes (`DONE` / `VALIDATION REQUIRED` / `BLOCKED` / `TODO`). |
| **`AUDIT_PROGRESS.md`** | Constats, corrections, mesures et limites de l’audit production. |
| **`VALIDATION.md`** | Journal chronologique factuel de tous les builds, tests, QA simulateur et limites constatées. |
| **`LOCAL_DEVELOPMENT.md`** | Signature, capacités, environnements de test, procédures Organizer et Xcode Cloud. |

### Complément menu Mac / iCloud Production — 29 novembre
Menu natif Minuteur, raccourcis et visibilité persistante ajoutés ; 127/127 tests Mac et simulateur. Voir AUDIT_PROGRESS.md pour les limites visuelles. La capture confirme le type PomodoroArchive absent de Production : suivre ICLOUD_PRODUCTION.md, sans déploiement avant autorisation explicite. Tag testflight-2.0-b3 poussé et vérifié sur origin (d4ac1f6) : déclencheur Xcode Cloud transmis ; archive et disponibilité TestFlight non encore vérifiées.

### Incrément de projection active — 30 novembre 2026

C-01/C-07 : projection minimale séparée de l’archive, consentement explicite dans Réglages → iCloud, titres exclus, concentration/pause/suspension en lecture seule, propriétaire et dates visibles, conflits de sessions indépendantes signalés. Aucun moteur lecteur, commande distante, transfert ou changement des snapshots historiques/widgets. Protocole et schéma nouveau à autoriser : [ACTIVE_SESSION_PROTOCOL.md](ACTIVE_SESSION_PROTOCOL.md). La correction de la sync historique Production est confirmée par l’utilisateur ; transport de session active iPhone/Mac non validé. Voir VALIDATION.md pour builds/tests exécutés et limites.

Livraison de cet incrément : commit fonctionnel `0631522`, release `d979e34`, tag `testflight-2.0-b4` vérifié sur origin. Déclencheur Xcode Cloud poussé ; disponibilité TestFlight et exécution Cloud non inspectées. Aucun schéma Production publié. Modification locale préexistante d’ICLOUD_PRODUCTION.md restaurée et vérifiée octet par octet.
