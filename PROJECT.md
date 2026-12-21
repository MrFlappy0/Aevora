# Aevora : faits, commandes et contrats

## Faits (mis à jour automatiquement à chaque session)
<!-- auto:start -->
- Xcode : Aevora.xcodeproj
- Schémas partagés : Aevora
- Swift Package : Package.swift présent
- Site : website/ (source unique, publication GitHub Pages)
- Graphe : graphify-out/GRAPH_REPORT.md disponible
- Règles projet : .claude/rules/swift.md
<!-- auto:end -->

## Projet
- Application native Swift 6 / SwiftUI pour macOS, iOS et iPadOS ; stockage local SwiftData ; synchronisation privée CloudKit ; intégrations EventKit, WidgetKit, ActivityKit et App Intents.
- `Aevora/` contient l'application, organisée en `Features/`, `Services/`, `Models/`, `DesignSystem/` et ressources localisées.
- `AevoraWidgets/` : widgets et Live Activities ; `AevoraTests/` : tests d'intégration/app ; `AevoraUITests/` : tests UI.
- `Package.swift` définit un harness SwiftPM indépendant et sans dépendances pour `AevoraCore` ; `Aevora.xcodeproj/` définit app, widgets et tests.
- `Configuration/` : xcconfig, Info.plist, entitlements et options d'export ; `ci_scripts/` : scripts Xcode Cloud ; `scripts/` : outils de validation et de livraison.
- `website/` : site statique anglais (source unique) ; `Delivery/` : kits et aperçus App Store ; `docs/` : médias de documentation.
- Documents de référence : `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `ROADMAP.md`, `VALIDATION.md`, `PROJECT_CONTEXT.md`, `DESIGN_SYSTEM.md`, `LOCAL_DEVELOPMENT.md`, `RELEASE_WORKFLOW.md`, `ACTIVE_SESSION_PROTOCOL.md` et `ICLOUD_PRODUCTION.md`.

## Sous-agents (si l'utilisateur le demande)
- Règle centrale : aucun sous-agent par défaut. Si demandé : 2 par défaut, 3 maximum.
- Rôles : `repo-explorer` (haiku) pour explorer ; `swift-reviewer` (sonnet) pour revoir un diff ; `build-fixer` (sonnet) pour un build cassé.
- Jamais deux agents qui écrivent dans les mêmes fichiers.
- Les recettes réelles (appareil, Calendrier, CloudKit, permissions) ne sont jamais validées automatiquement : les noter « à faire » dans `VALIDATION.md`.

## Commandes
- Ouvrir et lancer l'app : `open -a Xcode Aevora.xcodeproj`, scheme `Aevora`, Run sur Mac ou simulateur/appareil iOS.
- Build macOS : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' build`. Préférer le MCP Xcode (`BuildProject`, `RunSomeTests`, `XcodeRefreshCodeIssuesInFile`) quand il est disponible.
- Tester le harness SwiftPM (sans Xcode requis) :
  ```sh
  AevoraValidation="${TMPDIR:-/tmp}/aevora-validation"
  CLANG_MODULE_CACHE_PATH="$AevoraValidation/cache" \
  SWIFTPM_MODULECACHE_OVERRIDE="$AevoraValidation/cache" \
  swift test --disable-sandbox --scratch-path "$AevoraValidation/build"
  ```
- Tests Xcode : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' test` (destination iOS explicite pour les tests iOS).
- Validation statique : `python3 scripts/validate-static.py`. Assets Xcode Cloud : `./ci_scripts/ci_post_clone.sh`.
- Un build ou une suite complète par lot de changements, pas après chaque édition. Tests ciblés entre-temps.
- Pendant un lot : pas de `xcodebuild` en CLI, pas de build ou de tests dans la même commande qu'un commit. Un build ou des tests par lot, en fin de lot, via MCP.
- « database is locked » ou MCP muet : 2 essais, puis `BLOQUÉ` avec la commande à relancer une fois le build Xcode fermé (Cmd+.). Continuer les étapes qui n'en dépendent pas.
- Un build, un test simulé, un rendu et une recette sur appareil sont des preuves différentes. Noter chaque validation et ses limites dans `VALIDATION.md`.

