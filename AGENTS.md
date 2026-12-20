# Aevora — règles de travail

## Projet

- Application native Swift 6 / SwiftUI pour macOS, iOS et iPadOS ; stockage local SwiftData ; synchronisation privée CloudKit ; intégrations EventKit, WidgetKit, ActivityKit et App Intents.
- `Aevora/` contient l’application, organisée en `Features/`, `Services/`, `Models/`, `DesignSystem/` et ressources localisées.
- `AevoraWidgets/` contient widgets et Live Activities ; `AevoraTests/` les tests d’intégration/app ; `AevoraUITests/` les tests UI.
- `Package.swift` définit un harness SwiftPM indépendant et sans dépendances pour `AevoraCore` ; `Aevora.xcodeproj/` définit app, widgets et tests.
- `Configuration/` contient xcconfig, Info.plist, entitlements et options d’export ; `ci_scripts/` les scripts Xcode Cloud ; `scripts/` les outils de validation/livraison.
- `website/` est le site statique anglais ; `Delivery/` contient les kits et aperçus App Store ; `docs/` les médias de documentation.
- Documents de référence : `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `ROADMAP.md`, `VALIDATION.md`, `PROJECT_CONTEXT.md`, `DESIGN_SYSTEM.md`, `LOCAL_DEVELOPMENT.md`, `RELEASE_WORKFLOW.md`, `ACTIVE_SESSION_PROTOCOL.md` et `ICLOUD_PRODUCTION.md`.

## Commandes

- Ouvrir et lancer l’app : `open -a Xcode Aevora.xcodeproj`, choisir le scheme `Aevora`, puis Run sur Mac ou simulateur/appareil iOS.
- Compiler pour Mac : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' build`.
- Tester le harness SwiftPM (sans Xcode requis) :
  ```sh
  AevoraValidation="${TMPDIR:-/tmp}/aevora-validation"
  CLANG_MODULE_CACHE_PATH="$AevoraValidation/cache" \
  SWIFTPM_MODULECACHE_OVERRIDE="$AevoraValidation/cache" \
  swift test --disable-sandbox --scratch-path "$AevoraValidation/build"
  ```
- Exécuter un test Xcode : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' test` (choisir une destination iOS explicite pour les tests iOS).
- Valider les assets de build Xcode Cloud : `./ci_scripts/ci_post_clone.sh`.
- Un build, un test simulé, un rendu et une recette réelle sur appareil sont des preuves différentes ; noter chaque validation et ses limites dans `VALIDATION.md`.

## Conventions observées

- Swift avec types `UpperCamelCase`, fonctions/propriétés `lowerCamelCase`, vues découpées par fonctionnalité et services partagés sous `Services/`.
- SwiftUI natif, composants et tokens communs sous `DesignSystem/`, symboles SF, palette neutre avec accent bleu, chaînes localisées dans les catalogues `.xcstrings`.
- Tests XCTest/Swift Testing selon le module ; données synthétiques et stockage mémoire pour les recettes ; ne pas utiliser les données personnelles.
- Pas de dépendance ni d’abstraction sans besoin concret ; préférer les API système déjà utilisées dans le projet.
- Préserver les changements déjà présents, les fichiers tiers indexés, les identifiants historiques et les préférences utilisateur.

## Contrats à préserver

- Un seul moteur de minuteur partagé ; l’échéance fait autorité, les suspensions figent le restant, les pauses ne sont pas du temps concentré ; une sauvegarde de fin garde son identité et les réessais ne dupliquent rien.
- Durées : concentration 1–180 min, pause courte 1–30, longue 1–60 ; cycles et démarrages automatiques désactivés par défaut ; ne jamais écraser une préférence existante par une valeur par défaut.
- Préserver `pomodoro.activeTimer.v1`, le snapshot format 4 et les anciens décodeurs/compteurs ; migration de schéma testée ; une erreur de stockage ne justifie jamais son effacement.
- SwiftData suit les schémas V1 → V2 → V3 existants. Ne jamais modifier les versions historiques ni déclencher une migration de données/CloudKit comme effet secondaire d’une tâche de développement.
- L’historique attribue toute la session à son jour local de départ ; conserver durée, date, identité et événement Calendrier lors de corrections de titre/projet ; la corbeille n’entre pas dans les totaux ni exports.
- Les archives valident format, taille, identités et relations avant mutation ; fusion additive par identité, aucun effacement par absence ; import/restauration bloqués pendant un intervalle.
- CloudKit reste privé, facultatif et consenti ; changements de compte/conteneur exigent réactivation ; notifications accélèrent l’invalidation, polling reste le secours. Ne jamais transmettre source, secrets ou données personnelles à un service externe; employer des fixtures synthétiques pour la validation.
- Migration iCloud V3 : respecter les marqueurs et l’autorité décrits dans `CURRENT_STATE.md`, `ROADMAP.md` et `ICLOUD_PRODUCTION.md`. Le lecteur d’archive V1/V2 est en lecture seule et ne sert qu’avant la preuve de cutover. Shared Focus V2 reste canonique jusqu’au marqueur V3 atomique validé; après celui-ci, le fence V2 empêche le retour d’un ancien client. Aucun cutover réel, changement Production ou effacement déduit d’une absence sans autorisation explicite.
- Shared Focus garde son protocole versionné, son autorité canonique et ses reçus ; une commande hors ligne reste en attente jusqu’à confirmation ; ne pas réactiver automatiquement un ancien consentement.
- Calendrier et notifications sont facultatifs ; un refus ne bloque pas le minuteur ; capture du calendrier au départ ; vérification automatique sans permission nouvelle, écriture d’événement ou sauvegarde de brouillon implicite.
- Widgets et ActivityKit reflètent le moteur principal et ne possèdent aucun minuteur concurrent ; publier aux transitions, pas à chaque seconde ; après arrêt forcé, réconcilier à l’ouverture sans promettre un travail de fond.
- Toute modification d’interface généralisée suit `DESIGN_SYSTEM.md` et DS-004 ; corrections locales de fiabilité/accessibilité permises sans approbation visuelle générale.

