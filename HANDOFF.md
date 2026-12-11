# Handoff — README, site et validations manuelles, 11 décembre 2026

## État après la mise à jour README/site — 11 décembre 2026

Le README et la présentation statique ont été entièrement repris. Le site associé est synchronisé dans `MrFlappy0/Aevora-site:main`: refresh `6ed99b685d057ed2fbe54b3e850407b4c566047e`, puis alignement des liens des pages secondaires `847566ba29a42de44fb62a37b0f7624d1ed4d541`. Le `CNAME` a été conservé et le domaine public a servi les nouvelles pages après chaque push. Les quatre revues indépendantes ont mené à corriger les instructions iCloud obsolètes, cadrer Aevora comme espace individuel, actualiser la composition visuelle et préserver les fichiers distants.

Le navigateur public a exercé Focus Start/Pause/Resume/Reset, History Year sur 12 mois et la FAQ sur l’interrupteur iCloud indisponible. Une revue a trouvé la navigation dépareillée sur les pages secondaires; le correctif a été rechargé puis confirmé sur Support et Privacy. Les validateurs statiques, liens et sitemap passent. L’inspection visuelle de ce tour a couvert le viewport 721 × 854 pt, pas une matrice responsive complète ni VoiceOver.

Le code applicatif n’a pas changé dans cette passe; les résultats Xcode My Mac **459/460, 0 échec, 1 ignoré**, 8 tests UI, build iOS générique, SwiftPM **168/168** et CloudSync/Shared Focus **73/73** restent ceux du commit `40214f4f56a8c341bbea4fc7b8b3fb86d84b72f5`. Les contrôles statiques du README/site ont été relancés. Xcode voit `My Mac` et `Théo’s iPhone`; aucun iPad ni second appareil. Le retour iCloud du propriétaire reste rapporté sans scénario détaillé; la paire réelle, APNs, conflit 60/38, convergence hors ligne, VoiceOver et haptique physiques restent à documenter. L’écart de politique V1→V2 demeure ouvert avant distribution.

**Prochaine action exacte :** suivre `MANUAL_DEVICE_VALIDATION.md` sur Mac et iPhone Development pour propagation, 60/38, hors ligne/reprise, changement de compte, relance et commandes retardées/répétées; puis vérifier VoiceOver, Dynamic Type, clair/sombre et haptique physiques. Refaire aussi la matrice responsive du site si une validation de release est demandée. Aucun tag, Xcode Cloud manuel, TestFlight, upload, distribution App Store ou déploiement CloudKit Production.

Les sections plus bas sont le journal chronologique; leurs mentions de site local ou de push non réalisé décrivent l’état à leur date et sont remplacées par cette passation.

## Dernière passe iCloud — 11 décembre 2026

Modifiés dans le checkout local : `Aevora/Services/SharedFocusController.swift`, `AevoraTests/SharedFocusControllerTests.swift`, `Aevora/Features/Focus/SharedFocusViews.swift`, `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Settings/CloudSyncScreen.swift`, `Aevora/Localizable.xcstrings`, et les notes de validation/état/progrès. Le feed History protège son slot lors d’une désactivation/réactivation; son test déterministe est ajouté mais non exécuté. Les erreurs transitoires de lecture sont maintenant visibles sans empêcher Focus local. Le bouton iOS est décrit comme ouvrant les réglages d’Aevora et un chemin iCloud manuel est affiché.

Aucun build, test, essai CloudKit réel, commit ou push n’a été fait sur ces derniers changements. Les résultats plus anciens du présent handoff précèdent donc cette petite passe. **Prochaine action exacte :** exécuter `cancelledHistoryTaskCannotClearReactivatedHistorySlot` et les tests ciblés Shared Focus/UI; examiner leur résultat, puis planifier la campagne complète et les scénarios CloudKit Development à deux appareils. Préserver le reste de l’arbre de travail existant.

## Reprise corrective CloudKit — 11 décembre 2026

**Retour du propriétaire, postérieur au contrôle ci-dessous :** il indique avoir testé iCloud et que cela fonctionne. Le scénario et les appareils ne sont pas précisés; noter ce résultat comme un essai manuel rapporté, sans prétendre que la propagation, le conflit 60/38, l’offline/reprise et APNs ont tous été validés. L’ancien `noAccount` physique précédait son retour; le `noAccount` lu ensuite provenait d’un simulateur. Xcode liste actuellement `My Mac` et l’iPhone physique `Théo’s iPhone`; aucun second appareil n’est disponible. Pour une preuve instrumentée détaillée, reprendre les scénarios non attestés de `MANUAL_DEVICE_VALIDATION.md`.

Le code iCloud a été repris après quatre audits indépendants de ce tour (`toggle_gate_audit`, `focus_attribution_audit`, `icloud_optin_audit`, `independent_cloud_reviewer`). La revue a trouvé un toggle bloqué par une commande conservée après changement de compte, une confusion entre opt-out et perte du compte, un départ Focus avant confirmation partagée pouvant enregistrer l’attribution trop tôt, et l’absence de périmètre de conteneur dans le journal Shared Focus. Le gate iCloud permet maintenant de vérifier explicitement le compte d’origine; la reprise reste impossible si le compte ou conteneur ne correspond pas. Les commandes en attente restent locales. Focus pré-vérifie l’état avant d’enregistrer le contexte. Un opt-out sûr libère Shared Focus sans effacer `retryAfter`.

