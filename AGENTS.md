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
- Tester le harness SwiftPM : `CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build`.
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
- L’historique attribue toute la session à son jour local de départ ; conserver durée, date, identité et événement Calendrier lors de corrections de titre/projet ; la corbeille n’entre pas dans les totaux ni exports.
- Les archives valident format, taille, identités et relations avant mutation ; fusion additive par identité, aucun effacement par absence ; import/restauration bloqués pendant un intervalle.
- CloudKit reste privé et optionnel ; changements de compte/conteneur exigent réactivation ; les notifications accélèrent l’invalidation, le polling reste le secours ; n’affirmer aucune latence ou convergence matérielle sans recette entre appareils.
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

- Pour toute tâche significative, commencer par `CODEBASE_MAP.md`, puis lire uniquement les skills pertinents sous `.agents/skills/` : un skill de domaine et, si utile, un skill Aevora. Actualiser la carte avec `python3 scripts/generate-codebase-map.py` si son checkout ou sa fraîcheur ne correspond pas.
- Lire les instructions des skills réellement sélectionnés avant l’analyse; vérifier leurs pointeurs dans les sources, appels et tests actuels. Ne pas charger tous les skills par défaut.
- `AGENTS.md`, les contrats produit, le SDK et le code/tests actuels priment sur les recommandations génériques. Pour Swift/Xcode, privilégier les outils MCP Apple Xcode et la toolchain présente; pour le site, garder l’architecture statique et inspecter un rendu navigateur quand l’accès est disponible.
- Appliquer les validations ciblées et consigner preuves et limites dans `VALIDATION.md` lorsqu’un changement au projet l’exige. Un skill, un build ou un aperçu ne constitue pas à lui seul une validation complète.

## Protocole de passation (Handoff)

Lorsque l'utilisateur demande un relais ou en fin de session, mets à jour `HANDOFF.md` avec les fichiers modifiés, l'état d'avancement et la prochaine action exacte, puis arrête-toi.