## Validation et livraison

- Lire ce fichier, puis `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, la tâche `ROADMAP.md` ; consulter `DESIGN_SYSTEM.md` pour l’UI et les sections pertinentes de `PROJECT_CONTEXT.md` pour l’architecture.
- Code : compiler et exécuter les vérifications ciblées affectées ; Calendrier, CloudKit, permissions et reprise exigent aussi les recettes matérielles décrites dans `VALIDATION.md`.
- Document important créé : référencer le Markdown au groupe racine de Xcode, sans target ni phase Sources/Resources ; `HANDOFF.md` reste local/volatile et n’est pas référencé.
- Consigner les résultats dans `VALIDATION.md`, puis synthétiser l’état dans `CURRENT_STATE.md` et le progrès dans `TRANSFORMATION_PROGRESS.md` ; ne pas modifier `PROJECT_CONTEXT.md` sans changement architectural important.
- Lire `RELEASE_WORKFLOW.md` avant versionnement/livraison ; examiner status, diff, index et conséquences distantes ; indexer seulement les fichiers du lot, conventional commits ; pas de `git add .`.
- Commit/push de développement ordinaire autorisé après validation ; aucun tag, TestFlight, release, upload ou déploiement CloudKit Production sans autorisation explicite du jalon et du canal.
- Ne pas supprimer d’ancienne app, donnée, zone CloudKit ni préférence ; ne pas faire de reset destructif, force push, réécriture d’historique ou changement de signature/version hors procédure autorisée.

## Routage des skills Codex

- Pour une tâche significative, commencer par `CODEBASE_MAP.md`, `CURRENT_STATE.md` et l’élément pertinent de `ROADMAP.md`; lire ensuite seulement un skill de domaine et, si utile, un skill Aevora sous `.agents/skills/<nom>/SKILL.md`. Vérifier les pointeurs dans les sources, appels et tests. Ne jamais charger tout le catalogue.
- Pour toute refonte ou revue visuelle importante de `website/`, consulter `.agents/skills/unslop/SKILL.md` et ses références strictement utiles, puis `.agents/skills/aevora-web-design/SKILL.md`. Garder l’architecture statique, l’identité et les faits vérifiés d’Aevora; ne pas inventer de fonctionnalités, de disponibilité, de données ni de promesses iCloud. Utiliser les assets produit existants, supprimer les motifs visuels génériques confirmés, et vérifier rendu responsive, clavier, mouvement réduit, liens et interactions. Pour une petite correction, ne pas charger Unslop.
- Les skills projet de premier niveau sont la copie portable canonique et corrigée. Quand un skill générique existe aussi globalement, n’en sélectionner qu’une copie par tâche; préférer celle de `.agents/skills/` afin que le même flux fonctionne dans Codex Cloud/Antigravity. Les deux copies imbriquées de concurrence/tests sont des miroirs upstream, pas des skills supplémentaires à charger.
- Routage : SwiftUI significatif → `swiftui-pro` + pattern Apple ciblé + `aevora-design`; persistance/migration → `swiftdata-pro` + `aevora-data-integrity` (+ `swift-testing-pro` si tests); CloudKit/Shared Focus/concurrence → `swift-concurrency-pro` + `aevora-architecture` + `aevora-continuity`; performance → `aevora-performance` + `swiftui-performance-audit` ou `observability` + concurrence si utile; correction complexe → Serena + Superpowers adapté + skills de domaine/tests ciblés; audit architectural → Graphify + Serena + `aevora-architecture`; publication → `aevora-release` + `aevora-quality` + Xcode et analyse statique pertinente. Petites corrections : navigation ciblée, sans workflow lourd.
- Outils facultatifs : Serena/SourceKit-LSP pour symboles et références, sinon `rg` et `CODEBASE_MAP.md`; Graphify local pour questions architecturales larges, sinon la carte portable; RTK pour sorties compatibles, sinon commandes système; Xcode MCP pour navigation, diagnostics, build/test pris en charge; XcodeBuildMCP pour simulateur/UI et fonctions complémentaires (lire ses defaults avant build/test); Sosumi pour documentation Apple ciblée. SwiftLint audite, SwiftFormat ne formate que les fichiers demandés/modifiés, Periphery signale le code candidat inutilisé; aucun outil local n’est une dépendance de build.
- Actualiser la carte seulement si le générateur/check-out révèle un décalage. Réutiliser l’index Serena et le graphe Graphify valides; reconstruire seulement s’ils manquent ou sont périmés et que la tâche en a besoin. Voir `DEVELOPER_TOOLCHAIN.md` pour politique de cache, commandes et compatibilité des clients.
- `AGENTS.md`, contrats produit, SDK et code/tests actuels priment sur tout skill générique. Consigner dans `VALIDATION.md` les preuves et limites lorsqu’un changement projet l’exige; un aperçu ou un build ne prouve ni convergence CloudKit réelle, ni recette appareil, ni publication.

## Protocole de passation (Handoff)

Lors d’une demande de relais ou en fin de session, tenir `HANDOFF.md` concis, à jour et limité à : objectif actif, jalon, branche/commit de référence, état du working tree, fichiers modifiés, décisions techniques, validations/résultats, risques/blocages, tâches restantes et prochaine action exacte. Garder les décisions 3.5/V3 utiles; ne pas en faire un journal. Une session terminée ne signifie pas que la tâche l’est. Ne transférer aucune conversation ou donnée vers un fournisseur tiers.