Validation actuelle : six tests ciblés CloudSync/Shared Focus passent **6/6**; test UI annuel AX5 passe **1/1** sur iPhone SE simulé. Le plan complet final sur `My Mac` passe **451/452**, zéro échec et un test iPad ignoré; résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/2F34EB41-A8DD-4A31-9EC0-D45681F2F970.txt`. La suite complète compile l’état final après l’isolation des nouvelles préférences de test. `python3 scripts/validate-static.py` passe (1 153 clés) et `git diff --check` est propre. Les chemins de preuves sont dans `VALIDATION.md`.

**État historique de la recette CloudKit :** la sonde physique en lecture seule du 11/12 donnait Mac `available` et iPhone `noAccount`, avant le retour positif du propriétaire. Depuis, celui-ci rapporte que son test fonctionne. Xcode liste actuellement l’iPhone physique `Théo’s iPhone`; la sonde postérieure `noAccount` concernait un simulateur. Aucun compte n’a été changé, aucune identité lue, aucune écriture CloudKit/APNs instrumentée. Pour documenter séparément les scénarios non précisés (60/38, hors ligne/reprise, redémarrage, commandes Shared Focus), suivre `MANUAL_DEVICE_VALIDATION.md`.

Ce dossier résume les contrôles supplémentaires demandés après la reprise. Le serveur local du site est arrêté. Les changements restent locaux; aucun commit, push, tag, bump, upload, TestFlight, publication du site ou déploiement CloudKit Production n’a eu lieu.

## Résultats de cette reprise

- **iPhone réel** : `AevoraUITests/testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow()` passe **1/1** sur `Théo’s iPhone` (iPhone 18 Pro / iOS 27.2.1), avec données synthétiques isolées. Focus préparation et cycle complet; History, corbeille et restauration. Résumé et limites : `VALIDATION.md` et `MANUAL_DEVICE_VALIDATION.md`.
- **Tasks/captures/AX5 physiques** : `testCaptureVisualKitWorkspaceScreens()` n’a produit aucune sortie ni résumé après cinq minutes; Xcode ne détectait pas d’app en cours et l’essai a été interrompu. Une tentative ultérieure de captures produit + AX5 a aussi dépassé 15 minutes sans résultat. Ces essais ne sont ni passés ni des échecs d’assertion.
- **CloudKit — sonde historique** : le contrôle physique du 11/12 avant le retour propriétaire donnait Mac `available`, iPhone `noAccount`; aucun compte changé, aucune écriture/transaction. Le propriétaire rapporte depuis que son essai iCloud fonctionne. Xcode liste maintenant l’iPhone physique `Théo’s iPhone`; la sonde `noAccount` postérieure ciblait un simulateur. Les scénarios réels exacts restent non documentés.
- **Site** : navigateur Chrome a couvert Accueil, Support et Privacy à 320/390/768/1280 px, sans débordement horizontal ni message Console; interactions principales et liens vérifiés. Audit clavier/lecteur d’écran partiel, quatre avertissements DevTools non attribués, aucun déploiement.
- **Sous-agents demandés** : `physical_qa` (recette et limites), `cloudkit_live` (faisabilité Development, pas d’écriture tant que le compte manque), `website_qa` (audit navigateur sans modifications), `independent_release_qa` (relecture des statuts/documents). Aucun défaut nécessitant une modification du site n’a été trouvé.

## État du checkout

Branche `codex/aevora-quality-continuity`, HEAD `a986bec825cb2b1563fb2455188dcfc5abc79e1a`. Préserver l’arbre de travail existant et ses suppressions `.agents/skills/aevora-app-showcase-web/SKILL.md` et `.agents/skills/aevora-apple-design/SKILL.md`; ne pas restaurer/nettoyer les fichiers non suivis. Le statut Git exact contient modifications app, tests, site, documentation, outils et actifs locaux.

## Derniers résultats

- SwiftPM : **168 tests / 21 suites réussis** le 10/12 à 22:29, scratch `/private/tmp/aevora-validation-final-swiftpm`.
- Xcode MCP Mac : **444/444**, 0 échec, ignoré ou non exécuté, le 10/12 à 22:59. Le journal UI confirme le test réel `testMacFocusStartRemainsClickableAt918x766WithInspector` : fenêtre active 918 × 766 pt, clic Start, puis bouton Pause visible. Tasks, History et Settings sont inclus dans le run. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/78F65683-8DB0-4784-BC1D-42BE7B9CEF24.txt`.
- Xcode MCP iPad Air 13-inch (M4) : **438/442 réussis**, 0 échec, 4 tests macOS non exécutés le 10/12 à 22:54. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/E6550825-EF76-4897-8C0E-98E56E57AD39.txt`.
- Xcode MCP iPhone 18 Pro : **437/442 réussis**, 0 échec, 4 tests macOS non exécutés et 1 test iPad ignoré le 10/12 à 22:49. Les parcours UI et captures actuels, dont le fallback AX `label`/`value`, sont passés. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/F0E87EBD-F85B-4DE7-A99E-3CD4AC99597E.txt`.
- Chaque résumé agrège le plan partagé : les quatre tests `MacFocusSurfaceTests`/`MacProductionRenderingTests` sont `No result` sur iPhone/iPad; le test `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` est ignoré sur iPhone. Les trois destinations n’ont pas les mêmes totaux exécutables.
- Deux tentatives antérieures `xcodebuild test` CLI ont échoué avant les tests à cause de `PreviewsMacros.Common`/réponse de plugin mal formée; ce n’est pas un échec d’assertion. Les runs Xcode MCP ci-dessus sont les preuves retenues.
- Neuf compositions App Store ont dimensions exactes, chemins source présents et SHA-256 conformes au manifeste. Aperçu local mis à jour; anciens visuels du dossier `Delivery/App Store 3` préservés sous `Archive/Legacy Visuals 2026-12-10/` avec manifeste et hashes.

## Travail/documentation de cette reprise

Quatre rapports ajoutés : `RELEASE_READINESS.md`, `DESIGN_AUDIT.md`, `CLOUDKIT_RELIABILITY_REPORT.md` et `MANUAL_DEVICE_VALIDATION.md`. Les premières sections de `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md` et `VALIDATION.md` reflètent les runs finaux du 10/12; les anciens statuts `Running Background` sont historiques et supersédés par le run Mac à 22:59. `CODEBASE_MAP.md` a été régénérée après les ajouts racine. Les rapports sont référencés au groupe racine Xcode, sans phase Sources/Resources; `HANDOFF.md` reste volontairement non référencé.

Le kit App Store liste désormais un texte brouillon 3.4 (18), et `Preview.html` affiche les captures courantes par liens de la galerie Visual Renaissance. Les pages support/privacy ont toujours des champs éditeur/date/contact à compléter. Le propriétaire doit revoir la copie et les compositions avant toute soumission.

## Skills et sous-agents réellement utilisés

Skills consultés/appliqués : `aevora-codebase-map`, `aevora-architecture`, `aevora-design`, `aevora-continuity`, `aevora-quality`, `aevora-release`, `aevora-web-design`, `swift-concurrency-pro`, `swiftui-accessibility-auditor`, `swift-testing-pro`, `swiftui-patterns`, `frontend-testing-debugging`, `playwright`. Aucun skill installé.

- `architect_review` : garde de changement de compte Shared Focus corrigée pour ne pas devenir opt-out.
- `cloudkit_review` : retry automatique borné/persistant; aucune recette iCloud réelle.
- `design_product_review` : Tasks recommandé en file légère; inspecteur Focus Mac jugé dense sans blocage de la capture.
- `qa_release_review` : premiers défauts d’assets/capture repérés; ces dimensions et compositions ont été recalculées.
- `final_qa_review` : a repéré dimensions réelles et ancien recouvrement History, puis relu indépendamment kit et rapports; les 9 compositions/hash/dimensions concordent. A confirmé le besoin de superséder l’ancien blocage dans `VALIDATION.md`; ce correctif documentaire est intégré ici.
- Aucun agent marketing distinct disponible; revue éditoriale propriétaire requise.

## Prochaine action exacte

Après la connexion manuelle de l’iPhone au compte test partagé, refaire la sonde `accountStatus` en lecture seule sur Mac et iPhone. Si les deux répondent `available`, poursuivre sur la paire autorisée avec une première synchronisation Development de données synthétiques, puis le conflit 60/38 et l’offline/reprise décrits dans [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md). Consigner les valeurs et reçus dans `VALIDATION.md`. En parallèle restent les gestes Mac manuels (inspecteur, redimensionnement, clavier), VoiceOver/Dynamic Type physique et haptique. Ne pas toucher à CloudKit Production ni publier le site.

## Passation précédente — Product Reinvention, 10 décembre 2026 (supersédée)

### État

Focus, History, Weekly Review et Tasks ont reçu l’évolution locale décrite dans [VISUAL_RENAISSANCE.md](VISUAL_RENAISSANCE.md). CloudSync garde `retryAfter` entre recréations et associe le baseline d’archive au propriétaire courant. L’inventaire compte **97 captures authentiques** : huit captures iPad de suivi (Light/Dark, quatre vues) et quatre captures annuelles AX5 (annuel + légende, iPhone + iPad), sans écrasement des originaux. Quatre dérivés Web, neuf compositions App Store (dont les trois Mac historiques) et trois exports Press restent indexés.

Build Xcode Mac `buildForTesting` réussi après les corrections principales; six tests ciblés **6/6**; capture iPad Follow-up **1/1** et test History AX5 **1/1 sur chacun des simulateurs iPhone 18 Pro et iPad Air 13-inch (M4)**. Le test AX5 et son adaptateur de mise en page couvrent la grille de trimestres et la légende; sur iPhone, Q4 est sous la barre flottante au premier écran et se rejoint par défilement. `./scripts/validate.sh quick` a réussi `diff-check`, `static-integrity` et SwiftPM **168/168 en 21 suites** avant le dernier ajustement History; le test UI actuel a recompilé et exercé cette vue sur les deux simulateurs. Le site local a été observé à 1280 × 720, 320 × 900 et 768 × 1024; le serveur a été arrêté.

Le test d’interaction Mac 918 × 766 pt échoue avant assertions avec l’app en `Running Background`; le clic Start n’est donc pas validé. La capture actuelle est uniquement une capture XCTest iPad simulée. Pas de transaction réelle CloudKit/APNs, appareil physique, VoiceOver réelle ou profilage exploitable. Détails : `VALIDATION.md`, `VISUAL_RENAISSANCE.md` et `Delivery/Visual Renaissance/ASSET_INVENTORY.md`.