## Conventions
- Types `UpperCamelCase`, fonctions et propriétés `lowerCamelCase`, vues découpées par fonctionnalité, services partagés sous `Services/`.
- SwiftUI natif, composants et tokens sous `DesignSystem/`, symboles SF, palette neutre avec accent bleu, chaînes dans les catalogues `.xcstrings`.
- Tests XCTest ou Swift Testing selon le module ; données synthétiques et stockage mémoire pour les recettes ; pas de données personnelles.
- Pas de dépendance ni d'abstraction sans besoin concret ; préférer les API système déjà utilisées.
- Préserver les changements déjà présents, les fichiers tiers indexés, les identifiants historiques et les préférences utilisateur.

## Contrats à préserver
- Un seul moteur de minuteur partagé ; l'échéance fait autorité, les suspensions figent le restant, les pauses ne sont pas du temps concentré ; une sauvegarde de fin garde son identité et les réessais ne dupliquent rien.
- Durées : concentration 1–180 min, pause courte 1–30, longue 1–60 ; cycles et démarrages automatiques désactivés par défaut ; ne jamais écraser une préférence existante par une valeur par défaut.
- Préserver `pomodoro.activeTimer.v1`, le snapshot format 4 et les anciens décodeurs et compteurs ; migration de schéma testée ; une erreur de stockage ne justifie jamais son effacement.
- SwiftData suit les schémas V1 → V2 → V3 existants. Ne jamais modifier les versions historiques ni déclencher une migration de données ou CloudKit comme effet secondaire d'une tâche de développement.
- L'historique attribue toute la session à son jour local de départ ; conserver durée, date, identité et événement Calendrier lors des corrections de titre ou de projet ; la corbeille n'entre ni dans les totaux ni dans les exports.
- Les archives valident format, taille, identités et relations avant mutation ; fusion additive par identité, aucun effacement par absence ; import et restauration bloqués pendant un intervalle. Exception documentée : l'annulation d'une fusion (`BackupScreen` Réglages) peut supprimer les sessions absentes de l'archive « avant », seulement si le snapshot courant est identique à l'état juste après la fusion ; elle transmet `protectedSessionIDs` (attribution du minuteur et Shared Focus) et ces sessions ne sont jamais supprimées.
- CloudKit reste privé, facultatif et consenti ; changements de compte ou de conteneur exigent réactivation ; notifications accélèrent l'invalidation, le polling reste le secours. Ne jamais transmettre source, secrets ou données personnelles à un service externe ; fixtures synthétiques pour la validation.
- Migration iCloud V3 : respecter les marqueurs et l'autorité décrits dans `CURRENT_STATE.md`, `ROADMAP.md` et `ICLOUD_PRODUCTION.md`. Le lecteur d'archive V1/V2 est en lecture seule et ne sert qu'avant la preuve de cutover. Shared Focus V2 reste canonique jusqu'au marqueur V3 atomique validé ; après celui-ci, le fence V2 empêche le retour d'un ancien client. Aucun cutover réel, changement Production ou effacement déduit d'une absence sans autorisation explicite.
- Shared Focus garde son protocole versionné, son autorité canonique et ses reçus ; une commande hors ligne reste en attente jusqu'à confirmation ; ne pas réactiver automatiquement un ancien consentement.
- Calendrier et notifications sont facultatifs ; un refus ne bloque pas le minuteur ; capture du calendrier au départ ; vérification automatique sans nouvelle permission, écriture d'événement ni sauvegarde de brouillon implicite.
- Widgets et ActivityKit reflètent le moteur principal et ne possèdent aucun minuteur concurrent ; publier aux transitions, pas à chaque seconde ; après arrêt forcé, réconcilier à l'ouverture sans promettre de travail de fond.
- Toute modification d'interface généralisée suit `DESIGN_SYSTEM.md` et DS-004 ; corrections locales de fiabilité et d'accessibilité permises sans approbation visuelle générale.

