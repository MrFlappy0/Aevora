# Environnement Codex pour Aevora

Référence des skills, outils et règles de sélection du dépôt. Les instructions contractuelles de [`AGENTS.md`](AGENTS.md) et les sources Apple du SDK actif prévalent sur une recommandation générique ou datée.

## Configuration et outils conservés

- Codex CLI **0.174.0**. La configuration utilisateur existante indique `gpt-6-luna`, raisonnement `high`, ainsi que le modèle et le raisonnement par défaut des sous-agents en Luna High. Cette mission ne modifie aucun réglage utilisateur; aucun sous-agent n’a été nécessaire.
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