### Prochaine action exacte

Prochaine action exacte : sur un runner Xcode Mac isolé qui peut activer l’app, rejouer `testMacFocusStartRemainsClickableAt918x766WithInspector()` puis examiner le premier rang Tasks. Si le runner échoue encore avant assertions, conserver ce blocage et ne revendiquer ni clic Start ni capture runtime Mac. L’annuel et la légende AX5 sont capturés sur iPhone/iPad; restent les états annuels History vide/sélection si requis et la navigation quarter par quarter sur appareil. La revue responsive locale du site est faite. Garder les recettes CloudKit/APNs à deux appareils ouvertes jusqu’à disponibilité d’un compte et d’un appareil de test dédié. Aucun commit, push, tag, upload, publication, versionnement ou CloudKit Production; ne pas installer sur l’iPhone personnel sans autorisation explicite.

## Continuity Engine — 8 décembre 2026

Lots Continuity Engine implémentés et poussés sur `codex/aevora-quality-continuity`. Ils réutilisent l’archive CloudKit en mémoire après vérification des métadonnées, respectent les fenêtres serveur `retryAfter`, clôturent les leases Shared Focus expirés avec un nouveau fence, traitent les invalidations reçues pendant une réservation et compactent le JSON de l’asset CloudKit. L’encodeur compact garde les mêmes clés/valeurs Codable; les exports utilisateur restent indentés et le plafond de 20 Mo est inchangé.

Validation : suites ciblées CloudSync/Shared Focus **37/37** (Shared Focus **20/20**), puis après compactage `WorkspaceMigrationTests` + `CloudSyncServiceTests` **25/25**, suite `AevoraTests` **284/284 en 32 suites** et build iOS générique non signé réussi. Benchmark SwiftPM Debug synthétique : à 50k, 18 444 935 → 13 843 600 octets; à 100k, 36 884 935 → 27 683 600 octets, toujours au-dessus du plafond; encodage médian avec validation 334,08 → 315,29 ms. RSS maximal de l’invocation SwiftPM complète 541 523 968 octets (~516 MiB), runner et fixtures inclus. Trace Time Profiler 16,217 s à un échantillon, aucun hotspot déduit. Pas de mesures énergie/réseau/allocations isolées ni validation CloudKit réelle. CKSyncEngine différé faute de migration autorisée pour l’archive monolithique. Voir `VALIDATION.md`, `CURRENT_STATE.md` et `TRANSFORMATION_PROGRESS.md`.

Prochaine action exacte : reprendre le Time Profiler sur une cible persistante assez longtemps pour obtenir plusieurs échantillons, puis isoler allocations/RSS et mesurer énergie. La recette CloudKit/APNs à deux appareils reste suspendue jusqu’à ce qu’un appareil de test et un compte partagé soient disponibles. Ne pas installer sur l’iPhone personnel sans autorisation explicite; ne pas déployer CloudKit Production, versionner, distribuer ou lancer une release.

## Consolidation qualité — 8 décembre 2026

Branche `codex/aevora-quality-continuity`; commits poussés à `origin` : `7ec72800a6a041182aeb6b1e46c71b098c994c8c` (snapshot/fencing), `5b17a01` (polling adaptatif/confidentialité Calendrier) et `2196c59` (documentation, aide du script). README, statut Swift, changelog 3.3/3.4 et portée réelle de `--with-xcode-tests` sont alignés. Les deux suppressions préexistantes `.agents/skills/` restent hors staging.

État : snapshots corrompus/futurs conservés et exportables; réservation Shared Focus v2 avec lease/fencing; polling 2/15/60 s avec backoff/jitter et `retryAfter`; notes Calendrier sous réglage distinct (migration d’un opt-in historique, défaut privé pour installation neuve, sans réécriture rétroactive). Fichiers du lot : `Aevora/Features/Focus/TimerSessionModel.swift`, `Aevora/Features/Settings/BackupScreen.swift`, `Aevora/Features/Settings/SettingsScreen.swift`, `Aevora/Features/Settings/OnboardingGuideView.swift`, `Aevora/ContentView.swift`, services Calendar/Shared Focus, catalogues, tests ciblés et docs listés dans `git status`.

Validation : `TimerSessionTests` **24/24**, `SharedFocusControllerTests` **13/13**, `CalendarResilienceTests` **13/13**, suite macOS complète **276/276 en 32 suites**, build générique iOS non signé **BUILD SUCCEEDED**, trois catalogues compilés, `sh -n`/`--help` du script réussis et `git diff --check` propre. Benchmark Release synthétique ponctuel : 50k agrégats 332,09 ms, CSV 321,41 ms, archive 18,44 Mo; aucun profilage RAM/énergie/UI ni coût réseau. Aucun CloudKit/EventKit réel.

Prochaine action exacte : demander au propriétaire un appareil de test dédié (ou son autorisation explicite pour installer un build Development sur l’iPhone appairé) et un compte CloudKit de test partagé; puis exécuter ICLOUD-032-05 avec deux produits signés Development, abandon/reprise/réponse retardée/conflit et vérifier que la fusion CloudSync ne perd ni ne duplique de changements. Voir la section 08/12 dans `VALIDATION.md` pour l’inventaire. Revue visuelle Mac/iOS, EventKit partagé et localisation par locuteurs natifs restent ouverts. Aucun tag, bump, Xcode Cloud, CloudKit Production ou distribution.

## Refonte web Aevora 3.4 — 7 décembre 2026

Fichiers modifiés : `website/index.html`, `website/assets/site.css`, `website/assets/site.js`, `website/support.html`, `website/privacy.html`, `README.md`, `VALIDATION.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`. Le site reprend les révélations au scroll, navigation vitrée et scène sticky de la référence Droppy, avec contenu et captures Aevora; `prefers-reduced-motion` est respecté.

Vérifications source : JavaScript valide; 64 liens/références sans cible manquante; 3 SVG valides; CSS équilibré; `git diff --check` propre. Le navigateur a refusé le protocole `file:`; le rendu post-refonte reste à vérifier visuellement. Aucun déploiement site effectué.

Commit site `011b416` poussé sur le dépôt app `origin/main`; les mêmes sources ont été poussées sur `MrFlappy0/aevora-site:main` au commit `d6f398ca36fa093866188652ac4b36993ee5f6b5` (parent `160062c`). Le `CNAME` et les assets existants ont été conservés. Le tag `3.4` pointe toujours sur le release commit `f88d38e`. Ce push synchronise les sources GitHub, sans confirmer le déploiement ni la purge de cache du site public. Les deux suppressions préexistantes `.agents/skills/*/SKILL.md` sont restées hors commit. Prochaine action : revue visuelle responsive dans un aperçu navigateur autorisé.

## Jalon Aevora 3.4 (18) — 7 décembre 2026

Configuration Xcode 3.4 (18) dans les huit configurations. README/roadmap, matrice VALIDATION, état et progression actualisés. SwiftPM **161/161 (21 suites)**; Xcode Debug/Release Mac+iOS générique **4/4 builds réussis sans signature**; `AevoraTests` macOS **268/268 (32 suites)**; 5 catalogues `.xcstrings` compilés; site **61 références locales/fragments, 3 SVG** valides; `git diff --check` propre.

Limites : runner `AevoraUITests` tué avant connexion; CoreSimulatorService indisponible et aucun test iOS/simulateur ou appareil exécuté. Aucune revue visuelle post-diff ni recette CloudKit/EventKit réelle. Tentatives Xcode sandboxées bloquées par le macro Preview; builds réussis hors sandbox sans modifier le macro. Détails : `VALIDATION.md`; journaux sous `/private/tmp/aevora-3.4-validation/`.

Commit release local : `f88d38e` (`chore(release): finalize Aevora 3.4 (18)`). Tag annoté local `3.4` pointe sur ce commit; tag `3.3` reste inchangé. Le push `git push origin main --tags` a échoué avec `Could not resolve host: github.com`; il reste à relancer dans un réseau disponible avec cette commande exacte. Aucun push n’a réussi. Aucun Xcode Cloud, CloudKit Production, archive, TestFlight ou App Store.

