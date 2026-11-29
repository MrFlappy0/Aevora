# Navigation et validation

- **Point d’entrée rapide (à consulter en premier)** : [`CURRENT_STATE.md`](CURRENT_STATE.md) résume la version actuelle (`2.0 (2)`), tout le périmètre livré, les commandes utiles (`git release`, tests, builds), la configuration Git/Xcode Cloud/TestFlight et les pièges connus.
- Consulter les sections utiles de `PROJECT_CONTEXT.md` selon la tâche, sans relecture intégrale systématique. Architecture et routage : cet index ; priorités/statuts : `ROADMAP.md` ; preuves : `VALIDATION.md` ; signature locale : `LOCAL_DEVELOPMENT.md`.
- Conserver comportements, design et données sauf demande contraire. Qualité, sécurité et fiabilité priment sur l’économie de quota. Éviter dépendances et abstractions sans besoin concret.
- Actualiser PROJECT_CONTEXT uniquement lors d’un changement architectural significatif. Consigner chaque validation dans VALIDATION ; une demande de test sans cas exécuté n’est pas une réussite.
- Pour le code : BuildProject et vérifications ciblées des parcours affectés ; permissions Calendrier et reprise exigent aussi un appareil. Documentation seule : cohérence des références, sans build ni tests.

# Contrats métier et compatibilité

Toute évolution de ces contrats doit être explicite et prévoir la migration nécessaire.

### Minuteur et historique

- Une seule instance partagée du moteur pour les fenêtres et commandes de l’app ; aucune logique de minuteur concurrente dans le widget.
- L’échéance fait autorité pendant un intervalle actif ; la suspension fige le temps restant. Le temps concentré provient des segments actifs, sans inclure les suspensions.
- Concentration réglable de 1 à 180 minutes ; pause courte de 1 à 30 ; pause longue de 1 à 60.
- En suspension, ajuster la durée modifie le temps restant sans réécrire le temps déjà concentré.
- Conserver une interruption enregistre le temps actif arrondi à la minute supérieure, au minimum une minute. Abandonner n’enregistre aucune concentration.
- Une fin conserve son identité jusqu’à sauvegarde réussie ; les réessais ne créent pas de doublon. Une fin en attente bloque les actions qui la feraient perdre.
- Les pauses ne sont jamais enregistrées comme concentration.

### Cycles, recommandations et préparation

- Cycles désactivés par défaut ; configuration capturée au prochain départ. Pause longue toutes les N concentrations enregistrées, N de 1 à 12.
- Une concentration conservée, même arrêtée avant échéance, compte pour le cycle ; l’abandon remet sa progression à zéro.
- Préparer une concentration depuis une pause prête conserve le cycle et sa progression ; impossible tant qu’une fin attend sa sauvegarde.
- Démarrages automatiques pause/concentration indépendants, désactivés par défaut ; migration du réglage autoStartIntervals vers les deux préférences seulement si elles sont absentes. Après sauvegarde uniquement, sans reconstituer rétroactivement des intervalles manqués.
- Hors cycle personnalisé, après 90 minutes, la recommandation propose une pause de 10 ou 15 minutes ; le choix réinitialise le compteur. « Plus tard » conserve la progression et reporte la proposition de 15 minutes, avec restauration de l’échéance de report.
- Un profil s’applique explicitement avant démarrage ; son édition ne change pas le minuteur actif et ne configure pas les cycles.
- Choisir une tâche ne démarre pas le minuteur. Les titres récents et épinglés partagent une normalisation de casse, accents et espaces.

### Données, calculs et services

