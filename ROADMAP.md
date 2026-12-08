# Aevora — Master Roadmap

## Reprise après Aevora 3.4 — 8 décembre 2026

`CURRENT_STATE.md` et l’en-tête de `VALIDATION.md` décrivent le checkout courant **3.4 (18)**. Les snapshots invalides/futurs sont préservés et exportables; `TimerSessionTests` 24/24; l’app macOS passe maintenant **276/276 tests en 32 suites**. Une archive synthétique de 50k fait **18 444 935 octets**. La récupération Cloud Shared Focus a un bail versionné de 10 min et un fencing token; tests simulés 13/13. La recette Development multiappareil reste nécessaire, notamment pour la frontière entre mutation SwiftData locale et CloudKit.

Les sections et statuts de livraison ci-dessous conservent leur contexte historique (préparation 3.0/3.2 et jalons de novembre). Ils ne décrivent pas le jalon de release actuel. Les écarts qualité initiaux et le premier lot Continuity Engine sont consignés ci-dessous et dans `VALIDATION.md`; ils ne ferment pas les validations physiques.

## Continuity Engine — lot initial, 8 décembre 2026

- **Fait, tests simulés** : backoff `retryAfter` minimum monotone dans Shared Focus et CloudSync; drainage d’invalidation après réservation; bail local vérifié avant callback; renouvellement du même UUID avec fence neuf après expiration; tests de concurrence correspondants.
- **Fait, sans migration** : `CloudArchiveTransport` fait un fetch métadonnées et réutilise l’asset décodé si le change tag reste identique en mémoire. Aucun cache disque, nouveau champ CloudKit ou changement de format.
- **Mesuré synthétiquement** : benchmarks Debug SwiftPM à 0/1k/10k/50k/100k; l’archive 100k fait 36 884 935 octets et excède le plafond 20 Mo. Pas d’effacement ni d’augmentation du plafond.
- **Suite** : instrumenter requêtes/bytes et temps avec un transport Development, comparer Instruments/énergie sur appareil, mesurer chaque écran visible et la latence interappareils. Étudier une segmentation compatible pour la capacité archive et l’option `CKSyncEngine` historique; toute transition distante nécessite contrat de compatibilité avant déploiement. Aucun Production autorisé.
- **Ouvert** : recette deux appareils Development signés, APNs perdu/reconnecté, ancien propriétaire après expiration, conflits non destructifs SwiftData/CloudKit, tests UI et énergie. L’iPhone appairé demeure personnel; aucun produit n’y est installé.

## 3.2 — application et ergonomie

| Tâche | État logiciel / recette restante |
| --- | --- |
| Vérification iCloud | Suites de non-régression contrôlées ; APNs et convergence réseau matérielle restent ICLOUD-032-03. Pas de clôture globale ni activation par défaut. |
| Historique macOS | Gestes Swift Charts remplacés par sélection au clic ; mouvement/scroll ne sélectionnent plus. Test UI clic/survol passé localement ; après échec Cloud, recette renforcée pour révéler les points de clic dans le viewport avant interaction. Retest Cloud restant. |
| Alignement Settings | Ligne native identique aux autres routes, scène Settings et retour à la route précédente conservés. Tests géométrie/ouverture et masquage/restauration de sidebar exécutés et réussis localement. |
| Icônes | Famille SF Symbols contour, colonne native, symboles disponibles et tokens de contraste contrôlés ; revue clair/sombre et allemand étroit. Contrôle humain exhaustif restant. |
| Réglages | Sidebar 240–360 pt, titres multilignes, iCloud prioritaire parmi les intégrations ; état/date/action au premier plan. Rendus contrôlés inspectés. |
| Calendrier | Vérification automatique, états d’accès et actions explicites dans l’inspecteur ; ajout et mise à jour volontaire avec confirmation. Contrôle séparé des notes personnelles : nouvelles installations désactivées par défaut, choix historiques d’activation conservés, aucune réécriture rétroactive à la désactivation. Tests simulés ; TCC/EventKit matériel et inspection d’un calendrier partagé restant. |

## 3.2 — continuité iCloud pour tous les appareils compatibles

### ICLOUD-032-01 — Rejet d’archive

Correction logicielle testée : accepter les statuts Calendrier produits par le service, sans relâcher les validations de liens. Reproduction sur copie synthétique avant/après réussie. Archive réelle signalée par le propriétaire non inspectée : confirmer la reprise sur sa copie, y compris les références d’organisation reçues avant leurs définitions. Ne supprimer aucune donnée ni créer de doublon.

### ICLOUD-032-02 — Conflits compréhensibles

Implémenté et testé : libellé de durée au lieu de `focusMinutes`, valeurs locales/iCloud en minutes et contrôle des deux choix de résolution. Explication et choix global existants conservés. Recette visuelle sur appareils restante.

### ICLOUD-032-03 — Continuité unique et délais

Implémentation logicielle : retrait du client de projection V1, contrôleur Shared Focus canonique, souscriptions silencieuses CloudKit + réception APNs iOS/macOS et polling de secours désormais adaptatif (commande en attente 2 s, session active 15 s, repos 60 s; backoff borné/jitter en cas d’erreur et respect de `retryAfter`). Les notifications et la reprise au premier plan déclenchent une lecture immédiate. Tests de politique déterministes; cadence et coût réseau réels restent non mesurés. Mesurer séparément minuteur et historique sur matériel signé avant/après ; livraison APNs, offline, retour au premier plan et compte restent à valider. L’archive est appliquée au repos, pas pendant un intervalle. Aucune garantie de délai nul.

### ICLOUD-032-04 — Défauts des nouvelles installations

À faire après ICLOUD-032-01 réel et ICLOUD-032-03 mesuré. Respecter les désactivations enregistrées et les changements de compte ; une ancienne autorisation de lecture seule ne vaut pas autorisation de partage du titre/notes et de commandes. Un seul parcours pour les clients à jour. Pas de suppression des anciennes données ni de distribution implicite.

### ICLOUD-032-05 — Récupérer sûrement une réservation d’archive abandonnée

- Statut : **Implémenté — recette réelle multiappareil Development restante** (08/12/2026). Payload `ArchiveReservation` v2 dans le champ existant `payload`, lease 10 min à partir de l’horloge serveur et son incertitude, clôture UUID persistée au journal, change tag/`ifServerRecordUnchanged` à l’acquisition/récupération/libération. Payloads historiques récupérables selon leur `CKRecord.modificationDate`. 12 tests simulés couvrent propriétaire disparu, fence obsolète, récupérateurs concurrents et réponse perdue. La mutation locale SwiftData n’est pas transactionnelle avec CloudKit; pas de garantie multiappareil revendiquée avant recette de conflit/merge.
- Priorité : P0. Plateforme : toutes, CloudKit privé Development pour les recettes contrôlées.
- Objectif / contexte : Reprendre une réservation après crash/désinstallation sans qu’un ancien propriétaire puisse écrire après récupération.
- Dépendances : ICLOUD-032-03. Fichiers concernés : `SharedFocusController`, `SharedFocusCloudStore`, `BackupScreen`, tests de transport.
- Complexité : élevée. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : enveloppe versionnée; récupération CAS sur change tag; fence vérifié par la libération et change tag par chaque écriture; réponse ambiguë résolue avec la même identité; deux récupérateurs concurrents et ancien propriétaire retardé couverts; recette des conflits locaux/cloud; aucune écriture CloudKit Production.
- Validation : transport simulé pour disparition, reprise, perte de réponse et courses; démontrer que l’ancien propriétaire ne peut ni libérer ni publier après fencing; recette entre appareils sur zone de test Development signée, sans toucher aux données personnelles.
## Préparation 3.2

Les retours du 6 décembre et les critères de recette sont regroupés dans le [cahier des correctifs 3.2](AEVORA_3_2_FIXES.md). Les causes et solutions restent à vérifier sur la version concernée.

## Transformation 3.1 — Enhance V10

État au 5 décembre 2026. La matrice s’appuie sur les lots observés et les décisions conservées dans [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md). Les preuves exécutées sont dans [VALIDATION.md](VALIDATION.md).

| Exigences | Lot / état |
| --- | --- |
| ENH-001–004/018 | Session partagée, commandes, données portables et consentements raccordés. Compatibilité d’archive 3.0/3.1 et transport réel ouverts. |
| ENH-005/020 | Calendrier recommandé sur consentement, état durable et ajout rétroactif raccordés. EventKit physique ouvert. |
| ENH-006–011 | Réglages, durées rapides, −5 minutes et profils intégrés. Bouton de sidebar Mac vérifié en test UI. |
| ENH-012–017/019 | Bilan, objectifs, catégories, activités, accueil, guide, historique modifiable et notes intégrés. Recettes physiques et interactives ouvertes. |
| BUG-001/002 | Suivi de distribution et installation dans le workflow de release. |
| BUG-003/005–008 | Correctifs ciblés compacts, apparence, sidebar, préparation et calendrier annuel. Périmètres vérifiés dans VALIDATION. |
| BUG-004 | Non reproduit. Poursuivre sur description et étapes exploitables. |
| KEEP-001 | Architecture et présentation WidgetKit conservées, commandes obsolètes rejetées. |

La distribution interne reste conditionnée à la décision de compatibilité, aux vérifications Production en lecture seule et au préflight signé. Recettes R1–R7 ouvertes.

30 novembre 2026 · **Quiet Sophistication — Minimaliste en surface. Sophistiquée en profondeur.**

Source de vérité du futur. Présent : [CURRENT_STATE](CURRENT_STATE.md), règles : [AGENTS](AGENTS.md), architecture : [PROJECT_CONTEXT](PROJECT_CONTEXT.md), spécifications visuelles : [DESIGN_SYSTEM](DESIGN_SYSTEM.md), suivi : [TRANSFORMATION_PROGRESS](TRANSFORMATION_PROGRESS.md). Ancienne roadmap intégrale : [archive](Archives/CONSOLIDATION_2026-11-30.md). Aucun développement ni déploiement autorisé par la seule présence d’une tâche. Git/versionnement/CI : [RELEASE_WORKFLOW](RELEASE_WORKFLOW.md) ; les commits/push ordinaires validés sont autorisés, une distribution exige un jalon explicitement autorisé.

## Mode d’emploi et critères de sortie

Priorités : **P0** critique/sécurité/risque majeur de données démontré ; **P1** fondation ou défaut important ; **P2** amélioration substantielle ; **P3** facultatif/futur. Aucun P0 démontré actuellement ; requalifier si les reproductions découvrent un risque réel. Phase = regroupement, pas obligation d’attendre toutes les phases précédentes : les dépendances explicites gouvernent. Accessibilité/localisation et mesures s’appliquent à chaque lot, même si une phase finale consolide leur recette.

Statuts : **À étudier**, **À faire**, **Prêt à implémenter** (contexte et dépendances satisfaits), **En cours**, **Implémenté** (code présent), **Validé** (critères et preuves exécutées), **Bloqué** (condition externe identifiée), **Reporté**, **Abandonné** (raison conservée). Statuts actualisés Phase 01 (30/11/2026) : DOC-001, TEST-001 et GIT-001 validés sur leur périmètre ; TEST-002, PERF-001 et CI-001 en cours ; tâches ciblées prêtes ; le Future Backlog reste Reporté. Aucun développement de refonte n’est déclaré achevé. Les composants déjà implémentés restent identifiés dans CURRENT_STATE : les tâches les perfectionnent ou les valident.

Chemins abrégés : F/ = Aevora/Features/Focus/ ; H/ = Aevora/Features/History/ ; R/ = Aevora/Features/Settings/ ; S/ = Aevora/Services/ ; M/ = Aevora/Models/ ; W/ = AevoraWidgets/. Nom sans chemin : retrouver via l’index PROJECT_CONTEXT. Aucun dossier futur n’est présenté comme existant. Complexité/risque/impact/maintenance : faible, moyen, élevé ; estimations qualitatives à confirmer au cadrage, sans calendrier artificiel.

Chaque lot conserve les 25 invariants T ci-dessous, les suites existantes et sept langues. Sortie : BuildProject destinations touchées + tests métier pertinents + parcours réels concernés, diff relu et résultats dans VALIDATION. Une preuve historique ne valide pas une UI modifiée. Une optimisation doit comparer charge/matériel/build identiques ; aucun changement coûteux sans goulot mesuré. Maintenabilité : responsabilité et source d’état explicites, dépendances justifiées, aucune abstraction créée pour la seule longueur d’un fichier.

Gates produit : démarrer sans tâche ni permission en une action ; menu Mac capable d’une journée complète sans fenêtre ; densité Mac et iPad distincte de l’iPhone ; aucun état inaccessible au clavier/VoiceOver ; AX5 et contrastes mesurés ; budgets de lancement/fluidité/énergie fixés par TEST-002/PERF-001, puis absence de régression au-delà de la variabilité déclarée. Les services physiques ont une recette par environnement, pas un badge de succès global.

## Phase 00 — Préparation et consolidation documentaire

### DOC-001 — Consolider les sources de vérité