## Revue de la capture macOS — 7 décembre 2026

Changements : carte/heure/spinner Continuity retirés; synchronisation ordinaire silencieuse, erreur bloquante ou conflit seulement. Focus utilise maintenant l’inspecteur macOS natif pour Préparation, contexte et notes éditables; surfaces système et cadran affinés. Canevas natif harmonisé pour Tasks, History et Settings.

Vérifications : Debug macOS + iOS générique réussis sans signature; SwiftPM **161/161 (21 suites)**; `git diff --check` propre. Les premiers builds sandboxés ont été bloqués sur `sandbox-exec` pendant les macros Preview, puis les relances hors sandbox ont réussi. Pas de rendu app, test UI ni recette iCloud matérielle après modifications; CoreSimulator indisponible.

Prochaine action exacte : ouvrir la build Mac et vérifier Focus/inspecteur, Tasks, History et Settings aux tailles de fenêtre usuelles et avec Dynamic Type; vérifier ensuite iPhone/iPad et les recettes iCloud réelles. En attente de validation visuelle propriétaire; aucun bump, tag, Xcode Cloud, CloudKit Production ou push `main`.

# Handoff — 7 décembre 2026

## Revalidation après retouches — 22:20 Paris

Build Mac Debug et iOS générique réussis hors sandbox (`CODE_SIGNING_ALLOWED=NO`); `AevoraTests` complet Mac **268/268, 32 suites** et sélection ciblée **20/20, 3 suites**. Le lancement groupé avec `AevoraUITests` a passé ces 20 tests modèle, puis le runner UI a été tué avant connexion; aucun test UI n’est validé. Build Mac sandboxé échoué sur le macro Preview `PreviewsMacros.Common`/réponse mal formée de `swift-plugin-server`. Cinq `.xcstrings` compilés. Site : JS valide, 52 références locales/ancres correctes, 3 SVG valides; diff global propre. CoreSimulatorService/CoreDevice indisponibles, donc aucun test iPhone/simulateur lancé.

Prochaine action exacte : inspecter les écrans et la Live Activity sur appareils Mac/iPhone/iPad avec Dynamic Type standard et accessibilité; une fois les services appareil disponibles, lancer les vérifications UI iPhone ciblées. Compléter les recettes iCloud/EventKit réelles dans `VALIDATION.md`. Aucun Xcode Cloud, tag, bump, push applicatif, déploiement CloudKit Production ou distribution lancé.

## Suite visuelle après retouches — 7 décembre 2026

`SharedFocusViews.swift` compacte le statut en attente et masque Réessayer tant qu’une commande attend son acquittement. `HistoryScreen.swift` harmonise la hauteur/surface des graphiques mobile et Mac. Build Debug macOS réussi hors sandbox; `git diff --check` propre. Prochaine action exacte : inspecter les écrans Focus/Historique et la Live Activity sur iPhone, iPad et Mac à Dynamic Type standard et accessibilité; le service simulateur est indisponible dans cet environnement.

## Prochaine action — revue visuelle sur appareils, 7 décembre 2026

Builds génériques Debug/Release macOS+iOS **4/4 réussis** hors sandbox, DerivedData neuf; Xcode `AevoraTests` Mac **268/268, 32 suites**, rendu `MacProductionRenderingTests` **3/3** après correction contrastée Réglages; `git diff --check` propre. La cause apparente du Preview est le refus sandboxé de `swift-plugin-server`; build hors sandbox réussi sans modifier ce macro. Prochaine action exacte : vérifier visuellement Focus, Settings, Tasks, widgets/Live Activity sur appareils iPhone/iPad/Mac à Dynamic Type minimum/défaut/accessibilité, puis exécuter les recettes réelles iCloud/EventKit. CoreSimulatorService est indisponible ici. Aucun push main, bump, tag, Xcode Cloud ou déploiement CloudKit Production.

## Historique — reprise requise avant build, 7 décembre 2026

Un diff visible est ajouté dans `Aevora/Features/Focus/FocusScreen.swift` : réserve d’état iCloud au-dessus du cadran iPad/Mac. `git diff --check` passe ; le build scheme échoue encore dans le macro Preview Widgets (`PreviewsMacros.Common`), donc ne pas annoncer le diff compilable. Prochaine action exacte : relancer un build Mac/iOS dans Xcode ou réparer/contourner le plugin Preview, puis contrôler le rendu Focus Mac/iPad à Dynamic Type normal et accessibilité ; exécuter ensuite la recette iCloud à deux appareils Production décrite dans `VALIDATION.md`. 31 tests CloudKit simulés passent, mais n’établissent pas l’iCloud réel. Aucun push app, tag, déploiement CloudKit Production ou Xcode Cloud lancé.

## Préflight build/iCloud — 7 décembre 2026

Checkout vérifié : `main` et `origin/main` à `384e2f8`; branche locale `codex/aevora-3.2` aussi à `384e2f8`, tandis que `origin/codex/aevora-3.2` reste à `9cfe1bc`. Tag `3.3`; projet configuré **3.3 (17)**. Builds Debug/Release Mac et iOS générique réussis sans signature avant le diff Focus. Suites CloudSyncService, SharedFocusController et SharedFocusProtocol : **31 tests Swift Testing/3 suites réussis** via transports simulés.

Les deux builds ont d’abord échoué sous sandbox ; les résultats verts viennent d’exécutions hors sandbox avec `CODE_SIGNING_ALLOWED=NO`. Pas d’archive signée, de lancement Xcode Cloud ni d’écriture CloudKit réelle. Les droits Debug utilisent le conteneur attendu en Development ; l’export TestFlight sélectionne Production. La confirmation antérieure du propriétaire des recettes visuelles/design et appareils est dans `VALIDATION.md`, mais aucune recette app ou transport réel n’a été rejouée dans ce préflight. La validation ciblée n’est pas une preuve de convergence Production.

Site : `MrFlappy0/aevora-site:main` au commit `160062c`; le chemin versionné s’affiche, mais le cache de l’URL canonique reste ancien. Dépôt app inchangé.

Prochaine action exacte : tu peux lancer ton build local ou Xcode Cloud. Après un build signé, vérifier les droits effectifs CloudKit/Push ; pour confirmer l’iCloud réel, exécuter la recette deux appareils Production dans `VALIDATION.md`. Aucun déploiement CloudKit Production, tag ou push app n’est autorisé par cette passe.


## Historique de la passe précédente — état de reprise

Skills `aevora-apple-design` et `aevora-app-showcase-web` enrichis depuis les quatre kits présents dans `/tmp/aevora-skills`.

Site : aperçu statistique interactif, accès à la FAQ et trois SVG sur mesure. Vérifications statiques : JS valide, SVG 3/3, références locales 29/29, `git diff --check` propre. Aucun rendu navigateur obtenu. Audit app : pas d’alerte iCloud/confirmation d’état ; notes Mac inline. Zone mobile compact/paysage réservée en hauteur fixe ; le contenu long défile dans cette zone. Vérification visuelle et Dynamic Type restent à faire. Aucune modification Swift ni suite Swift relancée pendant cette passe.

Compteurs précédents conservés : suite Mac complète rapportée 273/273 ; build iOS générique réussi. iPad, Dynamic Type min/défaut/max, rendu visuel, langues machine et recettes réelles CloudKit/EventKit restent à vérifier. Version **3.2 (16)** ; aucun bump, tag, commit, push, CloudKit Production ou Xcode Cloud.

Prochaine action exacte : vérifier le rendu app/site sur Mac, iPhone et iPad ; mesurer les transitions du statut Focus et corriger le layout mobile seulement avec validation visuelle ; poursuivre les recettes matérielles décrites dans `VALIDATION.md`.
## Migration Swift 6 et QA — 9 décembre 2026

