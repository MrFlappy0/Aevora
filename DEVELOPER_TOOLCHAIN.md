# Environnement Codex pour Aevora

Référence des skills, outils et règles de sélection du dépôt. Les instructions contractuelles de [`AGENTS.md`](AGENTS.md) et les sources Apple du SDK actif prévalent sur une recommandation générique ou datée.

> Les observations ci-dessous du 9 décembre sont historiques. L’inventaire daté en fin de document fait autorité pour la disponibilité actuelle; les chemins d’installation et statistiques peuvent évoluer.

## Configuration et outils conservés

- Codex CLI **0.177.4**. Les configurations globales Codex et Antigravity ont été consultées en lecture seule; aucune valeur personnelle de modèle/raisonnement ni aucun réglage global n’est publié ou modifié.
- MCP Apple Xcode actif (`xcrun mcpbridge`) : documentation, navigation Xcode, builds, tests, aperçus et interactions appareil. Il reste l’outil Xcode principal.
- GitHub est disponible comme application Codex. Browser et Computer Use sont installés et actifs; ils complètent les inspections de source et ne remplacent pas Xcode.
- Swift **6.4.2**, Xcode **27.2**, SDK macOS/iOS **27.2**, cibles Swift 6 avec concurrence stricte; détails et commandes dans [`LOCAL_DEVELOPMENT.md`](LOCAL_DEVELOPMENT.md).
- `xcodebuild`, `swift`, `xcrun`, `xctrace` et HTML Tidy sont disponibles. `swift-format` est fourni dans la toolchain Xcode via `xcrun --find swift-format` (pas d’alias global détecté). Instruments est fourni par Xcode.
- Non détectés : SwiftLint, Periphery, Lighthouse, Playwright CLI global, axe-core, htmlhint. Ne pas les installer ou ajouter au site par défaut. Utiliser `swift-format`/`xctrace` d’Apple et HTML Tidy déjà présents; Browser et Computer Use pour inspection visuelle; le skill Playwright peut lancer son wrapper au besoin sans dépendance de site.

## Skills tiers installés dans `.agents/skills/`

Installés depuis les dépôts indiqués aux commits observés le 9 décembre 2026. Le skill-installer fourni par Codex a servi à télécharger et extraire les répertoires en staging; leur contenu et scripts ont ensuite été inspectés avant l’installation projet. Tous les skills ci-dessous ont un `SKILL.md` et des références locales préservées.