## Validation et livraison
- Lire `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md` et la tâche pertinente de `ROADMAP.md` ; `DESIGN_SYSTEM.md` pour l'UI ; les sections utiles de `PROJECT_CONTEXT.md` pour l'architecture.
- Code : compiler et lancer les vérifications ciblées. Calendrier, CloudKit, permissions et reprise exigent aussi les recettes matérielles de `VALIDATION.md`.
- Nouveau document important : le référencer au groupe racine de Xcode, sans target ni phase Sources ou Resources. `HANDOFF.md` reste local et volatile, il n'est pas référencé.
- Consigner les résultats dans `VALIDATION.md`, puis synthétiser l'état dans `CURRENT_STATE.md` et le progrès dans `TRANSFORMATION_PROGRESS.md`. Ne pas modifier `PROJECT_CONTEXT.md` sans changement architectural important.
- Lire `RELEASE_WORKFLOW.md` avant tout versionnement ou livraison ; examiner status, diff, index et conséquences distantes ; indexer seulement les fichiers du lot ; conventional commits ; pas de `git add .`.
- Commit et push de développement ordinaire autorisés après validation. Aucun tag, TestFlight, release, upload ni déploiement CloudKit Production sans autorisation explicite du jalon et du canal.
- Ne supprimer ni ancienne app, ni donnée, ni zone CloudKit, ni préférence. Pas de reset destructif, de force push, de réécriture d'historique, ni de changement de signature ou de version hors procédure autorisée.

## Skills et routage
- Skills projet : `.claude/skills/<nom>/SKILL.md`. Charger un seul skill de domaine à la fois ; ne jamais charger tout le catalogue.
- Tâche significative : commencer par `CODEBASE_MAP.md`, `CURRENT_STATE.md` et l'élément pertinent de `ROADMAP.md`, puis le skill de domaine utile.
- Site web (`website/`, seule source, dans ce repo) : règles de `~/.claude/reference/site-web.md` et skill `frontend-design`. Ne pas charger `unslop` ni `aevora-web-design` sans demande explicite. Garder l'architecture statique, l'identité et les faits vérifiés d'Aevora ; ne rien inventer.
- Routage : SwiftUI significatif → `swiftui-pro` + pattern Apple ciblé + `aevora-design` ; persistance et migration → `swiftdata-pro` + `aevora-data-integrity` (+ `swift-testing-pro` si tests) ; CloudKit, Shared Focus, concurrence → `swift-concurrency-pro` + `aevora-architecture` + `aevora-continuity` ; performance → `aevora-performance` + `swiftui-performance-audit` ou `observability` ; correction complexe → skills de domaine et tests ciblés ; audit architectural → Graphify + `aevora-architecture` ; publication → `aevora-release` + `aevora-quality`. Petites corrections : navigation ciblée, sans workflow lourd.
- Outils : LSP (swift-lsp) pour symboles et références, sinon `rg` et `CODEBASE_MAP.md` ; Graphify pour les questions architecturales larges ; RTK pour les sorties Bash ; Xcode MCP pour navigation, diagnostics, build et tests ; Context7 pour les API de bibliothèques. SwiftLint audite, SwiftFormat ne formate que les fichiers demandés, Periphery signale le code candidat inutilisé ; aucun outil local n'est une dépendance de build.
- Actualiser la carte seulement si le générateur ou le checkout révèle un décalage. Reconstruire Graphify seulement s'il manque ou est périmé et que la tâche en a besoin.
- Un aperçu ou un build ne prouve ni la convergence CloudKit réelle, ni une recette sur appareil, ni une publication.

## Handoff
- En fin de session ou sur demande (`/handoff`), tenir `HANDOFF.md` concis et à jour : objectif actif, jalon, branche et commit de référence, état du working tree, fichiers modifiés, décisions techniques, validations et résultats, risques et blocages, tâches restantes, prochaine action exacte. Ce n'est pas un journal. Une session terminée ne signifie pas que la tâche l'est. Ne transférer aucune conversation ni donnée vers un fournisseur tiers.

## Ne pas toucher
- `Delivery/` : captures lourdes et non suivies (plus de 70 Mo).
- `xcuserdata/`, `graphify-out/`, `.serena/`, `.build/`, `DerivedData/`.
- Ne jamais pousser ni réécrire l'historique sans demande explicite.