- Préserver la clé `pomodoro.activeTimer.v1`, le snapshot au format 4 et le décodage des anciens formats ; conserver les compteurs `pomodoro.focusMinutesSinceBreak.v1` et l’ancien `focusSinceBreak`.
- Préserver les préférences existantes, notamment `focusProfiles.v1`, `pinnedFocusTasks.v1` et `immersionAutomatically`. Une nouvelle valeur par défaut ne doit pas écraser un choix enregistré.
- Toute modification du schéma `PomodoroSession` nécessite une migration testée ; une erreur d’ouverture du stockage ne justifie jamais son effacement.
- Les périodes suivent les jours calendaires locaux. Toute la durée enregistrée est attribuée à la date de départ (`startedAt`) dans le fuseau courant, même si la session chevauche minuit ou une frontière d’année ; aucun découpage ni segment historique inventé. La limite d’affichage de l’historique ne limite ni les totaux ni le CSV ; le résumé du jour reste indépendant des filtres.
- Le CSV échappe les titres et neutralise les préfixes de formule de tableur ; il ne permet pas actuellement la restauration.
- Calendrier et notifications sont facultatifs et désactivés par défaut pour une nouvelle installation ; refus ou erreur ne bloquent pas le minuteur. Le calendrier d’une session est capturé au démarrage.
- Les mises à jour asynchrones obsolètes sont invalidées. WidgetKit et ActivityKit sont publiés aux transitions, sans mise à jour chaque seconde.
- Les deux copies de `TimerSurfaceSnapshot.swift` gardent le même contrat Codable. Les raccourcis utilisent le moteur partagé dans le processus principal.

## Présentation

- Préserver palette neutre/accent bleu, typographie et composants natifs ; une action principale par état, temps restant dominant, mêmes termes pour suspendre/conserver/abandonner. Liquid Glass limité aux commandes/navigation pertinentes, informations sur surfaces stables. Petites/grandes fenêtres et accessibilité restent utilisables.

## Stockage, organisation et archives

- `AppPersistence` : erreur récupérable et réessai sans suppression ; hôte de tests AevoraApp isolé des services et données personnelles.
- `OrganizationModels` : schémas V1/V2, migration additive, PomodoroSession inchangé ; préserver données, identités et plan de migration, tester depuis le stockage historique avant modification.
- Tâches/projets facultatifs ; estimations 1–999 sessions, jamais assimilées au temps mesuré. Attribution figée au départ par OrganizationStore.capture (UI, enchaînement ou Intent) ; renommages sans réécriture des sessions passées.
- Corrections titre/projet sans changement de durée, date, identité ni événement Calendrier. Corbeille sans expiration automatique, exclue des statistiques, objectifs, CSV et suggestions.
- `LocalBackup`/`BackupStore` : JSON v1, validation format/identités/liens/tailles avant mutation, prévisualisation ajouts/identiques/conflits, choix global local/importé, préférences facultatives ; fusion par identité dans une transaction isolée, sans effacement des éléments locaux absents.
- Archive <=20 Mo : historique/corbeille, tâches/projets et sept préférences (focus/pause, apparence, objectif, deux démarrages automatiques, immersion). Exclure minuteur actif, permissions, événements Calendrier, profils et épingles ; périmètre explicite dans l’interface.
- Annulation d’import seulement pendant la même ouverture et si les données sauvegardées sont inchangées. Fusion/annulation interdites pendant un intervalle ; relire l’état partagé au clic, y compris entre fenêtres.
- NotificationTone : PCM originaux générés localement dans Library/Sounds ; son historique et mode silencieux conservés. Aperçu distinct sans remplacer la notification du minuteur ; respecter autorisations et réglages système.

## Exécution et intégrations

- `CalendarCoordinator.shared` identique dans AevoraApp, vues et Intents ; toggleTimer(taskName:focusDuration:) appartient au coordinateur. TimerRuntime possède l’unique callback, configuré une fois après ouverture du stockage ; aucune vue n’installe un second callback ni ne possède les ticks/sauvegardes de fond.
- Fin sauvegardée même sans fenêtre ; enchaînement après succès, indépendant des finalisations Calendrier facultatives. Fermer une fenêtre Mac laisse le processus actif ; quitter impose une réconciliation de l’échéance à la relance.
- HistoryScreen garde sa requête indépendante des ticks. NotificationManager : programmation sérielle/dédupliquée et invalidation des demandes obsolètes ; ContentView réconcilie l’échéance et le retour au premier plan.
- TimerSurfaces : réconciliation ActivityKit sérielle, contenus dédupliqués, forcée au premier plan. Snapshot public distinct de l’état privé ; titre masqué par défaut. Aucun moteur ni écriture du minuteur dans AevoraWidgets.
- Widgets : durée 1–180 min ou profil identifié ; confidentialité soumise au choix app ET widget ; indisponibilité App Group, expiration et profil supprimé explicites. Liens pomodoro:// sans remplacement d’un intervalle actif.
- Après arrêt forcé, aucune promesse de transition/fin automatique de Live Activity ; ouvrir l’app pour réconcilier. Notification/affichage système ne prouve pas une exécution de fond.
- AevoraIntents/FocusSelectionIntents : processus principal au premier plan, commandes idempotentes, identités stables des profils/tâches/projets ; préserver aussi les identifiants des anciennes commandes.
- App et extension : même App Group dans les entitlements ; conserver URL/Live Activities dans Configuration/Aevora-Info.plist. Signature automatique équipe C5W2TS5D3V, droits actifs par plateforme dans Configuration ; aucun mode ad hoc produit. Disponibilité effective à vérifier sur produit signé ; LOCAL_DEVELOPMENT.md.

