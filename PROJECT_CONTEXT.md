# PROJECT_CONTEXT — index opérationnel Codex

## Architecture iCloud V3 — candidate source 3.6; autorité V2 jusqu’au marqueur

Le transport d’archive V3 est en place : `CKSyncEngine` réplique la base privée dans les zones Control/Data; un journal local versionné conserve checkpoint, inbox et outbox, tandis que le codec produit un manifeste et des shards adressés par contenu. `CloudSyncService` déclenche le merge et n’acquitte les enregistrements entrants qu’après sauvegarde locale. Le lecteur V1/V2 reste en lecture seule avant le cutover, revalide le change tag, puis se ferme après la preuve inscrite au manifeste. Shared Focus V3 est raccordé au contrôleur et au service Calendrier avec journal transactionnel, reçus durables et migration V2 protégée par lease/fence; V2 reste l’autorité jusqu’au marqueur. L’écran impose la revue humaine de toutes les installations. Voir `ROADMAP.md`, `ICLOUD_PRODUCTION.md` et `VALIDATION.md`.

Les reprises réseau sont automatiques avec backoff persistant et respect de `retryAfter`; compte, conteneur, quota, conflit métier et données invalides restent explicites. Aucun payload local, archive, zone ou préférence ne sert de donnée jetable; aucune absence ne signifie suppression. Les tests sont simulés : ils ne prouvent pas CloudKit/APNs réel, la convergence entre appareils ni une latence donnée.

## Continuité 3.2 — chemin actif unique

La projection V1 (`ActiveSessionSync`/`ActiveSessionProjection` et son UI de consultation) est retirée du client. `SharedFocusController` et `SharedFocusCloudStore` possèdent seuls la continuité active ; `CloudSyncService` conserve l’archive au repos avec fusion à trois versions. Les deux flux ont des souscriptions stables (`aevora.shared-focus.v2`, `aevora.archive.v2`). `CloudChangeNotifications` route les invalidations APNs du conteneur attendu, après ouverture du stockage et configuration du runtime unique. Une invalidation pendant un échange est regroupée puis relue ; elle ne confirme jamais une commande par elle-même. Le journal durable, les révisions, les reçus idempotents, les gardes de compte et les vérifications de secours restent l’autorité. Absence de signal : polling existant, sans moteur supplémentaire.

Droits APNs Development iOS/macOS et mode iOS remote-notification ajoutés ; identité/équipe/CloudKit conservés. Tests et validations UI isolées ne créent toujours aucun transport réel. Les anciennes archives restent décodables pour récupération, aucune zone serveur n’est supprimée. Les opt-out ne sont pas migrés en opt-in ; activation par défaut différée après recette. Réception APNs réelle et latences restent à prouver. L’archive bloque l’application pendant un intervalle. Les références aux fichiers de projection dans les sections historiques ci-dessous décrivent des lots antérieurs.

Architecture de la candidate 3.1 : stockage local V3 = V2 inchangé + FocusCategory/FocusActivity/SessionDetail privé. Métadonnées de session liées par UUID, sans modification de PomodoroSession ni du snapshot minuteur format 4. LocalBackup V2 ajoute WorkspaceArchive (notes, organisation, préférences portables) ; décodage V1 conservé, clients 3.0 refusent V2. PortablePreferences est une allowlist ; CloudMerge fusionne les nouvelles identités et chaque préférence. Pas de migration SwiftData CloudKit implicite, de nouveau type CloudKit ou de déploiement Production.


## 1. Project Snapshot