- Statut : Validé (documentation uniquement).
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : Checkpoints contradictoires et contexte répété : séparer règles, présent, futur et preuves.
- Dépendances : aucune. Fichiers concernés : Documentation racine (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Inventaire de tous les Markdown ; archives sans perte ; B/U/V/W/T traçables ; liens et changements préexistants contrôlés.
- Validation : Contrôle documentaire et empreintes ; aucun build/test applicatif.

## Phase 01 — Baseline et sécurisation

### TEST-001 — Établir la baseline reproductible

- Statut : **Historique validé; baseline 3.4 partielle** — au 08/12/2026, SwiftPM `161/161` et Xcode `AevoraTests` macOS `268/268` sont attestés, ainsi que builds Debug/Release macOS+iOS générique `4/4`; tests iOS/simulateur non exécutés (CoreSimulator indisponible). Les 145/145 de novembre ne couvrent pas ce checkout.
- Priorité : P1. Plateforme : Mac/iOS/iPadOS.
- Objectif / contexte : Les 145/145/97 sont historiques : produire une référence du checkout réellement utilisé avant développement.
- Dépendances : DOC-001. Fichiers concernés : AevoraTests ; Package.swift ; VALIDATION.md (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : faible.
- Critères d’acceptation : BuildProject Mac et simulateur, suites Xcode et SwiftPM exécutées ; parité ; version/OS/destination/commit et état Git consignés ; aucune donnée personnelle touchée.
- Validation : RunAllTests deux destinations, swift test, ci_post_clone ; distinguer benchmark gardé et exécuté.

### CORE-004 — Exposer l’export des snapshots en quarantaine

- Statut : **Implémenté le 08/12/2026** — Sauvegarde liste les bytes quarantainés et les exporte en JSON brut; 10 langues; `TimerSessionTests` 24/24; build Debug macOS réussi. Les fichiers ne sont ni importés ni supprimés.
- Priorité : P1. Plateforme : Mac/iOS/iPadOS.
- Objectif / contexte : préserver explicitement un snapshot corrompu ou d’un format plus récent et permettre à l’utilisateur de garder ses bytes sans prétendre pouvoir les restaurer.
- Dépendances : TEST-001. Fichiers concernés : `TimerSessionModel`, `BackupScreen`, `Localizable.xcstrings`.
- Critères d’acceptation : énumération stable des clés de récupération; export fidèle; aucune écriture/suppression du snapshot à l’ouverture ou à l’export; état vide sans UI supplémentaire.
- Validation : bytes identiques testés, format futur/corrompu; builds Debug non signés Mac/iOS réussis; tests iOS/simulateur et contrôle visuel sur appareils restant à faire.

### TEST-002 — Capturer les parcours et fixer les budgets

- Statut : En cours - parcours iPhone 18 Pro interactif exécuté (prêt/1-action/actif/suspendu/Terminer-Abandonner/Tâches/Historique/Réglages/mode sombre) + previews iPhone/iPad ; timeout `RenderPreview` Mac (>5 s), échec preview History (B14), Mac live et matériel restants.
- Priorité : P1. Plateforme : Mac/iOS/iPadOS.
- Objectif / contexte : L’audit ne fournit pas une matrice visuelle complète ni des budgets de fluidité : établir avant/après comparables.
- Dépendances : TEST-001. Fichiers concernés : ContentView ; FocusScreen ; MenuTimerView ; HistoryScreen (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Captures prêt/actif/suspendu/pause/fin/erreur/distante, petit/grand, clair/sombre, AX5, allemand/chinois ; démarrage sans tâche en une action ; budgets mesurés par matériel.
- Validation : Recette manuelle synthétique ; première trace UI et lancement/repos/actif ; échecs d’outils explicités.

### TEST-003 — Valider les capacités signées et l’archive CloudKit

- Statut : À faire.
- Priorité : P1. Plateforme : Mac + iPhone.
- Objectif / contexte : B04 et ancien E-04 : preuve de compte Development et témoignage Production ne prouvent pas la convergence complète.
- Dépendances : TEST-001. Fichiers concernés : CloudSyncService ; CloudMerge ; Configuration en lecture ; ICLOUD_PRODUCTION.md (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Deux produits signés même environnement ; modification indépendante, conflit, corbeille, hors ligne, quota, compte, édition pendant upload ; aucune fusion pendant intervalle ; aucun reset.
- Validation : Recette physique dans les deux sens avec horodatages ; codesign et droits effectifs ; schéma seulement après autorisation séparée.

### GIT-001 — Éprouver Development et Milestone sans distribution

- Statut : Validé (périmètre local & push GitHub sans tag : index utilisateur préservé en `8a88003`, `main` synchronisée sur `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe` sans tag et branche `transform/quiet-sophistication` créée depuis un arbre propre ; `CI-001` serveur reste En cours). Priorité : P2. Plateforme : macOS/iOS, infrastructure partagée.
- Objectif / contexte : Règles écrites mais stratégie de branche/points stables à exercer sur le prochain lot.
- Dépendances : DOC-001, CI-001. Fichiers concernés : RELEASE_WORKFLOW ; AGENTS ; suivi.
- Complexité : moyenne. Risque : moyen. Impact : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Branche de transformation créée seulement propre ; commit Conventional Commit et SHA de milestone ; index utilisateur protégé ; push confirmé sans tag ni distribution.
- Validation : Revue des refs/hooks/diff/index ; comparaison SHA distante ; résultat réellement consigné.

### CI-001 — Vérifier et sécuriser les conditions Xcode Cloud

- Statut : En cours (confirmation visuelle humaine du propriétaire le 03/12/2026 ; non vérifié par API serveur Apple et premier run réel `3.0 (10)` restant). Priorité : P1. Plateforme : macOS/iOS, infrastructure partagée.
- Objectif / contexte : Workflow `Default` confirmé visuellement par le propriétaire le 03/12/2026 (Xcode `27.2 (27B52)`, `macOS Latest Release`, déclenchement automatique `testflight-*`, manuel limité à `main`, aucun déclencheur branche/PR visible, Build iOS+macOS, Tests `Recommended iPhones`/`Recommended iPads`/`Mac` `Required To Pass` + `Use Scheme Settings`, Archive iOS+macOS `App Store Connect`, Post-Actions internes iOS+macOS vers groupe `Testeur Interne`, distribution externe volontairement manuelle).
- Dépendances : DOC-001. Fichiers concernés : Workflow serveur existant ; manifest en lecture ; RELEASE_WORKFLOW.
- Complexité : moyenne. Risque : moyen. Impact : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Tous workflows/conditions inspectés ; absence distribution branche/PR confirmée ; filtre testflight- recommandé au lieu Any Tag ; tests Required To Pass et post-action/groupe vérifiés ; aucun deuxième pipeline.
- Validation : Inspection Xcode/ASC datée, capture ou confirmation propriétaire ; test de non-distribution seulement après accord si configuration ambiguë.

### CI-004 — Hotfix matrice Xcode Cloud build 11

- Statut : correction XCUIAutomation et non-régression locale validées ; six warnings Cloud restant à rapprocher individuellement (artefacts absents).
- SE iOS 27.2, 375 × 667 : échec local ligne 287 à la restauration ; menu recouvert par accessoire de pause, tap erroné malgré isHittable. Défilement manuel et restauration réussis.
- Correction limitée au test : menu de la cellule identifiée par titre, défilement si recouvrement et garde de non-démarrage de pause. Production/Fixed Focus Layout inchangés. Trois répétitions UI : 6/6.
- Warnings iPad reproduits : pile LLDB interne Apple `SwiftUI.InputAccessoryBar` au retrait du champ focalisé, aucun calcul de dimension Aevora ; ancien diagnostic « driver XCTest » corrigé.
- Preuves : [VALIDATION.md](VALIDATION.md), hotfix build 11. Version 3.0 (11), entitlements et tags conservés ; aucun build 12/Cloud/TestFlight. XCResult Cloud et piles des six occurrences nécessaires avant de clôturer le diagnostic.

### CI-003 — Hotfix lancement des tests macOS Cloud, build 10

- Statut : Validé dans Xcode Cloud sur le build 11 : Build macOS, Test macOS et Archive macOS réussis, confirmation directe du propriétaire le 3 décembre 2026. Release interne 3.0 (12) déclenchée ; résultats du build 12 et validation Cloud du correctif SE restants (VALIDATION.md).
- Cause : produit Cloud ad hoc + droits iCloud restreints sans profil ; reproduction A/B et `amfid -424` sur l’artefact exact.
- Correction : droits macOS Cloud dédiés, sélection limitée à Debug/macOS/build-for-testing via variables officielles ; isolation des transports CloudKit réels dans les hôtes Debug. Sandbox/App Groups et droits Release conservés.
- Preuves et limites : [VALIDATION.md](VALIDATION.md), `CI-003`. Version 3.0 (10), tag `testflight-3.0-b10` intacts. Réconcilier compteurs Apple puis obtenir une autorisation explicite avant un éventuel 3.0 (11).

### VERSION-001 — Vérifier les compteurs local, Cloud et Apple

- Statut : En cours — compteurs relevés visuellement par le propriétaire le 03/12/2026 (`2.0 (4)` local, dernier tag `testflight-2.0-b4`, ASC iOS `2.0 (9)`, macOS aucun build spécifique disponible, `Next Build Number = 10` représentant le prochain numéro attribué) ; cible arrêtée **`3.0 (10)`** (`testflight-3.0-b10`) et formule `RELEASE_WORKFLOW.md` réconciliée sans modifier les compteurs Apple ni `project.pbxproj` ; vérification du `CI_BUILD_NUMBER` réellement embarqué dans l’archive Xcode Cloud restante lors de la release autorisée. Priorité : P1. Plateforme : macOS/iOS, infrastructure partagée.
- Objectif / contexte : Build local +1 distinct du numéro que Xcode Cloud distribue ; prévenir collisions et confusion de preuve.
- Dépendances : CI-001. Fichiers concernés : project.pbxproj en lecture ; compteur serveur ; RELEASE_WORKFLOW.
- Complexité : moyenne. Risque : moyen. Impact : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Table SHA/tag/version/build local/CI_BUILD_NUMBER/build Apple ; app/widget cohérents ; séquence monotone Mac ; aucune valeur changée par la mission documentaire.
- Validation : Lecture ASC/Cloud et archive réelle lors de prochaine release autorisée ; contrôle configurations locales.

## Phase 02 — Fondations métier et architecture

### CORE-001 — Stabiliser la progression des pauses restaurées

- Statut : Validé (30/11/2026) — `breakTotalSeconds: Int?` ajouté de façon additive dans `TimerSnapshot` (`formatVersion` 4 conservé, formats 1…4 préservés), calcul `intervalProgress` basé sur le restant vivant et remise à zéro propre sur fin/reset. Tests SwiftPM (100/100) + Xcode iOS & macOS (26/26 ciblés) verts ; builds Mac & iOS verts (0 erreur).
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : B01/W01 : dénominateur de pause volatile ; préserver une progression cohérente sans altérer le décompte.
- Dépendances : TEST-001. Fichiers concernés : F/TimerSessionModel.swift ; TimerSessionTests (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Pause recommandée 10 min après 2 min : ratio 0,8 avant/après relance ; pauses cycle/suspendues cohérentes ; snapshot format 4 et anciens décodages conservés ; si extension additive nécessaire, décision et compatibilité explicites.
- Validation : Tests restauration 1…4, pause courte/longue/recommandée, préférence modifiée ; builds Mac/iOS.

### CORE-002 — Rendre durable l’attribution au départ

- Statut : Validé (30/11/2026) — `FocusAttributionTarget`, `OrganizationStore.prepareFocusStart` / `prepareAndCaptureFocusStart` / `pruneUnactivatedPreparations`, `TimerSessionModel.activeAttributionTarget` (additif format 4) et `CalendarCoordinator.startFocus` valident tâche/projet et persistent `SessionOrganization` (avec rollback si échec de sauvegarde) avant toute activation du minuteur ou création d’événement Calendrier depuis la fenêtre principale, App Intents/URL, Barre des menus, Mini-minuteur, Live Activity et `autoStartFocus`, sans réécrire les sessions passées. 104/104 tests SwiftPM, 68/68 ciblés Xcode iOS & macOS (dont 8 nouveaux tests), builds iOS & macOS verts (0 erreur).
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : B10/W03 : le moteur démarre avant la sauvegarde d’attribution ; risque de session incomplète après échec.
- Dépendances : TEST-001. Fichiers concernés : ContentView ; S/FocusSelectionIntents.swift ; CalendarCoordinator ; M/OrganizationModels.swift (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Préparation validée avant activation ou reprise durable explicitement conçue ; aucun focus lancé sans attribution attendue ; pas de réécriture du passé ; identité stable et aucun événement orphelin.
- Validation : Injection échec save, crash entre étapes, tâche supprimée/renommée, UI/Intent/auto-start ; migrations historiques si contrat change.

### ARCH-001 — Unifier les commandes métier et leur rejeu

- Statut : Validé (30/11/2026, périmètre contrôlé) - frontière commune `FocusCommand` / `FocusCommandContext` / `FocusCommandOutcome` / `FocusCommandLedger` (`Services/FocusCommands.swift`, journal borné 64 `commandID` persisté dans `UserDefaults`) intégrée à `CalendarCoordinator.execute(...)`, `executeSurfaceAction(...)` et `handleSurfaceCommand(...)`, avec garde `TimerSessionModel.transitionGeneration`, expiration préalable à `context.now`, blocage des transitions pendant `pendingCompletion`, suppression de la seconde sauvegarde dans `ContentView` (`TimerRuntime` seul propriétaire de la persistance de fin + `attemptedPendingCompletionID`), et jetons `commandToken` dans `TimerSurfaceSnapshot` / `AevoraLiveActivity` / `AevoraWidgets` / `FocusSurfaceCommand` ; compatibilité des anciens URL/Intents conservée. SwiftPM 109/109 (13 suites), Xcode `My Mac` 164/164, Xcode `iPhone 18 Pro` 164/164 (dont 8 nouveaux tests `FocusCommandTests` + `FocusCommandCoordinatorTests`), parité snapshots et 7 langues verts ; validation matérielle physique maintenue sous `TEST-005`.
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : W02/W11/B11 : actions dispersées et bascules répétables ; créer une frontière de commande autour du propriétaire existant.
- Dépendances : CORE-002. Fichiers concernés : S/CalendarCoordinator.swift ; TimerRuntime ; ContentView ; MenuTimerView ; Intents ; snapshots app/widget (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Départ/préparer/suspendre/reprendre/prolonger/conserver/abandonner/pause/réessai passent par règles communes ; état attendu + session/génération ; stratégie commandID pour effets non idempotents ; compatibilité anciennes commandes ; seul runtime sauvegarde la fin.
- Validation : Parité fenêtre/menu/Intent, doublon/rejeu/désordre/commande périmée, fin en attente et deux fenêtres ; tests contrôlés puis matériel TEST-005.

### ARCH-002 — Dériver les états de présentation et typer la navigation

- Statut : Validé (30/11/2026, périmètre contrôlé) - `FocusPresentation`, `FocusPresentationPhase`, `FocusSemanticTone`, `FocusPrimaryAction`, `AppRoute` et `AppIncomingURL` (`Services/FocusPresentation.swift`), `FocusLaunchRequest` / `FocusContinuity` adaptés vers `AppRoute` avec compatibilité `tab: Int` et anciens liens `aevora://` / `pomodoro://`, extraction de `AppSceneCoordinator` + `AppSceneEffects` (`Services/AppSceneCoordinator.swift`) réduisant `ContentView.swift` (882 → 499 lignes) tout en conservant `TimerSessionModel` comme unique moteur d’état et en unifiant `FocusScreen`, `ActiveSessionBar`, `MacTimerCommands`, `MenuBarTimerLabel`, `MenuTimerView` et `MiniTimerView` sur les mêmes états dérivés. SwiftPM 112/112 (14 suites), Xcode `My Mac` 170/170, Xcode `iPhone 18 Pro` 170/170 (dont 6 nouveaux tests `FocusPresentationTests` + `AppSceneCoordinatorTests`), parité snapshots et 7 langues verts ; aucune régression visuelle ni second runtime.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Entiers de navigation, booléens et effets système dans ContentView : isoler routes et présentation pour réduire les couplages.
- Dépendances : ARCH-001. Fichiers concernés : ContentView ; FocusScreen ; RemoteSessionView ; AevoraApp (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Routes typées avec adaptation anciens payloads Handoff/liens ; état dérivé prêt/actif/suspendu/fin en attente distinct ; effets reprise/liens testables ; aucune seconde machine à états ni nouveau runtime.
- Validation : Liens anciens/invalides, retour premier plan, changement scène/onglet, interruption annulée ; mêmes états sur toutes surfaces.

### CORE-003 — Harmoniser la validation des titres

- Statut : Validé (30/11/2026) — politique commune `TitleValidation` (`Services/TitleValidation.swift`, 32 768 octets UTF-8 et 60 caractères pour les profils) appliquée sans troncature destructive sur `OrganizationStore` (`prepareFocusStart`, `saveTask`, `saveProject`, `correctTitle`, `correctHistory`), `FocusProfile` / `TaskSuggestions.togglePin`, `LocalBackup`, `CalendarCoordinator`, `FocusSelectionCommands`, `AevoraCommands`, `FocusScreen`, `TaskQueueScreen`, `HistoryScreen` et `SessionPreparationViews`, avec erreurs inline localisées en 7 langues sans effacement de brouillon et préservation des anciens titres longs en lecture/désépinglage/correction. SwiftPM 116/116 (15 suites), Xcode `My Mac` 182/182, Xcode `iPhone 18 Pro` 182/182 (dont `TitleValidationTests`), parité snapshots (`ci_post_clone.sh`) et 7 langues verts ; `XcodeListNavigatorIssues` : 0.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : B17 : des titres acceptés en UI peuvent dépasser la borne archive de 32 768 octets UTF-8 ; éviter l’échec tardif de sauvegarde/export.
- Dépendances : TEST-001. Fichiers concernés : F/TaskQueueScreen.swift ; SessionPreparation ; S/LocalBackup.swift ; Intents (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : moyen. Coût de maintenance : faible.
- Critères d’acceptation : Politique commune en octets UTF-8, vide/espaces/normalisation et bornes ; erreur inline sans perte du brouillon ; ancien titre long lisible et correction possible ; aucune troncature destructive implicite.
- Validation : Frontière 32 768 octets, emoji/accents, collage massif, projets/tâches/titre libre/Intent ; import/export cohérents.

## Phase 03 — Design System et identité graphique

### DS-004 — Concevoir et valider les previews haute fidélité

- Statut : **Validé** (30/11/2026 — **direction artistique explicitement approuvée par le propriétaire** après revue des 244 captures `Visual Review V2` : `Quiet Intelligence` pour l’organisation des interfaces, `Pure Precision` pour le cadran et la typographie, `Refined Atmosphere` pour les matériaux et interactions ; cette approbation porte sur l’identité générale et les principes de conception sans figer tous les détails des prototypes). Priorité : P1. Plateforme : macOS/iOS/iPadOS et surfaces système.
- Objectif / contexte : rendre l’ambition Quiet Sophistication perceptible et valider la direction artistique avant généralisation ; conformité technique distincte de qualité graphique.
- Dépendances : TEST-001 ; références accessibles de TEST-002, sans attendre CloudKit physique. Fichiers concernés : `DESIGN_SYSTEM.md`, prototypes SwiftUI isolés dans `Aevora/DesignLab/` (`#if DEBUG` uniquement).
- Complexité : élevée. Risque : moyen. Impact : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : matrice DESIGN_SYSTEM rendue avec données fictives déterministes ; Mac Focus compact/standard/étendu et états actif/suspendu/récupération, Tasks, Overview/Sessions, Settings, menu/Mini ; quatre domaines iPhone, iPad adaptatif, Island/Activity/widgets ; clair/sombre et cas accessibles. Composition/proportions/hiérarchie/matériaux/finition/différenciation évalués. Aucun service réel ni moteur concurrent. Point de validation artistique explicite du propriétaire avant propagation ; défauts résiduels V2 obligatoires corrigés avant clôture (`AX5`, Menu Bar, Mini Player, français) et critères résiduels rattachés aux lots d’implémentation (`DS-001`..`DS-003`, `MENU-002`, `MAC-001`, `IOS-001`, `IPAD-001`/`002`, `A11Y-001`, `L10N-001`).
- Validation : 3 explorations comparatives (`DirA`/`DirB`/`DirC`), 244 captures `Visual Review V2` approuvées dans leur direction générale par le propriétaire, puis corrections résiduelles obligatoires vérifiées visuellement et par OCR (`ds004_verify` + `RenderPreview` iPhone `AX5` + rendu offscreen Mac) sur `LabStatusPill`/`LabPrimaryActionPill`/`LabSecondaryActionPill`/`accessibleLinearDial` (`AX5` sans `Concentratio…`/`CY…`), `LabMenuBarCommandCenter` (exclusivité de confirmation + messages critiques intégraux) et `LabMiniPlayerView` (« Enregistrement en attente » / « À enregistrer », interdiction de `+5 min` en `pendingCompletion`, icône `arrow.clockwise`) ; builds Mac/iOS, `AevoraCore` (`116/116`), parité et stripping `Release` verts (`VALIDATION.md`).

### DS-001 — Implémenter les tokens et états sémantiques

- Statut : **Validé (30/11/2026)** — `Services/AevoraDesignCore.swift` (`AevoraAppearancePreference`, `AevoraDialScale`, `AevoraRGBA` avec calcul WCAG, `AevoraPaletteSpec` préservant `#0060D6` clair / `#4099FF` sombre et CTA `#116AD5` / `#13743F` / `#A24E00` ≥ 4,5:1), `DesignSystem/AevoraDesignMetrics.swift` (`AevoraSpacing`, `AevoraRadius`, `AevoraPlatformMetrics`, `AevoraMotion`), `DesignSystem/AevoraDesignTokens.swift` + copie identique `AevoraWidgets/AevoraDesignTokens.swift` (`AevoraPalette`, 10 rôles chromatiques, `.aevoraThemed()`, `.aevoraSceneTheme(appearanceMode:)` propagé dans `AevoraApp` sur fenêtre, menu et mini-minuteur), refonte `AevoraLiveActivity` / `AevoraWidgets` / `RemoteSessionView`, et tests automatisés `AevoraTests/DesignSystemTests.swift` (`122/122` SwiftPM, `189/189` Mac & iPhone 18 Pro).
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : U01/U07/B03/B08/B18 : styles d’état dispersés ; appliquer DESIGN_SYSTEM sans changer l’icône ni le bleu identitaire.
- Dépendances : ARCH-002, DS-004 (direction artistique validée). Fichiers concernés : F/FocusScreen.swift ; ContentView ; MenuTimerView ; AevoraLiveActivity ; futur dossier DesignSystem (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Tokens partagés app/extension adaptés aux capacités ; états couleur+symbole+texte ; contraste mesuré ; thème système/clair/sombre propagé à toutes scènes ; surfaces de contenu opaques lisibles.
- Validation : Contraste WCAG AA vérifié par `DesignSystemTests` en clair/sombre/contraste augmenté, parité octet par octet `Aevora/DesignSystem/AevoraDesignTokens.swift` / `AevoraWidgets/AevoraDesignTokens.swift`, propagation sur toutes scènes `AevoraApp`, B08 pause verte sur Live Activity & Widgets ; builds Mac/iOS et suites complètes verts.

### DS-002 — Perfectionner le cadran et les commandes partagées

- Statut : **Validé (30/11/2026)** — Cadran chronographe signature 300° (`120°...420°`) dans `Features/Focus/DurationDial.swift` appuyé sur `AevoraDialScale` (échelle non linéaire 1–60 / 60–180 avec repère explicite `60` au repos et graduations actives linéaires sur 48 pas/12 divisions, suppression des halos décoratifs permanents dans `FocusScreen.swift`, retour haptique `.sensoryFeedback` sur iOS, raccourcis clavier flèches/`±1`/`±5`/Entrée, éditeur numérique borné `1...180` validé par `AevoraDurationInput` et localisé en 7 langues sans régression, bascule `AX3–AX5` vers `accessibleLinearDial` sans troncature).
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : U08 : identité portée par l’anneau ; raffiner graduations, saisie directe et hiérarchie sans effets continus.
- Dépendances : DS-001. Fichiers concernés : F/DurationDial.swift ; FocusScreen ; SessionPreparationViews (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Cadran signature, progression fidèle CORE-001 ; saisie bornée clavier/VoiceOver équivalente au geste ; retours brefs ; Reduce Motion/Transparency ; aucun effet sur segments/cycles.
- Validation : Rendus réels inspectés et OCR (`dial_ready_25_60_120`, `dial_active_light`, `dial_active_dark`, `dial_ax5`, `focus_ax5`), `DesignSystemTests` + `LocalizationTests` (`122/122` SwiftPM, `189/189` Mac & iPhone 18 Pro) et 7 langues verts.

### DS-003 — Spécifier puis vérifier les composants natifs adaptatifs

- Statut : **Validé (30/11/2026)** — `DesignSystem/AevoraSharedComponents.swift` (`AevoraStatusPill` capsule/rectangle multiligne AX, `AevoraPrimaryButtonStyle`, `AevoraSecondaryButtonStyle`, `AevoraCardSurface`, `AevoraSectionHeader`, `AevoraProgressTrack`, `AevoraErrorBanner`, `AevoraEmptyState`, `.aevoraFloatingChrome(in:)` avec repli opaque `reduceTransparency || increasedContrast`), intégration progressive dans `FocusScreen.swift`, `DurationDial.swift`, `BreakRecommendationScreen.swift`, `SessionPreparationViews.swift`, `ContentView.swift` (`ActiveSessionBar`) et `MenuTimerView.swift` (`MenuTimerView` / `MiniTimerView` sans `.ultraThinMaterial` ni `.tint(.orange)`), préservant moteur unique, 7 langues et cibles tactiles ≥ 44 pt sur iOS.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Composition trop commune : stabiliser boutons, surfaces, formulaires, états vides/erreurs et motion avant propagation.
- Dépendances : DS-001. Fichiers concernés : DesignSystem ; Shared Components ; FocusScreen ; ContentView (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : moyen. Coût de maintenance : faible.
- Critères d’acceptation : Composants par sémantique ; densités Mac/tactile distinctes ; un principal par état ; aucun glass imbriqué dans accessoire système ; fallback opaque ; chaînes localisées au fil de chaque lot.
- Validation : 9 rendus réels `iPhone 18 Pro` (`ds003_*.png`, fr/en/`de`/`zh-Hans`/AX5) inspectés par OCR (`0` troncature), builds `My Mac` / `iPhone 18 Pro` / `Release` macOS (`0` symbole `DesignLab`), `122/122` SwiftPM, `189/189` Mac & iOS et 7 langues `.xcstrings` verts.

## Phase 04 — macOS Menu Bar Command Center

### MENU-001 — Préparer et démarrer depuis le Command Center

- Statut : **Implémenté — validation physique MenuBarExtra & clavier/VoiceOver restante** (01/12/2026). Revue & polish Antigravity : builds Debug Mac (0 warning)/iOS et Release Mac signé réussis ; 204 cas Mac, 204 iOS, 126 SwiftPM/17 suites ; lancement isolé réel + 62 rendus contrôlés (`fr`/`de`/`zh-Hans`). Clic physique `MenuBarExtra` bloqué hors session (TCC Accessibilité `-25211`). Voir VALIDATION et TRANSFORMATION_PROGRESS.
- Priorité : P1. Plateforme : macOS.
- Objectif / contexte : U04/V02 : le popover démarre seulement avec durée enregistrée et titre générique ; autonomie quotidienne prioritaire.
- Dépendances : ARCH-001, DS-002. Fichiers concernés : F/MenuTimerView.swift ; AevoraApp ; SessionPreparation (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Presets/personnalisée, profil préféré et choix de profil, recherche de tâches, récents/épinglés, titre libre ; sélection prépare seulement ; départ explicite avec attribution robuste ; brouillon par surface et politique de partage explicite.
- Validation : Cycle clavier/souris sans fenêtre principale ; tâche supprimée, titre long, deux fenêtres et profil modifié ; tests parité commandes.

### MENU-002 — Achever tous les états du menu

- Statut : **Implémenté — validation physique MenuBarExtra & cycle complet restante** (01/12/2026). Revue & polish Antigravity : fuite 100 % CPU / 1,82 Go RSS de `MenuBarTimerLabel` corrigée, 7 bilans quotidiens + états exclusifs/retry validés par 204 cas Mac, 204 iOS, 126 SwiftPM et lancement isolé réel (`aevora://start?minutes=15`, `real_fr_focusing.png`). Clic popover physique & cycle complet à confirmer selon check-list. Voir VALIDATION.
- Priorité : P1. Plateforme : macOS.
- Objectif / contexte : Menu incomplet après départ : permettre de conserver, abandonner et enchaîner sans ouvrir le workspace.
- Dépendances : MENU-001. Fichiers concernés : MenuTimerView ; commandes communes ; HistorySummary (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Suspendre/reprendre/+5/conserver/abandon confirmé (exclusivité modale : supprimer ou désactiver les commandes concurrentes quand la confirmation est ouverte) ; pauses/recommandation/report ; fin sauvegardée vs attente/réessai avec messages critiques d'échec et de verrouillage intégralement lisibles ; prochaine tâche ; bilan du jour et objectif indépendants des filtres ; accès Mini/fenêtre.
- Validation : Journée synthétique complète, échec disque/réessai unique, recommandations, cycle et auto-start ; pas de timeline au repos B15.

### MAC-001 — Raffiner le mini-minuteur et les fenêtres discrètes

- Statut : **Implémenté — validation physique multi-écrans / Spaces / veille restante** (01/12/2026). Revue & polish Antigravity : Mini Player horizontal compact (`300 pt`) / développé (`324 pt`), progression `TimelineView` synchronisée, repli `AX5`/opaque, `MiniWindowFrameRecovery.clampedFrame` testée unitairement, 204 cas Mac/iOS et trace CPU/RSS sans fuite. Multi-écrans physique, Spaces, plein écran, veille/réveil et `VoiceOver` restent à valider manuellement.
- Priorité : P2. Plateforme : macOS.
- Objectif / contexte : Mini existant limité : rendre commandes/fenêtres prévisibles et accessibles.
- Dépendances : MENU-002, DS-003. Fichiers concernés : MiniTimerView dans MenuTimerView ; AevoraApp (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Compact temps+principal, développé facultatif avec contexte et fin ; flottement opt-in ; fermer ne termine pas ; position récupérable, écrans/Spaces/plein écran, focus clavier ; thème cohérent ; Reduce Transparency opaque ; aucun libellé hybride (« Enregistrement en attente » / « À enregistrer » localisés), interdiction de `+5 min` en `pendingCompletion` et iconographie dédiée au réessai (`arrow.clockwise`).
- Validation : Fenêtre principale fermée, veille/quitter/relance, écrans débranchés, Spaces, VoiceOver et clavier ; trace réveils.

## Phase 05 — macOS Workspace

### MAC-002 — Composer le workspace Focus desktop

- Statut : Implémenté (01/12/2026, revue finale Antigravity) — composition native compacte/standard/étendue, immersion (`Échap`), isolation ticks 1 Hz (`ActiveSessionBarContainer`), 217/217 Mac & iOS, 131/131 SwiftPM et recette réelle isolée (`480×440`, `900×700`, `1180×760`, conservation brouillon, sidebar, Mini-minuteur, sombre) exécutés ; vérifications manuelles complémentaires (VoiceOver humain complet, énergie prolongée, `AEVORA_FAIL_SAVE_FLAG` live) listées avant passage en `Validé`.
- Priorité : P1. Plateforme : macOS.
- Objectif / contexte : U05 : sidebar native existante mais colonne étroite ; exploiter la fenêtre sans dupliquer le domaine.
- Dépendances : MENU-002, DS-003. Fichiers concernés : ContentView ; AevoraApp ; FocusScreen (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Sidebar/toolbar natives, focus clavier et raccourcis ; compact une colonne, standard cadran+préparation, étendu contexte facultatif ; immersion existante raffinée ; commandes identiques au menu.
- Validation : 480×440 actuel puis fenêtres standard/étendues, redimensionnement continu, multifenêtre et champs en cours ; captures.

### TASK-001 — Perfectionner Tasks et les détails Mac

- Statut : Implémenté (01/12/2026, revue finale Antigravity) — tables multi-colonnes, filtres, recherche, inspecteur hiérarchisé et fixtures multi-projets/emoji rendus et vérifiés (`217/217` Mac & iOS, capture réelle tâches/création isolée) ; recette VoiceOver humaine complète restante avant passage en `Validé`.
- Priorité : P2. Plateforme : macOS puis partagé.
- Objectif / contexte : V03/V04/U02/B02 : recherche absente et ligne AX5 morcelée ; mieux exploiter les données existantes.
- Dépendances : MAC-002, CORE-003. Fichiers concernés : F/TaskQueueScreen.swift ; H/HistoryProjectSummary.swift ; OrganizationModels en lecture (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Recherche, filtres projet/sans projet/statut, sélection/détail projet-tâche et progression en sessions ; reflow AX5 ; ordre natif avec alternative clavier ; multisélection limitée aux actions sûres ; préparer sans démarrer.
- Validation : Titres longs, estimations 1/999, renommage sans réécriture, filtre/réordre, clavier/VoiceOver ; aucune priorité/échéance/récurrence ajoutée.

### HIST-001 — Séparer Bilan et Sessions sans changer les calculs

- Statut : Implémenté (01/12/2026, revue finale Antigravity) — Bilan apaisé, Swift Charts réalistes, heatmap ≥ 20 pt scrollable, table Sessions isolée, benchmark 50k (`486,40 ms`, CSV `337,45 ms`), trace `xctrace` et capture réelle isolée après sauvegarde `Terminer et conserver` vérifiés ; dialogue `NSSavePanel` CSV et VoiceOver humain complet restants avant passage en `Validé`.
- Priorité : P1. Plateforme : macOS puis partagé.
- Objectif / contexte : U03/W06/B14 : écran mélange exploration et liste, preview fragile ; sections par responsabilité.
- Dépendances : MAC-002. Fichiers concernés : H/HistoryScreen.swift ; HistorySummary ; HistoryProjectSummary (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Bilan : aujourd’hui, période, comparaisons/rythmes/objectifs/heatmap/projets/tâches ; Sessions : recherche/filtres/table Mac/correction/corbeille/export ; résumé du jour indépendant ; année navigable V05 ; preview représentative compile.
- Validation : Résultats strictement identiques, DST/minuit/année/fuseau ; CSV complet malgré limite ; preview et navigation ; pas de score inventé.

### MAC-003 — Créer les Réglages Mac natifs et clarifier les services

- Statut : Implémenté (01/12/2026, revue finale Antigravity) — scène Settings native préservée avec ses clés `AppStorage` d’origine, vérification empirique de lisibilité sur vraie fenêtre sombre (`live_settings_dark.png`, contraste sidebar `0,204` / texte `1,000`, 12 catégories OCR) et Release signée `0` warning ; essai interactif humain `Cmd + ,` / VoiceOver complet restant avant passage en `Validé`.
- Priorité : P2. Plateforme : macOS.
- Objectif / contexte : U10/B09/B18 : réglages communs, thème incomplet et aide widget périmée.
- Dépendances : MAC-002. Fichiers concernés : R/SettingsScreen.swift ; AevoraApp ; CloudSyncScreen ; BackupScreen (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Scène Settings et accès ⌘, ; catégories natives/recherche ; chaque préférence actuelle conservée avec mêmes clés ; iCloud archive/projection distincts ; import/périmètre clairs ; aide selon plateforme et action.
- Validation : Inventaire exhaustif AppStorage/UserDefaults avant/après ; migration aucune valeur écrasée ; fenêtres/dark/light ; import intervalle interdit au clic.

### MAC-004 — Étudier les options desktop complémentaires

- Statut : En cours — étude initiale le 01/12/2026, options reportées, aucune capacité ajoutée. Décision : connexion via SMAppService à reporter jusqu’à bénéfice produit et recette login ; Dock/menu seul à reporter faute de chemin de retour éprouvé ; palette/globaux reportés, commandes natives existantes conservées. Documentation Apple actuelle consultée ; prototypes et recette login/relance non exécutés, aucun statut Validé.
- Priorité : P3. Plateforme : macOS.
- Objectif / contexte : V09 : lancement connexion, menu seul/Dock et raccourcis globaux peuvent améliorer le contrôle, mais ajoutent du support.
- Dépendances : MAC-001, MAC-003. Fichiers concernés : AevoraApp ; commandes Mac ; préférences (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : moyen. Coût de maintenance : élevé.
- Critères d’acceptation : Décision par option : connexion opt-in, Dock/menu seul avec chemin sûr de retour ; palette réutilisant commandes ; global facultatif sans permission excessive ; plusieurs fenêtres sans multiplier le runtime.
- Validation : Documentation Apple actuelle, prototype réversible, collision raccourcis, login/relaunch/menu masqué ; abandonner une option sans bénéfice établi.

## Phase 06 — iOS Experience

### IOS-001 — Raffiner Focus et la navigation iPhone

- Statut : **Implémenté — revue indépendante et polish iPhone achevés, validation physique restante** (01/12/2026, Antigravity) — récupération `05:00` désencombrée (`.safeAreaInset` `.bar`), petit écran `iPhone 17e` corrigé (CTA bas toujours rendu à l'initialisation, diamètre compact sans collision presets/Démarrer), presets 1 ligne adaptatifs, paysage 2 colonnes équilibré, profils localisés (`Lecture`/`Lesen`/`阅读`) et `AX5` allemand sans césure interne (`Bearbeiten`, `Aufgabe`, `Profile und Pausen`) ; **234/234** Xcode Mac & iOS, **131/19** SwiftPM, builds Debug/Release **`0` warning**, 27 captures simulateur + 58 rendus contrôlés (`~/Desktop/Aevora 3.0 — Phase 06 Final Review`). VoiceOver humain complet, énergie physique et liens signés restent à recetter avant `Validé`.
- Priorité : P1. Plateforme : iOS.
- Objectif / contexte : Renforcer mobile-first au-dessus des onglets et de l’accessoire existants.
- Dépendances : DS-003, ARCH-001. Fichiers concernés : ContentView ; FocusScreen ; SessionPreparationViews (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Onglets natifs, démarrage immédiat, préparation progressive, safe areas/clavier ; focus actif/suspendu/pause/fin/immersion ; cibles 44 pt dans app ; accessoire lisible sans verre double ; reflow AX5 sans badges ni libellés tronqués (`Concentratio…`, `CY…`).
- Validation : Petits/grands iPhone portrait/paysage, AX5, clavier, retour premier plan et lien système ; départ une action sans permission.

### IOS-002 — Adapter Tasks, History et Settings au tactile

- Statut : **Implémenté — revue indépendante et polish iPhone achevés, validation physique restante** (01/12/2026, Antigravity) — métadonnées Tâches 2 lignes sans troncature, Bilan apaisé avec singulier corrigé (`1 min · 1 session` via `aevoraLocalized(for:)`), heure raccourcie sous durée dans `Sessions`, sélection tactile heatmap `44×44` vérifiée (`mardi 1 décembre 2026`), écriture CSV externe réelle vérifiée (`Aevora.csv` 139 octets dans Fichiers) et retry d'erreur sans doublon (`2 sessions · 2 min`). JSON interactif, VoiceOver humain et appareil physique restent à valider avant `Validé`.
- Priorité : P2. Plateforme : iOS.
- Objectif / contexte : Réutiliser données et sections, spécialiser listes/détails/feuilles et découverte des fonctions.
- Dépendances : IOS-001, TASK-001, HIST-001, MAC-003. Fichiers concernés : TaskQueueScreen ; HistoryScreen ; SettingsScreen ; BackupScreen (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Recherche, filtres et détail mobile ; gestes avec alternatives ; Bilan/Sessions ; navigation réglages et toutes préférences ; corbeille/correction/CSV/JSON accessibles ; aucun écran Mac réduit mécaniquement.
- Validation : Navigation avant/arrière et restauration sélection ; petits écrans/AX5/7 langues ; brouillons et confirmations conservés.

### IOS-003 — Unifier les retours tactiles

- Statut : **Implémenté — revue indépendante achevée, recette haptique physique restante** (01/12/2026, Antigravity) — `commandHapticTick += 1` ajouté sur prolongation `+5 min`, séparation vérifiée entre `interactionHapticsEnabled.v1` et `hapticFeedbackEnabled`, zéro retour au tick 1 Hz. Protocole de recette manuelle iPhone physique livré dans `VALIDATION_REPORT.md` ; aucun ressenti Taptic Engine certifié par simulateur.
- Priorité : P2. Plateforme : iOS.
- Objectif / contexte : B07 : haptique du cadran indépendante du réglage de fin ; clarifier consentement et sémantique.
- Dépendances : IOS-001. Fichiers concernés : DurationDial ; ContentView ; SettingsScreen ; NotificationManager (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : moyen. Coût de maintenance : faible.
- Critères d’acceptation : Décision explicite préférence de fin vs globale/interactions ; préserver valeur enregistrée ; aucun tactile décoratif ; système/silence/support matériel respectés ; pas de double retour à la fin.
- Validation : iPhone compatible physique, réglage on/off, glissement/fin/erreur, premier/arrière-plan ; absence de matériel affichée correctement.

## Phase 07 — iPadOS Experience

### IPAD-001 — Composer la navigation et les domaines iPad

- Statut : **Implémenté — validation physique et multitâche système complet restante** (01/12/2026, reprise Phase 07 + revue indépendante Antigravity). Priorité : P2. Plateforme : iPadOS.
- Objectif / contexte : Branche iPhone actuelle : exploiter largeur et fenêtres par contenu.
- Dépendances : IOS-002. Fichiers concernés : ContentView ; FocusScreen ; TaskQueueScreen ; HistoryScreen ; SettingsScreen (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Véritable adaptation iPadOS portrait/paysage, tactile prioritaire, multitâche (Split View, Slide Over, Stage Manager) et fenêtre redimensionnable — ne pas reprendre le workspace macOS transposé tel quel comme expérience iPadOS définitive ; colonnes sidebar/contenu/détail conditionnelles ; Focus préparation latérale, Tasks détail, History graphiques lisibles ; narrow une colonne ; panneaux facultatifs ; aucun moteur supplémentaire.
- Validation : Reprise `c87bada` + revue finale (`PHASE07_REVIEW.md`) — Focus latéral tactile, immersion iPad dédiée (`padWorkspace`), contrôles horizontaux proportionnés (`ViewThatFits`), « Profils et pause » 1 ligne portrait 11", `TaskQueueScreen` `.inspector` natif + surlignage `isInspected`, `HistoryScreen` adaptatif 2 zones sans double `NavigationStack`, `SettingsScreen` `NavigationSplitView` iPad épuré sans double section Minuteur ; deux fenêtres iPad partageant la session active ; **234/234** iPad Pro 13-inch (M5), **234/234** My Mac, **131/131** SwiftPM, Release iOS & macOS signés, `31` captures interactives simulateurs + `16` rendus contrôlés (`~/Desktop/Aevora 3.0 — Phase 07 Review`). Appareil physique et multitâche OS multi-apps restants avant passage en `Validé`.

### IPAD-002 — Achever clavier, pointeur et multitâche iPad

- Statut : **Implémenté — validation clavier matériel, pointeur réel et VoiceOver restante** (01/12/2026, reprise Phase 07 + revue indépendante Antigravity).
- Priorité : P2. Plateforme : iPadOS.
- Objectif / contexte : La largeur ne suffit pas : assurer les interactions propres à l’iPad.
- Dépendances : IPAD-001. Fichiers concernés : Présentation iPad ; commandes et focus (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : moyen. Coût de maintenance : moyen.
- Critères d’acceptation : Tabulation, commandes clavier visibles, focus restauré, survol/pointeur, éditeurs non bloquants ; recalcul géométrique selon fenêtre et non écran global.
- Validation : Continuité `UITextField` & brouillons sur `1032 → 640 → 375 → 1032` (`inlinePreparationRetainsItsTextInputAcrossWindowWidths`), indices clavier discrets (`⌘↩`, `↑/↓`, `⌘R`, `Échap` fermeture inspecteur `.inspector` & sortie immersion), `.hoverEffect(.highlight)`, `AX3–AX5` sans troncature ; essais clavier matériel, trackpad/pointeur physique, Stage Manager réel complet et VoiceOver humain restants avant passage en `Validé`.

## Phase 08 — Apple System Experience

### SYS-001 — Clarifier et valider la projection distante existante

- Statut : **Implémenté — validations physiques CloudKit deux appareils restantes** (02/12/2026) — carte synthétique lecture seule (`RemoteSessionView.swift`, `FocusScreen.swift`) avec badge `Lecture seule` (`AevoraStatusPill`), icône d’appareil propriétaire, phase localisée (`Concentration · En pause`, `Pause · En pause`, etc.), décompte tabulaire `monospacedDigit()`, bannière d’incertitude au dépassement des seuils du protocole (`TimelineView` 1 s actif / 30 s au repos) et `DisclosureGroup` « Détails de réception » (propriétaire, session/révision, `Publié par le propriétaire`, `Reçu sur cet appareil`, `Dernière lecture iCloud`), sans aucune commande distante ni modification des seuils. Recette physique CloudKit signée deux appareils (`TEST-003`), dérive d’horloge et réseau réel restent ouverts avant `Validé`.
- Priorité : P1. Plateforme : Mac/iOS.
- Objectif / contexte : B04/B05/U09 : distinguer propriétaire confirmé, serveur consulté et estimation ancienne sans fausse présence.
- Dépendances : TEST-003, ARCH-002. Fichiers concernés : ActiveSessionProjection ; ActiveSessionSync ; RemoteSessionView ; ACTIVE_SESSION_PROTOCOL.md (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Carte synthétique appareil/état/estimation/ancienneté avec détails à la demande ; doublons ne rafraîchissent pas confirmation ; seuils inchangés sans décision de protocole ; transport signé deux sens ; zéro commande/transfert.
- Validation : Recette protocole deux appareils, horloges, pause longue, fin sans lecteur écrivain, opt-out hors ligne, compte ; tests contrôlés conservés.

### SYS-002 — Perfectionner Dynamic Island et Live Activities

- Statut : **Implémenté — validations physiques Dynamic Island et Lock Screen restantes** (02/12/2026) — compositions Dynamic Island (compacte, minimale, développée) et écran verrouillé (`AevoraLiveActivity.swift`, `TimerSurfaces.swift`, `TimerSurfaceSnapshot.swift` app/widget, `CalendarCoordinator.swift`, `AevoraApp.swift`) : marque discrète `Aevora`, temps tabulaire `monospacedDigit()`, décompte passif natif `Text(timerInterval:countsDown:)` / `ProgressView(timerInterval:countsDown:)` sans rafraîchissement ActivityKit à 1 Hz, largeur élargie `CompactTrailingView` dès `100:00`, états distincts concentration/suspension/récupération/`pendingSave` (« Enregistrement en attente »)/échéance dépassée (« Échéance atteinte » en ambre `.attention`), titres `.privacySensitive()`, commandes de pause/reprise protégées par UUID persistant `breakIntervalIDKey` + `commandToken` anti-rejeu, rejet immédiat de `+5 min` pendant une pause (`.notApplicable`) ou `pendingCompletion`, réconciliation terminant les activités `isPendingSave`/`isExpired`, et propagation d’erreurs `FocusIntentError` depuis le bridge. Essais physiques Dynamic Island/Lock Screen, stale OS, arrêt forcé et plafond d’1 activité restent ouverts avant `Validé`.
- Priorité : P1. Plateforme : iOS.
- Objectif / contexte : B08/V06 : cohérence d’état et contrôles des pauses à étudier avec identité/rejeu sûrs.
- Dépendances : DS-001, ARCH-001, IOS-001. Fichiers concernés : W/AevoraLiveActivity.swift ; S/TimerSurfaces.swift ; snapshots communs ; AevoraApp (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Compacte/minimale/développée/verrouillage par état ; pause verte et symbole ; temps tabulaire dominant ; titre opt-in ; action explicite et erreurs/repli ; aucun succès de fin sans sauvegarde ; pauses contrôlables seulement avec identité sûre.
- Validation : iPhone physique verrouillé, stale/expiry, arrêt forcé/relance, désactivation système, commandes retardées ; snapshots parité et plafond 1 activité cohérente.

### SYS-003 — Harmoniser widgets, Controls et Intents existants

- Statut : **Implémenté — validations physiques widgets, Control Center, Siri et Raccourcis restantes** (02/12/2026) — widgets Small/Medium et `FocusControlWidget` (`AevoraWidgets.swift`, `TimerSurfaceSnapshot.swift`, `SessionPreparationViews.swift`, `AevoraIntents.swift`, `AppSceneCoordinator.swift`, `SettingsScreen.swift`) : durée configurée et profil actif synchronisés (`publishProfiles()`), détection explicite d’un profil supprimé (`configuredProfileMissing` -> « Profil supprimé » et `widgetURL` de secours), détection `!sharedStorageAvailable`, états `isPendingSave`/`isExpired`, confidentialité `.privacySensitive()` dans l’app ET l’extension, adaptation Liquid Glass `@Environment(\.widgetRenderingMode)` + `.widgetAccentable()`, `FocusControlState` localisé (« En attente » / « Actualiser »), propagation réelle `FocusIntentError` (`StartFocusIntent`, `PauseFocusIntent`, `ResumeFocusIntent`) + réconciliation `runtime?.process()` (`FocusStatusIntent`), protection non destructive de `aevora://launch` pendant une session active ou `pendingCompletion`, et aide `SettingsScreen` (`B09`) différenciée iOS (widgets + Centre de contrôle) vs macOS (galerie widgets), localisée en 7 langues. Galerie widgets réelle, Control Center, Action Button, Siri/Raccourcis sur appareil et écran verrouillé restent ouverts avant `Validé`.
- Priorité : P2. Plateforme : Mac/iOS/iPadOS.
- Objectif / contexte : B09/B11 : explications et parité selon phase/plateforme ; vérifier les vrais contextes système.
- Dépendances : ARCH-001, SYS-002. Fichiers concernés : W/AevoraWidgets.swift ; Bundle ; S/AevoraIntents.swift ; FocusSelectionIntents ; FocusLaunchRequest (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Small/Medium, durée/profil, confidentialité app ET widget, erreur App Group/profil supprimé/expiration ; Control Center/Siri/Action Button via capacités vérifiées ; aucune promesse de contrôle Mac équivalent sans preuve.
- Validation : Galerie réelle, Intent à froid/en fond, appel répété, vieux lien sans remplacement actif, titre masqué ; sept langues app/extension.

### SYS-004 — Rendre Spotlight diagnostiquable et recetter la continuité

- Statut : **Implémenté — validations physiques Spotlight, Handoff et Focus Filter restantes** (02/12/2026) — `SpotlightIndexDiagnostics` + `SpotlightIndexStatus` (`SpotlightIndexer.swift`), diagnostic générique sans fuite de titres (`safeFailureDetail`, code/domaine uniquement), remplacement atomique sérialisé empêchant une erreur obsolète d’écraser l’opt-out (`.disabled`), déclencheurs de mise à jour/suppression depuis réglages, file de tâches, profils, import/undo et synchronisation iCloud, UI diagnostique + bouton `Réessayer` / `Actualiser l’index` dans `SettingsScreen`, confidentialité Handoff renforcée (`isEligibleForSearch = false`, `isEligibleForPublicIndexing = false`), navigation Spotlight vers préparation protégeant toute session active ou `pendingCompletion` avec rafraîchissement si l’élément n’existe plus, et application différée du Focus Filter dès retour à `.ready`. Indexation Spotlight OS réelle, Handoff physique Mac↔iPhone/iPad et activation système Réglages Concentration restent ouverts avant `Validé`.
- Priorité : P2. Plateforme : Mac/iOS.
- Objectif / contexte : B13/W10 : erreurs silencieuses ; Handoff/filtre présents mais non recettés physiquement.
- Dépendances : ARCH-002. Fichiers concernés : SpotlightIndexer ; FocusContinuity ; FocusSelectionIntents ; ContentView (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : moyen. Coût de maintenance : moyen.
- Critères d’acceptation : Échec facultatif lisible et réessai sans fuite de titres ; opt-out purge même en course ; Handoff référence minimale vers préparation ; filtre profil/projet appliqué au repos ; pas de transfert implicite.
- Validation : Index réel, refus/erreur injectée, désactivation pendant publication ; Mac↔iPhone et Réglages Concentration réels.

## Phase 09 — Performance Engineering

### PERF-001 — Mesurer lancement, historique, repos et énergie

- Statut : En cours (02/12/2026) — baseline & mesures avant/après exécutées sur Mac (`Mac17,9`, Apple M5 Pro, 24 Go, macOS 27.2.1) via `xcrun xctrace` en app Debug isolée (`idle` 2,00 ms MT / 0 mise à jour SwiftUI ; actif `-74,8 %` CPU, `-79,4 %` MT, `-96,3 %` mises à jour SwiftUI, `0` fuite sous `Leaks`) et SwiftPM Debug & Release (`0`/`1k`/`10k`/`50k` agrégats, CSV et backup/merge `18,44 Mo`) ; `xctrace` simulateur échoue sur `XRAugmentationManager`. Énergie/batterie physique iPhone/iPad/Mac et endurance multi-heures (`TEST-006`) restent ouvertes.
- Priorité : P1. Plateforme : Mac/iOS/iPadOS.
- Objectif / contexte : W05 : ~483–498 ms synthétiques ne localisent pas le coût UI ; établir goulots avant refonte coûteuse.
- Dépendances : TEST-001 (références accessibles TEST-002 utilisées en parallèle). Fichiers concernés : HistoryScreen ; résumés ; TaskQueueScreen ; CloudSyncService ; ActiveSessionSync ; TimerRuntime (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Traces Instruments exploitables (lancement, repos, actif, menu, projection), charges 0/1k/50k sessions, Release signé représentatif ; CPU/RAM/allocations/hitches/réveils/réseau ; énergie sur appareil physique.
- Validation : Protocole matériel/OS/build, répétitions et médianes/p95 ; budgets justifiés avant optimisations ; aucune mesure inventée si outil ou appareil indisponible.

### PERF-002 — Supprimer les réveils inutiles sans perdre les transitions

- Statut : Validé (02/12/2026, périmètre logiciel, traces xctrace Mac & tests déterministes ; validation autonomie physique maintenue sous PERF-001) — suppression des invalidations `@Observable` 1 Hz dans `TimerSessionModel` (`liveDisplayedSeconds`, `updateExtendWindow(at:)`) et isolation `FocusPresentation.coarse`/`live` + `TimelineView` scopé et conditionnel à la visibilité (`DurationDial`, `FocusScreen.LiveFocusProgressTrack`, `ActiveSessionBar`, `MenuTimerView`, `MiniTimerView`) ; suppression du polling 60 s de `HistoryScreen` (remplacé par `currentDayReference` événementiel `scenePhase` + sommeil minuit + `NSSystemTimeZoneDidChange`/`NSCalendarDayChanged`) ; remplacement du polling 1 s/30 s de `RemoteSessionView` par `.task` sur `RemoteSessionReceipt.nextDisplayTransitionDate(after:)` ; arrêt effectif du polling `ActiveSessionSync` hors consentement/tombstone (`shouldPoll`, `isPollingActive`) et backoff borné `CloudSyncService` ; résolution de **B06** et **B15**.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : B06/B15/W08 : polling sans consentement et timelines au repos/suspendues.
- Dépendances : PERF-001. Fichiers concernés : ActiveSessionSync ; MenuTimerView ; RemoteSessionView ; TimerRuntime ; TimerSurfaces (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : moyen. Impact utilisateur : moyen. Coût de maintenance : faible.
- Critères d’acceptation : Pas de boucle active sans besoin ; tombstone non acquitté continue ses réessais bornés ; timeline active uniquement si affichage variable ; deadlines et passage seuil incertitude actualisés ; surfaces toujours aux transitions.
- Validation : Compter réveils avant/après mêmes conditions ; opt-out hors ligne/relance, pause suspendue, intervalle expiré, compte et premier plan ; aucune régression runtime.

### PERF-003 — Optimiser agrégats, requêtes et invalidations mesurés

- Statut : Validé (02/12/2026, périmètre logiciel, benchmarks 0/1k/10k/50k Debug & Release ; endurance multi-heures maintenue sous TEST-006) — indexation unique `buildOrganizationLookup()` dans `HistoryScreen`, pré-dimensionnement & cache dans `HistoryProjectSummary` / `HistoryTaskEstimateSummary`, chemin rapide sans tri redondant (`isDefaultSort`) et `SelectionSyncKey` dans `HistorySessionsWorkspace`, construction paresseuse `HistoryExportDocument`/`HistoryReportDocument` au transfert, sérialiseur CSV UTF-8 direct par octets (`HistoryExport.csvData` `-31,3 %` Release / `-24,5 %` Debug à 50k), agrégation 1 passe `TaskQueueMetrics.compute` dans `TaskQueueScreen` ; médiane 50k agrégation/recherche `450,21 → 371,62 ms` (`-17,5 %` Release) et `464,47 → 375,13 ms` (`-19,2 %` Debug) sans perte de statistiques.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : W07 : passes répétées, Query complète et compteurs de tâches ; réduire coût principal si trace le confirme.
- Dépendances : PERF-001, HIST-001. Fichiers concernés : HistoryScreen ; HistorySummary ; HistoryProjectSummary ; TaskQueueScreen (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Snapshots de valeurs Sendable hors isolation SwiftData ; calculs annulables/générations ; cache invalidé par mutations/fuseau/jour ; requête/pagination seulement si besoin prouvé ; tous totaux/CSV complets.
- Validation : Comparer résultats stricts et performances avant/après, édition/import/cloud simultanés, minuit/DST ; trace SwiftUI aucun recalcul statistique par tick.

### PERF-004 — Déplacer les traitements JSON coûteux hors de l’UI

- Statut : Validé (02/12/2026, périmètre logiciel, benchmarks 50k 18,44 Mo Debug & Release ; recette CloudKit physique maintenue sous TEST-003) — comparaison binaire `UUID.isOrderedBefore` sans allocation `uuidString`, dictionnaires pré-dimensionnés et cache de titres dans `LocalBackup` et `CloudMerge` (`CloudMerge.merge` 50k `235,84 → 96,00 ms`, **`-59,3 %`**, 2,46× en Release), vérification préalable de la borne 20 Mio (`maxArchiveBytes`) avant allocation/décodage dans `LocalBackup.decode`, `CloudSyncService.readBaseline` et `BackupScreen`, déport complet de l’encodage/décodage/prévisualisation (`BackupScreen`) et des préparations/fusions iCloud (`CloudSyncService.PreparedSyncStep` + re-vérification avant mutation SwiftData) sur `Task.detached` hors `@MainActor`.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : W09 : jusqu’à 20 Mo et snapshots complets sur chemin principal ; réduire gel et allocations.
- Dépendances : PERF-001. Fichiers concernés : LocalBackup ; BackupScreen ; CloudSyncService ; CloudMerge (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Copie SwiftData dans son isolation, decode/encode/validation sur valeurs ; limite vérifiée avant allocation excessive ; génération et relecture du local avant mutation ; transaction isolée ; annulation sans effet partiel.
- Validation : Archives proches 20 Mo, invalides/corrompues, cancel, compte/intervalle/édition pendant attente ; comparer RAM/latence et octets/identités préservés.

### ARCH-003 — Durcir la concurrence là où les mesures le justifient

- Statut : Validé (02/12/2026, périmètre logiciel, diagnostics Xcode 0 + suites 137/137 SwiftPM & 268/268 Mac/iPad) — conformité `Sendable` ciblée sur les modèles de valeurs immuables (`RemoteSessionInbox`, `FocusPresentation`, `LocalBackup.ConflictPolicy`/`Conflict`/`Preview`, `PreparedSyncStep`, `CloudMerge`), capture de snapshots `Sendable` côté `@MainActor` (`BackupStore.snapshot(in:)`) sans jamais déplacer `ModelContext` entre actors, garde de génération/annulation sur les tâches asynchrones (`BackupScreen`, `CloudSyncService`, `AppSceneCoordinator`), et remplacement des attentes arbitraires dans les tests par vérifications déterministes.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : W12 : isolation Swift 5/minimal et effets imbriqués ; détecter les violations réelles progressivement.
- Dépendances : PERF-001, ARCH-001. Fichiers concernés : CloudSyncService ; ActiveSessionSync ; TimerSurfaces ; CalendarCoordinator ; tests (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : moyen. Coût de maintenance : moyen.
- Critères d’acceptation : Analyse ciblée diagnostics Sendable/actors et frontières ; réponses obsolètes rejetées ; sérialisation surfaces/cloud préservée ; remplacer attentes arbitraires des tests par signaux ; pas de migration Swift 6 globale par principe.
- Validation : Courses déterministes compte/consentement/upload/transition ; builds et diagnostics avant/après ; pas de déplacement de ModelContext entre actors.

## Phase 10 — Accessibilité et localisation

### A11Y-001 — Fermer AX5, contraste et navigation assistée

- Statut : **Implémenté — validations VoiceOver humaine, clavier matériel & appareil physique restantes** (02/12/2026) — `FocusPresentation.accessibleRemainingDescription` (arrondi à la minute pendant le décompte + `Moins d’une minute` évitant la saturation VoiceOver à 1 Hz, précision exacte au repos/pause), reflow adaptatif `AnyLayout` AX3–AX5 sans troncature ni chevauchement (`FocusScreen`, `TaskQueueScreen`, `HistoryScreen`, `SessionPreparationViews`), cibles tactiles iOS ≥ `44 pt` (`AevoraPlatformMetrics.minimumHitTarget`/`minControlHeight` sur brouillon, filtres/menus Historique et rangées de tâches), résolution logicielle de **B16** (`HistoryHeatmapListView` avec bascule `Par mois` / `Calendrier` + bordure de sélection et libellé `niveau X/4`), sémantiques VoiceOver localisées (cadran/stepper, `MacFocusReadout`, `MenuTimerView`, `MiniTimerView`, `ActiveSessionBar`, `AevoraLiveActivity`, `AevoraWidgets`), suppression des couleurs brutes restantes au profit des rôles `AevoraPalette`, garde `!isTaskFocused` sur `.escape` et ciblage iPad idiom sur `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` ; **277/277** Mac & iPad, **276/277** (`1` ignoré iPad-only) iPhone, **138/138** SwiftPM Debug/Release. Parcours VoiceOver vocal humain et clavier/appareil physiques restent ouverts avant `Validé`.
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : B02/B03/B16 : défauts établis, à corriger dès les lots concernés puis vérifier transversalement.
- Dépendances : TEST-001 (corrections minimales B02/B03/B16 immédiatement possibles ; revue transversale après les lots concernés). Fichiers concernés : TaskQueueScreen ; FocusScreen ; MenuTimerView ; HistoryScreen ; LiveActivity (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Reflow AX5 sans titres morcelés ni badges d'état/cycle tronqués (compositions multilignes/verticales préservant libellés et actions complètes) ; contraste ≥4,5:1 texte courant/3:1 grand et composants ; heatmap avec sélection liste/calendrier accessible, trait sélectionné et cible suffisante ; Island labels ; clavier complet.
- Validation : Ratios mesurés ; VoiceOver vocal physique, AX5 et fenêtre étroite ; pas de certification à partir d’une preview seule.

### A11Y-002 — Valider mouvement, transparence et préférences de présentation

- Statut : **Implémenté — matrice réglages système & contrôle physique humain restants** (02/12/2026) — replis opaques systématiques sous `accessibilityReduceTransparency || colorSchemeContrast == .increased` avec séparateur hairline sur `FocusScreen` (barres `.bar` + panneaux paysage), `TaskQueueScreen` (en-tête), `HistoryScreen` (`mobileNavigationRow`) et `.aevoraFloatingChrome` ; garde `accessibilityReduceMotion` supprimant `.contentTransition(.numericText())` sur `DurationDial`, `MacFocusControls`, `MenuTimerView`, `MiniTimerView` et `AevoraLiveActivity` ; remplacement des dernières teintes brutes (`.green`/`.red`/`.orange`/`.blue`/`.indigo`/`.accentColor`) dans `TaskQueueScreen`, `HistoryScreen`, `SettingsScreen`, `CloudSyncScreen` et `BackupScreen` par les jetons sémantiques `AevoraPalette` + préservation de `.aevoraSceneTheme` sur toutes scènes (`B18`). Validation interactive avec bascules OS réelles et contraste physique reste ouverte avant `Validé`.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Animations et matériaux inégalement adaptés : rendre tous états utilisables sans effets.
- Dépendances : A11Y-001, MAC-001. Fichiers concernés : DesignSystem ; mini-minuteur ; scènes ; TimerSurfaces (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Reduce Motion supprime mouvement non indispensable et transitions chiffres ; Reduce Transparency fond opaque ; contraste augmenté, focus visible et état non chromatique ; apparence cohérente B18.
- Validation : Matrice réglages système, clair/sombre, menu/Mini/Settings/Island ; captures comparatives et contrôle tactile/clavier.

### L10N-001 — Relire et valider les sept langues

- Statut : **Implémenté — relecture linguistique humaine & recette native restantes** (02/12/2026) — couverture intégrale des 7 langues (`fr`, `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`) sur les 5 catalogues `.xcstrings` (`0` clé manquante / `new`, `785` clés app dont `21` nouvelles Phase 10 + `46` widget) ; pluriels natifs `variations.plural` / `substitutions` remplaçant les libellés hybrides `conflit(s)`, `session(s)`, `réalisée(s) / prévue(s)` et la cellule/liste heatmap ; élimination des concaténations `+` fragiles (`FocusScreen`, `CloudSyncService`, `CalendarCoordinator`, `AppSceneCoordinator`, `TimerRuntime`) ; propagation `.locale(locale)` et `bundle: Bundle.aevoraLocalized(for: locale)` dans `HistoryScreen`, `DurationDial`, `MenuDailySummary`, `SettingsScreen`, `BackupScreen`, `AevoraLiveActivity` et `AevoraWidgets` ; vérification automatisée `LocalizationTests` (pluriels, anti-saturation 1 Hz, titres allemands longs, diacritiques vietnamiens et sinogrammes non traduits). Relecture humaine par locuteurs et parcours physiques complets restent ouverts avant `Validé`.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Anciennes phases limitées à quatre langues et traduction machine ; préserver sept langues réelles.
- Dépendances : IOS-002, IPAD-002, SYS-003. Fichiers concernés : Cinq catalogues xcstrings ; toutes chaînes et accessibilité (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : fr source ; en/vi/es/nl/de/zh-Hans complets ; aucun mélange involontaire de langues (zéro libellé hybride fr/en) et utilisation systématique des mécanismes `.xcstrings` en production ; pluriels, durées/dates/heures et recherche ; glossaire suspendre/conserver/abandonner ; relecture humaine distinguée de compilation.
- Validation : LocalizationTests, ressources dans app/extension ; parcours allemand/chinois/vietnamien et chaînes longues ; inventaire aucune clé nouvelle non traduite.

## Phase 11 — Qualité et intégrations réelles

### TEST-004 — Recetter cycle de vie, données et restauration

- Statut : **Implémenté — reprise physique après veille/arrêt forcé et recettes multi-fenêtres interactives restantes** (02/12/2026). Couverture automatisée ajoutée (`Phase11ResilienceAndEnduranceTests`, `AevoraUITests`, correctif `AevoraApp.isolatedDefaults` sur `migrateAutoStart`) : dérive horloge −4 h + veille 72 h, transitions DST Europe/Paris (23 h / 25 h) et changement de fuseau, report de recommandation + `autoStartFocus`, journal `FocusCommandLedger` borné à 64 entrées, migration SQLite sur disque `PomodoroSchemaV1` → `V2` + erreur d’ouverture sans perte d’octets, rejet JSON > 20 Mio et références orphelines, export CSV intégral (> 250 sessions, protection anti-formules) sans corbeille, détection de modification concurrente et reprise UI `pendingCompletion` (`testPendingCompletionSaveErrorAndRetryRecovery`, `AEVORA_FAIL_SAVE_ATTEMPTS=1`). Campagne physique consolidée dans `VALIDATION.md` avant passage en `Validé`.
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : Préserver les 25 invariants pendant la transformation et vérifier les protections sur produit réel.
- Dépendances : CORE-001, CORE-002, PERF-004. Fichiers concernés : TimerSessionModel ; Runtime ; AppPersistence ; LocalBackup ; OrganizationModels ; vues données (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Migrations depuis stockage historique ; erreurs disque et réessai ; fermeture fenêtre vs quitter/veille/relance après échéance ; interruption et auto-start ; JSON base vide/remplie/conflits/annulation multi-fenêtre ; identité et totaux conservés.
- Validation : Appareil pour reprise ; sessions synthétiques ; non-régression unités Swift Testing + parcours réels ; pas de rollback global ni suppression du stockage.

### TEST-005 — Valider EventKit, notifications et commandes système physiques

- Statut : **Implémenté — validations physiques sur produits signés (EventKit 2 calendriers, notifications/sons, Dynamic Island/Widgets/Control Center/Siri/Spotlight/Handoff/Focus Filter) restantes** (02/12/2026). Couture injectable `CalendarStoreProviding` (`CalendarManager.swift`) + correctif `loadIfAuthorized()` réinitialisant `errorMessage` après octroi dans Réglages, couverture `CalendarResilienceTests` (10 tests) + `SpotlightIndexerTests` (refus/restriction/`writeOnly` sans blocage, déduplication sans suppression d’événement tiers, calendrier manquant/lecture seule, révocation + file d’attente et purge au rétablissement, notes externes vs suppression externe, annulation pendant autorisation, identifiant `nil`/erreur, validation/`busy` `AevoraCommands` & `FocusSelectionCommands`, nettoyage `AppSceneCoordinator`) et `NotificationTone` WAV/cible non inscriptible. Campagne physique exécutable consignée dans `VALIDATION.md` avant passage en `Validé`.
- Priorité : P1. Plateforme : Mac + iPhone.
- Objectif / contexte : B12/V01 : marqueur et recherche de −60 s à +4 h insuffisamment recettés ; aucun service facultatif ne doit bloquer le minuteur.
- Dépendances : ARCH-001, SYS-003, IOS-003. Fichiers concernés : CalendarCoordinator ; CalendarManager ; NotificationManager ; NotificationTone ; surfaces/Intents (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Refus/révocation/reprise, événement déplacé/notes modifiées/longue suspension, crash avant acquittement ; diagnostic et déduplication fiables sans supprimer événement tiers ; notifications/aperçu/sons/silence ; Siri/widget/Activity verrouillée.
- Validation : Produits signés, deux calendriers de test, arrière-plan/arrêt forcé/latence ; appareil pour permission et livraison ; documenter chaque limite API.

### TEST-006 — Automatiser les parcours critiques et l’endurance

- Statut : **En cours — cible `AevoraUITests` multiplateforme (2/2 vertes Mac/iPad/iPhone) & endurance déterministe 200 cycles + 0 fuite de rétention vertes ; endurance physique multi-heures et autonomie batterie ouvertes** (02/12/2026). Cible `AevoraUITests` (`AevoraUITests/AevoraUITests.swift`, schéma `Aevora.xcscheme`) isolée (`AEVORA_ISOLATED_VALIDATION_DIR` / `AEVORA_ISOLATED_DEFAULTS_SUITE` / `AEVORA_FAIL_SAVE_ATTEMPTS`) validée sur `My Mac`, `iPad Pro 13-inch (M5)` et `iPhone 18 Pro` (`testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow`, `testPendingCompletionSaveErrorAndRetryRecovery`). Endurance déterministe 200 cycles avec suspension/reprise/`+5 min`, panne disque injectée tous les 7 cycles (`pendingCompletion` → réessai sans doublon), 50 évaluations `BackupStore` et désallocation vérifiée (`weakModel == nil`, `weakRuntime == nil`, `weakCoordinator == nil`, `weakSceneCoordinator == nil`). Campagne physique multi-heures & énergie consignée dans `VALIDATION.md` (sans extrapolation depuis les tests accélérés).
- Priorité : P2. Plateforme : Mac/iOS/iPadOS.
- Objectif / contexte : W04 : pas de tests UI existants ; protéger les quelques parcours stables et le fonctionnement prolongé.
- Dépendances : MENU-002, IOS-002, IPAD-002. Fichiers concernés : AevoraTests ; future cible UI si justifiée ; VALIDATION (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : moyen. Impact utilisateur : élevé. Coût de maintenance : élevé.
- Critères d’acceptation : XCUIAutomation isolée pour préparer/démarrer/suspendre/conserver/retry/corbeille ; cible UI seulement si nécessaire et autorisée par tâche ; plusieurs heures actif/repos, réseau dégradé ; aucune fuite/croissance continue au-delà budget PERF-001.
- Validation : Exécution répétée réellement réussie, pas seulement tests écrits ; hôte synthétique ; rapports durée/réveils/RAM et compteurs fin uniques.

## Phase 12 — Final Polish

### POLISH-001 — Achever cohérence visuelle et micro-interactions

- Statut : **Implémenté — revue globale technique, fonctionnelle et artistique livrée (`cf60171`, `1c7121b`) ; campagne physique `R1`–`R7` & relecture humaine restantes** (02/12/2026 — voir [PHASE12_ULTIMATE_QUALITY_REVIEW.md](Archives/PHASE12_ULTIMATE_QUALITY_REVIEW.md)).
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Finaliser l’exécution premium après correction fonctionnelle.
- Dépendances : A11Y-002, L10N-001, TEST-004, TEST-005. Fichiers concernés : Toutes présentations et DESIGN_SYSTEM (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Captures avant/après par état ; alignements/densité/états vides/erreurs/confirmations cohérents ; pas de dégradé permanent ; démarrage immédiat ; options avancées progressives ; aucune régression des cibles et du clavier.
- Validation : Recette croisée Mac/iPhone/iPad, clair/sombre et réglages accessibles ; revue qualité selon grille DESIGN_SYSTEM.

### POLISH-002 — Créer un accueil guidé facultatif et des explications exactes

- Statut : **Implémenté — accueil guidé `OnboardingGuideView`, cartes CSV/JSON & iCloud/projection et aide `B09` testés en 7 langues (`c79e253`) ; validation physique `R4`/`R6` & relecture `R7` restantes** (02/12/2026 — voir [PHASE12_ULTIMATE_QUALITY_REVIEW.md](Archives/PHASE12_ULTIMATE_QUALITY_REVIEW.md)).
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Aide actuelle sans onboarding : guider sans retarder le premier focus ni exiger des permissions.
- Dépendances : POLISH-001. Fichiers concernés : SettingsScreen ; FocusScreen ; CloudSyncScreen ; BackupScreen (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : faible. Impact utilisateur : moyen. Coût de maintenance : faible.
- Critères d’acceptation : Premier écran permet Démarrer ; guide ignorable/rejouable ; choix facultatifs présentés au besoin ; CSV vs JSON, archive vs projection, titre privé et limites arrêt forcé expliqués ; B09 clos par texte testé.
- Validation : Installation neuve et préférences existantes, refus de toutes permissions, VoiceOver et sept langues ; aucune valeur enregistrée écrasée.

## Phase 13 — Release Readiness

### RELEASE-001 — Préparer le candidat distribuable sans le publier

- Statut : En cours — gel fonctionnel local acté (`054a389`, `f8e4963`), fusion fast-forward `transform/quiet-sophistication` (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) → `main` effectuée, vérifications visuelles serveur du 03/12/2026 enregistrées (`CI-001`, `VERSION-001` → `3.0 (10)`, schéma CloudKit Production `PomodoroArchive`/`AevoraActiveSession`/`Users`) et préflight `--dry-run --build 10 3.0` prêt sur `main` ; version locale `2.0 (4)` conservée ; restent campagne physique `R1`–`R7` (dont transport CloudKit 2 appareils) et livraison autorisée.
- Priorité : P1. Plateforme : Toutes.
- Objectif / contexte : Distinguer preuve de build et archive installable ; aucun canal public certifié actuellement.
- Dépendances : POLISH-002, TEST-006, TEST-003. Fichiers concernés : Configuration en revue ; PrivacyInfo ; LOCAL_DEVELOPMENT ; métadonnées/captures (symboles exacts à relire au début du lot).
- Complexité : élevé. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Support OS effectif vérifié, archive Release app/widget signée, droits/profils/dSYM/privacy et ressources langues ; mise à jour sans perte ; notes/limites et captures réelles ; pas d’annonce intégration non prouvée.
- Validation : BuildProject et suites finales, parité, codesign/archive/export autorisés dans future mission ; revue App Store Connect et labels accessibilité fondés sur preuves.

### RELEASE-002 — Faire la revue go/no-go et exécuter seulement la livraison autorisée

- Statut : À faire.
- Priorité : P2. Plateforme : Toutes.
- Objectif / contexte : Le tag déclenche Xcode Cloud ; éviter une livraison implicite ou une confusion entre upload et installation.
- Dépendances : RELEASE-001, CI-001, CI-002, VERSION-001. Fichiers concernés : VALIDATION ; CURRENT_STATE ; TRANSFORMATION_PROGRESS ; scripts/release-testflight.sh en revue (symboles exacts à relire au début du lot).
- Complexité : moyen. Risque : élevé. Impact utilisateur : élevé. Coût de maintenance : moyen.
- Critères d’acceptation : Dossier de revue complet, risques acceptés explicitement ; autorisation de canal avant git release/tag/upload ; autorisation séparée schéma Production/App Store ; traitement et installation vérifiés après envoi.
- Validation : Avant autorisation : revue documentaire seulement ; après : archive/installation TestFlight et conservation données ; statut Bloqué si prérequis manque, aucune publication supposée.

### CI-002 — Durcir le script de release existant sans pipeline concurrent

- Statut : Implémenté — validation script/dépôt temporaire isolé exécutée (13/13 scénarios verts), documentation `Next Build Number` réconciliée dans `RELEASE_WORKFLOW.md` et préflight `--dry-run --build 10 3.0` vérifié sur `main` propre et synchronisé (03/12/2026 ; aucune distribution réelle ni modification serveur). Priorité : P2. Plateforme : macOS/iOS, infrastructure partagée.
- Objectif / contexte : Script hérité sans tests locaux intégrés, message ancien et refs distantes/push partiel non sécurisés.
- Dépendances : CI-001, VERSION-001. Fichiers concernés : scripts/release-testflight.sh ; RELEASE_WORKFLOW.
- Complexité : moyenne. Risque : moyen. Impact : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Conventional Commit de release ; vérifier remote/tags/version cohérente ; stratégie de push partiel ou atomique explicitée ; autorisation externe conservée ; dry-run sans effet ; aucune modification signature.
- Validation : Tests dans dépôt temporaire avec remote isolé : arbre sale/tag existant/collision/push refusé/échec partiel ; aucune distribution réelle pour tester.

### TESTFLIGHT-001 — Prouver la livraison autorisée et la récupération

- Statut : À faire. Priorité : P1. Plateforme : macOS/iOS, infrastructure partagée.
- Objectif / contexte : Tag poussé ne prouve pas build traité/disponible ; vérifier le vrai parcours bout en bout.
- Dépendances : RELEASE-002. Fichiers concernés : RELEASE_WORKFLOW ; VALIDATION ; Xcode Cloud/ASC.
- Complexité : moyenne. Risque : moyen. Impact : élevé. Coût de maintenance : faible.
- Critères d’acceptation : Jalon/canal autorisés, tests bloquants, archive signée, versions effectives, réception/traitement/groupe/installation ; incidents consignés et réessais sans tag réécrit ; Mac non annoncé distribué sans archive propre.
- Validation : Lors prochaine release seulement : run Cloud URL/SHA/numéro, ASC TestFlight, installation sans désinstallation et conservation données ; simulation d’incident isolée pour scripts.

## Future Backlog

Hors chemin critique premium. Statut Reporté = intérêt conservé, aucun engagement d’implémentation ; la prochaine étude doit décider de poursuivre ou abandonner avec justification.

### FUT-001 — Flow Mode autonome

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : Mode métier nouveau : bénéfice à confirmer, distinct de l’immersion existante ; définir arrêt/segments/fin avant prototype.
- Dépendances : CORE-001. Fichiers concernés : TimerSessionModel ; snapshot ; cycles, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-002 — Chronomètre libre montant

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : Étude séparée du Flow ; reprise/plafonds/arrondi/cycles/export et migration explicites ; une session sans tâche existe déjà.
- Dépendances : FUT-001. Fichiers concernés : TimerSessionModel ; historique, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-003 — Contrôle distant acquitté

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : Ancien C-08 : commandID, état attendu, propriétaire seul exécutant, refus/timeout/rejeu ; aucun succès anticipé.
- Dépendances : SYS-001, ARCH-001. Fichiers concernés : ActiveSessionSync ; protocole, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-004 — Transfert explicite de session

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : Ancien C-09 : protocole d’exclusivité et reprise après panne à chaque étape ; jamais deux propriétaires actifs, pas de prise de contrôle hors ligne.
- Dépendances : FUT-003. Fichiers concernés : ACTIVE_SESSION_PROTOCOL ; runtime, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-005 — Planification intelligente et Calendrier avancé

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : K-01…K-06 : ledger/reprise, calendrier dédié/configuration, rédacteur unique multi-appareils, disponibilité/planification et segments réels ; étudier séparément sans inventer segments historiques.
- Dépendances : TEST-005. Fichiers concernés : CalendarCoordinator ; modèles futurs, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-006 — Apple Watch et commandes compagnon

- Statut : Reporté. Priorité : P3. Plateforme : watchOS/iOS, support non décidé.
- Objectif / contexte : Ancien A-06/A-07 : évaluer Smart Stack/Live Activity avant nouvelle app ; budget batterie, portée et responsabilité de support ; aucun moteur indépendant.
- Dépendances : SYS-002, FUT-003. Fichiers concernés : Surfaces existantes puis cible éventuelle, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-007 — Sauvegarde étendue et préférences/profils cloud

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : V07/C-03…C-06 : format versionné, profils/épingles/objectifs/repos explicites, liste blanche préférences, versions privées/rétention et parcours récupération ; aucun élargissement JSON v1 implicite.
- Dépendances : TEST-003, TEST-004. Fichiers concernés : LocalBackup ; CloudMerge ; SessionPreparation, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-008 — Effacement définitif et politique de rétention

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : V08 : étude sécurité/confidentialité distincte, suppression propagée/tombstones/anciens clients/sauvegardes et confirmations ; pas de purge automatique de la corbeille actuelle.
- Dépendances : TEST-003, TEST-004. Fichiers concernés : OrganizationModels ; backup ; cloud, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-009 — Transport cloud incrémental et contrat de surface mutualisé

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : C-10/W13 : deux décisions séparées à réévaluer seulement si coût mesuré ; CI de parité suffisante aujourd’hui, pas de nouveau package pour supprimer une copie.
- Dépendances : PERF-001, TEST-003. Fichiers concernés : CloudSyncService ; snapshots ; CI, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

### FUT-010 — Repère de reprise et observations personnelles

- Statut : Reporté. Priorité : P3. Plateforme : Mac/iOS/iPadOS selon étude.
- Objectif / contexte : F-05/S-07 : note locale facultative avec politique de rétention ; insights explicables sans scores ni séries imposées ; abandonner si redondants avec rythmes existants.
- Dépendances : HIST-001. Fichiers concernés : SessionPreparation ; HistorySummary, à vérifier avant étude.
- Complexité : élevée. Risque : élevé. Impact : à confirmer. Coût de maintenance : élevé.
- Critères d’acceptation de l’étude : besoin distinct établi, alternatives existantes examinées, contrats/migrations/coût/support explicités ; décision documentée avant code.
- Validation : prototype isolé et scénarios de panne si retenu ; aucune mutation de donnée ni schéma dans la présente mission.

## Registre des problèmes B01–B18

Référence : audit du 30/11, section P. **Tous ouverts** : aucune correction pendant la consolidation. « Code relu » confirme un mécanisme, pas sa reproduction en conditions réelles. « Historique » conserve la preuve de l’audit sans prétendre avoir rerendu la preview ou refait la mesure. Gravités reprises sauf requalification future fondée sur reproduction. Les dépendances de la tâche cible s’appliquent au problème ; la colonne précise le prérequis déterminant.

| Origine / gravité / plateforme | Constat et preuve | Fichiers / symboles | Dépendance → tâche / phase | Correction prévue | Tests et acceptation de clôture |
| --- | --- | --- | --- | --- | --- |
| B01 · P1 · toutes | **Résolu (`CORE-001`)** — `breakTotalSeconds: Int?` additif dans `TimerSnapshot` format 4 et dénominateur stable vérifiés | F/TimerSessionModel.intervalProgress, currentBreakTotalSeconds, TimerSnapshot | TEST-001 → CORE-001 / 02 | Dénominateur stable, compatible format 4 et anciens snapshots | Pause 10 min, 480 s restantes : 0,8 après relance ; courte/longue/recommandée/suspendue ; pas de changement temps acquis |
| B02 · P1 · toutes | Implémenté (01/12 puis 02/12/2026, `TASK-001`/`A11Y-001`) — reflow `AnyLayout` AX3–AX5, boutons de réorganisation empilés, cibles ≥ 44 pt et progression pluralisée sur `TaskQueueScreen` ; VoiceOver humain & appareil physique restants | F/TaskQueueScreen.taskRow | DS-003 → TASK-001, A11Y-001 / 05 puis 10 | Reflow vertical et actions séparées si largeur insuffisante | AX5 étroit/large, titres longs, cible Préparer et menu accessibles ; aucune fragmentation artificielle |
| B03 · P1 · toutes | Implémenté (30/11 puis 02/12/2026, `DS-001`/`A11Y-001`) — `AevoraPaletteSpec` vérifié WCAG AA (`DesignSystemTests`), suppression des teintes brutes résiduelles et replis opaques `increasedContrast` ; contrôle physique clair/sombre/augmenté restant | F/FocusScreen presets ; TaskQueueScreen.filterChip ; AccentColor | DS-001 / 03 | Variante sémantique contrastée sans remplacer l’identité bleue | Mesurer texte courant ≥4,5:1, grand ≥3:1, composants ≥3:1 ; clair/sombre/augmenté et matériaux |
| B04 · P1 · Mac/iOS | Absence de preuve opérationnelle : transport simulé ≠ CloudKit signé ; pas un bug serveur démontré | S/ActiveSessionSync ; ActiveSessionCloudTransport | TEST-003 → SYS-001 / 01 et 08 | Recette signée, communication de maturité honnête | Deux appareils/deux sens, pause/fin/offline/compte/consentement ; schéma exact et aucun historique lecteur |
| B05 · P2 · toutes | Code uncertain et inbox relu : doublons ne renouvellent pas receivedAt ; limite conforme au protocole | S/ActiveSessionProjection ; F/RemoteSessionView | ARCH-002, TEST-003 → SYS-001 / 08 | Séparer consultation serveur et confirmation propriétaire dans le vocabulaire ; toute modification de seuil/protocole étudiée | Polls identiques restent sans preuve de vie ; longs focus/pauses et dérive horloge ; ne jamais prendre propriété sur timeout |
| B06 · P2 · toutes | Résolu (02/12/2026, `PERF-002`) — `ActiveSessionSync.shouldPoll`, `isPollingActive` et `reconcilePolling()` n’installent la boucle que si le consentement est actif ou qu’un tombstone reste à acquitter (backoff 30–300 s), avec arrêt immédiat au opt-out | S/ActiveSessionSync (`shouldPoll`, `isPollingActive`, `reconcilePolling`) | PERF-001 → PERF-002 / 09 | Vie de boucle selon consentement ou tombstone restant | Validé : `ActiveSessionSyncTests` (opt-out sans polling, retry tombstone puis arrêt, retrait pendant fetch) + 137/137 SwiftPM, 268/268 Mac & iPad |
| B07 · P2 · iOS | sensoryFeedback relu indépendant du réglage tactile de fin ; intention produit à clarifier | F/DurationDial ; ContentView ; SettingsScreen | IOS-001 → IOS-003 / 06 | Sémantique et préférence explicites, migration respectueuse | On/off cadran/fin, matériel/système et absence double feedback ; recette tactile physique |
| B08 · P2 · iOS | activityTint relu : tout isRunning bleu, même récupération ; app verte | W/AevoraLiveActivity.activityTint | DS-001 → SYS-002 / 03 et 08 | Palette d’état sémantique commune | Toutes régions, repos/stale/suspension ; pause verte et symbole feuille ; contrastes mesurés |
| B09 · P2 · toutes | **Implémenté (`SYS-003`, `POLISH-002`)** — aide différenciée iOS/macOS, confidentialité & arrêt forcé vérifiés en 7 langues (`R4`/`R6` restants) | R/SettingsScreen widgets ; W/AevoraWidgets | SYS-003 → MAC-003, POLISH-002 / 05, 08, 12 | Texte distinguant plateforme, action directe et ouverture | Alignement aide/comportement physiquement validé ; sept langues ; aucune promesse background permanente |
| B10 · P1 · toutes | **Résolu logiciel (`CORE-002`)** — attribution atomique `OrganizationStore.prepareAndCaptureFocusStart` avant activation sur toutes surfaces | ContentView.toggleTimer ; FocusSelectionCommands.start ; CalendarCoordinator auto-start | TEST-001 → CORE-002 / 02 | Départ et attribution cohérents avec récupération durable | Save injecté en échec, crash, task supprimée, UI/Intent/auto-start ; attribution attendue et identité garanties |
| B11 · P2 · système iOS | **Résolu logiciel (`ARCH-001`, `SYS-003`)** — `FocusCommandLedger` borné + `commandToken` anti-rejeu ; `R4` matériel restant | Deux TimerSurfaceSnapshot ; AevoraApp bridge ; Intents | CORE-002 → ARCH-001, SYS-003 / 02 et 08 | Commandes explicites, état attendu et stratégie de déduplication | Rejeu, ordre inversé, réponse perdue, intervalle remplacé, cold start ; un seul effet attendu |
| B12 · P2 · toutes | **Implémenté logiciel (`TEST-005`)** — `CalendarResilienceTests` (10 tests) + `CalendarStoreProviding` ; recette 2 calendriers `R3` restante | S/CalendarCoordinator création ; CalendarManager recherche | ARCH-001 → TEST-005 / 11 | D’abord reproduire déplacements/notes/longues suspensions ; diagnostics/réessai, ledger seulement si besoin prouvé | Calendriers synthétiques, crash après écriture, révocation, événement tiers ; aucune suppression arbitraire ni doublon silencieux |
| B13 · P2 · toutes | **Implémenté (`SYS-004`)** — `SpotlightIndexDiagnostics` + opt-out atomique + `SpotlightIndexerTests` ; index OS `R5` restant | S/SpotlightIndexer refresh/replace | ARCH-002 → SYS-004 / 08 | Diagnostic facultatif et retry observable, confidentialité intacte | Erreurs injectées + index réel ; opt-out en vol purge ; minuteur indépendant |
| B14 · P2 · toutes | **Résolu (`HIST-001`)** — sections extraites (`HistoryProjectSummary`, `HistorySummary`), preview isolée fonctionnelle | H/HistoryScreen body/sections/preview | MAC-002 → HIST-001 / 05 | Extraire sections cohérentes, calculs distincts ; pas découpage par longueur | Preview représentative puis build ; mêmes agrégats et interactions ; aucune complexité générique déplacée sans gain |
| B15 · P2 · Mac | Résolu (02/12/2026, `PERF-002`) — `MenuTimerView`, `MacTimerCommands`, `MiniTimerView` utilisent `FocusPresentation.coarse(...)` hors tick 1 Hz ; les `TimelineView` restants (`DurationDial`, `FocusScreen.LiveFocusProgressTrack`, `ActiveSessionBar`, `MiniTimerView`) sont strictement conditionnels à l’état actif visible et les mutations `@Observable` 1 Hz de `TimerSessionModel` sont supprimées (`liveDisplayedSeconds`) | F/MenuTimerView, DurationDial, FocusScreen, ContentView, TimerSessionModel ; S/FocusPresentation | PERF-001 → MENU-002, PERF-002 / 04 puis 09 | Timeline conditionnelle, pas refonte du libellé déjà sobre | Validé : trace `xctrace` Mac (`idle` 0 mise à jour SwiftUI ; actif `-96,3 %` mises à jour SwiftUI / `-79,4 %` CPU MT) + 268/268 Mac & iPad |
| B16 · P2 · toutes | Implémenté (02/12/2026, `A11Y-001`) — bascule `Par mois` / `Calendrier` (`HistoryHeatmapListView`) iOS & macOS, bordure nette sur la cellule sélectionnée, valeur VO `niveau X/4` et cibles iOS `44 pt` ; VoiceOver humain physique restant | H/HistoryScreen.heatmapSection | HIST-001 → A11Y-001 / 10 | Alternative liste/calendrier, navigation accessible et état sélectionné | Sélection jour au clavier/tactile/VoiceOver, cible alternative 44 pt iOS ; dates et valeurs exactes |
| B17 · P2 · toutes | Résolu (30/11/2026, `CORE-003`) — politique commune `TitleValidation` (32 768 octets UTF-8) partagée entre UI, `OrganizationStore`, `CalendarCoordinator`, `Intents` et `LocalBackup`, avec erreur inline sans perte de brouillon ni troncature destructive et lecture/correction des anciens titres longs conservées | F/TaskQueueScreen, FocusScreen, SessionPreparationViews ; H/HistoryScreen ; S/TitleValidation, LocalBackup, CalendarCoordinator, Intents | TEST-001 → CORE-003 / 02 | Validation commune UTF-8, anciens titres conservés | Validé : borne ±1 octet (ASCII, accents, CJK, emoji), collage 100k, profils, épingles, import/export, UI/Intent ; 116/116 SwiftPM, 182/182 Mac & iOS |
| B18 · P2 · Mac | Implémenté (02/12/2026, `DS-001`/`MAC-003`/`A11Y-002`) — `.aevoraSceneTheme(appearanceMode:)` propagé sur fenêtre, menu, Mini et Settings + replis opaques `reduceTransparency`/`increasedContrast` ; contrôle multi-fenêtre physique restant | ContentView ; AevoraApp ; MenuTimerView ; future Settings | DS-001 → MAC-003, A11Y-002 / 03, 05, 10 | Politique de thème aux scènes, même préférence | Système/clair/sombre, principal/menu/Mini/Settings et multi-fenêtre ; aucun choix enregistré écrasé |

## Traçabilité des 25 invariants T

Contrats permanents dans AGENTS ; chaque tâche affectant un invariant doit ajouter la preuve appropriée dans VALIDATION. Cette matrice attribue un gardien de non-régression, elle ne marque pas les invariants comme nouvellement testés.

| Audit T | Invariant à préserver | Tâches gardiennes / preuve attendue |
| --- | --- | --- |
| T01 | Moteur partagé et runtime hors fenêtres | ARCH-001, TEST-004 : fin unique fenêtre fermée |
| T02 | Échéance souveraine | CORE-001, TEST-004 : retard et relance |
| T03 | Suspensions hors temps concentré | ARCH-001, TEST-004 : segments/arrondi |
| T04 | Conserver arrondi ; abandon sans historique | ARCH-001, MENU-002, TEST-004 |
| T05 | Identité de fin stable jusqu’au save réussi | CORE-002, ARCH-001, TEST-004 : retry/crash |
| T06 | Snapshots et préférences historiques compatibles | CORE-001, MAC-003, TEST-004 : anciens formats |
| T07 | Migration SwiftData additive | CORE-002, TEST-004 : base historique |
| T08 | Jamais effacer après erreur d’ouverture | TEST-004 : erreur/réessai mêmes données |
| T09 | Attribution capturée au départ | CORE-002 : échec à chaque frontière |
| T10 | Renommer sans réécrire le passé | TASK-001, HIST-001, TEST-004 |
| T11 | Corbeille hors stats/CSV/suggestions | HIST-001, PERF-003, TEST-004 |
| T12 | Totaux hors limite d’affichage | HIST-001, PERF-003 : CSV complet |
| T13 | Calendrier local, durée attribuée au départ | HIST-001, PERF-003 : DST/minuit/année |
| T14 | CSV échappé et anti-formules | HIST-001, PERF-003, TEST-004 |
| T15 | JSON prévisualisé avec contrôle de changement | PERF-004, TEST-004 : multi-fenêtre |
| T16 | Cloud trois versions, conflits explicites | TEST-003, PERF-004 : réseau concurrent |
| T17 | Archive et projection distinctes | SYS-001, TEST-003 : contrats séparés |
| T18 | Widgets et lecteur sans moteur | SYS-001, SYS-003 : pas d’écriture distante |
| T19 | Titres privés par défaut | DS-001, SYS-002, SYS-003, TEST-005 |
| T20 | Notifications/Calendrier facultatifs | POLISH-002, TEST-005 : refus sans blocage |
| T21 | Auto-start après sauvegarde uniquement | ARCH-001, MENU-002, TEST-004 |
| T22 | Profils appliqués explicitement | MENU-001, IOS-001, SYS-003 |
| T23 | Préparer sans démarrer | TASK-001, MENU-001, IOS-002 |
| T24 | Menu/Mini/contrôles déjà existants | MENU-001/002, MAC-001, SYS-003 : perfectionnement |
| T25 | Aucune gamification imposée | DS-001, HIST-001, POLISH-001 : revue produit |

## Traçabilité des recommandations U, V, W

IDs sans tiret = audit 30/11, à ne pas confondre avec les IDs historiques de l’ancienne roadmap. « Fusionnée » signifie intégrée à l’unité de travail citée, pas rejetée. Aucune recommandation déclarée résolue pendant la consolidation.

| Origine | Disposition | Destination / justification |
| --- | --- | --- |
| U01 | Intégrée | DS-001 tokens sémantiques |
| U02 | Fusionnée | TASK-001 + A11Y-001, reflow B02 |
| U03 | Intégrée | HIST-001 Bilan/Sessions |
| U04 | Intégrée | MENU-001 + MENU-002 |
| U05 | Intégrée | MAC-002 + IPAD-001 |
| U06 | Fusionnée | A11Y-001, B16 |
| U07 | Fusionnée | ARCH-002 + DS-001 |
| U08 | Intégrée | DS-002 ; icône préservée, pas d’asset refait sans besoin |
| U09 | Intégrée | SYS-001, carte distante synthétique |
| U10 | Intégrée | MAC-003 scène Settings |
| V01 | Intégrée | TEST-003/004/005 et SYS-001/003/004, recettes signées |
| V02 | Fusionnée | MENU-001/002 avec U04 |
| V03 | Intégrée | TASK-001 recherche, IOS-002 adaptation |
| V04 | Fusionnée | TASK-001 détail projet/tâche |
| V05 | Intégrée | HIST-001 année navigable |
| V06 | Intégrée sous condition | SYS-002, identité sûre des pauses avant contrôle |
| V07 | Reportée | FUT-007, nouveau contrat de sauvegarde séparé |
| V08 | Reportée | FUT-008, protocole suppression nécessaire |
| V09 | À étudier | MAC-004 option globale opt-in |
| V10 | Reportée | FUT-001/002, modes métier distincts à confirmer |
| W01 | Fusionnée | CORE-001 avec B01 |
| W02 | Intégrée | ARCH-001 commandes |
| W03 | Intégrée | CORE-002 attribution |
| W04 | Intégrée | TEST-006 UI ciblée |
| W05 | Intégrée | PERF-001 profilage réel |
| W06 | Fusionnée | HIST-001 avec U03/B14 |
| W07 | Intégrée après mesures | PERF-003 valeurs immuables, isolation préservée |
| W08 | Intégrée | PERF-002, B06/B15 et projection suspendue |
| W09 | Intégrée après mesures | PERF-004 JSON |
| W10 | Intégrée | SYS-004 + TEST-005 diagnostics facultatifs |
| W11 | Fusionnée | ARCH-001 + SYS-003 avec B11 |
| W12 | Intégrée progressivement | ARCH-003 ; migration Swift 6 intégrale écartée faute de bénéfice démontré |
| W13 | Reportée | FUT-009 ; CI de parité conservée, package supplémentaire non justifié |

## Arbitrages produit et technique

Conserver sans reconstruction : moteur/machine à états, runtime, migrations, fins idempotentes, profils/cycles/immersion, sauvegarde/fusion et calculs historiques. Perfectionner présentations, navigation, commandes et intégrations déjà codées. Corriger B01/B02/B03/B08/B09/B15/B16/B18 ; sécuriser/reproduire les risques B10/B11/B12/B17 ; mesurer B06 et les coûts ; valider B04 et les intégrations. B05 demande une décision de sémantique, B07 une décision de préférence, B13 des diagnostics et B14 un meilleur découpage vérifié.

Étudier séparément les options Mac (MAC-004), protocoles cloud/Watch/Flow/planification/purge (Future Backlog). Écarter pour ce programme : reconstruction du moteur, seconde machine de présentation persistée, duplication Mac/iOS des services, migration Swift 6 globale « pour moderniser », package pour chaque dossier, gamification obligatoire, nouveau gestionnaire de projets généraliste. Réévaluer seulement sur problème et bénéfice démontrés.

## Chaînes de dépendances et risques

- TEST-001 → CORE-002 → ARCH-001 → MENU-001 → MENU-002 : attribution sûre avant multiplication des départs.
- ARCH-002 → DS-001 → DS-002/003 → refontes : vocabulaire et états stables avant propagation graphique.
- TEST-003 → SYS-001 : capacité signée/convergence avant promesse distante ; les refontes locales peuvent continuer sans schéma Production.
- TEST-001 → mesures initiales PERF-001 dès la baseline, avec TEST-002 en parallèle → PERF-003/004 : mesures avant calculs/requêtes/JSON ; PERF-002 protège tombstones et changements d’état.
- TEST-004/005/006 + accessibilité/localisation → POLISH → RELEASE : critères par périmètre, puis autorisation explicite de livraison.

Risques majeurs : attribution non atomique, rejeu d’effet, changement accidentel d’un contrat v4/v1/V1/V2, fausse preuve de vie distante, suppression de tombstone, fuite de titre, perte de brouillon/fin entre fenêtres, cache statistique périmé après import/fuseau, capacité Production supposée d’après Development. Mesures et tests ciblés précèdent chaque changement ; aucun nettoyage de données pour réparer un environnement.

## Correspondance de l’ancienne roadmap

Les statuts historiques ne sont pas réutilisés automatiquement. Cette table conserve les intentions sans recréer les fonctionnalités déjà codées. Les lignes d’origine et leurs critères restent intégralement dans l’archive.

| Ancien ID | Décision / nouvelle destination |
| --- | --- |
| D-01 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| D-02 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| D-06 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| D-07 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| V-01 | TEST-004 cycle de vie réel. |
| V-02 | TEST-004 erreur disque et réessai. |
| V-05 | TEST-004 import/conflit/annulation UI. |
| B-01 | Signature Development acquise historiquement ; recettes TEST-003/005 restent ouvertes (distinct de B01). |
| D-03 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| D-04 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| D-08 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| T-01 | PERF-001/002/003, TEST-006 et POLISH-002 : mesures, prévention et diagnostic existant à perfectionner. |
| F-01 | DS-002 : raffinement du cadran existant. |
| F-02 | MAC-001, MAC-002 : Mini et immersion existants. |
| F-03 | MAC-004 : raccourcis globaux à étudier. |
| V-06 | IOS-003 et TEST-005 sons/haptique réels. |
| F-04 | FUT-002 : chronomètre libre reporté. |
| F-05 | FUT-010 : repère de reprise facultatif reporté. |
| E-04 | TEST-003 : convergence réelle toujours à prouver. |
| C-01 | Protocole lecture seule implémenté ; SYS-001 pour preuve ; exclusivité/commandes/transfert futurs FUT-003/004. |
| C-02 | État sync déjà codé ; MAC-003, IOS-002, TEST-003 perfectionnent/valident. |
| C-03 | FUT-007 : profils cloud reportés, migration/version explicites. |
| C-04 | FUT-007 : préférences cloud sélectives reportées. |
| C-05 | FUT-007 : versions privées/rétention reportées. |
| C-06 | FUT-007 : récupération versionnée reportée ; récupération locale actuelle TEST-004. |
| C-07 | Projection lecture seule codée ; SYS-001, aucune reconstruction. |
| C-08 | FUT-003 contrôle distant reporté. |
| C-09 | FUT-004 transfert reporté. |
| C-10 | FUT-009 transport incrémental conditionné aux mesures. |
| V-04 | TEST-005 EventKit/notifications réels. |
| K-01 | FUT-005 : Calendrier avancé reporté ; défaut/recette du périmètre actuel TEST-005. |
| K-02 | FUT-005 : Calendrier avancé reporté ; défaut/recette du périmètre actuel TEST-005. |
| K-03 | FUT-005 : Calendrier avancé reporté ; défaut/recette du périmètre actuel TEST-005. |
| K-04 | FUT-005 : Calendrier avancé reporté ; défaut/recette du périmètre actuel TEST-005. |
| K-05 | FUT-005 : Calendrier avancé reporté ; défaut/recette du périmètre actuel TEST-005. |
| K-06 | FUT-005 : Calendrier avancé reporté ; défaut/recette du périmètre actuel TEST-005. |
| D-05 | Socle déjà implémenté ; conserver, non-régression TEST-001/004 ; pas de nouvelle implémentation sous autre nom. |
| S-01 | Calculs/statistiques déjà implémentés ; HIST-001/PERF-003 perfectionnent, TEST-004 préserve les règles. |
| S-02 | Calculs/statistiques déjà implémentés ; HIST-001/PERF-003 perfectionnent, TEST-004 préserve les règles. |
| S-03 | Calculs/statistiques déjà implémentés ; HIST-001/PERF-003 perfectionnent, TEST-004 préserve les règles. |
| S-04 | Calculs/statistiques déjà implémentés ; HIST-001/PERF-003 perfectionnent, TEST-004 préserve les règles. |
| S-05 | Calculs/statistiques déjà implémentés ; HIST-001/PERF-003 perfectionnent, TEST-004 préserve les règles. |
| S-06 | Calculs/statistiques déjà implémentés ; HIST-001/PERF-003 perfectionnent, TEST-004 préserve les règles. |
| S-07 | FUT-010 : observations explicables reportées. |
| U-04 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| U-05 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| L-01 | L10N-001 : étendre l’ancienne consigne quatre langues aux sept déjà présentes, vérifier par lot. |
| U-01 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| U-06 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| U-03 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| U-07 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| U-08 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| U-02 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| L-02 | L10N-001 : étendre l’ancienne consigne quatre langues aux sept déjà présentes, vérifier par lot. |
| V-03 | A11Y-001/002, L10N-001 et TEST-002 : matrice UI complète. |
| U-09 | DS-001/002/003, MENU-001/002, MAC-002/003, TASK-001, HIST-001, IOS-001/002, POLISH-001 : refonte consolidée sans recopier les anciens lots. |
| Q-04 | POLISH-001 : contrôler icône existante, aucune refonte demandée. |
| E-01 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| E-02 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| E-03 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| A-01 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| A-02 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| A-03 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| A-04 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| A-05 | SYS-002/003/004 et TEST-005 : surfaces/intégrations déjà codées, recette physique et perfectionnement. |
| A-06 | FUT-006 : Watch reportée. |
| A-07 | FUT-006 + FUT-003 : commandes Watch reportées. |
| Q-01 | RELEASE-001/002, TEST-004 et L10N-001 : support effectif, mise à jour et préparation distribution sans autorisation implicite. |
| V-07 | PERF-001 puis PERF-003/004. |
| B-02 | PERF-001 : ancien blocage Instruments Cocoa 513 à réexaminer (distinct de B02). |
| T-02 | PERF-001/002/003, TEST-006 et POLISH-002 : mesures, prévention et diagnostic existant à perfectionner. |
| P-01 | PERF-001/002/003, TEST-006 et POLISH-002 : mesures, prévention et diagnostic existant à perfectionner. |
| P-02 | PERF-001/002/003, TEST-006 et POLISH-002 : mesures, prévention et diagnostic existant à perfectionner. |
| Q-02 | RELEASE-001/002, TEST-004 et L10N-001 : support effectif, mise à jour et préparation distribution sans autorisation implicite. |
| Q-03 | RELEASE-001/002, TEST-004 et L10N-001 : support effectif, mise à jour et préparation distribution sans autorisation implicite. |
| Q-05 | RELEASE-001/002, TEST-004 et L10N-001 : support effectif, mise à jour et préparation distribution sans autorisation implicite. |
| Q-06 | RELEASE-001/002, TEST-004 et L10N-001 : support effectif, mise à jour et préparation distribution sans autorisation implicite. |

## Jalon de lancement — 30 novembre 2026

TEST-001 est exécuté et validé, pas simplement demandé. TEST-002 et PERF-001 ont une première preuve locale, sans clôture globale ; les défauts de preview/mesure sont documentés dans VALIDATION. DS-004 crée le point d’approbation artistique avant DS-001 et propagation. CloudKit physique ne bloque ni ces prototypes fictifs ni les corrections locales prêtes. Aucun tag/version/distribution pendant le kickoff ; Git et branche restent conditionnés par confirmation des triggers et préservation de l’arbre utilisateur.
