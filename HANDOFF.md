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

## Passation — Autonomous QA & Deep Clean, 9 décembre 2026

Fichiers de ce lot: `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Localizable.xcstrings`, `scripts/validate.sh`, `scripts/validate-static.py`, `scripts/release-testflight.sh`, `VALIDATION.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `LOCAL_DEVELOPMENT.md` et cette entrée HANDOFF. Les deux suppressions `.agents/skills/...` et les modifications locales antérieures `ContentView.swift`, `CloudSyncService.swift`, tests Cloud/Shared Focus et HANDOFF préexistant sont conservés sans staging. `.build` et `build/XCBuildData` régénérables supprimés; `scratch`, Delivery, Archives, données utilisateur préservés.

État: défaut Start macOS isolé/corrigé; trois tests UI anciens passent via MCP Xcode; tests/builds Quick/Standard/Full passent (voir VALIDATION.md); Continuity revu indépendamment; profil XCTest Release sous `/private/tmp/aevora-validation/history-xctest-profile.trace`. Archive compacte synthétique 100k reste à 27,68 Mo, au-dessus du seuil 20 Mo. CloudKit/EventKit réel, énergie, appareil physique, Xcode Cloud et Release Preflight complet restent non exécutés.

Prochaine action exacte: traiter séparément la limite d’archive compacte 100k avant d’annoncer cette capacité; planifier les recettes CloudKit/APNs/EventKit/énergie lorsqu’un compte et des appareils de test autorisés seront disponibles. Aucun changement de version/tag/release, main, données personnelles ou CloudKit Production.