| Skill | Usage Aevora | Source et commit | Licence observée |
|---|---|---|---|
| `swiftui-pro` | SwiftUI moderne, revue et qualité | [twostraws/SwiftUI-Agent-Skill](https://github.com/twostraws/SwiftUI-Agent-Skill) `f2920b639952` | MIT |
| `swift-concurrency-pro` | Swift 6, acteurs, isolation, annulation | [twostraws/Swift-Concurrency-Agent-Skill](https://github.com/twostraws/Swift-Concurrency-Agent-Skill) `bee3f69ba171` | MIT |
| `swiftdata-pro` | Modèles, requêtes, migrations SwiftData | [twostraws/SwiftData-Agent-Skill](https://github.com/twostraws/SwiftData-Agent-Skill) `8051f177a007` | MIT |
| `swift-testing-pro` | Tests Swift Testing et XCTest | [twostraws/Swift-Testing-Agent-Skill](https://github.com/twostraws/Swift-Testing-Agent-Skill) `2d6bba14a3c8` | MIT |
| `swift-api-design-guidelines-skill` | API Swift et clarté d’appel | [Erikote04/Swift-API-Design-Guidelines-Agent-Skill](https://github.com/Erikote04/Swift-API-Design-Guidelines-Agent-Skill) `36cdc1b5680f` | MIT |
| `background-execution` | Restrictions d’exécution en arrière-plan Apple | [n0an/Background-Execution-Agent-Skill](https://github.com/n0an/Background-Execution-Agent-Skill) `a29ddf879308` | MIT |
| `observability` | OSLog, signposts, MetricKit, diagnostic | [n0an/Observability-Agent-Skill](https://github.com/n0an/Observability-Agent-Skill) `8957a21c7e69` | MIT |
| `swiftui-accessibility-auditor` | Audit VoiceOver, clavier, SwiftUI | [rgmez/apple-accessibility-skills](https://github.com/rgmez/apple-accessibility-skills) `2fff4d8bcf82` | MIT |
| `swiftui-ui-patterns` | Patterns de composants et d’état SwiftUI | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-ios-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `swiftui-view-refactor` | Découpage de vues SwiftUI existantes | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-ios-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `swiftui-liquid-glass` | API Liquid Glass récentes | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-ios-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `ios-app-intents` | App Intents, entities et Shortcuts | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-ios-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `swiftui-performance-audit` | Revue de fluidité SwiftUI et profilage | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-ios-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `swiftui-patterns` | Scènes, commandes et interactions macOS | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-macos-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `view-refactor` | Refactorisation de scènes SwiftUI macOS | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-macos-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `appkit-interop` | Ponts AppKit étroits et explicites | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-macos-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `telemetry` | Instrumentation légère macOS | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-macos-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `frontend-design` | Direction visuelle distinctive | [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/frontend-design) `c82f95bc9d46` | Apache-2.0; licence incluse |
| `frontend-app-builder` | Construction de surfaces frontend | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-web-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `frontend-testing-debugging` | Tests Browser et débogage visuel web | [openai/plugins](https://github.com/openai/plugins/tree/main/plugins/build-web-apps) `981b02c0c440` | MIT déclaré dans le manifeste du plugin |
| `playwright` | Automatisation navigateur complémentaire | [openai/skills](https://github.com/openai/skills/tree/main/skills/.curated/playwright) `49f948faa925` | Apache-2.0; licences et NOTICE inclus |

Les textes MIT reçus des dépôts sont conservés dans [`docs/third_party_licenses/`](docs/third_party_licenses/). Le skill Playwright signale aussi les éléments Microsoft sous Apache-2.0. Son script wrapper a été lu; il appelle `npx` à la demande et n’a pas été exécuté. Aucun paquet, navigateur, serveur MCP ou outil global n’a été installé par cette mission.

## Éléments évalués et écartés

- Vercel `web-design-guidelines` : dépôt sans fichier de licence explicite. Non copié en l’absence d’autorisation de réutilisation claire.
- OpenAI `ios-debugger-agent` : requiert XcodeBuildMCP pour simulator, logs et UI. Non copié car le MCP Apple Xcode existant est le workflow principal.
- OpenAI `build-run-debug` macOS : établit un nouveau script build/run et bouton Run Codex. Non copié pour ne pas supplanter le workflow Xcode existant.
- Les plugins Build iOS Apps, Build macOS Apps et Build Web Apps n’ont pas été installés comme plugins complets : seuls leurs skills ciblés ont été évalués et copiés, sans MCP ou commandes additionnels.
- SwiftLint, Periphery, Lighthouse, axe-core, Playwright global et htmlhint : absents; aucune installation système ou dépendance au site n’est justifiée par cette mission.

## Skills Aevora créés

Les dix skills spécialisés sont sous `.agents/skills/` : `aevora-architecture`, `aevora-continuity`, `aevora-data-integrity`, `aevora-design`, `aevora-web-design`, `aevora-performance`, `aevora-quality`, `aevora-deep-clean`, `aevora-release`, `aevora-codebase-map`. Leurs instructions courtes pointent vers `AGENTS.md`, `DESIGN_SYSTEM.md`, `PROJECT_CONTEXT.md`, `ACTIVE_SESSION_PROTOCOL.md`, `ICLOUD_PRODUCTION.md`, `ROADMAP.md`, `VALIDATION.md`, `LOCAL_DEVELOPMENT.md` et `RELEASE_WORKFLOW.md` au besoin.

Deux skills Aevora antérieurs (`aevora-app-showcase-web` et `aevora-apple-design`) étaient déjà supprimés dans le checkout à l’arrivée. Ces suppressions ont été préservées; les nouveaux skills n’en rétablissent ni ne réutilisent les chemins.

## Choisir peu de skills à la fois

| Travail demandé | Skills à activer |
|---|---|
| CloudKit, Shared Focus, retry, APNs | `swift-concurrency-pro`, `background-execution`, `aevora-continuity` |
| SwiftData, archive, import, migration | `swiftdata-pro`, `aevora-data-integrity` |
| Interface SwiftUI nouvelle ou retouche ciblée | `swiftui-pro`, `aevora-design`, puis patterns iOS/macOS utiles |
| Accessibilité Apple | `swiftui-accessibility-auditor`, `aevora-design` |
| Performance | `swiftui-performance-audit` ou `observability`, `aevora-performance` |
| Tests et validation | `swift-testing-pro`, `aevora-quality` |
| Site statique | `frontend-design`, `frontend-app-builder`, `aevora-web-design` |
| QA navigateur | Browser d’abord; `frontend-testing-debugging`, puis `playwright` si nécessaire. Le skill Vercel est écarté faute de licence explicite. |
| Maintenance | `aevora-codebase-map`, `aevora-deep-clean` |
| Livraison | `aevora-release` |

Les documents du dépôt et le SDK Xcode applicable priment toujours. Le skill de construction frontend ne justifie pas une conversion vers React/Next.js, l’ajout d’une dépendance ou une étape ImageGen sur une retouche locale. `build-run-debug` macOS n’est pas installé car il prescrivait un nouvel entrypoint et bouton Run concurrent au workflow Xcode existant.

## Outils évalués

- Retenu : `swift-format` fourni par Xcode; invocation via le chemin renvoyé par `xcrun --find swift-format`. Évaluer avant d’appliquer un formatage au dépôt; pas de reformattage global.
- Retenu : `xctrace`/Instruments fournis par Xcode; profilage uniquement quand la question exige une mesure, avec configuration, appareil et limites consignés.
- Retenu : HTML Tidy déjà disponible pour certains contrôles statiques HTML; interpréter ses diagnostics selon le HTML moderne et les validations du dépôt.
- Non ajouté : SwiftLint, Periphery, Lighthouse, axe-core, Playwright global, htmlhint. Pas de besoin démontré justifiant installation système ou dépendance au site. Réévaluer au moment d’une tâche qui bénéficierait clairement de leur exécution.
- Xcode Apple MCP, GitHub, Browser et Computer Use restent les intégrations existantes; aucune configuration MCP n’a changé.

## Mise à jour et découverte

- Actualiser la carte : `python3 scripts/generate-codebase-map.py`.
- Vérifier les skills : `python3 scripts/validate-agent-skills.py`.
- Les skills projet sont découverts à partir de `.agents/skills/<nom>/SKILL.md`; les 31 descriptions étaient présentes dans le catalogue de skills de cette session et leurs fichiers ont été chargés à la demande. Le rechargement après ouverture d’une nouvelle session reste à confirmer.
- Inventaire CLI le 09/12/2026 : Codex `0.174.0`; `codex mcp list` voit `xcode` actif et `cua_repl` actif, tandis que le serveur CLI `codex_app` apparaît `disabled / Unsupported` (les outils Codex desktop utilisés dans ce tour restent accessibles séparément). `codex plugin list` montre localement les plugins primary-runtime et bundled, dont Browser et Computer Use actifs; la consultation distante du catalogue a échoué. Ces observations ne déclenchent aucune modification.
- Sources tierces : revalider périodiquement les commits, licences, SDK minimums et scripts avant une mise à jour. Ne jamais exécuter un script externe avant sa revue.

## Démonstrations d’utilisation — 9 décembre 2026

Ces exemples vérifient que le routage mène aux instructions et sources utiles. Ils ne valident pas les changements locaux préexistants, les services réels, une release ou une campagne de tests.

| Parcours | Skills lus et outils employés | Constat et limite |
|---|---|---|
| Code Swift / concurrence | `aevora-architecture`, `swift-concurrency-pro`; lecture du skill, `SharedFocusController.swift` et symboles via Terminal/MCP Xcode. | Le contrôleur d’interface est isolé `@MainActor`; `synchronize()` capture la commande journalisée avant les suspensions, vérifie génération/annulation après les attentes et n’efface que la commande dont l’identité correspond à l’accusé reçu. Revue ciblée, sans édition ni test; changements locaux préexistants aux transports/tests restent non validés. |
| Continuity Engine | `aevora-continuity`, `aevora-data-integrity`, `swift-concurrency-pro`; lecture de `SharedFocusController.synchronize()`, du journal persistant, des reçus et des cas de test associés. | La commande en attente est conservée sur erreur transitoire, l’état n’est publié qu’après accusé canonique, le changement de compte suspend la session, et les réservations d’archive sont clôturées par fence. Les fichiers de tests comportent déjà des changements locaux; aucune suite, convergence multi-appareils, CloudKit réel ou APNs n’a été exécuté ici. |
| Design Apple | `aevora-design`, `swiftui-pro`, `swiftui-accessibility-auditor`; aperçu Xcode `Cadran AX5` sur iPhone 18 Pro / iOS 27.2 en contraste accru, recherche MCP de documentation SwiftUI. | Le rendu passe en contrôle linéaire lisible à Dynamic Type accessible, conserve la valeur annoncée et expose un Stepper; les variantes circulaires masquent les détails décoratifs. L’aperçu est une preuve de rendu, pas un test VoiceOver réel, tactile, clavier ou appareil physique. |
| Site web | `aevora-web-design`, `frontend-design`, `frontend-testing-debugging`; revue de `website/index.html`/CSS, DOM et Computer Use sur le site publié. | Le dépôt du site dédié expose son CNAME `aevora.mrflappy.com`; le rendu réel a été inspecté à 1280×720, 768×1024, 390×844 et 320×740. Pas de débordement horizontal; hero et démos restent lisibles. Le menu supérieur se réduit à des liens de 9,76 px et des boîtes de 11,5 px à 320 px : faible confort tactile/lisibilité à améliorer; les cibles voisines sont espacées, donc l’exception de spacing WCAG 2.2 SC 2.5.8 peut s’appliquer, sans audit complet revendiqué ([W3C](https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum)). Navigation d’ancre, démarrage/reset du minuteur d’illustration et démo sync fonctionnent; le message confirme qu’aucune donnée CloudKit ne part; 0 erreur/avertissement console observé. Non vérifiés : clavier/lecteur d’écran exhaustifs, contraste global, Core Web Vitals et performance réseau. L’URL supposée `mrflappy0.github.io/aevora-site/` rend une 404 et `file://` est refusé; ces blocages n’ont pas empêché l’inspection publiée. `tidy` disponible est Apple build 11766 (2006); ses diagnostics HTML5/encodage ne prouvent pas la validité HTML moderne. |

### Découverte et périmètre de livraison

- `python3 scripts/validate-agent-skills.py` vérifie les frontmatters, noms de dossiers, références locales et dix skills Aevora. Cela prouve l’intégrité structurelle, pas le rechargement du client Codex; la découverte effective par une nouvelle session n’est pas observable depuis le tour courant.
- Les plugins MCP Xcode, GitHub, Browser et Computer Use restent les intégrations déjà configurées. Aucun paramètre Luna, MCP, navigateur ou Computer Use n’a été modifié; aucune dépendance, serveur, CLI globale, plugin complet ou transfert de code privé n’a été ajouté.
- Les deux suppressions préexistantes de skills Aevora ont été conservées. Les changements apportés à `AGENTS.md`, `CODEBASE_MAP.md`, son générateur et ce document sont les seuls changements de cette mission à livrer; les autres modifications locales restent hors index.

## Inventaire de session — 14 décembre 2026

- **Codex CLI / MCP :** Codex CLI 0.177.4; Serena, Xcode, XcodeBuildMCP, Sosumi et Node REPL `enabled`; `codex_app` `disabled / Unsupported`. Serena, Xcode, XcodeBuildMCP, Sosumi et GitHub ont répondu à des appels fonctionnels. Antigravity expose Serena, Sosumi et Xcode dans sa configuration locale. Fichiers globaux consultés en lecture seule; aucune configuration globale modifiée.
- **RTK :** version 1.3.0. Au début de la mission : 234 commandes, 48,2 k tokens de sortie et 19,4 k économisés; dernière lecture avant publication : 457 commandes, 118,7 k sortie, 37,1 k économisés (23,8%). Depuis la première lecture, environ 70,5 k tokens de sortie terminal et 17,7 k économisés supplémentaires. Ce ne sont pas des économies garanties du quota Codex. Hook Codex enregistré et vérifié par une commande Git sans préfixe; `rtk verify` reste contradictoire/inconclusif, sans changement de configuration globale.
- **Serena :** 2.1.1.dev0; Aevora activé, SourceKit-LSP `ready`; cache et mémoire d’architecture préexistants réutilisés. Navigation symbolique de CloudSync V3 et Shared Focus V3 utilisée; aucun réindexage ni changement de mémoire nécessaire. `.serena/` reste local.
- **Graphify :** 0.9.130; graphe existant de 4 280 nœuds et 13 491 relations réutilisé. Requête V3 a retrouvé journaux, stores, services et tests; pas de reconstruction. Le parseur reste partiel sur deux fichiers selon le dernier état; `CODEBASE_MAP.md` demeure l’alternative portable. Actualiser le graphe seulement après changements architecturaux.
- **Build et tests :** Xcode MCP `buildForTesting` My Mac réussi; XCTest **532/536**, un échec largeur fenêtre (1 512 pt observés contre 900–918 attendus), 3 non exécutés. Build macOS Release et iOS Simulator `buildForTesting` réussis. UI Simulator iOS 27.2: 5/6, échec de protection d’une capture déjà présente. SwiftPM: **209/209** en 24 suites. CloudKit Development, appareils physiques et cutover non exercés.
- **Analyse :** SwiftLint 0.65.1: 2 019 constats sur 112 fichiers, 738 sur 35 fichiers Swift modifiés; SwiftFormat 0.64.8: `--lint` rapporte 34/35 fichiers non conformes; pas de réécriture massive. Periphery 3.8.0: 272 candidats app (75 dans les sources modifiées), non supprimés en raison des références de tests, Codable, AppStorage, SwiftUI et appels dynamiques. Validation statique et structure de skills 31/31 passent.
- **Sosumi / Superpowers :** Sosumi a servi pour SchemaMigrationPlan/VersionedSchema et la géométrie XCTest `XCUICoordinate`; le skill Superpowers `systematic-debugging` a été consulté pour enquêter les tests UI. Aucun benchmark Instruments exécuté; aucune affirmation de gain runtime.
- **Sécurité :** Gitleaks et TruffleHog absents; scan heuristique redacted des 158 commits visibles et fichiers texte n’a trouvé aucune valeur correspondant aux motifs de secrets testés. Les images binaires n’ont pas été scannées. MPL-2.0 et les licences tierces présentes. Repo public confirmé par GitHub API.
- **Skills et compatibilité :** `validate-agent-skills.py` valide 31 skills dont 10 Aevora; miroirs Swift Concurrency Pro/Swift Testing Pro et licences conservés. Les règles racine `AGENTS.md` sont importées par `GEMINI.md` au moyen du mécanisme relatif vérifié d’Antigravity. Sans outils locaux, SwiftPM, commandes standard, `CODEBASE_MAP.md` et skills versionnées restent disponibles.

### Politique compacte

Commencer par la carte et les documents d’état; sélectionner un seul skill générique et au plus un ou deux skills Aevora utiles. Pour Swift, Serena avant lecture large; pour une question architecturale inter-fichiers, requêter le graphe local s’il est valide. Après refactor structurel, `graphify update . --no-cluster`; pour les autres cas, ne pas reconstruire. Utiliser Xcode MCP en premier, XcodeBuildMCP pour ses capacités complémentaires après lecture de ses defaults avant build/test, Sosumi pour une question SDK ciblée. RTK est une optimisation des sorties, pas une dépendance obligatoire. Aucun outil local ne conditionne build, SwiftPM ou livraison Cloud.
