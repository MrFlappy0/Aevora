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
- Les skills projet sont découverts à partir de `.agents/skills/<nom>/SKILL.md`; ils seront chargés lors d’un prochain tour Codex. Cette vérification structurelle ne prétend pas simuler un redémarrage du client.
- Sources tierces : revalider périodiquement les commits, licences, SDK minimums et scripts avant une mise à jour. Ne jamais exécuter un script externe avant sa revue.