## CloudMerge / CloudSyncService

- Archive CloudKit privée facultative, fusion à trois versions par identité, conflits explicites avant choix global local/iCloud ; relire si données modifiées. Aucun accès CloudKit sans configuration signée ; ne pas présenter une ancienne préférence comme une capacité active.
- Historique/corbeille/tâches/projets uniquement ; préférences, profils, minuteur et attribution active exclus. SwiftData reste local, sans migration CloudKit implicite ; transfert de session interdit sans protocole explicite évitant deux moteurs concurrents.
- Sauvegarde serveur conditionnée au change tag, contrôle des éditions locales pendant l’envoi, référence locale atomique ; changement de compte/conteneur désactive la sync et exige réactivation.
- Archive entière <=20 Mo ; vérification par minute tant que l’app s’exécute et au premier plan, sans garantie après arrêt forcé. Réessais sans suppression du local ; absence d’un élément ne signifie jamais suppression. Restauration bloquée pendant un intervalle.

## Projet Aevora reconstruit

Ouvrir `Aevora.xcodeproj`, scheme `Aevora` ; cibles app multiplateforme, `AevoraWidgets`, `AevoraTests`. Package indépendant conservé pour le module de validation `AevoraCore`, sans liaison redondante dans l’app. Ne pas ajouter Package.swift ni la documentation aux phases de compilation/ressources de l’app.

Ressources autorisées : équipe C5W2TS5D3V, app com.theonoel.Aevora, iCloud.com.theonoel.Aevora, group.com.theonoel.Aevora ; extension com.theonoel.Aevora.Widgets confirmée par profil iOS. Signature macOS/distribution et transport réel : LOCAL_DEVELOPMENT.md et VALIDATION.md. Préserver les identifiants de persistance historiques et les sauvegardes Mac. Une installation propre Aevora iOS est autorisée ; récupérer les anciennes données iPhone n’est plus un prérequis. Ne supprimer aucune ancienne app ni donnée.

Suivre B-01 puis E-04 avant extension des contrats cloud ; C-01 puis C-07/C-08/C-09 pour le minuteur distant. Aucun déploiement de schéma production, téléversement ni soumission sans nouvelle autorisation explicite.

## Git et livraisons TestFlight

- **Push Git obligatoire** : tout agent qui modifie le code doit, dès que le build et les tests sont verts, commiter les modifications pertinentes avec un message clair et pousser sur `origin/main` (dépôt GitHub `MrFlappy0/Aevora`, e-mail local GitHub noreply conservé). Ne jamais pousser un état qui ne compile pas ou dont les tests échouent.
- **Livraison TestFlight interne sur optimisations ou implémentations majeures** (consigne permanente de l’utilisateur, bientôt étendue à l’App Store) : dès qu’un lot apporte une **implémentation majeure**, une **optimisation importante** ou une **refonte perceptible** (et après validation build + tests verts + contrôle de parité `./ci_scripts/ci_post_clone.sh`), déclencher une nouvelle version TestFlight interne via **`git release`** (build +1 sur la version courante) ou **`git release <version>`** (nouvelle version mineure/majeure), ce qui pousse le tag `testflight-*` et déclenche Xcode Cloud (`Tag Changes → Any Tag`).
- **Changements mineurs / documentation seule** : commiter et pousser sur `origin/main` uniquement, sans créer de tag Git inutile.
- **Soumission App Store publique & CloudKit Production** : restent soumis à feu vert explicite de l’utilisateur jusqu’à ouverture du canal App Store public.
- À chaque livraison majeure ou changement de workflow, maintenir [`CURRENT_STATE.md`](CURRENT_STATE.md) à jour pour les sessions suivantes.