Xcode 27.2 / Swift 6.4.2; toutes les quatre cibles sont en Swift 6 (`SWIFT_VERSION=6.0`) et concurrence stricte complète en Debug/Release. Builds Debug My Mac+iOS générique et Release macOS+iOS générique réussis. Corrections dans `AppSceneCoordinator` (pas de transfert de ModelContext vivant) et `MiniWindowAttachment` (`isolated deinit`); formateur de statut rendu nonisolé. Les détails, mesures et inventaire sont consignés dans `VALIDATION.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md` et `LOCAL_DEVELOPMENT.md`.

Limites : Xcode 411/417 réussis, trois tests UI échouent avant le démarrage (`Démarrer` activé mais non hittable, 918×766 pt; mêmes échecs avant migration), trois tests de rendu iPhone/iPad sans résultat sur My Mac. SwiftPM 162/162. CloudKit/EventKit réel, revue visuelle appareil, Xcode Cloud courant et profilage restent à faire. Inventaire en lecture seule : aucun fichier poubelle ou doublon supprimable n’est démontré; `scratch`, `Delivery`, `Archives` et les suppressions locales `.agents/skills` sont préservés.

**Prochaine action exacte :** isoler la hittability du bouton dans le parcours UI macOS à fenêtre 918×766, puis revalider ces trois tests; ensuite contrôler visuellement le workflow Xcode Cloud Default et reprendre les recettes CloudKit/EventKit sur des appareils/comptes de test. Ne pas installer sur l’iPhone personnel ni déclencher CloudKit Production, Cloud, tag, TestFlight ou release.

Commits poussés sur `codex/aevora-quality-continuity` : `3179f3b` Swift 6, `5a913c0` confinement acteur de `ModelContext`, `26c8013` diagnostics UI, `53eae1d` documentation/pipeline, `e9a3d88`, `8ca6788`, `6dd952b` état courant et `89cca46` inventaire initial. HEAD distant vérifié : `89cca46242119f2671be24374eee168452a7ef41`. Les modifications `ContentView.swift`, `CloudSyncService.swift`, tests Cloud/Shared Focus, ainsi que les deux suppressions `.agents/skills/`, étaient préexistantes et restent hors staging; HANDOFF demeure local selon la règle du dépôt.

## Passation — Autonomous QA & Deep Clean, 9 décembre 2026

Fichiers de ce lot: `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Localizable.xcstrings`, `scripts/validate.sh`, `scripts/validate-static.py`, `scripts/release-testflight.sh`, `VALIDATION.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `LOCAL_DEVELOPMENT.md` et cette entrée HANDOFF. Les deux suppressions `.agents/skills/...` et les modifications locales antérieures `ContentView.swift`, `CloudSyncService.swift`, tests Cloud/Shared Focus et HANDOFF préexistant sont conservés sans staging. `.build` et `build/XCBuildData` régénérables supprimés; `scratch`, Delivery, Archives, données utilisateur préservés.

État: défaut Start macOS isolé/corrigé; trois tests UI anciens passent via MCP Xcode; tests/builds Quick/Standard/Full passent (voir VALIDATION.md); Continuity revu indépendamment; profil XCTest Release sous `/private/tmp/aevora-validation/history-xctest-profile.trace`. Archive compacte synthétique 100k reste à 27,68 Mo, au-dessus du seuil 20 Mo. CloudKit/EventKit réel, énergie, appareil physique, Xcode Cloud et Release Preflight complet restent non exécutés.

Prochaine action exacte: traiter séparément la limite d’archive compacte 100k avant d’annoncer cette capacité; planifier les recettes CloudKit/APNs/EventKit/énergie lorsqu’un compte et des appareils de test autorisés seront disponibles. Aucun changement de version/tag/release, main, données personnelles ou CloudKit Production.

## Passation — Developer Intelligence & Design Toolchain, 9 décembre 2026

Fichiers du lot : 21 skills tiers audités, dix skills Aevora, `DEVELOPER_TOOLCHAIN.md`, `CODEBASE_MAP.md`, générateur/validateurs, références de licences, documentation d’état/validation et références racine Xcode. Les modifications préexistantes, suppressions locales `.agents/skills`, et le reste de `HANDOFF.md` restent préservés.

État : 31 skills structurellement valides; les outils Apple Xcode, GitHub, Browser et Computer Use restent configurés; aucun réglage utilisateur, source Swift ou site modifié. Commit/push de développement prévu sur `codex/aevora-quality-continuity`, seulement pour le lot ci-dessus. L’essai éphémère de découverte active Codex n’a pas démarré car la base d’état dans `~/.codex` est en lecture seule.

Prochaine action exacte : vérifier au prochain tour que Codex charge `aevora-continuity`, puis actualiser la carte avec `python3 scripts/generate-codebase-map.py` après tout déplacement structurel.

## Passation — Developer Intelligence, 9 décembre 2026

Fichiers du lot à committer : `.agents/skills/aevora-codebase-map/SKILL.md`, `AGENTS.md`, `CODEBASE_MAP.md`, `CURRENT_STATE.md`, `DEVELOPER_TOOLCHAIN.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`, `scripts/generate-codebase-map.py` et `scripts/validate-static.py`. Cette entrée et le contenu préexistant de `HANDOFF.md` restent locaux. Les diffs préexistants `ContentView.swift`, `CloudSyncService.swift`, tests Cloud/Shared Focus et les deux suppressions `.agents/skills/` sont hors du lot.

État : génération de carte, validation des 31 skills, validation statique (1 107 clés, 137 liens, concurrence stricte des quatre cibles) et `git diff --check` réussis. Revue Xcode AX5 et site publié consignée dans `VALIDATION.md`; tests app non relancés. Le site à 320 px a des liens de navigation très petits. HEAD GitHub est toujours `0cd8ff8` avant ce lot.

Prochaine action exacte : dans une nouvelle session Codex, confirmer le rechargement du skill `aevora-codebase-map`; reprendre ensuite la validation des diffs préexistants listés ci-dessus selon leurs recettes, sans assimiler les contrôles d’outillage à des tests app.

## Passation — renaissance visuelle, 9 décembre 2026

### État de cette passe

Checkout `codex/aevora-quality-continuity`, HEAD `a986bec825cb2b1563fb2455188dcfc5abc79e1a`. Le build macOS et SwiftPM (**162/162**) ont passé en baseline avant modification. Xcode RenderPreview Focus a produit et permis d’examiner le Mac et l’iPhone. La direction native existante est déjà fondée sur DS-004; aucune source applicative ni logique de minuteur n’a été modifiée.

Dans `website/assets/site.css`, le header ≤520 px utilise deux rangées et des liens de 44 px minimum avec focus clavier; accueil et support référencent une version CSS actualisée. Mise à jour documentaire dans `DESIGN_SYSTEM.md`, `VALIDATION.md`, `CURRENT_STATE.md` et `TRANSFORMATION_PROGRESS.md`.

Validation de cette passe en attente après les dernières éditions documentaires : relancer `./scripts/validate.sh quick` et vérifier `git diff --check`. Le navigateur intégré a refusé le protocole `file:`; ne pas contourner en servant les mêmes fichiers sous `http://localhost`. Le site publié a été inspecté à 320/390 px : l’ancienne navigation s’y chevauche encore; la correction locale n’est pas publiée.

Les deux tests UI ciblés iPhone 18 Pro / iOS 27.2 ont réussi (**2/2**) en stockage isolé : cycle de session et récupération après erreur de sauvegarde. Le test ajouté `testCaptureVisualKitFocusStates()` passe **1/1** sur iPhone et écrit les captures originales prêtes, actives et suspendues dans `Delivery/Visual Renaissance/Original Captures/iPhone 18 Pro/iOS 27.2/en/`. Galerie, `assets.json` et inventaire sont générés par `scripts/generate-visual-assets.py`. L’essai sur My Mac a un résultat incohérent : journal détaillé d’échec d’initialisation UI, aucune capture Mac; ne pas le compter comme réussi. iPad, autres surfaces, compositions finales Website/App Store/Press et inspection visuelle du site local restent ouverts.

