# Transformation Aevora — point de reprise

**Reprise Antigravity & Phase 01 du 30/11/2026.** La roadmap Quiet Sophistication est la référence ; aucun code applicatif, moteur, modèle SwiftData ou version `2.0 (4)` modifié. Lire AGENTS → CURRENT_STATE → tâche ROADMAP ; RELEASE_WORKFLOW avant Git et DESIGN_SYSTEM pour UI.

| Tâche | État réel / prochaine action |
| --- | --- |
| DOC-001 | Validé, consolidation conservée ; ne pas recommencer |
| TEST-001 | **Validé** (re-exécuté sous Antigravity) : builds Mac/iOS (0 warning), 145/145 chaque destination, 97 SwiftPM, parité, 7 langues |
| TEST-002 | **En cours** : parcours iPhone live (prêt/actif/suspendu/fin/onglets/sombre) + previews iPhone/iPad ; Mac preview timeout (>5 s), B14 preview History reproduit, matériel/Mac live restants |
| PERF-001 | **En cours** : `xctrace` fonctionnel sous Antigravity ; SwiftPM Debug (483,20 ms) & Release (497,93 ms), traces simulateur Time Profiler (hang 1,32 s) & Allocations ; traces Release symboliquées & énergie restantes |
| CI-001 | **En cours** : configuration `Default` confirmée par propriétaire (tags `testflight-*`, manuel `main`, iOS+macOS Build/Test/Archive, Internal Testing `Test`, aucun workflow branche/PR) ; non vérifiée directement sur serveur Apple |
| GIT-001 | **Validé** (périmètre Git/push sans tag) : `8a88003` + `cbc0e70` poussés sur `main` (`cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe`), branche `transform/quiet-sophistication` créée proprement ; `CI-001` serveur reste En cours |
| VERSION-001 | **À faire** : `2.0 (4)` local vérifié ; compteurs Cloud/Apple à relever sur prochaine release autorisée |
| DS-004 | **Prêt à implémenter** : planches haute fidélité isolées et approbation artistique obligatoire avant DS-001/propagation |
| CORE-001 | **Validé** (30/11/2026) : `breakTotalSeconds: Int?` additif dans `TimerSnapshot` (format 4, décodage 1…4 conservé), `intervalProgress` stabilisé ; 100/100 SwiftPM, 26/26 iOS & macOS |
| CORE-002 | **Validé** (30/11/2026) : `OrganizationStore.prepareAndCaptureFocusStart`, `pruneUnactivatedPreparations`, `TimerSessionModel.activeAttributionTarget` et `CalendarCoordinator.startFocus` sécurisent et persistent l’attribution avant l’activation sur toutes surfaces + `autoStartFocus` ; 104/104 SwiftPM, 68/68 iOS & macOS |
| ARCH-001 | **Validé** (30/11/2026, périmètre contrôlé) : `FocusCommands.swift` (`FocusCommand`, `FocusCommandContext`, `FocusCommandOutcome`, `FocusCommandLedger`), `transitionGeneration`, `CalendarCoordinator.execute(...)`, `TimerRuntime` seul propriétaire de la sauvegarde de fin, jetons `commandToken` app/widget/intents et unification des surfaces (`ContentView`, `MenuTimerView`, `AevoraIntents`, `FocusSelectionIntents`, `AevoraApp`, `AevoraLiveActivity`, `AevoraWidgets`) ; 109/109 SwiftPM, 164/164 Mac & iPhone 18 Pro ; matériel `TEST-005` ouvert |
| ARCH-002 | **Validé** (30/11/2026, périmètre contrôlé) : `FocusPresentation.swift` (`AppRoute`, `AppIncomingURL`, `FocusPresentation`, `FocusPresentationPhase`, `FocusSemanticTone`, `FocusPrimaryAction`), `AppSceneCoordinator.swift` + `AppSceneEffects` (allégement `ContentView` 882 → 499 lignes), adaptation `FocusContinuity` / `FocusLaunchRequest`, et unification `FocusScreen` / `ActiveSessionBar` / `MenuTimerView` / `MiniTimerView` sur états dérivés uniques ; 112/112 SwiftPM, 170/170 Mac & iPhone 18 Pro |
| CORE-003 | **Prêt à implémenter** (baseline `TEST-001` validée) : harmoniser la validation UTF-8 (32 768 octets) des titres/noms sans troncature silencieuse |
| TEST-003 / SYS-001 | Ouverts, preuve physique CloudKit distincte ; pas un blocage de DS-004 ni des correctifs locaux |

Résultats : Mac arm64 (`Mac17,9`, Apple M5 Pro, 24 Go, macOS 27.2.1), simulateur `iPhone 18 Pro` / `iPad Pro 13-inch (M5)` (iOS 27.2), code `96946e3` / `8a88003` (documents utilisateur seuls ajoutés). Captures TEST-002 copiées hors Git dans l’espace de travail temporaire de session (`/Users/theo/Library/.../scratch/test002/`) et traces `xctrace` dans `/private/tmp/aevora-perf-baseline/`. Aucun test sur appareil physique, transport CloudKit ou livraison TestFlight revendiqué.

Git : commit utilisateur `8a88003` (`audit-2026-11-30.md` + `project.pbxproj`), faute de frappe `ICLOUD_PRODUCTION.md` annulée, doublon `Archives/RELEASE_WORKFLOW.md` désindexé ; `main` synchronisée sans tag à `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe` et branche `transform/quiet-sophistication` ouverte depuis cet état propre (`9206248` `CORE-001`, `a13abe6` `CORE-002`).

Prochaine mission recommandée : **CORE-003** (validation UTF-8 des titres sans troncature silencieuse sur tâches, projets, préparation, App Intents et sauvegardes), puis finalisation de la Phase 02 avant **DS-004**. Statut Implémenté ≠ Validé ; confirmation utilisateur ≠ vérification serveur directe.
