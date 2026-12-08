# Développement local Aevora

Référence consolidée le 30/11/2026. Ouvrir **Aevora.xcodeproj**, scheme **Aevora**, destination explicite My Mac ou simulateur/appareil iOS. Cibles : app multiplateforme, AevoraWidgets, AevoraTests. Minimums déclarés 27.2 ; Xcode 27.2 dans les preuves historiques. Version courante : CURRENT_STATE ; ne pas recopier un numéro de build dans les procédures.

Les dix configurations Xcode déclarent `SWIFT_VERSION = 5.0`; le mode de langage Swift 6 n’est pas activé globalement. `SWIFT_APPROACHABLE_CONCURRENCY` et `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY` sont présents dans huit configurations, mais absents de deux configurations de tests. Continuer la migration par composants et traiter les diagnostics réels sans désactiver les vérifications de concurrence.

## Signature et capacités

| Ressource | Identité |
| --- | --- |
| Équipe | C5W2TS5D3V |
| App / extension | com.theonoel.Aevora / com.theonoel.Aevora.Widgets |
| App Group | group.com.theonoel.Aevora |
| CloudKit privé | iCloud.com.theonoel.Aevora |

Signature automatique, sans profil figé ni ad hoc produit. `Configuration/` contient les droits par plateforme : app CloudKit/App Group ; Mac sandbox, réseau client, Calendrier, fichiers choisis ; extension App Group (sandbox sur Mac), sans CloudKit ni moteur. Info.plist app : Live Activities et liens aevora:// / pomodoro://. Droits réellement disponibles à vérifier dans le produit signé, pas seulement les fichiers sources. Development local et Production distribuée sont distincts.

Le blocage historique de signature Mac est levé par les builds Apple Development et codesign strict du 29/11 ; ceci ne certifie pas la distribution Mac. L’accès au compte dans l’UI Xcode ne garantit pas celui du trousseau depuis le shell (`missing Xcode-Username`, `No Accounts`). Préférer Organizer pour diagnostiquer cet écart, jamais retirer les droits pour le contourner.

## Build et tests

- Utiliser **BuildProject(buildForTesting: true)** sur la destination affectée, puis **RunAllTests** ou suites ciblées. Toujours noter destination, date, nombre réellement exécuté et limites dans VALIDATION.
- SwiftPM, module de validation indépendant :

```sh
CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build
./ci_scripts/ci_post_clone.sh
```

Pour le benchmark seulement, préfixer swift test par `POMODORO_BENCHMARK=1` et filtrer HistoryPerformanceTests. Sans cette variable, succès du test ≠ mesure exécutée. Aucun CPU/mémoire/énergie déduit de ce benchmark.

Diagnostic shell possible : `xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' build`. Une dérogation de diagnostic `CODE_SIGNING_ALLOWED=NO` ne doit jamais être enregistrée dans le projet et ne prouve aucune capacité signée. Des échecs sandbox/macros Preview ont été contournés par BuildProject, pas par modification de signature.

App/widgets/tests sont des dossiers synchronisés Xcode. Aucun ajout de référence projet nécessaire pour une source dans ces dossiers. Le package compile une liste explicite : mettre à jour sources/exclusions seulement si une future tâche métier le nécessite ; ne pas le lier une seconde fois à l’app. Markdown et Package.swift ne sont pas des ressources de l’app. Pour les documents importants, ajouter si nécessaire leurs seules références au groupe racine de project.pbxproj, conformément à AGENTS ; archives dans le groupe dédié, sans appartenance aux targets ni aux ressources. Cette exception de référencement est explicitement autorisée par l’instruction complémentaire.

## Isolation et récupération

Hôte de tests isolé des données/services personnels. Données synthétiques seulement pour les recettes destructives. Ouverture SwiftData récupérable, aucune suppression sur erreur. Ne supprimer ni ancienne app ni données Mac/iPhone.

Sauvegardes historiques Mac : `/Users/theo/Library/Application Support/AevoraMigration/20261129-140933/`. Sources : `Rebuild-20261129` dans le même parent ; empreintes/archives dans VALIDATION. Existence actuelle non recontrôlée par la consolidation. Archives de diagnostic historiques : `/private/tmp/Aevora-iOS.xcarchive`, `/private/tmp/Aevora-macOS.xcarchive`, `/private/tmp/Aevora-Post-iOS.xcarchive` ; chemins temporaires, disponibilité non garantie.

Le candidat Development historique, ses dSYM et sa vérification sont documentés dans [Delivery/README.md](Delivery/README.md), avec la commande de récupération du ZIP depuis Git. Extraire hors iCloud Drive : FileProvider peut ajouter FinderInfo aux bundles et invalider codesign. Vérifier app et extension par `codesign --verify --deep --strict`, profils, droits et concordance des UUID dSYM ; ne pas resigner pour masquer une altération.

## Cloud et systèmes réels

Recettes et critères : VALIDATION et TEST-003/004/005 dans ROADMAP. Archive PomodoroArchive/record pomodoro.organization.v1 ; archive V2 et protocole Shared Focus distinct. Voir ACTIVE_SESSION_PROTOCOL et ICLOUD_PRODUCTION pour les frontières 3.0/3.1 et les recettes restantes.

## Git, versionnement et livraison

Procédure centralisée dans [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md) : Development/Milestone/Release, hook auto-push, Conventional Commits, branches, script existant, compteurs local/Cloud, contrôle manuel des triggers, TestFlight et récupération. Les commits/push ordinaires sont désormais autorisés après validation et contrôle des conséquences ; aucun tag/distribution implicite. Les anciennes interdictions de la consolidation sont historiques.

Historique intégral des anciennes procédures : [archive documentaire](Archives/CONSOLIDATION_2026-11-30.md). Candidat historique : [Delivery/README.md](Delivery/README.md). Signature et récupération locales restent décrites ci-dessus ; ICLOUD_PRODUCTION reste intact.