**Prochaine action exacte :** poursuivre les captures exécutées pour iPad et Mac (résoudre d’abord le démarrage du runner UI Mac), puis consulter les spécifications App Store Connect officielles avant de composer les séries par plateforme. Faire également examiner le site local dans une surface navigateur explicitement autorisée et valider sa navigation corrigée à 320/390/768/1280/1440 px et au clavier; ne pas déployer.

Résultats de clôture de la passe : `node --check website/assets/site.js` et `git diff --check` réussissent. `./scripts/validate.sh quick` échoue au contrôle statique sur `Aevora/Localizable.xcstrings` : clé du message de récupération sans traduction allemande. Le catalogue était absent du statut de reprise et n’a pas été modifié dans mon lot; garder son diff intact et en établir la provenance avant de compléter les traductions ou de relancer `quick`.

## Passation — renaissance visuelle, suite du 9 décembre 2026

Fichiers nouveaux/actualisés pour cette suite : test `AevoraUITests/AevoraUITests.swift` (chemin de capture dynamique selon le simulateur), `scripts/generate-visual-assets.py`, six PNG originaux sous `Delivery/Visual Renaissance/Original Captures/`, `assets.json`, `ASSET_INVENTORY.md`, galerie locale, notes App Store, Website/Press README et JPEG du hero sous `website/assets/`. `website/index.html` utilise ce JPEG. `VALIDATION.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `DESIGN_SYSTEM.md` et cette passation documentent le résultat. Le brief `VISUAL_RENAISSANCE.md` a été ajouté comme Markdown au groupe racine du navigateur Xcode; aucune target/phase de ressources n’est requise.

État : capture XCTest **1/1** validée séparément sur iPad Air 13-inch (M4) et iPhone 18 Pro, runtime 27.2; trois états par appareil. Dimensions iPad 2048 × 2732 et iPhone 1206 × 2622, acceptées par les spécifications Apple actuelles. SHA-256 et dimensions vérifiés pour les six captures et le JPEG dérivé. `git diff --check` et `node --check website/assets/site.js` passent. La capture Mac précédente n’a pas initialisé le runner UI. Une tentative de lecture `file:` du site local a été refusée; aucun serveur local n’a été lancé et aucune publication n’a eu lieu. Le contrôle `quick` reste bloqué par une traduction allemande manquante dans le diff préexistant `Aevora/Localizable.xcstrings`; ce fichier reste intact.

Prochaine action exacte : faire ouvrir le checkout local dans une surface navigateur explicitement autorisée puis vérifier 320/390/768/1280/1440 px, clavier et console; ensuite reprendre les captures Mac et enrichir les séries de surfaces avant les compositions Website/App Store/Press. Pas de release, upload ou déploiement.

Suite de couverture UI : `testCaptureVisualKitWorkspaceScreens()` ajouté et passé 1/1 sur iPhone 18 Pro et iPad Air 13-inch, en anglais et stockage isolé. Galerie : 12 originaux avec Focus + premières vues Tasks/History/Settings sur les deux appareils; les deux dernières vues sont vides et ne sont pas prêtes pour une narration promotionnelle. Lors d’un essai, la destination Xcode avait basculé sur `My Mac`; son runner a expiré avant test et capture, puis le passage explicite aux simulateurs a résolu le point. Actualiser le générateur et l’inventaire après toute autre nouvelle capture.

## Passation — renaissance visuelle, production App Store et Press & Launch — 9 décembre 2026

Fichiers ajoutés/produits : six JPEG App Store dans Delivery/Visual Renaissance/App Store Kit/Compositions/, manifeste et galerie compositions.json / Gallery/index.html; trois JPEG Press & Launch dans Press Kit/Exports/ et exports.json; sources éditables scripts/render-app-store.swift, scripts/render-press-kit.swift et scripts/generate-app-store-gallery.py. Les deux scripts Swift ont rendu leurs séries avec Swift 6.4.2; les compositions App Store ont été inspectées visuellement. Les 12 PNG originaux iPhone/iPad et le hero JPEG du site restent dans leurs dossiers documentés.

État : MacBook Pro/macOS 27.2.1 a lancé l’app depuis le build Xcode avec stockage SwiftData et defaults synthétiques isolés. L’écran s’est verrouillé avant capture; l’automatisation Screenshot exige un déverrouillage physique. Une demande à l’utilisateur est en attente. Aucun appel CUA supplémentaire tant que le Mac n’a pas été déverrouillé et que l’utilisateur n’a pas répondu « prêt ». Le schéma Xcode ne contient plus de variables/arguments temporaires (diff vide). Le navigateur intégré a refusé la navigation file: lors d’une tentative antérieure; ne pas lancer de serveur localhost pour contourner ce refus.

Les images App Store respectent les dimensions vérifiées 1206 × 2622 et 2048 × 2732, JPEG sans alpha; rien n’a été téléversé. Les assets Press & Launch sont des drafts de lancement issus du même état synthétique Focus-ready, sans variantes localisées, sources d’icône ni capture Mac. Le Website Kit se limite à un hero authentique intégré. Le kit visuel complet reste incomplet; aucune revue propriétaire des textes, revue responsive navigateur locale, comparatif avant/après, composition Mac ni validation finale n’est acquise.

Vérifications après production : manifeste App Store à 6 lignes avec empreintes SHA-256, manifeste Press à 3 lignes, syntaxe Python compilée, git diff --check et node --check website/assets/site.js réussis. Le contrôle historique ./scripts/validate.sh quick reste arrêté sur une traduction allemande manquante dans le diff préexistant Aevora/Localizable.xcstrings; ne pas modifier ce gros diff sans provenance. Les changements préexistants au début de la mission, les suppressions locales de deux skills et le changement massif de localisation ont été préservés.

**Prochaine action exacte :** dès que l’utilisateur confirme le déverrouillage physique par « prêt », reprendre CUA pour enregistrer et vérifier la fenêtre Mac déjà lancée, puis restaurer la destination Xcode à iPhone 18 Pro. Reprendre ensuite uniquement par une surface navigateur explicitement autorisée pour le checkout local; si file: reste refusé, documenter la limite et demander un chemin autorisé au lieu de créer un serveur. Finir les compositions multi-surfaces, les comparatifs, les checks responsive accessibles et la revue indépendante avant de réévaluer tout commit de développement. Pas de release, upload, déploiement ou CloudKit Production.

Complément Press & Launch après cette entrée : renderer Delivery/Visual Renaissance/scripts/render-press-kit.swift, manifeste/galerie régénérables par scripts/generate-press-gallery.py, HTML local Delivery/Visual Renaissance/Press Kit/Gallery/index.html. Les exports horizontale 2400 × 1350, carrée 1600 × 1600 et verticale 1080 × 1920 ont été rendus en JPEG RGB sans alpha, dimensions et SHA-256 contrôlés; deux formats ont été inspectés visuellement. Le répertoire est un draft de lancement, sans localisations ni distribution.

### Mise à jour de passation — site inspecté, Mac en attente — 9 décembre 2026

Le navigateur local est désormais vérifié après autorisation explicite de l’utilisateur : Playwright CLI sur serveur statique loopback en lecture seule. Aux largeurs 320/390/768/1280/1440 px, aucune barre de défilement horizontale; les liens nav mesurent 44 px de haut jusqu’à 768 px. Skip link clavier, chemin FAQ vers `support.html#faq`, aperçu web Focus et console (0 erreur / 0 avertissement) contrôlés. L’accueil a été inspecté visuellement à 320, 768 et 1440 px. Les captures QA sont temporaires sous `/private/tmp/`; le serveur doit être arrêté à la fin de la session.