- iOS/macOS ; Swift, SwiftUI, Observation, Foundation, SwiftData ; Charts pour l’historique.
- App : `Aevora` ; extension : `AevoraWidgets/` ; tests Xcode : `AevoraTests`. SwiftPM : `AevoraCore` → `AevoraTests`, sans dépendance externe.
- Entrée `AevoraApp.swift` : stockage partagé, services après ouverture, hôte de tests isolé. `ContentView.swift` : navigation, commandes, préférences, liens `pomodoro://`.
- Intégrations : EventKit, UserNotifications, CloudKit privé, AppIntents dans le processus principal (modes foreground/background selon commande), WidgetKit, ActivityKit.
- Chemins : **F/** = `Aevora/Features/Focus/` ; **H/** = `Aevora/Features/History/` ; **R/** = `Aevora/Features/Settings/` ; **S/** = `Aevora/Services/` ; **M/** = `Aevora/Models/`. Autres chemins depuis la racine. Suites : §6.

## 2. Task Routing Index

Dépendances conditionnelles : uniquement si le comportement touché les traverse. Chemins abrégés : §1 ; suites : §6.

| Type de tâche | Fichiers principaux | Dépendances conditionnelles | Validation ciblée |
| --- | --- | --- | --- |
| Minuteur, suspension, restauration | F/TimerSessionModel.swift ; F/FocusScreen.swift ; F/DurationDial.swift | S/TimerRuntime.swift si exécution/sauvegarde ; ContentView.swift si commande ; S/CalendarCoordinator.swift si orchestration | TimerSessionTests ; SessionLifecycleTests si reprise ; parcours UI si vue |
| Préparation, profils, recommandations | F/SessionPreparation.swift ; F/SessionPreparationViews.swift ; F/BreakRecommendationScreen.swift | ContentView.swift si application du choix ; F/TimerSessionModel.swift si transition | SessionPreparationTests ; parcours préparation → départ |
| Cycles, enchaînement | F/TimerSessionModel.swift ; F/SessionPreparation.swift | S/TimerRuntime.swift si démarrage automatique ; R/SettingsScreen.swift si réglage | TimerSessionTests ; SessionPreparationTests ; EcosystemTests pour sauvegarde avant enchaînement |
| Historique, correction, corbeille, CSV | H/HistoryScreen.swift | H/HistorySummary.swift si filtre/export ; M/OrganizationModels.swift si correction/corbeille ; S/SessionHistoryStore.swift si ingestion | HistorySummaryTests ; OrganizationDataTests selon mutation |
| Statistiques, périodes, projets | H/HistorySummary.swift ; H/HistoryProjectSummary.swift | H/HistoryScreen.swift si présentation ; M/OrganizationModels.swift si attribution | HistorySummaryTests ; OrganizationDataTests ; performance uniquement sur demande |
| Tâches, projets, estimations | F/TaskQueueScreen.swift ; M/OrganizationModels.swift ; S/TitleValidation.swift | ContentView.swift si sélection/départ ; F/SessionPreparationViews.swift si présentation ; H/HistoryProjectSummary.swift si réalisé | OrganizationDataTests ; TitleValidationTests ; parcours sélectionner sans démarrer, renommer, terminer |
| Calendrier | S/CalendarCoordinator.swift ; S/CalendarManager.swift | F/TimerSessionModel.swift si file persistée ; ContentView.swift ou R/SettingsScreen.swift si activation | TimerSessionTests pour file ; EventKit réel pour permissions/reprise |
| Notifications, sons | S/NotificationManager.swift ; S/NotificationTone.swift | ContentView.swift si réconciliation ; R/SettingsScreen.swift si préférences ; coordinateur si fin sans fenêtre | NotificationManagerTests ; OrganizationDataTests pour PCM ; livraison réelle |
| iCloud | S/CloudSyncService.swift ; S/CloudMerge.swift ; R/CloudSyncScreen.swift | S/LocalBackup.swift si représentation/application ; S/AppPersistence.swift si conteneur ; signature si capacité | EcosystemTests pour fusion pure ; CloudKit signé entre appareils |
| Sauvegardes JSON | S/LocalBackup.swift ; S/TitleValidation.swift ; R/BackupScreen.swift | M/OrganizationModels.swift si identités/liens ; ContentView.swift si disponibilité de restauration | OrganizationDataTests ; TitleValidationTests ; parcours import/conflit/annulation |
| Widgets | S/TimerSurfaces.swift ; AevoraWidgets/AevoraWidgets.swift | Deux TimerSurfaceSnapshot.swift si contrat ; S/FocusLaunchRequest.swift si lien ; signature/App Group si partage | TimerSurfaceTests ; EcosystemTests pour liens ; extension réelle |
| Live Activities / Dynamic Island | S/TimerSurfaces.swift ; AevoraWidgets/ | S/TimerSurfaceSnapshot.swift si contenu ; S/FocusLaunchRequest.swift (FocusSurfaceCommand) et ContentView.swift pour liens suspendre/reprendre au premier plan ; configuration/signature si activation | TimerSurfaceTests pour snapshot seulement ; parcours iOS réel |
| App Intents | S/AevoraIntents.swift ; S/FocusSelectionIntents.swift | S/CalendarCoordinator.swift pour commande ; S/AppPersistence.swift pour disponibilité ; M/OrganizationModels.swift pour attribution | BuildProject ; parcours Raccourcis ; EcosystemTests ne couvre pas l’exécution AppIntents |
| Barre de menus Mac | F/MenuTimerView.swift ; AevoraApp.swift | S/CalendarCoordinator.swift si commandes partagées | BuildProject Mac ; parcours menu/fenêtres |
| Réglages | R/SettingsScreen.swift | F/SessionPreparation.swift si préférence minuteur ; service concerné uniquement si effet système ; BackupScreen/CloudSyncScreen pour données | SessionPreparationTests si préférence ; suite du service touché ; parcours UI |
| Persistance, migration, sauvegarde des fins | S/AppPersistence.swift ; M/OrganizationModels.swift ; M/PomodoroSession.swift ; S/SessionHistoryStore.swift selon besoin | AevoraApp.swift si ouverture ; F/TimerSessionModel.swift et S/TimerRuntime.swift si fin en attente | AppPersistenceTests ; OrganizationDataTests ; SessionHistoryStoreTests ; SessionLifecycleTests |

**Indépendance :** calculs d’historique et retouches visuelles ne nécessitent pas les intégrations système.

## 3. Sources of Truth

| État / donnée | Propriétaire et rôle |
| --- | --- |
| Session active, échéance, cycle, fin en attente, opérations Calendrier différées | `CalendarCoordinator.shared.timerSession` : `TimerSessionModel` partagé (avec `transitionGeneration`) ; restauration par snapshot UserDefaults ; frontière de commandes `S/FocusCommands.swift` via `CalendarCoordinator.execute(...)` + `FocusCommandLedger` |
| Exécution et traitement des fins hors fenêtres | `TimerRuntime`, configuré une seule fois par `CalendarCoordinator.configureRuntime(container:)` |
| Stockage local | `AppPersistence.shared.container` : ModelContainer SwiftData, ouverture récupérable ; injection par AevoraApp |
| Historique enregistré | `PomodoroSession` ; écriture idempotente : `SessionHistoryStore.saveIfNeeded` |
| Organisation | `FocusTask`, `FocusProject`, `SessionOrganization` dans OrganizationModels ; `OrganizationStore.capture` fige l’attribution au départ (UI, enchaînement ou Intent) ; bornes UTF-8 communes dans `S/TitleValidation.swift` |
| Préférences et profils | UserDefaults/AppStorage ; règles de préparation dans SessionPreparation |
| Requêtes et agrégats | HistoryScreen possède ses @Query ; HistorySummary/HistoryProjectSummary calculent à partir des données enregistrées |
| Calendrier / notifications | CalendarManager : accès EventKit ; coordinateur : opérations et reprise. NotificationManager : autorisation et planification sérielle |
| Archives et cloud | LocalBackup/BackupStore : contrat, validation, fusion/application. CloudSyncService : transport privé et référence locale ; CloudMerge : fusion à trois versions |
| Projection V1 historique | `ActiveSessionSync` : outbox/révisions/compte et CloudKit privé distinct ; `ActiveSessionProjection` + `RemoteSessionInbox` : contrat public validé ; `RemoteSessionView` : lecture seule. Voir ACTIVE_SESSION_PROTOCOL.md |
| Surfaces système | TimerSurfaces publie une projection ; snapshots/widgets ne sont pas propriétaires du moteur |

## 4. Critical Dependency Map

`→` = lien direct confirmé ; `⇢ [condition]` = suivre uniquement pour le cas indiqué.

- `AevoraApp → AppPersistence → ModelContainer` ; après ouverture : `AevoraApp → CalendarCoordinator.configureRuntime + CloudSyncService.configure`.
- `ContentView / MenuTimerView / App Intents → CalendarCoordinator.shared → TimerSessionModel`.
- `CalendarCoordinator → TimerRuntime → SessionHistoryStore → SwiftData` ; acquittement de fin après sauvegarde réussie.
- `HistoryScreen → @Query → HistorySummary / HistoryProjectSummary` ; indépendant des ticks.
- `CalendarCoordinator → CalendarManager → EventKit` ⇢ [intégration activée et permission].
- Runtime / ContentView → `NotificationManager / TimerSurfaces` ⇢ [préférences, transition, retour au premier plan].
- `TimerRuntime → ActiveSessionSync.capture → ActiveSessionCloudTransport` ⇢ [consentement actif séparé, capacité signée] ; `RemoteSessionInbox → RemoteSessionView`, aucun chemin vers commandes/historique du lecteur.
- `CloudSyncService → CloudMerge + LocalBackup/BackupStore → SwiftData` ⇢ [sync activée et configuration signée] ; session active et préférences exclues.
- `TimerSurfaces → TimerSurfaceSnapshot → AevoraWidgets` ⇢ [App Group disponible] ; liens → `FocusLaunchRequest → ContentView`.

## 5. Regression Boundaries — références

| Contrat / besoin | Document et entrée |
| --- | --- |
| Snapshot/restauration, sauvegarde idempotente, migration, attribution/corbeille | [AGENTS.md](AGENTS.md) : TimerSessionModel, SessionHistoryStore, OrganizationModels |
| Import/cloud, validation/conflits, référence atomique, exclusions | [AGENTS.md](AGENTS.md) : LocalBackup, CloudMerge/CloudSyncService |
| Moteur/callback unique, snapshots publics et copies identiques, extension sans écriture, hôte isolé | [AGENTS.md](AGENTS.md) : TimerRuntime, TimerSurfaces, AevoraApp |
| Signature, App Group, autonomie locale, réactivation des capacités | [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md) |
| Développement futur | [ROADMAP.md](ROADMAP.md) ; invariants permanents : AGENTS |
| Procédures, cas réellement exécutés, limites système | [VALIDATION.md](VALIDATION.md) |

## 6. Validation Index

Suites Swift Testing dans `AevoraTests/` ; fichier homonyme sauf `TimerSessionTests` dans `TimerSessionTests.swift`.

| Suite | Couverture disponible |
| --- | --- |
| TimerSessionTests | Transitions, bornes, cycles, restauration ancienne/actuelle, identité, recul d’horloge, file Calendrier |
| SessionLifecycleTests | Restauration avant/après échéance, fin en attente bloquante, enregistrement unique |
| SessionPreparationTests | Profils, suggestions, migration préférences, démarrages indépendants, +5 min, report, interruption |
| SessionHistoryStoreTests | Sauvegarde répétée et réessai sans doublon |
| AppPersistenceTests | Réessai d’ouverture après erreur sans remplacement des données |
| HistorySummaryTests | Périodes, fuseaux/DST, jours vides, comparaisons, échappement CSV et snapshot d’export |
| OrganizationDataTests | Migration historique, tâches/projets, corrections/corbeille, attribution, sauvegardes/conflits/annulation, PCM |
| NotificationManagerTests | Transport simulé : permissions, déduplication, lenteur, invalidation, révocation et aperçu |
| TimerSurfaceTests | Codable/états du snapshot, expiration et absence de publication sur ticks d’affichage |
| EcosystemTests | Runtime hors fenêtre/réessai, sauvegarde avant pause auto, fusion cloud pure/conflits/exclusions, liens de profils |
| HistoryPerformanceTests | Mesure volontaire de gros historique ; corps exécuté seulement avec `POMODORO_BENCHMARK=1` ; aucun profil UI |

| Niveau | Utilisation et limite |
| --- | --- |
| Unitaire SwiftPM | `swift test --filter NomDeSuite` ; Package.swift sélectionne les sources de AevoraCore, exclut UI, coordinateur/EventKit, transport CloudKit, TimerSurfaces et App Intents |
| Compilation Xcode | BuildProject sur destination concernée ; app avant tests Xcode : VALIDATION.md |
| Tests Xcode | AevoraTests, hôte isolé ; preuves d’exécution : VALIDATION.md |
| Interface | Aucun test UI automatisé identifié dans AevoraTests ; vérifier le parcours touché sur simulateur/appareil, menu/fenêtres sur Mac |
| Services système réels | EventKit/permissions/reprise, notifications livrées/sons/tactile, Raccourcis, widgets/App Group, ActivityKit et CloudKit entre appareils ; tests unitaires et build ne suffisent pas |

## Configuration reconstruite — 29/11/2026

`Aevora.xcodeproj/project.pbxproj`, scheme partagé `Aevora`, cibles natives multiplateformes `Aevora`, `AevoraWidgets`, `AevoraTests`. Dossiers synchronisés Xcode : app, extension, tests ; Info.plist extension exclu des ressources. Aucun manifeste ni document compilé dans l’app. Minimum conservé du projet récupéré : iOS/iPadOS et macOS 27.2, SDK Xcode 27.2 ; pas de promesse visionOS.

`Package.swift` reste un banc de validation indépendant utile : module `AevoraCore`, mêmes sources métier sélectionnées, tests `AevoraTests`, sans dépendance. L’app compile ces sources dans son propre module `Aevora` ; elle ne lie pas en plus le package, donc pas de double moteur ni de double compilation dans une cible. Les tests natifs importent l’app et les tests SwiftPM importent AevoraCore. Aucune extraction avec élargissement artificiel des API publiques.

Équipe `C5W2TS5D3V`, app `com.theonoel.Aevora`, extension `com.theonoel.Aevora.Widgets`, groupe `group.com.theonoel.Aevora`, CloudKit `iCloud.com.theonoel.Aevora`. Droits par plateforme dans `Configuration/`, environnement CloudKit Development ; export TestFlight préparé pour Production sans exécution. Les anciens schémas SwiftData, clés et identités de commandes restent des contrats de compatibilité. Les liens `aevora://` et `pomodoro://` sont acceptés.

Preuves et limites : VALIDATION.md ; profils/signature, étapes de distribution et dépendances Cloud-First : LOCAL_DEVELOPMENT.md et ROADMAP.md. Ne jamais assimiler archive non signée à archive distribuable.

## Vision produit et architecture cible — décision documentaire du 30/11/2026

**Aevora — Quiet Sophistication. Minimaliste en surface, sophistiquée en profondeur.** Concentration premium native ; démarrage immédiat, outils avancés progressivement révélés. Préserver nom, icône, anneau, accent bleu, calme et absence de gamification imposée. Le détail graphique appartient à DESIGN_SYSTEM ; l’état livré appartient à CURRENT_STATE.

La structure actuelle reste la base. Séparer d’abord les responsabilités **logiquement**, dans les cibles existantes. Une séparation physique devient utile quand deux compositions évoluent réellement indépendamment : futures vues macOS/iOS/iPadOS dans les dossiers de Features concernés ; composants partagés seulement pour une sémantique commune. Aucun renommage massif, target plateforme supplémentaire ou package d’architecture requis. AevoraCore reste un banc de validation, pas un nouveau moteur lié à l’app.

```mermaid
flowchart TD
    Mac[macOS Workspace / Menu / Mini / Settings] --> Presentation[Présentation partagée et états dérivés]
    Phone[iOS onglets et parcours tactiles] --> Presentation
    Pad[iPadOS colonnes adaptatives] --> Presentation
    DS[Design System sémantique] --> Mac
    DS --> Phone
    DS --> Pad
    DS --> System[Widgets / Activity / Controls]
    Presentation --> Commands[Commandes métier communes dans le processus app]
    Intents[App Intents / liens / Handoff] --> Commands
    Commands --> Coordinator[Coordinateur partagé existant]
    Coordinator --> Core[TimerSessionModel et préparation]
    Coordinator --> Runtime[TimerRuntime unique]
    Runtime --> History[SessionHistoryStore]
    History --> Models[Models / SwiftData local]
    Models --> Stats[Calculs sur valeurs immuables]
    Stats --> Presentation
    Coordinator --> Services[EventKit / Notifications / sauvegarde et sync]
    Services --> Models
    Runtime --> Surfaces[TimerSurfaces projections dédupliquées]
    Surfaces --> System
    Runtime --> Remote[ActiveSessionSync séparé]
    Remote --> Reader[Lecture distante sans moteur]
```

Core : transitions/temps/identités ; Models : schémas et attribution ; Services : effets et transport ; Shared Presentation : permissions de commande et libellés dérivés, sans second état métier ; Shared Components/Design System : tokens, cadran et composants sémantiques. macOS : sélection, sidebar/toolbar/inspecteurs, menu autonome, fenêtres et clavier. iOS : onglets, accessoire, gestes et safe areas. iPadOS : colonnes refluant selon largeur de fenêtre, pointeur et clavier ; aucun test par modèle d’appareil pour déterminer le layout.

La façade de commandes doit d’abord sécuriser l’attribution et les réessais, puis supprimer la duplication des parcours ; ne pas simplement rebaptiser CalendarCoordinator. TimerSessionModel garde sa responsabilité cohérente et son snapshot compatible. SwiftData reste dans son isolation ; un traitement hors MainActor reçoit des valeurs copiées et applique un résultat seulement si sa génération est encore courante. Ce diagramme décrit la base historique. En 3.1, la façade route également les commandes autorisées vers SharedFocusController et son journal durable.

Suites ajoutées à l’index existant : CloudSyncServiceTests, ActiveSessionProjectionTests, ActiveSessionSyncTests, SpotlightIndexerTests, LocalizationTests, FocusCommandTests, FocusPresentationTests, TitleValidationTests. Transports contrôlés et ressources seulement ; aucune certification des services Apple.

## Infrastructure de développement

Git et livraison : [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md), source unique des procédures et autorisations. Le manifeste Xcode Cloud associe le produit, sans définir ses triggers. Script de release et garde de parité existants conservés ; aucune CI parallèle. main stable et branche temporaire dédiée à la transformation ; la séparation des branches ne change pas les cibles ni l’architecture produit. Commits/push ordinaires autorisés, TestFlight/App Store/schéma Production sous autorisations distinctes. Les Markdown actifs sont référencés à la racine du navigateur Xcode, hors targets/ressources.


## Phase 04 — surfaces macOS de production (01/12/2026)

- `AevoraApp` initialise le stockage/runtime macOS à son initialisation, sans dépendre de l’apparition du workspace. Le même runtime reste configuré de façon idempotente après un réessai d’ouverture. Le démarrage iOS conserve son cycle existant.
- `MenuTimerView` compose `MenuPreparationView`, `MacFocusReadout`, `MacFocusControls` et `MenuDailySummary`. Brouillon `FocusPreparationDraft` détenu en mémoire par la scène App, indépendant des brouillons des fenêtres ; choisir une tâche/profil ne démarre pas. Pas de partage implicite de `selectedFocusTaskID`. Réouverture du popover conserve ce brouillon pendant le processus ; ni sérialisation ni nouvelle source de vérité active.
- `FocusPreparationDraft.startCommand` résout à nouveau l’identité du profil au clic ; `OrganizationStore` valide/capture la tâche renommée ou refuse sa disparition avant activation. Les profils existants ne configurent pas les cycles.
- `FocusSurfaceConfirmation` capture état/session/génération/commandID ; les confirmations ne suspendent pas implicitement le moteur. Annuler laisse l’état intact ; un changement depuis une autre surface invalide le choix. `MacFocusControls` utilise uniquement `CalendarCoordinator.execute` et la frontière FocusCommands pour les transitions ; le report de recommandation conserve l’API métier existante.
- `MacFocusReadout` est l’unique sous-arbre avec timeline quand visible et actif ; menu/Mini retirent leur contenu observé à la disparition. `MenuDayQuery` interroge le jour local, retire la corbeille et réutilise HistorySummary ; observation SwiftData indépendante des ticks, échéance unique de minuit et notifications de fuseau/horloge. Pas d’agrégation historique par seconde.
- `MiniTimerView` utilise la scène `Window` singleton existante, compacte ou développée, avec chrome de production et contenu défilant plafonné. Flottement opt-in, lancement secondaire supprimé ; `MiniWindowAttachment` limite AppKit à la restauration/correction de position sur changement d’écran/redimensionnement, sans activation forcée ni moteur. L’attachement est désactivé dans l’hôte de tests pour ne pas écrire des positions utilisateur.
- `CalendarCoordinator.requestedRoute` transmet l’ouverture explicite de l’historique à ContentView, y compris si la fenêtre doit être créée. Les contrats de session, snapshots, SwiftData/CloudKit et Intents ne changent pas.
- `MacProductionRenderingTests` rend les véritables types de vues sur stockage mémoire et préférences isolées, attache les PNG au xcresult ; les références DesignLab restent uniquement Debug. Ce banc ne valide pas les événements système/fenêtres de l’application interactive.

## Workspace macOS — Phase 05 (01/12/2026, en cours)

ContentView conserve AppRoute et AppSceneCoordinator, pilote la visibilité native de sidebar selon la largeur ; les liens Réglages ouvrent la scène Settings et conservent la destination précédente. AevoraApp ajoute Settings/MacSettingsRoot avec le même ModelContainer et les mêmes services partagés ; aucun second runtime. FocusScreen utilise une composition Mac dédiée et AnyLayout pour conserver l’identité du champ pendant le reflow ; AevoraMacFocusLayout centralise uniquement la géométrie testable. DurationDial garde sa géométrie métier, avec prominence typographique Mac. TaskWorkspaceFilter (SessionPreparation) est un filtre de présentation sans mutation ; TaskQueueScreen possède la sélection UUID et l’inspecteur. HistoryScreen sépare la table Sessions des agrégations de Bilan, sans changer les modèles de calcul/export.

Finitions de reprise Phase 05 : TaskWorkspaceInspector est un composant de lecture sans stockage propre ; les actions restent celles de TaskQueueScreen. Le tri de la table Sessions et le nombre de lignes chargées sont locaux à la fenêtre ; les agrégats et l’export continuent à utiliser le tableau filtré complet. Les fixtures de previews HistoryScreen sont sous DEBUG et exclues de Release.

## iPhone — Phase 06 (01/12/2026)

ContentView conserve les quatre onglets et ActiveSessionBarContainer isole leurs ticks. FocusScreen utilise une sheet de préparation liée au brouillon AppSceneCoordinator ; DurationDial conserve son identité avec le clavier et fournit une lecture compacte en faible hauteur. TaskQueueScreen partage le filtre et le composant de détail de lecture, sans nouveau stockage. HistoryScreen sépare le navigateur Sessions mobile du Bilan : la branche Sessions ne construit pas les graphiques, heatmaps ou rythmes. Les détails annuels/rythmes sont des destinations natives ; le moteur, le runtime et les contrats de données restent inchangés.