Le Mac a été déverrouillé en cours d’attente selon l’utilisateur, mais aucune confirmation « prêt » n’a encore été reçue. **Prochaine action exacte :** attendre cette confirmation puis reprendre la capture CUA de l’app Mac déjà lancée en stockage synthétique isolé; ensuite rétablir Xcode sur iPhone 18 Pro, contrôler le dépôt et les validations ciblées, puis terminer les documents. Aucune refonte générale SwiftUI ni capture Mac n’est encore établie; les comparatifs avant/après, performance mesurée et autres surfaces de lancement restent à faire. Le contrôle `quick` a l’échec connu de traduction allemande dans le diff préexistant `Localizable.xcstrings`; préserver ce fichier. Aucun commit/push/tag/upload/déploiement ni installation sur iPhone personnel.

### Résultat capture Mac — 9 décembre 2026

L’utilisateur a confirmé « Prêt » et CUA a affiché la fenêtre Focus de l’app Aevora. L’écran présentait l’avertissement de changement de compte iCloud; aucun réglage ni compte n’a été touché. L’utilitaire macOS de capture a échoué avec `could not create image from display`; il n’y a pas de PNG Mac. Ne pas générer d’asset marketing Mac à partir de cette observation. Destination Xcode rétablie et confirmée sur iPhone 18 Pro / iOS 27.2. Prochaine action exacte : reprendre le lot restant (revue native ciblée/refonte justifiée, complétion des assets, rapport et contrôles) sans réclamer une nouvelle confirmation de déverrouillage; si une capture Mac reproductible est toujours requise, investiguer le mécanisme de capture en lecture d’écran sans changer les réglages iCloud ou les protections du Mac.

Contrôle final ajouté : `./scripts/validate.sh quick` passe `diff-check` puis échoue à `static-integrity` pour la traduction allemande manquante de la nouvelle phrase de récupération snapshot dans le diff préexistant `Aevora/Localizable.xcstrings`. Préserver le catalogue et attribuer son diff avant correction. `git diff --check` et `node --check website/assets/site.js` passent après les docs locales. Tests/baseline réussis antérieurement pendant cette passe : SwiftPM 162/162, build macOS et tests UI ciblés iPhone/iPad isolés. Aucun commit ni publication.

Suite QA : Playwright couvre désormais accueil + Support + Privacy à 320/390/768/1280/1440 px; aucun débordement, console propre et liens nav à 44 px jusqu’à 768 px hors marque. Parcours clavier skip-link et FAQ effectués. Skill swiftui-accessibility-auditor appliqué à FocusScreen/DurationDial; pas de défaut de code confirmé, mais VoiceOver, Switch/Voice Control et audit Inspector non exécutés. Serveur local arrêté, session navigateur et fichiers snapshots CLI supprimés. ./scripts/validate.sh quick garde son unique échec statique de traduction allemande dans le diff préexistant Localizable.xcstrings.

Mise à jour site : le hero a été recomposé avec les deux nouvelles captures Focus prêt iPad/iPhone optimisées en JPEG. Les manifestes/inventaire SHA, script et Website Kit README les tracent. Playwright : aperçu 320/768/1440 et mesure 320/390/768/1280/1440, aucun débordement; les images chargent, console sans erreurs/avertissements. Ancien montage Mac retiré du hero; une nouvelle capture Mac reste requise. Serveur/navigateur fermés, snapshots temporaires retirés; aucun déploiement.

Comparatifs avant/après Web enregistrés sous Delivery/Visual Renaissance/Comparisons/Website/ : 320 × 900 et 1440 × 900, avant depuis archive read-only du HEAD de départ et après depuis le checkout. Le README adjacent décrit les différences, la provenance et la limite QA (pas du marketing ni une capture appareil).

Capture Mac : une demande utilisateur est maintenant en attente pour accorder à Terminal l’accès Enregistrement de l’écran, nécessaire car CUA fournit l’image d’inspection mais la commande screencapture échoue (« could not create image from display »). Aucun réglage de confidentialité macOS n’a été changé. Si l’utilisateur refuse, conserver l’état : fenêtre inspectée, fichier PNG absent. S’il accepte, n’accorder que l’accès demandé pour cette capture, faire une capture ciblée de l’app sans altérer CloudKit, puis vérifier dimension, contenu et provenance.


### Clôture — 9 décembre 2026

Checkout `codex/aevora-quality-continuity`, HEAD `a986bec825cb2b1563fb2455188dcfc5abc79e1a` (inchangé). Le site local et kits Creative sont prêts dans les limites documentées; 12 captures XCTest isolées couvrent iPhone/iPad. La capture Mac n’a pas abouti; l’avertissement de changement de compte rend aussi le rendu Mac impropre au marketing. `./scripts/validate.sh quick` conserve l’échec statique dû à une traduction allemande manquante dans le diff préexistant `Aevora/Localizable.xcstrings`; `git diff --check` et `node --check website/assets/site.js` passent. Aucun commit/push/release/déploiement.

**Prochaine action exacte :** poursuivre la mission visuelle depuis le même checkout en choisissant un mécanisme de capture Mac compatible avec cet environnement sans élargir les permissions; ensuite, faire une revue native comparative et n’implémenter que des écarts SwiftUI prouvés par les rendus, enrichir les états synthétiques Tasks/History, relancer les validations ciblées et mettre à jour l’inventaire et les rapports. Ne pas traiter les 12 captures iPhone/iPad comme recette physique ni la mission comme une refonte native achevée.


### Passation actualisée — 9 décembre 2026

Checkout : `/Users/theo/Library/Mobile Documents/com~apple~CloudDocs/Aevora`, branche `codex/aevora-quality-continuity`, HEAD `a986bec825cb2b1563fb2455188dcfc5abc79e1a` (inchangé). Préserver toutes les modifications locales et suppressions préexistantes; aucun stage/commit/push n’a été fait.

Le générateur `scripts/generate-visual-assets.py` recense 14 captures authentiques. Les tests UI de capture sont passés 1/1 sur iPhone 18 Pro et iPad Air 13-inch (M4), avec données synthétiques. Le rendu iPad History Sessions a été inspecté après la correction de mise en page. `./scripts/validate.sh quick` passe (162 tests SwiftPM), le build Xcode macOS réussit, `git diff --check` et `node --check website/assets/site.js` passent.

La permission Enregistrement de l’écran de Terminal est vérifiée `off`; la commande de capture Mac a échoué, aucun PNG Mac n’existe. L’avertissement iCloud vu dans la fenêtre n’a pas été traité et aucun réglage de compte n’a été modifié.

**Prochaine action exacte :** poursuivre une revue visuelle comparative native des parcours iPhone/iPad/Mac et implémenter uniquement les écarts prouvés; puis compléter les captures Mac avec une méthode de capture autorisée qui fonctionne, les validations physiques/accessibilité/performance et les notes de clôture. Le site et les exports locaux ne sont pas déployés. Ne pas installer sur l’iPhone personnel, publier, uploader, changer CloudKit Production ou créer un tag.


## Mise à jour Visual Renaissance — captures Mac et kit App Store — 9 décembre 2026

- Une capture Mac native a été obtenue par `AevoraUITests.testCaptureVisualKitFocusStates()` puis extraite de la pièce jointe XCTest dans `Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/focus-ready.png`. Le PNG représente la seule fenêtre Aevora, en mode sombre, 1836 × 1532 px (918 × 766 pt à 2×). Il ne s’agit pas d’une capture du bureau. Les tests Mac ciblés de capture et d’action Start ont réussi séparément (1/1 chacun). L’accès Enregistrement de l’écran de Terminal est resté désactivé; aucun compte/réglage iCloud n’a été modifié.
- Les exports App Store iPhone/iPad ont été actualisés : Focus, Tasks avec trois tâches synthétiques, et History avec une session synthétique. Le renderer Swift a produit six JPEG puis la galerie/manifeste ont été régénérés; dimensions et chemins source sont consignés. Mac n’a pas de composition App Store, car la capture 1836 × 1532 n’est pas au ratio 16:10 listé par Apple (ex. 1280 × 800).
- `python3 scripts/generate-visual-assets.py` indexe 15 originaux; l’inventaire indique `Dark`, provenance `XCUIElement.screenshot(window)` et aucune correspondance App Store pour Mac. Le site et les kits restent locaux/non publiés.
- Restent ouverts : série de captures/compositions Mac aux dimensions App Store, complétion des visuels Website/Press et variantes localisées, comparaison/inspection native plus large, validation physique, VoiceOver réelle et profilage mesuré. Les captures iPhone/iPad sont simulées, et l’avertissement de changement de compte vu dans la session interactive Mac n’a pas été traité.


## Suite créative — Mac App Store et Press multi-appareil — 9 décembre 2026

Le générateur `render-mac-app-store.swift` produit une composition Mac 1280 × 800 px à partir du PNG réel de fenêtre XCTest (18×1532, 918×766 pt à 2×). La galerie App Store comporte maintenant 7 exports : trois iPhone, trois iPad et un Mac Focus. `render-press-kit.swift` compose le visuel horizontal 2400 × 1350 avec les captures authentiques Mac sombre, iPad et iPhone; les exports carré et vertical restent centrés sur iPhone. Les trois tailles presse sont conservées. Les rendus et galeries ont été régénérés, puis l’horizontal et le Mac App Store ont été inspectés visuellement.

La composition Mac d’App Store utilise la taille listée 1280 × 800, mais un seul état Mac Focus est actuellement disponible; la série Mac n’est pas encore narrative ou variée. Garder les copies en revue et aucune publication.

### Handoff actualisé — 9 décembre 2026, 21:08 UTC

Modifications de cette continuation : `scripts/generate-visual-assets.py`; `Delivery/Visual Renaissance/scripts/render-app-store.swift`; `Delivery/Visual Renaissance/scripts/render-mac-app-store.swift` (nouveau); `Delivery/Visual Renaissance/scripts/generate-app-store-gallery.py`; `Delivery/Visual Renaissance/scripts/render-press-kit.swift`; `Delivery/Visual Renaissance/scripts/generate-press-gallery.py`; exports/manifeste App Store et Press; README/SPECIFICATIONS des kits; `VISUAL_RENAISSANCE.md`; notes de suivi dans `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md` et `HANDOFF.md`. Le PNG Mac existait déjà depuis le test XCTest réussi.

État : 15 originaux inventoriés; métadonnées Mac corrigées (Dark, fenêtre XCTest, 1836 × 1532, hors taille App Store). 7 compositions App Store valides : 3 iPhone, 3 iPad, 1 Mac 1280 × 800. 3 exports Press : le horizontal 2400 × 1350 montre iPhone/iPad/Mac; carré et vertical montrent iPhone. Les SHA et chemins de tous les manifestes ont été contrôlés, aucune référence manquante ni empreinte divergente. Les scripts Swift App Store/Press ont été exécutés et les images Mac App Store et Press horizontale examinées visuellement. `./scripts/validate.sh quick` passe avec 162 tests SwiftPM / 21 suites; `git diff --check` et `node --check website/assets/site.js` passent. La destination Xcode reste iPhone 18 Pro selon la restauration de la passe précédente. Aucun commit/push/upload/déploiement.

**Prochaine action exacte :** reprendre une comparaison visuelle native ciblée sur iPhone/iPad/Mac à partir des 15 captures, puis compléter les captures Mac/website et les variations d’état/localisation qui peuvent être obtenues sans données personnelles; enfin exécuter les validations matérielles, accessibilité et performance accessibles, régénérer les manifestes et consigner les limites avant la livraison locale. Préserver les modifications préexistantes, ne pas toucher CloudKit Production ou l’iPhone personnel, et ne publier ni téléverser.


## Website Kit — captures authentiques intégrées au parcours — 9 décembre 2026

Les trois images de parcours auparavant visibles dans `website/index.html` ont été remplacées par les captures authentiques Focus Mac (fenêtre sombre), Tasks iPad (trois tâches synthétiques) et History iPad (une session synthétique). Le site utilise ainsi cinq exports JPEG liés au PNG source par `scripts/generate-website-assets.sh` et `scripts/generate-visual-assets.py`; l’inventaire contient leurs chemins et SHA-256. Les PNG originaux restent préservés. README Website Kit et textes alternatifs indiquent la plateforme et les données de démonstration. La section de parcours a été observée dans le navigateur local avec les slides Tasks et History visibles; les images se chargent. Le serveur loopback a été arrêté après l’inspection.

Le navigateur Playwright CLI n’est pas installé; l’inspection visuelle de cette passe a utilisé CUA sur le site statique local, autorisé auparavant par l’utilisateur. Les mesures détaillées multi-largeurs et tests clavier/console sont celles de la QA Playwright antérieure; le CSS n’a pas changé dans cette retouche.


## Captures Mac multi-surface — 9 décembre 2026

`testCaptureVisualKitWorkspaceScreens()` exécute maintenant également les flux macOS à partir du stockage synthétique isolé. Le premier essai Xcode échouait car le champ Task Title n’avait pas de libellé de champ sur macOS; le champ de la feuille y est sélectionné via `app.textFields.firstMatch`, et les entrées sont renaviguées par la sidebar. La seconde exécution MCP Xcode a réussi **1/1**. Le résultat `.xcresult` contient quatre pièces jointes dont les noms et dimensions sont validés, extraites par `extract-mac-ui-captures.py` vers les originaux Mac. La capture Settings de fenêtre dédiée fait 1640 × 1240 (820 × 620 pt); les autres font 1836 × 1532 (918 × 766 pt).

Le set Mac App Store contient désormais trois compositions Focus/Tasks/History en **1280 × 800**; la série complète App Store compte **9** exports. La galerie et son manifeste ont été reconstruits à partir des sources, et les compositions Tasks/History Mac ont été inspectées visuellement. La destination Xcode a été restaurée à iPhone 18 Pro / iOS 27.2.

### Handoff final — 9 décembre 2026, 21:43 UTC

**État du lot Visual Renaissance :** `Aevora/Features/Focus/TaskQueueScreen.swift` réduit les minimums de largeur des colonnes Tasks Mac et autorise le résumé sans estimation sur deux lignes. UI test `testCaptureVisualKitWorkspaceScreens()` passé 1/1 sur My Mac, iPhone 18 Pro et iPad Air 13-inch (M4); les trois essais exploratoires d’inset supérieur ont échoué à créer un screenshot et cet inset a été retiré. `./scripts/validate.sh quick` passé après le dernier changement (162 tests / 21 suites); `git diff --check` et `node --check website/assets/site.js` passés. La destination Xcode est iPhone 18 Pro.

**Assets :** manifestes vérifiés : 19 PNG originaux, 5 dérivés Website, 9 JPEG App Store, 3 exports Press; références et SHA-256 présents, dimensions JPEG conformes à leurs manifestes. Le site et les kits n’ont pas été publiés. Aucun commit/push.

**État de la preuve Mac Tasks :** l’extraction sandboxée a d’abord échoué (« permission … TestReport »); la relance avec permissions renforcées a exporté les pièces jointes. Le PNG original et la composition Mac App Store Tasks ont été renouvelés et inspectés; l’ancien original est conservé dans `Delivery/Visual Renaissance/Comparisons/Mac Tasks/before-responsive-table-fix.png`. Le résumé de progression est lisible; un léger rognage au bord supérieur du premier rang reste à revoir en interaction. Les captures iPad Focus portrait montrent aussi un grand vide supérieur. La galerie/manifeste App Store ont été reconstruits après le nouveau rendu; le statut de la composition est revenu à `review-ready` (sous revue de copie par le propriétaire).

**Prochaine action exacte :** revoir interactivement la première ligne Tasks dans la fenêtre Mac et le cadrage Focus iPad portrait/paysage; si une correction s’impose, actualiser la capture et le manifeste. Puis compléter les recettes matérielles, VoiceOver et Instruments seulement sur des surfaces autorisées. Préserver les diffs préexistants, ne pas installer sur l’iPhone personnel, ne pas changer CloudKit Production, ne pas committer/pousser/taguer/publier/déployer.
