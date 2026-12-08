## Récupération du snapshot du minuteur — 8 décembre 2026

Un snapshot local invalide ou d’un format futur n’est plus supprimé au démarrage. Ses octets sont conservés sous une clé `pomodoro.activeTimer.recovery.v1.<UUID>` avant que la clé active soit libérée; les nouvelles sessions ne remplacent pas cette copie. Si la mise en quarantaine ne peut pas être vérifiée, les écritures du snapshot restent bloquées pour préserver l’original. Dans Sauvegarde, chaque copie peut maintenant être exportée en JSON brut; elle n’est ni modifiée ni réimportée par cette version.

`TimerSessionTests` ciblé : **24/24 réussis**. Builds Debug macOS et iOS générique non signés : **2/2 BUILD SUCCEEDED**. Benchmark Release activé : médianes à 0/1k/10k/50k = 0,08/7,68/68,89/332,09 ms pour agrégats et 0,0004/6,39/63,40/321,41 ms pour CSV; archive synthétique 50k = 18 444 935 octets, encodage 145,21 ms, décodage 141,53 ms, fusion 101,76 ms. La taille approche la borne de 20 000 000 octets; aucune mesure UI, mémoire, énergie ou latence CloudKit n’en découle.

La réservation d’archive Shared Focus utilise maintenant un payload versionné, un bail de dix minutes calculé sur l’heure serveur et un jeton de fencing conservé dans le journal local. Récupération conditionnelle par change tag; une ancienne réservation sans version est éligible après délai fondé sur `CKRecord.modificationDate`. `SharedFocusControllerTests` : **12/12 réussis** avec transport simulé, y compris propriétaire disparu, ancien fence, deux récupérateurs concurrents et réponse d’acquisition perdue. Pas de transaction CloudKit réelle. Le callback SwiftData local et CloudKit restent deux systèmes distincts; la validation multi-appareil Development doit confirmer que les conflits d’archives préservent les modifications locales. Tests iOS/simulateur, recettes appareil CloudKit/EventKit et revue visuelle restent ouverts.

## Refonte du site source Aevora 3.4 — 7 décembre 2026

`website/index.html` et `site.css` reprennent une présentation sombre et cinématique avec navigation vitrée fixe, apparitions au défilement, scène d’appareils collée et progression Focus/Tasks/History. Le mouvement respecte `prefers-reduced-motion`; le contenu, les captures et les démonstrations restent propres à Aevora. Les pages support et confidentialité indiquent maintenant le source 3.4.

Vérifications : JavaScript syntaxiquement valide; 64 liens/références locales et fragments sans cible manquante, aucun ID dupliqué; 3 SVG XML valides; CSS équilibré; `git diff --check` propre. Le navigateur a refusé le fichier local : le rendu visuel post-refonte n’a pas été inspecté. Les sources du site sont dans le dépôt app (`011b416`) et dans le dépôt dédié `MrFlappy0/aevora-site:main` (`d6f398c`). Le tag `3.4` reste sur `f88d38e`. Ce push synchronise les sources GitHub; il ne confirme ni déploiement ni purge de cache du site public. Prochaine action : revue visuelle responsive après disponibilité d’un aperçu navigateur autorisé.

## Revue macOS après capture — 7 décembre 2026

L’état de synchronisation normal ne rend plus de carte, spinner, horodatage ni espace réservé sur Focus mobile, iPad ou Mac. Les diagnostics visibles sont limités aux blocages réels et conflits avec une action adaptée. Sur Mac, Focus utilise l’inspecteur SwiftUI natif pour Preparation/contexte/notes, des matériaux système avec repli accessibilité, une séparation fine et un cadran affiné; Tasks, History et Settings utilisent le canevas de fenêtre natif.

Build Debug macOS et iOS générique réussis sans signature; SwiftPM **161/161 tests, 21 suites**; `git diff --check` propre. Aucun nouveau rendu app, test UI ou appareil n’a été réalisé; revue visuelle macOS et recettes CloudKit/EventKit restent à faire. Voir `VALIDATION.md` et `HANDOFF.md`.

## Aevora 3.4 (18) — état source, 7 décembre 2026

La configuration Xcode est alignée sur `MARKETING_VERSION = 3.4` et `CURRENT_PROJECT_VERSION = 18` pour les huit configurations des quatre cibles. Le lot rassemble la présentation macOS native, l’état Continuity passif, l’adaptation Historique aux grandes tailles Dynamic Type, le message bloquant localisé en dix langues, le diagnostic récupérable du nettoyage Calendrier et l’isolation des composants du site. Le README contient la roadmap différée.

Validation de ce checkout : SwiftPM **161/161 tests, 21 suites**; Xcode Debug/Release macOS et iOS générique **4/4 builds réussis** sans signature; `AevoraTests` macOS **268/268, 32 suites**. Le runner `AevoraUITests` a été tué avant connexion. Les cinq catalogues compilent; site : JS valide, 61 références locales/fragments et 3 SVG valides; `git diff --check` propre. Aucun simulateur ni appareil disponible, aucun rendu visuel post-changement et aucune recette réelle CloudKit/EventKit. Détails et logs dans `VALIDATION.md`; les tentatives sandboxées et leurs relances sont distinguées.

Le commit source/tag initial est `f88d38e` et `3.4` pointe toujours sur ce commit; la passation `817f0af` et le site `011b416` sont sur `main` et `origin/main`. Aucun lancement Xcode Cloud, déploiement CloudKit Production ou distribution n’a été effectué.

# Aevora — état actuel

## Revalidation de l’audit UI — 7 décembre 2026, 22:20

Sur les retouches natives stabilisées : build Debug Mac et build iOS générique réussis hors sandbox, `CODE_SIGNING_ALLOWED=NO`; suite complète `AevoraTests` Mac **268/268, 32 suites**, plus tests ciblés **20/20, 3 suites**. Le runner `AevoraUITests` a été tué avant connexion; aucun résultat UI n’en découle. Build Mac sandboxé échoué sur `PreviewsMacros.Common`/`swift-plugin-server` (réponse mal formée). Les cinq catalogues `.xcstrings` compilent. CoreSimulatorService/CoreDevice indisponibles : aucun test simulateur/iPhone n’a démarré. Contrôles site : JS valide, **52** références HTML locales/ancres actives, **3/3** SVG XML valides; `git diff --check` propre. Les rendus réels et recettes CloudKit/EventKit restent distincts et ouverts. Détails : `VALIDATION.md`.

## Audit UI profond — état vérifié le 7 décembre 2026

Focus : réserve d’état 88 pt en portrait et 96 pt en paysage, accrue en Dynamic Type accessibilité; suppression du doublon iCloud iPad/Mac et statut mobile paysage replacé au-dessus du cadran. Le statut en attente est maintenant une carte compacte sans action de relance désactivée. Graphiques Historique : surface de tracé et hauteur cohérentes entre mobile et Mac. Sur Mac, les notes actives restent directement éditables dans l’inspecteur sans scroll forcé au démarrage. Réglages : texte de catégorie sélectionnée contrasté sur fond natif. Tasks : filtres projet opaques sans débordement. Widgets/Live Activity : compte à rebours hiérarchisé avec cadran compact et surface secondaire discrète pour le titre autorisé sur verrouillage.

Validation de la passe précédente : builds Xcode Debug/Release macOS et iOS générique **4/4 réussis** hors sandbox; suite Xcode Mac **268/268 tests, 32 suites**, puis rendu Mac **3/3**. Cette sous-passe : build Debug macOS réussi hors sandbox et `git diff --check` propre. La résolution du blocage Preview (`PreviewsMacros.Common`) s’est faite par exécution hors sandbox; aucun changement au macro. CoreSimulatorService demeure indisponible. Le rendu sur appareils, Dynamic Type réel et les recettes iCloud/EventKit entre appareils restent à faire. Voir `VALIDATION.md`.

## Référence historique — reprise UI initiale, 7 décembre 2026

Le propriétaire a signalé qu’aucun changement UI ne se voyait. Correction visible ajoutée dans `FocusScreen.swift` : une zone de statut iCloud stable (56 pt / 112 pt en Dynamic Type accessibilité) est maintenant au-dessus du cadran iPad et Mac, sans immersion ; les messages conditionnels ne déplacent plus le cadran sous les commandes. Diff `git diff --check` propre. Build scheme macOS après diff bloqué par macro Preview Widgets (`PreviewsMacros.Common`) ; aucune preuve de compilation du nouveau diff. Les tests iCloud simulés 31/31 et les builds préflight antérieurs ne changent pas. Synchronisation réelle à deux appareils, revue visuelle/Dynamic Type et build complet après diff restent à faire. Détails : `VALIDATION.md`.

## Préflight avant build — 7 décembre 2026

Le checkout est `main` à `384e2f8`, identique à `origin/main`. Le pointeur local `codex/aevora-3.2` est aussi à `384e2f8` (un commit devant `origin/codex/aevora-3.2`, à `9cfe1bc`). Le tag source 3.3 existe et le projet configure **3.3 (17)** ; cela n’atteste aucune distribution. Une retouche SwiftUI ultérieure est décrite ci-dessus et n’a pas encore compilé à cause de la macro Preview Widgets. Les builds Mac/iOS génériques antérieurs à cette retouche et les builds Release compilent avec signature désactivée. Les tests iCloud/Shared Focus passent **31 tests Swift Testing en 3 suites** avec transports simulés. Détails et limites dans `VALIDATION.md`.

Les droits Debug/build local ciblent le conteneur `iCloud.com.theonoel.Aevora` en environnement Development ; `ExportOptions-TestFlight.plist` sélectionne Production à l’export. Le schéma Production est consigné comme déployé manuellement, mais aucun transport réel n’a été exercé pendant ce préflight. Une confirmation antérieure du propriétaire des recettes matérielles et visuelles est consignée dans `VALIDATION.md`; cette passe n’a pas rejoué les recettes UI ni CloudKit Production. Les builds sont non signés : ils ne valident pas signature, archive, Xcode Cloud ou distribution.

Site : contrôles statiques, aperçu desktop et démos interactives vérifiés. Synchronisé sur `MrFlappy0/aevora-site:main`, commit `160062c`; la page versionnée s’affiche, mais l’URL canonique servait encore une réponse mise en cache. Aucun push applicatif.

### Résultats précédents consignés — avant cette passe d’audit

La passe comprend la refonte du site 3.3, les sessions manuelles, les notes et la continuité iCloud, ainsi que l’upgrade d’archive sous consentement existant et garde-fous. Le catalogue principal a été reconstruit depuis `HEAD` selon le choix du propriétaire, puis complété avec les nouvelles chaînes. Les catalogues app, raccourcis et widgets couvrent aussi pt-BR, ja et ko dans cinq fichiers `.xcstrings` ; `xcstringstool` les compile. Ces trois traductions sont générées automatiquement et doivent être relues par des locuteurs natifs. Ni leur lancement dans l’app ni leur rendu visuel n’ont été vérifiés.

Run macOS complet antérieur du 18:17:50 : **273/273 réussis, 0 échec, 0 ignoré** (139 test runs). Les workflows Notes et sidebar passent dans cette suite complète ; l’échec intermittent observé au run précédent n’a pas été reproduit. Un build iOS générique antérieur après intégration des langues et la compilation `xcstringstool` ont réussi. Ces compteurs ne sont pas ceux de la passe courante ci-dessus. Voir VALIDATION.md pour les limites physiques et linguistiques consignées.


## Sessions manuelles 3.3 — 7 décembre 2026

Ajout depuis Historique, sauvegarde isolée et action Calendrier volontaire implémentés ; tests ciblés Mac réussis. Recettes UI, EventKit et iCloud réels, exports et traductions restent ouvertes (VALIDATION). Aucun changement de version ou livraison.


## 3.3 — correctifs locaux, 7 décembre 2026

Garde critique corrigée : arrêt de sécurité indépendant du changement de mode UI, réponses obsolètes invalidées et suspension durable. Activation unifiée versionnée, conservation des commandes concurrentes, récupération historique séparée et protection des données actives/Calendrier renforcées. Dernier run macOS : 62/62 sur 7 suites, incluant retry des notes, sessions manuelles, Calendrier et édition locale pendant upload. Recettes matérielles, Dynamic Type et revue linguistique restent ouvertes (VALIDATION). Aucun push, bump ni lancement Cloud.


## Pause pour reprise 3.3 — 6 décembre 2026

Le propriétaire demande de consigner puis d'arrêter. Cahier actif : [3.3enhance.md](3.3enhance.md). WIP local non compilé/non testé sur file de commandes, sync pendant intervalle, activation unifiée et début Notes Focus ; sessions manuelles et notes Calendrier non implémentées. Aucun push de ce lot. Corriger d'abord la garde de désactivation/changement de compte signalée dans le cahier. Historique actuel explicitement validé par le propriétaire ; le préserver.

## Correctifs du retour Cloud 3.2 — 6 décembre 2026

Les deux warnings applicatifs signalés sont corrigés (isolation de CloudSyncScreen et résultat EventKit explicitement ignoré). La recette Historique Mac révèle le graphique dans son viewport avant les clics, conserve les assertions de survol et de second clic et vérifie l'absence de sélection au défilement. Cinq UI Mac et compilation Release iOS réussis ; trois répétitions finales de la recette avec droits de test Cloud réussies (VALIDATION). Version 3.2 (16) conservée, lot correctif versionné pour main sans nouveau tag ni lancement Cloud.

## Version 3.2 (16) — push source uniquement

Le propriétaire prend en charge Xcode Cloud et demande uniquement de pousser la version. Les huit configurations passent de 3.1 (14) à 3.2 (16), sans modification de signature ni de droits. Aucun script de release exécuté, aucun tag créé ni lancement manuel Cloud. Les validations du code candidat restent décrites dans VALIDATION ; résultat Cloud et disponibilité TestFlight à confirmer après le lancement du propriétaire.

## 3.2 (16) — candidat validé, push main en attente

Tests iPad 10 et mini 6 : 2/2 UI chacun. Builds Release Mac/iOS et vérifications strictes des signatures réussis (produits Development, pas distribution). Candidat fonctionnel `429ade6` poussé sur codex/aevora-3.2. Le build 16 n'est pas déclenché : la revue automatique exige une autorisation explicite du push main, demandée au propriétaire. Aucun bump/tag ni modification de main. Après accord : avancer main en fast-forward, pousser, refaire le préflight puis exécuter une seule fois la release 3.2 (16). Preuves détaillées et réserves CloudKit/EventKit dans VALIDATION.

## Candidat 3.2 (16) — validation et livraison interne autorisée

CLI hors sandbox débloquée : 161 tests SwiftPM, 259 intégration Mac, 258 iPhone simulé + 2 UI, 258 intégration iPhone physique réussis. Parcours UI Mac désormais exécutables : correctif du graphique disparaissant sur jour vide, sélection clic/survol et Réglages validés. Voir VALIDATION pour les runs et limites. Main intégré sans perdre ses apports. Next Build Number 16 lu directement dans App Store Connect ; version 3.2 build 16 autorisée vers Testeur Interne. Préflight et déclenchement encore à enregistrer. Les recettes réseau CloudKit/APNs et EventKit restent distinctes et ouvertes.

## Finalisation locale — 6 décembre 2026

Kit anglais et passation relus pour sauvegarde sur codex/aevora-3.2. Site : ajustements visuels locaux (fond, ombres, cibles tactiles, adaptation tablette) et ZIP synchronisé ; revue locale distincte d'une publication. Accès appareils bloqué par CoreDeviceService : iCloud réel, Calendrier et gestes Mac restent à recetter. Aucune activation par défaut ni livraison.

## Revue du site et du kit anglais — 6 décembre 2026

Revue des sources du site et de ses pages d’assistance/confidentialité : navigation et ressources relatives présentes ; le texte iCloud reste prudent sur l’option d’activation, l’attente hors ligne et la confirmation de Shared Focus. Il n’a pas été modifié, car la recette CloudKit réelle entre appareils 3.2 reste ouverte. Le rendu mobile/ordinateur du site public n’a pas pu être inspecté : URL publique non résolue par cet environnement et navigateur de revue refusant l’accès `file://`.

Kit anglais : champs What’s New/App Review et FAQ alignés sur les réglages, vérification Calendrier automatique et états de commande confirmée/en attente. Capture iPhone Settings refaite depuis le rendu contrôlé 3.2 et remplacée dans les deux galeries anglaises ; archives EN et complète régénérées. Pas de soumission App Store.

## Sauvegarde des éléments de livraison — 6 décembre 2026

À la demande explicite du propriétaire de pousser tous les changements : versionnement du site statique `website/`, des dossiers App Store FR/EN et des trois ZIP associés, ainsi que du réordonnancement préexistant d’une référence Xcode. Aucun changement de code applicatif, version, droit ou signature dans ce lot. Contrôles de liens, intégrité des ZIP et référence projet dans VALIDATION ; aucune publication App Store ou release déclenchée par commande.

## 3.2 — application et ergonomie, 6 décembre 2026

Historique macOS : sélection du graphique au clic, sans modification de date au survol. Réglages utilise la même ligne native sélectionnable que Focus/Tâches/Historique et ouvre toujours la scène Settings. Sidebar des réglages élargie, intitulés multilignes, icônes de navigation/états natives et contraste sombre explicite. iCloud présente d’abord l’état, la dernière réussite (ou son absence) et l’action utile ; le résumé suit la langue de la vue.

Calendrier : vérification automatique des sessions visibles à l’apparition, au retour au premier plan et aux changements EventKit, uniquement avec accès déjà accordé, sans insertion ni nouvelle demande de permission. Pas de sauvegarde automatique d’un brouillon préexistant. Les autorisations refusées/indisponibles, l’ajout possible et les liens historiques absents sont distingués. Actions accessibles dans l’inspecteur ; mise à jour d’un événement existant uniquement après confirmation explicite, sans changer l’historique.

Preuves et limites dans VALIDATION : tests métier, rendus contrôlés et recettes interactives séparés. Les tests UI Mac sont bloqués par le mode d’automatisation système ; le contrôle CUA a également expiré. Les tests iCloud simulés ne clôturent pas la recette réseau réelle entre appareils ni son activation par défaut.

## 3.2 — continuité iCloud unifiée, 6 décembre 2026

Le client utilise exclusivement `SharedFocusController` pour la session commune. L’ancien transport de projection V1, son lecteur et son réglage ont été retirés ; aucune zone serveur ni donnée utilisateur n’a été supprimée. Le décodage des anciennes sauvegardes reste disponible pour la récupération. Le consentement V1 ne devient pas automatiquement un consentement au pilotage partagé.

Le validateur d’archive accepte les statuts Calendrier réellement écrits (`confirmed`, `uncertain`, `missing`), en plus des valeurs historiques. Le conflit `focusMinutes` affiche le libellé de durée et les deux valeurs en minutes. Les notifications CloudKit invalident immédiatement le flux concerné ; les commandes restent confirmées par le serveur et le polling de secours est conservé. Capacité APNs Development ajoutée, identités et versions inchangées.

**Lot logiciel, pas validation complète entre appareils.** Voir VALIDATION pour les preuves. Latences réseau, réception APNs matérielle et recette Mac/iPhone/iPad restent ouvertes. Activation par défaut différée selon l’ordre demandé. L’archive reste appliquée au repos : aucune promesse de fusion immédiate pendant un intervalle.

## 3.2 — premier lot de développement

L’export CSV de l’historique neutralise les retours à la ligne en tête de titre ou de projet, y compris les paires CRLF. Les champs gardent leur contenu et leur échappement CSV. Le lot part de `b0c6da4` sur `codex/aevora-3.2`. Voir [VALIDATION](VALIDATION.md) pour les résultats.
## Préparation 3.2

Les retours du 6 décembre et les critères de recette sont regroupés dans le [cahier des correctifs 3.2](AEVORA_3_2_FIXES.md). Les causes et solutions restent à vérifier sur la version concernée.

## Rangement du dépôt

Les audits, revues datées et prompts d’icône sont regroupés dans `Archives/`. Les documents actifs et les ressources du produit restent à leur emplacement. Le ZIP Development 1.0 (1) est retiré de la branche courante et reste récupérable depuis Git. Voir [Delivery](Delivery/README.md).

## TestFlight 3.1 — reprise après le build 13

Le build 13 a réussi les compilations et archives iOS/macOS et les tests macOS. Les deux échecs iOS (iPad 10e génération et iPad mini 6) ont bloqué les post-actions internes. Le test ouvre désormais la corbeille et le retour depuis la barre d’outils ou son menu Plus, selon la largeur. 3.0 (12) reste la dernière distribution interne confirmée.

## 3.1 — état de livraison au 5 décembre 2026

La branche Enhance porte le produit candidat 3.1. Le projet reste configuré en 3.0 (12) jusqu’à confirmation des compteurs Apple et des prérequis. La 3.0 (12) est la référence de distribution fournie par le propriétaire.

La conversion d’une archive iCloud V1 existante attend désormais une confirmation explicite en Réglages. Après conversion, les appareils 3.0 gardent leurs changements locaux jusqu’à leur mise à jour. La console Production confirme les champs attendus. App Store Connect affiche 3.0 (12) pour iOS/macOS et le prochain numéro Xcode Cloud est 13 au contrôle Safari. Voir [ICLOUD_PRODUCTION](ICLOUD_PRODUCTION.md).

## 3.1 — clôture fonctionnelle ciblée

L’accueil recommande explicitement iCloud et Calendrier avec consentements indépendants. Widgets et activités en direct signalent l’indisponibilité du pont et le refus d’une commande obsolète. La sidebar des réglages Mac masque et restaure la navigation en test UI.

## 3.1 — validation ciblée de bout en bout

Le cadran d’une concentration partagée en pause soumet le nouveau temps restant à l’autorité iCloud en conservant le temps déjà concentré. Le cadran prêt retrouve la durée locale. Le CSV historique exclut les notes privées, que l’archive JSON V2 conserve.

## 3.1 — concurrence et recommandations partagées

Le mode partagé réserve la session canonique avant une fusion, une annulation ou l’application locale d’une archive iCloud. Le journal conserve la réservation jusqu’à libération confirmée. Le seuil de 90 minutes, le report de 15 minutes et le choix de pause sont portés par l’état canonique. La recette matérielle et la vérification du cahier Enhance V10 restent ouvertes.

## 3.1 — état vérifié le 5 décembre 2026

Les lots Enhance existants couvrent l’organisation, les notes et corrections historiques, l’archive portable, les commandes partagées, Calendrier, le bilan hebdomadaire, les objectifs, les réglages, l’accueil et le guide. Le rejeu d’un reçu ancien conserve l’historique sans remplacer la nouvelle session au cadran. Le suivi Calendrier utilise l’identité de la concentration sauvegardée. L’accueil anime l’arrivée du cadran selon Réduire les animations et offre un retour entre étapes. Les cinq catalogues couvrent les sept langues. Recettes matérielles et recommandation de pause partagée ouvertes. Preuves dans VALIDATION.

## 3.1 — cycles partagés et Calendrier, 3 décembre 2026 22:16

Plan partagé capturé au départ, pauses prêtes/longues, reprise et enchaînement après reçu conservé ; identités de successeurs déterminées par le prédécesseur, aucun rattrapage rétroactif. Calendrier : service raccordé aux transitions confirmées et reçus historiques, réservation CAS privée par session/installateur, statut durable avant EventKit, notes privées exclues. Détail Historique : choix du calendrier, ajout volontaire, contrôle de présence, réinsertion explicitement confirmée après absence ; catégories/activités/notes/statut dans les lignes. Corrections historiques ne réécrivent pas les événements ; dates/durées originales utilisées pour l’ajout. Consentements existants conservés.

Preuves : Mac 11 tests ciblés réussis à 22:14, puis 6 ciblés après gestion des anciens statuts et ajout des lignes à 22:16 (`Test-Aevora-2026.12.03_22-16-23-+0100.xcresult`). Compilation via ces tests réussie. Réservation CloudKit compilée, non exercée sur réseau ; EventKit simulé, recettes physiques toujours ouvertes. Aucune campagne globale/capture/mesure. Reçu précédent poussé et comparé : `19d1c0548d8dd8646340c67a99836b25bb5b99c0`.


## 3.1 — raccordement partagé, 3 décembre 2026 22:08

Contrôleur observable connecté à CalendarCoordinator.execute, commandes normales/menu/Mini/Intents et TimerRuntime. Opt-in distinct dans iCloud ; journal atomique séparé du format4, compte/révision/UUID/outbox avant réseau, aucune fin locale sous autorité partagée. Reçus confirmés matérialisés avec identité stable et attribution/notes, transaction locale isolée, conflits explicites sans rebasage. Polling en exécution et réconciliation au premier plan. Pas de preuve réseau réelle ; cycles/enchaînements partagés et claim Calendrier restent à compléter avant clôture. Aucun déploiement, version, tag ou merge main.

Preuves ciblées Mac : 4 tests protocole réussis ; 3 tests contrôleur réussis (réponse de fin perdue + relance/idempotence, changement de compte, deux appareils simulés et conflit). BuildProject réussi ; dernier run ciblé `Test-Aevora-2026.12.03_22-07-58-+0100.xcresult`. Un premier échec de fixture SwiftData corrigé par stockage explicitement local ; essais CLI bloqués par macros/PTY, sans valeur de validation. Galerie/campagne globale reportées. Suite : Calendrier/statuts/rétroactif, Bilan/semaine, réglages/accueil/guide, traductions et validation finale.


## Transformation 3.1 — reprise compacte, 3 décembre 2026 20:56

**Transformation incomplète.** Branche `enhance/aevora-3.1` ; reçus poussés et comparés `0f8c5208712a4b94213e205d023e890de984b736` (Focus), `e71c5bf51cb9c53ae417c4ac5d6951c429bc4c32` (titre/heatmap). Le lot profils suivant est identifié par HEAD. Version **3.0 (12)**, main, signature, correctifs CI macOS/SE et design widgets conservés ; aucune release/tag/production.

Sources retrouvées : `/Users/theo/Downloads/Aevora_enhance_v10_visuel/enhance_v10.md` et `/Users/theo/Downloads/aevora_enhance_designs/` (chemin Bureau absent). Cahier lu ; V01/V06/V12 inspectés. Prompt actif prioritaire : contrôle partagé complet et une seule direction d’accueil.

| Périmètre traité | État et preuves |
| --- | --- |
| ENH-008 | Recommandations 20/30/60/90, clé/valeurs personnalisées et éditeur existants conservés ; choix20 vérifié iPad |
| ENH-009 | −5 local moteur/commandes/Focus/Mini développé/menu ; refus <= 300 s, segments/identité/persistance conservés, Calendrier par circuit existant. iPad actif ±5 et suspendu jusqu’à 4:38 vérifiés ; distant restant |
| ENH-010 | Quatre recommandations 20/5,25/5,60/10,90/20, icônes/descriptions en sept langues, section répétée supprimée. Anciens IDs reading/deep-work/revision conservés ; tout tableau enregistré (même vide) relu sans réécriture. Édition/Annuler et liste SE vérifiés |
| BUG-005 | Structure de thème stable, Automatique/Clair/Sombre conserve Réglages et suspension sur iPad ; autres recettes restantes |
| BUG-007 | Retours après sauvegarde corrigés, y compris abandon pause prête révélé par contre-épreuve SE. Retest : préparation vide, historique unique Compta / 1 min intact. Autre brouillon indépendant préservé |
| BUG-008 | En-tête mobile deux rangées + reflow AX ; viewport mois courant/dernière activité historique. SE : Par mois lisible et décembre initial confirmés ; AX5/matrice complète restants |

Preuves distinctes : SwiftPM **152 tests/20 suites** ; lots A : Xcode iPad135 réussis + 1 cas Mac non exécuté, SE34/34, Mac161/161 ; profils : Mac116/116 puis SE116/116 (comptes rapportés par outil, pas additionnés), BuildProject final SE2,779s/Mac4,673s réussis. Détails et contre-épreuves dans VALIDATION. Galerie **sept captures interactives isolées**, `/Users/theo/Desktop/Aevora 3.1 — Enhance Review/index.html`. Toutes sessions DeviceInteraction fermées ; destination finale My Mac. Pas de nouvelle suite Xcode globale, Release signée, énergie/performance ni preuve matérielle.

**Prochaine action exacte : poursuivre B, modèles/migrations**, sans nouvel audit global. Fichiers : `OrganizationModels.swift` V1/V2, `PomodoroSession` inchangé, `AppPersistence` ouvre V2, `LocalBackup` JSON v1, `CloudMerge`, TaskQueue/HistoryTitleEditor. Concevoir migration additive testée catégories/activités/quota facultatif/notes/édition complète, puis compatibilité sauvegardes. Aucun de ces modèles n’a été modifié ici. Ensuite C : `ActiveSessionProjection`, `ActiveSessionSync`, `ACTIVE_SESSION_PROTOCOL`, `FocusCommands`, `CalendarCoordinator`, `TimerRuntime`. Projection v1 **toujours en lecture seule** ; aucune commande distante ni sync étendue mise en œuvre. D Calendrier → E Bilan/semaine → F réglages/accueil/guide → G validations globales. Matrice exhaustive ENH/BUG/KEEP en tête de ROADMAP. BUG-004 Mac : description/reproduction demandée, réponse attendue. R1–R7 ouverts. Profils non encore synchronisés avec iCloud ; migration CloudKit à préparer sans déploiement.

## Release 3.0 (12) — exécution autorisée, 3 décembre 2026

Confirmation directe du propriétaire : build 11 Xcode Cloud **Build iOS/macOS, Test macOS et Archive iOS/macOS réussis** ; seul échec Test iOS sur iPhone SE, corrigé et testé localement. Le correctif de lancement macOS `CI-003` est donc **validé dans Xcode Cloud sur le build 11**, selon cette confirmation humaine (pas une lecture API). **Next Build Number = 12** confirmé ; autorisation explicite TestFlight interne reçue.

Départ `main` propre et synchronisé sur `adada37617bbbfcd18812a553b9de030d85d73a1`. Préflight exact `./scripts/release-testflight.sh --dry-run --build 12 3.0` réussi. Exécution **une seule fois** de `./scripts/release-testflight.sh --build 12 3.0 --confirm testflight-3.0-b12` : contrôles Git/parité/886 clés et sept langues/signature réussis ; SwiftPM **146/146, 20 suites, 1,219 s**. Après bump, sandbox bloquant `.git/index.lock` ; reprise des seules étapes Git avec droits nécessaires, sans relancer le script ni les tests. Diff vérifié : uniquement les huit `CURRENT_PROJECT_VERSION` de 11 à 12 ; version 3.0 et signature conservées.

Commit release **`d6ca2ab2c0b1ddbf43bb11d5643fadd54f410bf1`**, tag annoté **`testflight-3.0-b12`**, objet **`918aa4cd9497dc486f057c9ddd397edf48cddd30`**. Push **atomique main + tag réussi**, SHA et cible du tag vérifiés sur origin ; arbre/index propres après release. Les deux cibles de tests restent actives (`skipped = NO`), archive Release ; obligations Cloud iPhone/iPad/Mac Required To Pass conservées selon configuration serveur confirmée. Aucune nouvelle suite Xcode ni recette physique revendiquée pour ce bump.

**Déclencheur transmis ; résultats Cloud build 12, traitement Apple, disponibilité et installation TestFlight interne encore non confirmés.** Validation Cloud du correctif iPhone SE restante. Réserves sur les warnings Apple `SwiftUI.InputAccessoryBar` conservées, six occurrences Cloud non rapprochées individuellement ; recettes physiques **R1–R7 ouvertes**. Aucun nouveau développement/audit, changement de workflow, lancement manuel additionnel, distribution externe automatique ni publication App Store. Trace documentaire sauvegardée séparément par commit/push ordinaire sans nouveau tag.

## Préparation corrective 3.0 (12) — arrêt avant mutation, 3 décembre 2026

Autorisation explicite de nouvelle tentative TestFlight interne reçue, conditionnée par la vérification des résultats Cloud du build 11 et du prochain numéro serveur. Référence initiale `main` propre, local/distant **`9c60ab5ff8f8dc202e829785007c3e08be76e3a1`**. Les informations disponibles restent les sept destinations iPhone/iPad réussies, le SE en échec et six warnings rapportés précédemment ; résultat macOS final et **Next Build Number actuel non confirmés**. Aucun outil disponible ne lit ces données authentifiées ; demande d’information au propriétaire en attente. L’autorisation de distribution est acquise, la vérification serveur reste à fournir.

Contrôles exécutés : **30/30** CI/protection Release ; `./scripts/release-testflight.sh --dry-run --build 12 3.0` **réussi sans mutation** (parité, cinq catalogues/sept langues/886 clés, huit configurations **3.0 (11)**, signature automatique/équipe conservées, tag b12 absent local/distant, monotonie 12 > 11, SHA origin égal). SwiftPM **146/146, 20 suites**, 1,250 s ; journal `/private/tmp/aevora-b12-preparation-swiftpm.log`. Correctif SE présent ; FocusScreen, fichiers de droits normaux et correctif CI macOS identiques au commit release b11. `git diff --check` propre. Les suites Xcode et builds signés du hotfix restent les preuves précédentes, sans nouvelle exécution revendiquée pour cette préparation.

**Arrêt avant exécution réelle** : script `--build 12 3.0 --confirm testflight-3.0-b12` non exécuté, aucun incrément, commit de release, tag b12, push atomique de release ni lancement Cloud. Version **3.0 (11)** conservée, b10/b11 inchangés. Seule la présente trace documentaire est sauvegardée par commit/push ordinaire, sans déclencheur branche selon le workflow confirmé. À réception de la valeur serveur et du résultat final build 11, refaire le préflight depuis HEAD documentaire propre/synchronisé puis, si conforme, exécuter **une seule fois** la commande autorisée. En cas d’échec, aucun nouvel incrément automatique.

Réserves maintenues : attribution locale du warning à `SwiftUI.InputAccessoryBar` Apple, six occurrences Cloud non rapprochées individuellement, ligne exacte de l’échec Cloud SE non confirmée faute de XCResult, validations physiques **R1–R7** ouvertes. Aucun succès du correctif sur Xcode Cloud ni disponibilité TestFlight revendiqué. Aucun changement de workflow, entitlement Release, test, Fixed Focus Layout, déploiement CloudKit, distribution externe ou publication App Store.

## Hotfix Xcode Cloud build 11 — 3 décembre 2026

Mandat ciblé, **3.0 (11)** et tags `testflight-3.0-b10/b11` conservés, correctif des droits macOS Cloud intact. Les résultats Cloud rapportés par le propriétaire montrent sept destinations iPhone/iPad réussies, le SE en échec et six warnings ; artefacts Cloud absents du Bureau.

Échec reproduit sur **iPhone SE 3e génération / iOS 27.2 / 375 × 667 pt**, source release : `AevoraUITests.swift:287`, attente de Restaurer. Menu Modifier recouvert par l’accessoire de pause ; `isHittable` accepté par XCTest mais tap reçu par Commencer la pause. Contre-épreuve manuelle : défilement, menu et restauration fonctionnent, pause toujours prête. Correction **du test UI uniquement** : cellule ciblée par titre, défilement si recouvrement, assertion de non-démarrage de la pause ; aucune assertion retirée ni délai ajouté. Focus fixe/adaptatif et toute production inchangés.

Trois répétitions indépendantes des deux tests SE : **6/6 réussies** ; suite SE complète **239 réussis + 1 iPad-only ignoré préexistant**, zéro échec/warning runtime (322 feuilles réussies, 3 cas macOS non disponibles). Deux UI iPhone 18 Pro **2/2**, iPad Pro 13 pouces M5 **2/2** (deux warnings runtime persistants). SwiftPM **146/146**, contrôles CI/Release **30/30**, parité et sept langues (**886 clés**) OK. Release macOS/iOS signées **3.0 (11)** réussies, sans warning de compilation, vérification codesign stricte réussie.

Les warnings iPad reproduits sont émis **dans le processus Aevora** par **SwiftUI.InputAccessoryBar** lors du retrait du champ focalisé au démarrage : pile LLDB de 132 frames capturée à `13:37:18.303762`, aucun calcul de dimension Aevora. L’ancienne attribution « exclusivement driver XCTest » est corrigée : composant clavier Apple, relayé par XCTest. Les **six occurrences Cloud restent à rapprocher individuellement** sur leurs XCResult/diagnostics complets absents. Détails et pièces locales : [VALIDATION.md](VALIDATION.md), section hotfix build 11. Aucun bump, tag, déclenchement Cloud, déploiement CloudKit ni distribution autorisé/exécuté par ce lot.

## Release corrective 3.0 (11) — 3 décembre 2026

Autorisation explicite du propriétaire : distribution TestFlight **interne** et Next Build Number Xcode Cloud **11** vérifié par lui. Départ propre/synchronisé sur `34622d38c77a0198dcb10e90b45bae2b205c56eb`. Les **30/30** contrôles CI/Release et le préflight `--dry-run --build 11 3.0` réussissent. La limite locale ad hoc persiste : sonde `os.openpty()` → `Errno 1 Operation not permitted`, sans nouvelle investigation ni nouvelle validation ad hoc revendiquée.

Exécution **unique** de `./scripts/release-testflight.sh --build 11 3.0 --confirm testflight-3.0-b11` réussie : SwiftPM **146/146**, 20 suites (1,159 s), commit `7c99cce61528680c3c46b2ce05c43ef4f9bba553`, tag annoté `testflight-3.0-b11` (objet `46707455e72352aeb2e70cc9c9f2e53ec2dcc2ea`), push **atomique** réussi et références distantes vérifiées. Seules les huit clés `CURRENT_PROJECT_VERSION` passent de 10 à 11 ; version commerciale 3.0, entitlements Release, signature et workflow inchangés. `testflight-3.0-b10` conserve son objet `8e1d7bbc5143e69bb6c2f9cddd65549675122dad` et sa cible `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`.

**Statut : déclencheur de release transmis par tag ; succès Cloud et distribution effective non confirmés.** Aucun outil connecté ne fournit ici le statut authentifié du nouveau run/ASC. Les tests iPhone/iPad/Mac restent obligatoires selon le workflow confirmé par le propriétaire ; les deux cibles de tests sont toujours actives dans le scheme, archive Release. Les suites Xcode et Release signées du correctif restent les preuves locales précédentes, elles n’ont pas été relancées lors de ce bump seul. Attendre les résultats du nouveau run, les archives App Store Connect, le traitement puis la disponibilité et l’installation TestFlight interne. **CI-003 reste non définitivement validé.** Aucun lancement manuel, distribution externe ni publication App Store ; aucun second incrément.

## Hotfix Xcode Cloud build 10 — 3 décembre 2026 (`CI-003`)

Version effective **3.0 (10)**, référence `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`, tag historique `testflight-3.0-b10` conservé. Le premier run Cloud a échoué au lancement macOS, avant les assertions UI ; les mentions antérieures « premier run restant » décrivent la préparation historique.

Cause reproduite sur les Test Products téléchargés : signature ad hoc sans profil + trois droits iCloud restreints ; `amfid` retourne `AppleMobileFileIntegrityError -424`. Sur une copie du même binaire, retirer uniquement ces droits permet le lancement, Sandbox/App Groups conservés. Correction : sélection d’un fichier de droits spécifique via xcconfig **Debug uniquement**, généré par `ci_post_clone.sh` seulement sous `CI_XCODE_CLOUD=TRUE`, `CI_PRODUCT_PLATFORM=macOS`, `CI_XCODEBUILD_ACTION=build-for-testing`. Release et les quatre fichiers de droits normaux restent intacts. Les hôtes de tests/validations isolées Debug n’initialisent plus de transport CloudKit réel via `configuredIdentifier` ; transports injectés maintenus.

Validations exécutées : Mac avec droits de test **239/239** (UI 2/2), iPhone **239 réussis + 1 iPad-only ignoré**, iPad **240/240**, SwiftPM **146/146** ; Release macOS/iOS signées Development **0 warning de compilation**, app/extension **3.0 (10)**, droits normaux et marqueurs Debug absents vérifiés. Deux warnings runtime UI iPad déjà documentés avant ce lot restent observés.

Preuves, résultats et limites dans [VALIDATION.md](VALIDATION.md), section `CI-003`. **Correction non encore validée dans Xcode Cloud** : aucun nouveau run, tag, bump, upload, distribution ni changement serveur. La séquence CLI locale reste limitée par le provisionnement ad hoc local et l’accès aux pseudo-terminaux ; les réussites Xcode ne la remplacent pas. Gel fonctionnel maintenu.

## Phase 13 — Préparation de release Aevora 3.0 (`RELEASE-001`, `CI-001`, `CI-002`, `VERSION-001`), 3 décembre 2026

`CI-002` **Implémenté (`scripts/release-testflight.sh` durci, validé sur 13 scénarios isolés et préflight `--dry-run --build 10 3.0` sur `main`)** ; `CI-001` **En cours — confirmation visuelle humaine du propriétaire le 3 décembre 2026 (`Default`, Xcode `27.2 (27B52)`, `macOS Latest Release`, tags `testflight-*`, manuel `main`, aucun déclencheur branche/PR, tests `Recommended iPhones`/`Recommended iPads`/`Mac` `Required To Pass` + `Use Scheme Settings`, archive `App Store Connect`, post-actions vers `Testeur Interne`, externe manuel) ; premier run réel restant** ; `VERSION-001` **En cours — compteurs relevés visuellement le 3 décembre 2026 (`2.0 (4)` local, tag max `testflight-2.0-b4`, ASC iOS `2.0 (9)`, macOS aucun build spécifique disponible, `Next Build Number = 10` = prochain numéro attribué → cible `3.0 (10)`, tag prévu `testflight-3.0-b10`, formule `RELEASE_WORKFLOW.md` réconciliée sans modifier les compteurs Apple) ; vérification sur archive réelle restante** ; `RELEASE-001` **En cours — gel fonctionnel local acté (`054a389`, `f8e4963`), fusion fast-forward `transform/quiet-sophistication` (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) → `main` effectuée (branche de transformation conservée), schéma CloudKit Production confirmé visuellement le 3 décembre 2026 (`PomodoroArchive`, `AevoraActiveSession`, `Users`), restent campagne physique `R1`–`R7` et exécution autorisée** ; `RELEASE-002` et `TESTFLIGHT-001` **À faire (aucune release réelle, aucun tag ni aucune soumission exécutés)**. Version locale **`2.0 (4)`** strictement conservée. Détails complets et campagne humaine ordonnée : [VALIDATION.md](VALIDATION.md) et [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md).

- **Distinction vérifications visuelles serveur (3 décembre 2026) vs contrôles automatisés et recettes physiques :**
  - **Confirmations visuelles humaines (propriétaire, 3 décembre 2026, non vérifiées par API Apple) :** configuration Xcode Cloud `Default`, fiches App Store Connect (`1.0` en *Prepare for Submission*, iOS/macOS dans la même fiche, dernier build iOS `2.0 (9)`, aucun build macOS disponible, groupe interne `Testeur Interne`, externe `Test external`, `Next Build Number = 10`), et schéma CloudKit Production `iCloud.com.theonoel.Aevora` déployé manuellement (`PomodoroArchive`, `AevoraActiveSession` avec `payload` Bytes + index `Queryable`/`Sortable` + aucun `GRANT` public `_world`/`_icloud`/`_creator`, `Users`). **Ne pas assimiler** ce déploiement de schéma à la validation du transport CloudKit entre deux appareils (`R1` / `TEST-003`).
  - **Recettes physiques `R1`–`R7` :** toutes **ouvertes et non validées** ([VALIDATION.md](VALIDATION.md)).

- **Diagnostics Xcode & vérifications ciblées `3A`–`3F` :**
  - `OnboardingGuideView` dans `iPhoneProductionRenderingTests.swift` : diagnostics obsolètes de l’indexeur SourceKit (`XcodeRefreshCodeIssuesInFile` = `0`, `XcodeListNavigatorIssues` = `0`, builds propres Debug & Release verts, aucune couverture supprimée).
  - `3B` (erreurs FR/EN) corrigé en production dans `MacFocusControls.swift`, `MenuTimerView.swift`, `MenuPreparationView.swift` et `SessionPreparationViews.swift` (propagation `Bundle.aevoraLocalized(for: locale)` + détail diagnostique préservé + test `LocalizationTests/errorAndConcurrencyMessagesHonorRequestedBundleAcrossAllLanguages` sur 7 langues + `MacProductionRenderingTests` vérifiés OCR).
  - `3C` (proportions iPad `FocusScreen.padWorkspace`) affiné en espace étendu sans altérer le mode compact, le Focus fixe ni l’accessibilité (vérifié OCR sur `iPad Pro 13-inch (M5)`).
  - `3A` (titre *Tâches* clair), `3D` (défilement complet `AX5`), `3E` (sidebar Réglages macOS sombre) et `3F` (infobulle `.help(presentation.activeTitle)` + vue développée sur Mini Player compact) vérifiés conformes en production sans retouche inutile.
- **Préparation locale Phase 13 (`CI-002`, `RELEASE-001`, `VERSION-001`) :**
  - `scripts/release-testflight.sh` sécurisé (préflight bloquant branche `main`/arbre/index tiers/parité/`pbxproj` 8/8/7 langues `886` clés/synchro `origin/main`/tags/monotonie `-bN`, `--dry-run`, `--build <N>`, `swift test` obligatoire hors dry-run, `--confirm` ou saisie exacte du tag, `AEVORA_SKIP_AUTOPUSH=1`, Conventional Commit, trap non destructif, `git push --atomic`), éprouvé sur **13 scénarios isolés `/tmp/`** + `--dry-run 3.0`.
  - `WidgetBackground` résolu via Option A (`054a389` : `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME` supprimé des configurations `Debug` et `Release` de `AevoraWidgets` dans `Aevora.xcodeproj/project.pbxproj`), puis **gel fonctionnel** acté avec intégration autorisée des **16 actifs `AevoraWidgets/Assets.xcassets/`** dans le commit `f8e4963` (`chore(assets): finalize widget branding assets`, parité octet-pour-octet vérifiée avec `Aevora/Assets.xcassets/`, JSON et dimensions validés) — dépôt et index entièrement propres.
- **Preuves post-dernière modification :**
  - Après `f8e4963` (actifs widget) : `BuildProject(buildForTesting: true)` (`2,153 s`, `0` erreur), `GetBuildLog(severity: "warning")` = **`0`**, `XcodeListNavigatorIssues(severity: "warning")` = **`0`**, parité `./ci_scripts/ci_post_clone.sh` + tokens `cmp -s` OK.
  - Socle complet validé (`ebed023` / `054a389`) : `My Mac` **238/238** (**321/321** `.xcresult`, `0` warning), `iPad Pro 13-inch (M5)` **239/239** (**322/322** `.xcresult`, `2` `Runtime Warning` XCTest `Synthesize event` UI test), `iPhone 18 Pro` **238 réussis + 1 ignoré (test iPad)** (**321/322**, `0` warning) ; `RunSomeTests` **8/8** ciblés (`TimerSurfaceTests`, `EcosystemTests`, `DesignSystemTests`) ; `RenderPreview` `AevoraWidgets.swift` (`Small` clair `493×493`, `Medium` sombre `1049×493`, OCR valide) ; SwiftPM **146/146 (20 suites)** (`1,325 s`) ; benchmarks 50k Release Phase 09 (`371,05 ms` agg, `202,76 ms` CSV, `99,66 ms` `CloudMerge.merge`) ; Release signées macOS & iOS **`BUILD SUCCEEDED`** (`codesign --verify --deep --strict`, `2.0 (4)`, `0` `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, **`0` warning code ET `0` warning `WidgetBackground`**) ; 5 `.xcstrings` × 7 langues (`886` clés) à `0` manquante/`new`.


## Phase 12 — Ultimate Quality Review (`POLISH-001`, `POLISH-002`, `B09`), 2 décembre 2026

`POLISH-001` et `POLISH-002` **Implémentés — campagne de recette humaine/physique `R1`–`R7` restante** (`transform/quiet-sophistication`, version **`2.0 (4)`** inchangée, Phase 13 non engagée). Revue complète consignée dans [PHASE12_ULTIMATE_QUALITY_REVIEW.md](Archives/PHASE12_ULTIMATE_QUALITY_REVIEW.md).

- **Revue transversale & finitions livrées (`cf60171`, `c79e253`, `1c7121b`, `7799256`) :**
  - **Cadran & Design System (`DurationDial.swift`, `AevoraApp.swift`, `ContentView.swift`, `FocusScreen.swift`, `HistoryScreen.swift`, `MenuDailySummary.swift`, `MenuPreparationView.swift`, `RemoteSessionView.swift`, `SettingsScreen.swift`) :** garde finie `> 0` sur la géométrie du cadran éliminant les 2 avertissements `UIHostingController` d’`AevoraTests` sur iPad ; suppression des derniers matériaux/couleurs hors jetons et propagation explicite de `Bundle.aevoraLocalized(for: locale)`.
  - **Mini Player compact (`MenuTimerView.swift:447`) :** correction `compactStatusDescription(locale: locale)` éliminant le mélange `fr`/`en` (« Paused · Préparer u… » → « En pause · Préparer u… ») vérifié par OCR.
  - **Accueil guidé facultatif & explications exactes (`OnboardingGuideView.swift`, `FocusScreen.swift`, `SettingsScreen.swift`, `BackupScreen.swift`, `CloudSyncScreen.swift`, `Localizable.xcstrings`) :** guide ignorable et rejouable sans bloquer le démarrage en 1 action ni demander de permissions ; cartes clarifiant CSV vs JSON, archive iCloud vs projection lecture seule, titres privés par défaut, arrêt forcé et aide `B09` iOS/macOS localisée en 7 langues (`826` clés app).
  - **Stabilité `AevoraUITests` macOS :** ajout de `-ApplePersistenceIgnoreState YES` et `.firstMatch` dans `taskField(in:)`.
- **Preuves post-dernière modification (`7799256`) :**
  - `xcodebuild test` (`AevoraTests` + `AevoraUITests` `2/2`) : `My Mac` **314/314** (`237/237` tests, `0` warning runtime), `iPad Pro 13-inch (M5)` **315/315** (`238/238` tests, `0` warning dans `AevoraTests`, `2` warnings transitoires `AevoraUITests` `Synthesize event`), `iPhone 18 Pro` **314 + 1 ignoré** (`237/238` tests, `0` warning runtime).
  - SwiftPM Debug & Release **146/146 (20 suites)** ; benchmarks 50k Release (`370,19 ms` agg, `201,71 ms` CSV, `96,40 ms` merge) ; profilage Mac `xctrace` isolé (`0` ligne SwiftUI au repos ; `868` lignes / `4,00 ms` CPU actif) ; Release signées macOS & iOS `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, version `2.0 (4)`, `0` `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, `0` warning code hors `WidgetBackground`) ; parité `ci_post_clone.sh` + tokens OK ; 5 catalogues `.xcstrings` × 7 langues (`886` clés) à `0` clé cible manquante/`new`.
  - Galerie Bureau hors Git : `~/Desktop/Aevora 3.0 — Ultimate Quality Review/` (`308` fichiers dont `295` PNG, `index.html`, `FINAL_REVIEW.md`, `VALIDATION_REPORT.md`, `CAPTURES.json`, `SHA256.json`) + `.zip` vérifié `unzip -tq`.
  - Actifs utilisateur `AevoraWidgets/Assets.xcassets/` (16 modifications indexées) strictement inchangés (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).

## Phase 11 — Qualité, résilience, non-régression multiplateforme & endurance (`TEST-004`, `TEST-005`, `TEST-006`), 2 décembre 2026

`TEST-004` et `TEST-005` **Implémentés — validations physiques sur produits signés restantes** ; `TEST-006` **En cours — cible `AevoraUITests` multiplateforme (2/2) & endurance déterministe 200 cycles vertes ; endurance multi-heures et autonomie physique ouvertes** (`transform/quiet-sophistication`, suite de Phase 10, version **`2.0 (4)`** inchangée, Phase 12 non engagée). Les optimisations Phase 09 (`0` invalidation `@Observable` à 1 Hz) et les 7 langues sont strictement conservées.

- **Défauts corrigés & coutures livrées (`AevoraApp.swift`, `CalendarManager.swift`, `CalendarCoordinator.swift`, `AppSceneCoordinator.swift`, `SettingsScreen.swift`) :**
  - `AevoraApp.swift` : `TimerPreferences.migrateAutoStart(in: Self.isolatedDefaults ?? .standard)` isole strictement la migration au lancement sous `AEVORA_ISOLATED_DEFAULTS_SUITE`.
  - `CalendarManager.swift` : `loadIfAuthorized()` efface désormais `errorMessage` obsolète lorsque l’autorisation EventKit devient `.fullAccess` ; extraction de `@MainActor protocol CalendarStoreProviding` (`SystemCalendarStoreProvider`) et `defaultCalendarIdentifier`.
  - `CalendarCoordinator.swift` : injection optionnelle `calendarManager`, propriété `hasPendingCalendarCreations` et compteur `#if DEBUG` `AEVORA_FAIL_SAVE_ATTEMPTS` (uniquement actif avec `AEVORA_ISOLATED_DEFAULTS_SUITE`) pour simuler une erreur d’écriture dans `SessionHistoryStore.saveIfNeeded` durant les tests UI.
- **Nouveaux tests de résilience, endurance & UI (`AevoraTests/Phase11ResilienceAndEnduranceTests.swift`, `AevoraTests/CalendarResilienceTests.swift`, `AevoraTests/SpotlightIndexerTests.swift`, `AevoraUITests/AevoraUITests.swift`, `project.pbxproj`, `Aevora.xcscheme`) :**
  - **Horloge, migration & endurance (`Phase11ResilienceAndEnduranceTests`) :** saut d’horloge `−4 h` + veille `72 h`, bascules DST `Europe/Paris` (`23 h`/`25 h`) + `America/Los_Angeles`, survie de `deferBreakRecommendation` + `autoStartFocus`, `FocusCommandLedger` borné à 64 entrées, migration SQLite sur disque `PomodoroSchemaV1 → V2` + échec d’ouverture sans perte d’octets, rejet JSON `> 20 000 000` octets / références orphelines + export CSV intégral (> 250 sessions, anti-formules, sans corbeille) + détection inter-fenêtres, validation `NotificationTone` WAV/erreur écriture, endurance **200 cycles** avec échec disque tous les 7 cycles → reprise `pendingCompletion` sans doublon + 50 snapshots/fusions `BackupStore`, et vérification d’absence de cycles de rétention (`weakModel`, `weakRuntime`, `weakCoordinator`, `weakSceneCoordinator`).
  - **EventKit & Intents (`CalendarResilienceTests`, 10 tests ; `SpotlightIndexerTests`, `@Suite(.serialized)`, 6 tests) :** refus/restriction/`writeOnly` sans blocage, déduplication sans suppression d’événement tiers, calendrier manquant/lecture seule, révocation + file d’attente et purge au rétablissement, notes externes vs suppression externe, annulation avant réponse d’autorisation, ID `nil`/erreur, validation/`busy` `AevoraCommands` & `FocusSelectionCommands`, nettoyage `AppSceneCoordinator`, et isolation sans fuite de titres dans `SpotlightIndexerTests`.
  - **Multiplateforme UI (`AevoraUITests`, 2 tests en conteneur isolé) :** `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow` et `testPendingCompletionSaveErrorAndRetryRecovery` verts sur macOS, iPadOS et iPhone.
- **Preuves post-dernière édition :** `xcodebuild test` `My Mac` **295/295**, `iPad Pro 13-inch (M5)` **296/296**, `iPhone 18 Pro` **295/296 + 1 ignoré (test iPad)** (`0` échec) ; SwiftPM Debug & Release **146/146 (20 suites)** ; `GetBuildLog` / `XcodeListNavigatorIssues` = `0` warning code ; Release signées macOS & iOS **`BUILD SUCCEEDED`** (`codesign --verify --deep --strict`, version **`2.0 (4)`**, **`0`** symbole/chaîne `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, `0` warning code hors `WidgetBackground` préexistant) ; parité `ci_post_clone.sh` / tokens OK ; 7 langues (`785` + `46`) à `0` manquante ; 16 modifications `AevoraWidgets/Assets.xcassets/` préservées (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
- **Campagne humaine & préparation Phase 12 :** toutes les validations physiques/humaines encore ouvertes des phases 02–11 sont centralisées en 7 lots exécutables (`R1`–`R7`) dans [VALIDATION.md](VALIDATION.md).

## Phase 10 — Accessibilité et internationalisation (`A11Y-001`, `A11Y-002`, `L10N-001`), 2 décembre 2026

`A11Y-001`, `A11Y-002` et `L10N-001` **Implémentés — validations humaines (VoiceOver vocal, clavier matériel, relecture native des 7 langues) et physiques restantes** (`transform/quiet-sophistication`, suite de `60dbf22` Phase 09, version **`2.0 (4)`** inchangée, Phase 11 non engagée). Les optimisations de Phase 09 (zéro invalidation `@Observable` à 1 Hz) sont strictement préservées.

- **VoiceOver & prévention de la saturation à 1 Hz (`A11Y-001`) :**
  - `FocusPresentation.swift` : `accessibleRemainingDescription(seconds:isRunning:locale:bundle:)` arrondit à la minute supérieure (`>= 60 s`) et stabilise à `"Moins d’une minute"` (`1...59 s`) lorsque le minuteur tourne afin de ne pas ré-annoncer chaque seconde dans VoiceOver, tout en conservant l’unité exacte au repos ou en pause (`FocusScreen`, `DurationDial`, `MacFocusControls`, `MenuTimerView`, `ContentView`).
  - Ajout / normalisation des libellés et valeurs localisés sur le cadran + `Stepper` AX linéaire, `MacFocusReadout`, `ActiveSessionBar`, `MenuTimerView`, `MiniTimerView`, `AevoraLiveActivity` (minimal/compact) et `AevoraWidgets` (`"%@, %@"`).
- **Accessibilité visuelle, contraste, Reduce Motion & Reduce Transparency (`A11Y-001`, `A11Y-002`, `B02`, `B03`, `B16`, `B18`) :**
  - **Reflow AX3–AX5 & cibles tactiles iOS :** `AnyLayout` vertical/adaptatif dans `FocusScreen`, `TaskQueueScreen` (boutons de déplacement), `HistoryScreen` (`mobileTodayAndGoalsCard`, `mobileProjectBreakdownCard`, en-têtes heatmap/rythmes) et `SessionPreparationViews` ; cibles tactiles `>= 44 pt` (`AevoraPlatformMetrics.minimumHitTarget`/`minControlHeight`) sur suppression de brouillon Focus, filtres/menus/T1–T4/tableaux Historique et indicateurs de tâches.
  - **Alternative accessible B16 :** `HistoryHeatmapListView` partagée + bascule `Par mois` / `Calendrier` sur iOS et macOS avec décomptes localisés, bordure visible sur la journée sélectionnée et valeur `"niveau \(day.level)/4"`.
  - **Préférences système & sémantique :** replis opaques sous `accessibilityReduceTransparency || colorSchemeContrast == .increased` (`FocusScreen`, `TaskQueueScreen`, `HistoryScreen`), désactivation des transitions numériques `.contentTransition(.numericText())` sous `accessibilityReduceMotion` (`DurationDial`, `MacFocusControls`, `MenuTimerView`, `AevoraLiveActivity`), remplacement des dernières teintes brutes (`.green`/`.red`/`.orange`/`.blue`/`.indigo`/`.accentColor`) par `AevoraPalette`.
  - **Clavier :** garde `!isTaskFocused` sur `.onKeyPress(.escape)` dans `FocusScreen` pour ne jamais déclencher l’immersion pendant la saisie, et raccourci `.keyboardShortcut(.cancelAction)` dans l’éditeur de durée (`DurationDial`).
- **Internationalisation 7 langues (`L10N-001`) :**
  - Ajout de 21 nouvelles clés dans `Aevora/Localizable.xcstrings` (`785` clés au total, `0` manquante/`new` sur les 5 catalogues `.xcstrings` × 7 langues `fr/en/vi/es/nl/de/zh-Hans`).
  - Vrais pluriels `variations.plural` & `substitutions` (`"%lld conflits à résoudre"`, `"Estimation : %lld sessions"`, `"%lld réalisées · %lld prévues"`, `"%lld sessions · %@ · niveau %lld/4"`), suppression des concaténations `+` (`FocusScreen`, `CloudSyncService`, `CalendarCoordinator`, `AppSceneCoordinator`, `TimerRuntime`), propagation `.locale(locale)` + `Bundle.aevoraLocalized(for: locale)` dans vues et widgets.
  - Couverture `LocalizationTests` (pluriels, stabilité VoiceOver 1 Hz, titres personnalisés longs allemands, diacritiques vietnamiens et sinogrammes non traduits).
- **Périmètre du test iPad (`267/268` → `0` échec sur iPhone) :**
  - `iPhoneProductionRenderingTests.ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` est désormais conditionné à `UIDevice.current.userInterfaceIdiom == .pad` via `@Test(.enabled { ... })`, conservant 100 % de sa couverture sur iPad sans faux échec sur iPhone.
- **Preuves automatisées post-dernière édition :**
  - Xcode `My Mac` **277/277**, `iPad Pro 13-inch (M5)` **277/277**, `iPhone 18 Pro` **276/277 réussis + 1 ignoré (test iPad)** (`0` échec), SwiftPM Debug & Release **138/138 (19 suites)**, Release macOS & iOS signées `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `0` warning code / `1` préexistant `WidgetBackground`, `0` `DesignLab`/`AEVORA_ISOLATED_`), parité tokens/snapshots OK, 7 langues OK, 16 modifications `AevoraWidgets/Assets.xcassets/` préservées (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
- **Validations humaines & physiques restant ouvertes :** parcours VoiceOver vocal réel sur iPhone/iPad/Mac, clavier matériel complet, relecture linguistique par locuteurs des 7 langues, matrice réglages d’accessibilité sur appareils physiques, plus `PERF-001` autonomie/endurance, `TEST-003`/`005`/`006` et `SYS-001..004` physiques.

## Phase 09 — Performance, mémoire et énergie (`PERF-001` à `PERF-004`, `ARCH-003`), 2 décembre 2026

`PERF-002`, `PERF-003`, `PERF-004` et `ARCH-003` **Validés sur leur périmètre logiciel** (`transform/quiet-sophistication`, suite de `f64dbb4` / `SYS-004`, version **`2.0 (4)`** inchangée, Phase 10 non engagée). `PERF-001` reste **En cours** uniquement pour les mesures d’autonomie batterie / endurance physique sur appareils réels (iPhone, iPad, Mac) et la recette multi-heures (`TEST-006`). Défauts **`B06`** et **`B15`** résolus.

- **Isolation des ticks 1 Hz et réveils inutiles (`PERF-002`, `B06`, `B15`) :**
  - `TimerSessionModel.swift` : suppression des écritures `@Observable` à 1 Hz pendant le décompte (`liveDisplayedSeconds(focusMinutes:at:)`, `updateExtendWindow(at:)` calculé à la volée) ; arrêt de la tâche de tick lorsque l’intervalle est `pendingCompletion`.
  - `FocusPresentation.swift`, `DurationDial.swift`, `FocusScreen.swift`, `ContentView.swift`, `MacFocusControls.swift`, `MenuTimerView.swift`, `MiniWindowAttachment.swift` : séparation `FocusPresentation.coarse(...)` (sans observation 1 Hz pour barres/commandes/menus) vs `FocusPresentation.live(...)` et `TimelineView(.periodic)` strictement bornés aux seuls chiffres/jauges visibles (`withLiveValues`, `LiveFocusProgressTrack`, `ActiveSessionBar.liveCountdownText`/`liveProgressTrack`) avec garde `onAppear`/`onDisappear` et suppression des réassignations AppKit redondantes dans `MiniWindowAttachment`.
  - `HistoryScreen.swift` : suppression du `TimelineView(.periodic(by: 60))` ; remplacement par `currentDayReference` événementiel (`onAppear`, `scenePhase == .active`, sommeil ciblé jusqu’au prochain minuit local `DayRefreshKey`, notifications `NSSystemTimeZoneDidChange` et `NSCalendarDayChanged`).
  - `RemoteSessionView.swift` & `ActiveSessionProjection.swift` : remplacement de la boucle 1 s / 30 s par `RemoteSessionReceipt.nextDisplayTransitionDate(after:)` via `.task` ciblé et conditionnel à la visibilité.
  - `ActiveSessionSync.swift` (`B06`) & `CloudSyncService.swift` : arrêt de la boucle périodique 30 s hors consentement ou sans tombstone en attente (`shouldPoll`, `isPollingActive`, `reconcilePolling`) et backoff borné (`30–300 s` / `60–300 s`).
- **Agrégats historiques, CSV & file de tâches (`PERF-003`) :**
  - `HistoryScreen.swift`, `HistoryProjectSummary.swift`, `HistorySummary.swift`, `TaskQueueScreen.swift` : indexation unique `buildOrganizationLookup()`, dictionnaires pré-dimensionnés `HistoryProjectSummary`/`HistoryTaskEstimateSummary`, chemin rapide sans tri si déjà antéchronologique (`isDefaultSort`) + `SelectionSyncKey` dans `HistorySessionsWorkspace`, construction différée des exports (`HistoryExportDocument`/`HistoryReportDocument`), sérialiseur CSV direct en tampon d’octets UTF-8 (`HistoryExport.csvData` conservant RFC-4180 + protection anti-formules), et passe unique `TaskQueueMetrics.compute` pour la liste des tâches.
- **JSON 20 Mo, sauvegardes, fusion Cloud & concurrence (`PERF-004`, `ARCH-003`) :**
  - `LocalBackup.swift`, `CloudMerge.swift`, `BackupScreen.swift`, `CloudSyncService.swift`, `AppSceneCoordinator.swift` : ordre déterministe binaire `UUID.isOrderedBefore` sans allocation `uuidString`, dictionnaires pré-dimensionnés et cache de titres dans `CloudMerge` / `LocalBackup`, contrôle préalable `maxArchiveBytes` (20 Mio) avant allocation/décodage, exécution hors `@MainActor` sur `Task.detached` (encodage/décodage/aperçu `BackupScreen` et `PreparedSyncStep` + re-vérification `ModelContext` dans `CloudSyncService`), valeurs `Sendable` immuables sans jamais déplacer `ModelContext` entre actors, et assertions déterministes dans les tests.
- **Mesures & preuves post-dernière édition (détails et protocoles complets dans [VALIDATION.md](VALIDATION.md)) :**
  - **Traces `xctrace` Mac (`Mac17,9`, Apple M5 Pro, 24 Go, macOS 27.2.1, app Debug isolée `AEVORA_ISOLATED_*`) :**
    - Repos (8 s) : `2,00 ms` CPU Main Thread (`0,0 %` CPU `ps`), **`0` mise à jour SwiftUI**, RSS `128,9 → 142,6 Mo`.
    - Actif (`aevora://start?minutes=25`, 6 s) : CPU total **`777,60 → 196,00 ms` (`-74,8 %`)**, CPU Main Thread **`577,10 → 119,00 ms` (`-79,4 %`)**, mises à jour SwiftUI **`58 230 → 2 142` (`-96,3 %`)**, RSS plat (`181,7–191,9 Mo`), **`0` fuite** sous `xctrace --template Leaks`.
  - **Benchmarks synthétiques 50 000 sessions (`HistoryPerformanceTests`, SwiftPM) :**
    - Release (`-c release`) : `HISTORY_BASELINE` agrégats `450,21 → 371,62 ms` (**`-17,5 %`**), CSV `294,31 → 202,31 ms` (**`-31,3 %`**) ; `CloudMerge.merge` 50k (`18,44 Mo`) `235,84 → 96,00 ms` (**`-59,3 %`**, **2,46×**).
    - Debug : `HISTORY_BASELINE` agrégats `464,47 → 375,13 ms` (**`-19,2 %`**), CSV `337,91 → 255,28 ms` (**`-24,5 %`**) ; montée en charge `0 / 1k / 10k / 50k` vérifiée.
  - **Suites & Release :** SwiftPM Debug & Release **137/137 (19 suites)**, Xcode `My Mac` **268/268**, Xcode `iPad Pro 13-inch (M5)` **268/268**, `iPhone 18 Pro` **267/268** (seul test largeur iPad dédié), Release macOS & iOS signées `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `0` warning code / `1` préexistant `WidgetBackground`, `0` `DesignLab`/`AEVORA_ISOLATED_`), parité tokens/snapshots + 7 langues à `0` manquante.
- **Protection & limites :** Les **16 modifications utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` restent intactes (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`). Les mesures `xctrace` simulateur échouent sur `XRAugmentationManager` et ne remplacent jamais une mesure d’autonomie batterie sur appareils physiques (`PERF-001`, `TEST-003`, `TEST-005`, `TEST-006`).

## Phase 08 — Intégrations natives Apple (`SYS-001` à `SYS-004`), 2 décembre 2026

`SYS-001`, `SYS-002`, `SYS-003` et `SYS-004` **Implémentés — validations physiques sur appareils réels restantes** (`transform/quiet-sophistication`, version **`2.0 (4)`** inchangée, Phase 09 non engagée à ce jalon `SYS-004`). Stratégie d’économie appliquée (§10) : pas de galerie exhaustive ni de revue artistique indépendante intermédiaire (reportées à la Phase 12 `POLISH-001`).

- **Complément `SYS-004` livré (`SpotlightIndexer.swift`, `AppSceneCoordinator.swift`, `CloudSyncService.swift`, `ContentView.swift`, `SettingsScreen.swift`, `BackupScreen.swift`, `TaskQueueScreen.swift`, `SessionPreparationViews.swift`, `Localizable.xcstrings`, tests) :**
  - **Spotlight diagnostiquable & mise à jour/suppression (`B13`/`W10`) :** `SpotlightIndexDiagnostics` + `SpotlightIndexStatus` (`.idle`, `.disabled`, `.unavailable`, `.syncing`, `.indexed(itemCount:updatedAt:)`, `.failed(kind:detail:failedAt:)`), suppression des `try?` silencieux au profit d’erreurs d’étape (`SpotlightStageError`: `.fetch`, `.delete`, `.index`), messages génériques sans jamais exposer de titres ou noms de profils (`safeFailureDetail`), sérialisation empêchant un échec obsolète d’écraser `.disabled`, rafraîchissements câblés depuis `SettingsScreen` (même fenêtre Réglages macOS isolée), `TaskQueueScreen`, `FocusProfilesSettings`, `BackupScreen` (`merge`/`undo`) et `CloudSyncService` (après application de changements distants), et statut + action `Réessayer` / `Actualiser l’index` dans `SettingsScreen` (7 langues, `764` clés app).
  - **Continuité, Focus Filter & Liens entrants (`AppSceneCoordinator.swift`, `ContentView.swift`) :** `configureHandoffActivity` force `isEligibleForSearch = false` et `isEligibleForPublicIndexing = false` ; `handleSpotlightTarget` et `handleHandoffActivity` emploient des requêtes SwiftData `#Predicate` ciblées ; une cible Spotlight préparant une tâche/profil protège explicitement toute session active ou `pendingCompletion` (message dédié sans muter le minuteur) et planifie une resynchronisation Spotlight si la cible n’existe plus ou est terminée ; `applyFocusFilterProfileIfReady` applique automatiquement au retour à `.ready` un Focus Filter activé en cours d’intervalle.
  - **Preuves `SYS-004` après la dernière édition :** Xcode `iPad Pro 13-inch (M5)` **261/261**, Xcode `My Mac` **261/261**, `iPhone 18 Pro` **260/261** (seul `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` dédié largeur iPad, tous tests Phase 08/`SYS-004` verts), SwiftPM **132/132 (19 suites)**, Release iOS & macOS signés (`BUILD SUCCEEDED`, `codesign --verify --deep --strict`, `0` symbole `DesignLab`/`AEVORA_ISOLATED_`, `0` warning code / `1` préexistant `WidgetBackground`), parité `ci_post_clone.sh` + `cmp -s` OK, 7 langues à `0` clé manquante (`764` clés app, `46` widget). Recettes physiques Spotlight/Handoff/Focus Filter consignées dans `VALIDATION.md`.

- **Résumé `SYS-001` à `SYS-003` conservés :**
  - **Projection distante (`SYS-001`) :** carte synthétique lecture seule avec badge `Lecture seule` (`AevoraStatusPill`), icône d’appareil propriétaire, phase localisée (`Concentration · En pause`, `Pause · En pause`, etc.), décompte tabulaire `monospacedDigit()`, bannière d’incertitude (`TimelineView(.periodic)` 1 s actif / 30 s sinon) et `DisclosureGroup` « Détails de réception » exposant propriétaire, session/révision, `Publié par le propriétaire`, `Reçu sur cet appareil` et `Dernière lecture iCloud` (`ActiveSessionSync.shared.lastCheckedAt`), sans aucune commande/transfert distant.
  - **Dynamic Island & Live Activities (`SYS-002`) :** marque discrète `Aevora`, chiffres tabulaires `monospacedDigit()`, décompte/barre natifs passifs (`Text(timerInterval:countsDown:)`, `ProgressView(timerInterval:countsDown:)`) sans mises à jour ActivityKit à 1 Hz, largeur élargie `CompactTrailingView` (`>= 6000 s`), états `focusing`/`paused`/`breakActive`/`breakPaused`/`pendingSave` (« Enregistrement en attente »)/expiré (« Échéance atteinte » en ambre `.attention`), titres `.privacySensitive()`, pause/reprise de récupération protégées par UUID persistant `breakIntervalIDKey` + `commandToken` anti-rejeu, rejet immédiat `+5 min` pendant une pause (`.notApplicable`) ou `pendingCompletion`, réconciliation `TimerSurfaces` terminant les activités `isPendingSave`/`isExpired`, et propagation d’erreurs `FocusIntentError` sur le bridge `AevoraApp`.
  - **Widgets, Control Center, Intents & Liens (`SYS-003`) :** profil actif et durée configurée publiés via `publishProfiles()`, détection `configuredProfileMissing` (« Profil supprimé » + `widgetURL` de secours) et `!sharedStorageAvailable`, états `isPendingSave`/`isExpired`, `.privacySensitive()`, adaptation Liquid Glass (`@Environment(\.widgetRenderingMode)` + `.widgetAccentable()`), `FocusControlState` (« En attente » / « Actualiser »), propagation d’erreurs `StartFocusIntent` / `PauseFocusIntent` / `ResumeFocusIntent`, réconciliation `runtime?.process()` dans `FocusStatusIntent`, garde non destructive de `aevora://launch` pendant une session active ou `pendingCompletion`, et aide `SettingsScreen` (`B09`) différenciée iOS vs macOS.
- **Preuves exécutées après la dernière modification de code :**
  - **Tests :** Xcode `iPad Pro 13-inch (M5)` (iOS 27.2) **249/249** (`0` échec, `0` ignoré), Xcode `My Mac` (macOS 27.2.1) **249/249** (`0` échec, `0` ignoré), SwiftPM `AevoraCore` **132/132 (19 suites)** (`0` échec) ; `phase08RemoteSessionRepresentativeRenders` et les nouveaux tests unitaires/localisation/commandes vérifiés sur iOS et macOS (note : `ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` cible la largeur iPad sur simulateur iPad, tandis que tous les tests Phase 08 passent aussi sur `iPhone 18 Pro`).
  - **Builds, Release, Parité & Langues :** Debug `BuildProject` `iPhone 18 Pro` (`2,465 s`, `0` erreur, `AevoraWidgets.appex` embarquée vérifiée), lancement isolé `iPhone 18 Pro` en français (`AEVORA_ISOLATED_*`), Release iOS & macOS signés (`BUILD SUCCEEDED`, `codesign --verify --deep --strict` OK, version **`2.0 (4)`**, **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`**, `0` warning code — seul le warning préexistant `WidgetBackground` lié aux 16 assets utilisateur préservés), parité `ci_post_clone.sh` / `cmp -s` OK, 7 langues à `0` clé manquante (`Aevora/Localizable.xcstrings` `752` clés, `AevoraWidgets/Localizable.xcstrings` `46` clés).
  - **Rendus représentatifs hors Git :** `phase08-remote-session-light.png` (`1206×1260`) et `phase08-remote-session-multi-dark.png` (`1206×1920`), validés par OCR Vision.
- **Réserves & protection :** Les **16 modifications utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` sont strictement préservées (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), et `WidgetBackground` reste documenté sans altérer ces ressources. Validations physiques Dynamic Island / Lock Screen / Widgets / Control Center / Siri / CloudKit 2 appareils et `SYS-004` / phases 04–07 restent ouverts.

## Phase 07 — finalisation & revue indépendante iPadOS, 1 décembre 2026

`IPAD-001` et `IPAD-002` **Implémentés — validation physique, matériel clavier/pointeur, multitâche OS complet et VoiceOver humain restante** (non marqués `Validé`). Branche `transform/quiet-sophistication`, suite de `c87bada` (reprise d’urgence Codex GPT-6.1 Sol + revue indépendante Antigravity), version `2.0 (4)` inchangée, Phase 08 non engagée.

- **Récupération & finalisation livrée (`FocusScreen.swift`, `TaskQueueScreen.swift`, `SettingsScreen.swift`, `HistoryScreen.swift`, `Localizable.xcstrings`, `project.pbxproj`, `FocusPresentationTests.swift`, `LocalizationTests.swift`, `iPhoneProductionRenderingTests.swift`, `PHASE07_REVIEW.md`) :**
  - **Focus iPad (`FocusScreen.swift`) :** maintien du mode immersion à l’intérieur de `padWorkspace` (sans éjection vers la mise en page iPhone), scène centrée dédiée avec pilule flottante `Quitter l’immersion` + mention `Échap`, contrôles horizontaux proportionnés (`ViewThatFits`, sans méga-pilule 480 pt empilée, iPhone strictement inchangé), « Profils et pause » forcé sur 1 ligne en portrait 11", indices clavier discrets (`⌘↩`, `↑/↓ Durée`, `⌘R`), `.hoverEffect(.highlight)` et continuité du `UITextField` / brouillon conservée sur `1032 → 640 → 375 → 1032`.
  - **Réglages iPad (`SettingsScreen.swift`) :** nouveau `padSettings` (`NavigationSplitView` natif dès `760 pt` hors accessibilité AX, recherche live, sidebar épurée sans section `Minuteur` redondante, repli `mobileSettings` en compact/AX) et suppression de la double barre lors de l’ouverture de `HistoryScreen` depuis *Données et export* (`embedsInNavigationStack: false`).
  - **Tâches & Historique (`TaskQueueScreen.swift`, `HistoryScreen.swift`) :** surlignage de la ligne inspectée (`isInspected`), fermeture clavier `.onKeyPress(.escape)` de `.inspector`, suppression du bouton redondant `Terminé` en push compact (`showsCloseButton: false`), `.hoverEffect(.highlight)` et dispositions 2 zones côte à côte en Bilan large iPad.
- **Preuves exécutées après la toute dernière modification de code (`SettingsScreen.swift`) :**
  - **Tests :** Xcode `iPad Pro 13-inch (M5)` (iOS 27.2) **234/234** (`0` échec, `0` ignoré), Xcode `My Mac` (macOS 27.2.1) **234/234** (`0` échec, `0` ignoré), SwiftPM `AevoraCore` **131/131 (19 suites)**.
  - **Builds & Parité :** Debug `BuildProject` réussi (`XcodeListNavigatorIssues` = `0` issue), Release iOS & macOS signés `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `0` warning code ; seul `1` warning préexistant `WidgetBackground` lié aux assets widget utilisateur indexés), **`0` symbole `DesignLab` / `AEVORA_ISOLATED_`** en Release, parité octets `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift` OK, version `2.0 (4)` et 7 langues vérifiées (`0` clé manquante sur `Aevora/Localizable.xcstrings`, `Aevora-InfoPlist`, `AppShortcuts`, `AevoraWidgets/Localizable`).
  - **Galerie & preuves Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 07 Review/` (`63` images : `31` captures interactives simulateurs iPad 13"/11" dont 9 post-revue, `16` rendus contrôlés UIKit, `4` références `DesignLab`, `12` avant/après, `VALIDATION_REPORT.md`, `index.html`, `CAPTURES.json`, `SHA256.json` à `118` entrées vérifiées) + `~/Desktop/Aevora 3.0 — Phase 07 Review.zip` (`54M`, vérifié `unzip -tq`).
- **Réserves & protection :** Les **16 modifications utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` sont strictement préservées (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`). Appareil iPad physique, clavier/trackpad/pointeur réels, multitâche OS multi-apps complet, VoiceOver humain complet et validations physiques antérieures restent ouverts (`PHASE07_REVIEW.md`).

Les points de reprise Phase 06 et antérieurs ci-dessous sont historiques ; leurs réserves non levées restent ouvertes.

## Synthèse historique — 01/12/2026, Phase 06 · Fixed Focus Layout (correctif ergonomique iPhone)

Branche `transform/quiet-sophistication`, version **2.0 (4)** conservée (aucun changement de version/build, tag, TestFlight, déploiement CloudKit Production ou fusion `main`). Phase 07 non engagée ; moteur unique (`TimerSessionModel`), runtime, commandes, modèles SwiftData, Design System, 7 langues, parité app/extension et surfaces macOS strictement préservés.

- **Correction livrée (`FocusScreen.swift`, `iPhoneProductionRenderingTests.swift`) :**
  - **Écran Concentration iPhone fixe et adaptatif lorsque le contenu tient :** mesure exacte des contrôles bas (`.safeAreaInset(edge: .bottom)` simple ou empilé, sans boucle géométrique avec `.frame(minHeight:)`), adaptation dynamique de `dialSize` (`172...308 pt`), `stackSpacing`, `verticalPadding` et `completionCard(compactPadding:)` à `availableViewportHeight`, suppression de l’espaceur fantôme dans `showsMobileActiveMetaRow`, et désactivation conditionnelle du défilement/rebond (`.scrollDisabled(!requiresVerticalScroll)` + `.scrollBounceBehavior(.basedOnSize)` + réinitialisation sur ancre haute).
  - **Paysage iPhone fixe (`mobileLandscapeBody`) & presets 1 ligne :** seuil des 4 presets sur une rangée abaissé à `availableWidth >= 276` et défilement du panneau droit désactivé lorsque `landscapeTrailingContentHeight <= landscapeTrailingViewportHeight + 1`.
  - **Exceptions conditionnelles préservées :** défilement conservé dès que le contenu déborde réellement (`Dynamic Type AX3–AX5`, petites hauteurs, bannière d’erreur de sauvegarde volumineuse, titres longs), dans les sheets de préparation/tâches/profils et sur les onglets `Tâches`, `Historique` et `Réglages`.
- **Preuves exécutées après la toute dernière modification de code :**
  - **Tests Xcode & SwiftPM :** `RunAllTests` **234 / 234 iOS** (`iPhone 18 Pro`, iOS 27.2) et **234 / 234 macOS** (`My Mac`, macOS 27.2.1), **131 / 131 SwiftPM (19 suites)**, `0` échec, `0` ignoré.
  - **Builds & Parité :** Debug + Release iOS & macOS réussis (`0` warning dans `FocusScreen.swift` et l’app ; `0` symbole `DesignLab` en Release ; version `2.0 (4)`), `ci_post_clone.sh` (`SNAPSHOT_PARITY_OK`) et `cmp -s` tokens (`TOKENS_PARITY_OK`).
  - **Recettes interactives simulateurs isolées (`AEVORA_ISOLATED_*`, 25 captures après-correctif + 16 avant) :** `iPhone 18 Pro` (`402×874` FR clair/sombre — 7 états portrait + Prêt/Actif paysage à **`0,0 pt` de déplacement vertical sur balayage**, rotation cadran `25 → 53 min` intacte, erreur réelle `AEVORA_FAIL_SAVE_FLAG` + réessai propre, défilement sheet & onglets conservé), `iPhone 17e` (`390×844` FR clair — Prêt portrait/paysage, Actif, Suspendu et Récupération prête avec `43,0 pt` libres et **`0,0 pt` de déplacement vertical**), `iPhone 18 Pro Max` (`440×956` DE sombre — standard fixe **`0,0 pt`** et **`AX5` défilant automatiquement** `-330,0 pt` / `-86,6 pt` puis retour immédiat à **`0,0 pt`** au passage en `large`).
  - **Galerie avant/après Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Fixed Focus/` (`16` avant, `25` après simulateur, `40` rendus contrôlés, `README.md`) + `Aevora 3.0 — Phase 06 Fixed Focus.zip` vérifié `unzip -tq`.

## Synthèse historique — 01/12/2026, Phase 06 (revue indépendante & polish iPhone Antigravity)

Branche `transform/quiet-sophistication`, version **2.0 (4)** conservée (aucun changement de version/build, tag, TestFlight, déploiement CloudKit Production ou fusion `main`). Phase 07 non engagée ; moteurs (`TimerSessionModel`, `TimerRuntime`, `CalendarCoordinator`, `FocusCommands`, `FocusPresentation`, `FocusCommandLedger`), modèles SwiftData, sauvegardes, contrats CloudKit et `DesignLab` strictement préservés ; aucun fichier spécifique macOS modifié.

`IOS-001`, `IOS-002` et `IOS-003` : **Implémentés — revue indépendante et polish iPhone achevés, validation physique restante** (non marqués `Validé` faute d’appareil physique).
- **Améliorations livrées :**
  - **Zéro warning Release iOS (`TimerSurfaceSnapshot.swift` app + widget)** : suppression de `nonisolated` sur `@Parameter` de `FocusControlToggleIntent`, éliminant les 3 diagnostics Swift 6 préexistants tout en préservant la parité binaire exacte.
  - **Focus iPhone & Récupération (`FocusScreen.swift`, `DurationDial.swift`)** : suppression du conflit `.bar` / cadran sur la récupération `05:00` (désormais intégralement visible avec `completionCard` sur `iPhone 18 Pro` et `iPhone 17e`), restauration du CTA bas dès l’initialisation `GeometryReader` à hauteur nulle, proportions petit écran ajustées (`154 pt` libres entre presets et `Démarrer`), presets 1 ligne adaptatifs, paysage 2 colonnes équilibré (`874×402`), noms de profils actifs localisés (`Lecture`/`Lesen`/`阅读`), haptique `+5 min` (`commandHapticTick += 1`) et suppression des césures `AX5` allemandes (`Bearbeiten`, `Aufgabe`, `Profile und Pausen`).
  - **Tâches, Profils & Historique (`TaskQueueScreen.swift`, `SessionPreparation.swift`, `SessionPreparationViews.swift`, `HistoryScreen.swift`, `HistorySummary.swift`, `LocalizationTests.swift`, `iPhoneProductionRenderingTests.swift`)** : métadonnées de tâches sur 2 lignes non tronquées, heure raccourcie sous durée dans `Sessions`, pluriel singulier exact dans `Bilan` (`1 min · 1 session` via `aevoraLocalized(for:)`), 58 rendus contrôlés UIKit et couverture localisée 7 langues renforcée.
- **Preuves exécutées après la toute dernière modification de code (`HistoryScreen.swift`) :**
  - **Tests Xcode & SwiftPM :** `RunAllTests` **234 / 234 iOS** (`iPhone 18 Pro`, iOS 27.2) et **234 / 234 macOS** (`My Mac`, macOS 27.2.1), **131 / 131 SwiftPM (19 suites)**, `0` échec, `0` ignoré.
  - **4 Builds verts (`0` warning, `0` erreur) :** macOS Debug, macOS Release signée (`0` symbole `DesignLab`), iOS Simulator Debug et iOS Device Release signée (`0` symbole `DesignLab`). Parité `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift` (`diff -u` vide).
  - **Recettes interactives simulateurs isolées (`AEVORA_ISOLATED_*`, 27 captures vérifiées OCR) :** `iPhone 18 Pro` FR (prêt, sheet titre libre `Écrire l’été 🧠`, rotation directe cadran `22:00`, actif, pause `+5 min`, paysage prêt/actif, arrière-plan/reprise `59:13`, récupération `05:00`, accessoire sur tous onglets, tâches peuplées, Bilan `1 min · 1 session`, sélection heatmap `mardi 1 décembre 2026`, **export CSV écrit dans Fichiers** `Aevora.csv` 139 octets, **retry après erreur réelle `AEVORA_FAIL_SAVE_FLAG` sans doublon** `2 sessions · 2 min`), `iPhone 17e` (`390×844` prêt/actif/récupération), `iPhone 18 Pro Max` (`DE Dark AX5` sans césure et `ZH-Hans Light AX3`).
  - **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Final Review/` (27 captures simulateur, 58 rendus contrôlés, 2 références `DesignLab`, 12 paires Avant/Après, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `.zip` vérifié `unzip -tq` ; galerie précédente `Phase 06 Review` intacte.
- **Validations restant ouvertes (non revendiquées) :** protocole physique `IOS-003` sur iPhone Taptic Engine, VoiceOver humain complet, énergie physique (`xctrace` simulateur échoue toujours par assertion `XRAugmentationManager`), export/import JSON interactif, et intégrations Apple signées (`TEST-003` CloudKit, EventKit, Widgets/Activity).

## Synthèse historique — Phase 06 Codex (1 décembre 2026)

`IOS-001`, `IOS-002` et `IOS-003` implémentés, validation complémentaire restante. Branche `transform/quiet-sophistication`, version **2.0 (4)** inchangée. Aucun moteur, runtime, schéma, snapshot, token, réglage de signature ou distribution modifié.

Focus iPhone : préparation facultative en sheet, titre libre multiligne, durée numérique stable au clavier, faible hauteur lisible, commandes pleine largeur, accessoire natif inline/expanded et haptique des interactions indépendante du retour de fin. Les passes interactives isolées ont permis de corriger les défauts de clavier (dont titre DE AX5), état vide Tâches, confirmation, durée et paysage. Test de relance ajouté pour la cohérence du titre de tâche sélectionnée.

Builds Debug Mac/iOS réussis ; derniers résultats Xcode **227/227** chaque destination (journaux Swift Testing : **188 cas macOS**, **186 cas iOS**, 27 suites), SwiftPM **131/19 suites**. Benchmark synthétique : **464,47 ms**, CSV **337,91 ms**. Release finales signées réussies ; trois avertissements iOS distincts sur l’Intent partagé inchangé. Aucun résultat de performance iPhone déduit : xctrace a échoué dans Instruments.

Détails et limites : [PHASE06_REVIEW.md](Archives/PHASE06_REVIEW.md), [VALIDATION.md](VALIDATION.md), reprise [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md). Les réserves physiques/VoiceOver/CSV/énergie des phases 04/05 restent ouvertes. Phase 06 non marquée Validé ; phase 07 non engagée.

## Synthèse historique — 01/12/2026, Phase 05 (revue indépendante & polish Antigravity)

Branche `transform/quiet-sophistication`, version **2.0 (4)** conservée (aucun tag, release, TestFlight ni fusion `main`). Phase 06 non commencée ; options `MAC-004` maintenues en report sans ajout de service/permission.

`MAC-002`, `TASK-001`, `HIST-001`, `MAC-003` : **Implémentés — revue indépendante et polish desktop achevés, vérifications manuelles complémentaires documentées**.
- **Améliorations livrées (`ContentView`, `FocusScreen`, `TaskQueueScreen`, `HistoryScreen`, `SettingsScreen`, `LocalizationTests`, `MacProductionRenderingTests`) :**
  - Extraction de `ActiveSessionBarContainer` dans `ContentView.swift` (les ticks 1 Hz n’invalident plus `NavigationSplitView`, `HistoryScreen` ni `TaskQueueScreen`).
  - Workspace Focus aligné et contextuel (presets 4 colonnes à grande largeur, panneau contextuel complet sans menus imbriqués, bouton principal proportionné, rappel `Échap` en immersion).
  - Tâches & Inspecteur hiérarchisés (séparation préparation vs édition/achèvement, fixtures réalistes multi-projets/emoji).
  - Bilan Historique apaisé à grande largeur, Swift Charts affinés sur séries variées, heatmap accessible avec défilement horizontal, séparation stricte des filtres Sessions.
  - Confirmation empirique sur vraie fenêtre sombre (`live_settings_dark.png`) que la sidebar `SettingsScreen` native est lisible (artefact hors écran non répercuté dans le code).
- **Preuves exécutées après la dernière modification de code :**
  - `RunAllTests` **217 / 217 macOS** (`My Mac`), **217 / 217 iOS** (`iPhone 18 Pro`, iOS 27.2), **131 / 131 SwiftPM (19 suites)**, `XcodeListNavigatorIssues` : **0**.
  - **Release macOS signée** (`BUILD SUCCEEDED`, **`0` warning**, `codesign --verify --deep --strict` valide, `0` symbole/chaîne `DesignLab`, `0` chaîne `AEVORA_ISOLATED_`), parité tokens/snapshots `cmp -s` OK, 7 langues vérifiées.
  - **Performances (`POMODORO_BENCHMARK=1` + `xctrace`) :** 50 000 sessions médiane **486,40 ms** (CSV **337,45 ms**) ; `Time Profiler` 4 s isolé : repos `1` échantillon (`0,00 ms` Main Thread), actif `234 ms` CPU (`229 ms` MT), Historique pendant ticks `312 ms` CPU (`257 ms` MT, Mini-minuteur ouvert).
  - **Recette macOS isolée réelle (`AEVORA_ISOLATED_*`) :** 16 captures réelles vérifiées par OCR (480×440 / 900×700 / 1180×760, conservation brouillon, sidebar, Immersion, Mini-minuteur, sombre `+5 min`, création tâche, sauvegarde réelle `Terminer et conserver`, Bilan/Sessions peuplés, Corbeille, Réglages clair/sombre).
  - **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 05 Final Review/` (`188` PNG, 12 comparaisons Avant/Après, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `.zip` vérifié `unzip -tq`. Galerie antérieure `Phase 05 Review` préservée intacte.
- **Reste manuel court (non marqué `Validé` par honnêteté) :** boîte de dialogue système export CSV (`NSSavePanel`), énergie physique prolongée, parcours VoiceOver humain complet et essai visuel `AEVORA_FAIL_SAVE_FLAG=1`.

## Synthèse historique — 1 décembre 2026, Phase 04 (revue finale Antigravity)

`MENU-001`, `MENU-002`, `MAC-001` **implémentés et raffinés — validation physique finale restante** : Command Center macOS perfectionné (hiérarchie, titre libre, profils, tâches, 7 bilans quotidiens), Mini Player horizontal compact (`300 pt`) / développé (`324 pt`) avec repli `AX5`, correction d'une fuite `100 %` CPU / `1,82 Go` RSS dans `MenuBarTimerLabel` (`MenuTimerView.swift`) et de la boucle au repos `MenuBarExtra(isInserted:)` (`AevoraApp.swift`), déduplication de fenêtre `aevora://`, et suppression des derniers warnings Swift 6 (`0` warning Xcode). Version **2.0 (4)**, moteur unique et schémas SwiftData inchangés ; branche `transform/quiet-sophistication`.

Preuves nouvelles exécutées après le dernier correctif :
- Builds Debug `My Mac` (macOS 27.2.1) et `iPhone 18 Pro` (iOS 27.2) sans erreur ni warning (`0` issue) ; **204 / 204 tests Xcode macOS**, **204 / 204 tests Xcode iOS**, **126 tests SwiftPM / 17 suites**.
- Build **Release macOS signé** (`codesign --verify --deep --strict` OK, `0` symbole `DesignLab`), parité octets `TimerSurfaceSnapshot.swift` & `AevoraDesignTokens.swift`, 5 catalogues × 7 langues (`698` clés app + `37` widget, `0` manquante / `new` / `needs_review`).
- **Recette macOS isolée réelle** (`AEVORA_ISOLATED_VALIDATION_DIR`, aucune donnée personnelle modifiée) : 2 captures réelles (`screencapture -x -l` + OCR) en français (`real_fr_ready.png`, `real_fr_focusing.png` via `aevora://start?minutes=15` dans la même fenêtre) + **62 rendus AppKit contrôlés** (dont `fr`/`de`/`zh-Hans`, 7 bilans quotidiens, `AX5`, Contraste augmenté / opaque) + 14 paires Avant/Après dans `~/Desktop/Aevora 3.0 — Phase 04 Final Review` (+ `.zip` vérifié).
- **`PERF-001` (`xctrace`, Debug isolé, M5 Pro) :** repos stable `0,0 %` CPU `ps` (`33 ms` Main Thread sur 10 s, `0` wakeup `TimelineView`) ; concentration sans fenêtre `4,3 %–9,2 %` CPU `ps` et `170–174 Mo` RSS plat (vs `100,0 %` CPU et `1 820 Mo` en 7 s avant correctif).

Restent à exécuter manuellement par le propriétaire (TCC Accessibilité `-25211` / matériel requis) : clic physique sur l'icône `MenuBarExtra` (navigation clavier/`VoiceOver`, fermeture/réouverture avec brouillon), Mini Player multi-écrans / Spaces / plein écran / veille-réveil / relance et *Énergie* Release dans Moniteur d'activité (procédure dans `VALIDATION_REPORT.md` du dossier Bureau). Phase 05 non démarrée à la date de cette revue Phase 04.

Les sections datées du 30 novembre ci-dessous conservent le contexte historique ; le présent bloc et les entrées Phase 04 de `VALIDATION.md` font autorité pour ce lot.


État documentaire consolidé le **30 novembre 2026**. Produit présent : **2.0 (4)**, vérifié dans `Aevora.xcodeproj/project.pbxproj`. La transformation « Quiet Sophistication » est engagée en préparation technique : TEST-001 validé au kickoff, TEST-002/PERF-001 partiels ; aucun code de refonte modifié. Reprise : [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md).

## Implémentation et maturité

| Domaine existant | Preuve disponible | Limite / suite |
| --- | --- | --- |
| Moteur unique, échéance absolue, segments actifs, cycles, auto-start indépendant, +5 min, recommandation/report, restauration, fin idempotente, frontière de commandes unifiée (`FocusCommands`), présentation dérivée & routes typées (`FocusPresentation`, `AppSceneCoordinator`) | Code, Phase 02 complète (`CORE-001`..`003`, `ARCH-001`..`002`) validée (périmètre unitaire/contrôlé, 182/182 Mac & iOS, 116/116 SwiftPM) | Endurance et surfaces système physiques (`TEST-005`) à recetter |
| Préparation, profils/préféré, titres récents/épinglés, immersion | Code ; modèles/préférences et validation UTF-8/profils testés (`CORE-003`) | Parcours complets à revalider ; profils et épingles locaux |
| Tâches/projets, estimations, ordre, filtre projet, gestes iOS | Code et tests de données ; validation UTF-8 commune 32 768 octets (`CORE-003`, B17 résolu) | Recherche et détail dédiés absents ; B02 AX5 ; recettes UI interactives à refaire sous Phase 05 |
| Historique, jours/semaine/mois/année/personnalisé, comparaisons, moyennes/rythmes, heatmap, objectifs, répartition projet/tâche | Code et calculs testés | UI bilan/sessions encore mêlée ; preview B14 ; sélection heatmap B16 ; tout l’historique chargé |
| Correction titre/projet, corbeille, CSV sécurisé, bilan texte, JSON v1 ≤20 Mo avec fusion/annulation | Tests de logique et migrations ; recettes partielles | Pas de purge définitive, CSV sans restauration ; JSON exclut profils/épingles/objectif hebdo/repos |
| Menu Mac, menu système, raccourcis locaux, Mini compact/développé | Phase 04 implémentée, builds/tests du 01/12 ; préparation/commandes/bilan autonomes | Recette réelle clavier/VoiceOver/veille/Spaces/multi-écrans et mesures restantes ; rendus contrôlés uniquement |
| Sidebar Mac, onglets iOS, réglages communs, clair/sombre | Code | Pas de scène Settings Mac ; iPad utilise branche iOS ; B18 thème entre scènes |
| CloudKit archive privée, fusion trois versions, conflits/backoff/compte | Tests contrôlés ; lecture Development réelle datée ; fonctionnement Production rapporté par utilisateur | Convergence applicative complète à deux appareils non démontrée ; TEST-003 |
| Projection distante lecture seule, consentement séparé, outbox/révisions/tombstones | Code et tests de transports contrôlés | B04 schéma/transport signé non validés ; B05 incertitude attendue ; B06 réveils ; aucun contrôle/transfert |
| Widgets Small/Medium, Live Activities/Dynamic Island, Control Center iOS, App Intents/Siri, Spotlight, Handoff, filtre Concentration | Code ; contrats testés ; observations simulateur historiques | Disponibilité et exécution physiques à recetter ; pause de récupération sans commandes Activity ; B08/B09/B11/B13 |
| EventKit, notifications locales, sons PCM, tactile iOS | Code ; programmation simulée et génération PCM testées | Permissions/reprise, événements réels, livraison/son/haptique non certifiés ; B07/B12 |
| Sept langues fr/en/vi/es/nl/de/zh-Hans, cinq catalogues | Catalogues présents et tests de ressources | Présence ≠ qualité linguistique ; relecture humaine et matrice visuelle ouvertes |

Absents : Flow autonome, chronomètre montant, contrôle/transfert distant, app Watch, lancement à la connexion, raccourcis globaux, purge générale et planification intelligente. Voir Future Backlog ; ne pas reconstruire leurs voisins déjà existants.

## Dernières preuves datées

| Source / date | Résultat historique | Ce que cela ne prouve pas |
| --- | --- | --- |
| Audit 30/11/2026, sections R/N | Builds Mac et simulateur iPhone réussis ; **145 tests Mac**, **145 simulateur**, **97 SwiftPM / 12 suites** ; parité réussie | Aucun de ces tests relancé pendant la consolidation ; pas 290 cas métier différents |
| Même audit, benchmark Debug synthétique | 50 000 sessions, 7 passes, médiane agrégats/recherche **473,81 ms** ; CSV **333,58 ms**, 50 001 lignes | Ni fluidité du vrai écran ni CPU/RAM/énergie |
| VALIDATION, audit production 29/11 | 127 tests sur Mac, iPhone physique et simulateur ; codesign strict Development ; lecture archive CloudKit Development | Ni nouvelle projection signée ni distribution Mac |
| VALIDATION, C-01/C-07 30/11 | 145/145 Mac et simulateur, 97 SwiftPM ; previews distantes et section de consentement | Pas de transport serveur de projection |

Journal détaillé : [VALIDATION.md](VALIDATION.md). L’audit du 30/11 contient ses propres résultats, désormais référencés dans ce journal ; artefacts temporaires à vérifier avant réemploi.

## Risques et travaux ouverts

Aucun P0 de perte de données démontré dans l’audit. B01–B18 restent ouverts : code confirmé, déduction, risque ou absence de validation selon le [registre ROADMAP](ROADMAP.md#registre-des-problèmes-b01b18). Aucun correctif revendiqué par cette consolidation. Priorités : baseline reproductible, attribution robuste, commandes communes, défauts AX5/contraste puis Design System et autonomie du menu Mac.

CloudKit : témoignage utilisateur positif sur l’archive Production distinct de la procédure historiquement en attente dans ICLOUD_PRODUCTION. Ne pas réécrire ce document localement modifié ; vérifier l’environnement signé avant conclusion. Le type de projection active reste séparé et non validé. Aucun déploiement autorisé.

## Livraison et environnement

App native multiplateforme, extension AevoraWidgets, AevoraTests ; banc SwiftPM AevoraCore indépendant, sans dépendance. Minimums déclarés iOS/macOS 27.2, Swift 5.0 ; compatibilité effective du produit distribué à vérifier. Identifiants et récupération : [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md).

Dernier tag documenté : `testflight-2.0-b4`, release `d979e34`, après fonctionnel `0631522`. Lecture distante `git ls-remote` lors du complément workflow : tag b4 déréférencé d979e34 et main ff89b4f confirmés avant commit documentaire ; GitHub connecté confirme dépôt privé/main, aucun statut combiné sur ff89b4f. Les workflows Apple ne sont pas exposés par ces résultats. Ni exécution Xcode Cloud ni disponibilité TestFlight du build 4 confirmées. `Delivery/` conserve le candidat **1.0 (1) Development**, pas une archive actuelle de distribution.

État Git initial de la consolidation : ` M Aevora.xcodeproj/project.pbxproj`, ` M ICLOUD_PRODUCTION.md`, `A  audit-2026-11-30.md`. Préservés. Aucun travail Swift engagé ; seule DOC-001 peut devenir Validé après contrôle documentaire.

## Lire selon le besoin

[AGENTS](AGENTS.md) : règles ; [PROJECT_CONTEXT](PROJECT_CONTEXT.md) : architecture ; [ROADMAP](ROADMAP.md) : futur ; [DESIGN_SYSTEM](DESIGN_SYSTEM.md) : cible UI ; [TRANSFORMATION_PROGRESS](TRANSFORMATION_PROGRESS.md) : reprise ; [CONSOLIDATION_REPORT](Archives/CONSOLIDATION_REPORT.md) : tri/traçabilité documentaire ; [audit complet](Archives/audit-2026-11-30.md) : référence approfondie ; [archives](Archives/CONSOLIDATION_2026-11-30.md) : versions antérieures inactives.

## Workflow permanent — complément du 30/11

[RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md) centralise Git/versionnement/distribution. Development et Milestone autorisent commits et push contrôlés, pas TestFlight ; release uniquement pour jalon explicitement autorisé. main actuelle, transformation future sur branche dédiée après arbre propre. Script et infrastructure existants conservés ; version **2.0 (4)** inchangée. Compteur Cloud distinct du build local à vérifier. Triggers tag-only historiquement documentés, **configuration serveur actuelle à confirmer avant push** ; aucune livraison dans cette mission. Suivi du commit/push dans TRANSFORMATION_PROGRESS et VALIDATION.

Sauvegarde du complément : commit local `5cb00bb` (consolidation/design/roadmap/workflow), puis relevé documentaire de suivi. main distante lue à `ff89b4f` avant commit ; **aucun push effectué tant que les conditions de distribution serveur ne sont pas confirmées**. Les trois changements utilisateur initiaux restent séparés et préservés. Les anciennes phrases de non-commit dans les rapports datés décrivent la mission initiale, remplacées ensuite par cette autorisation Git complémentaire.

## Baseline kickoff — 30/11/2026, 19:10–19:20 Paris

Résultats **nouvellement exécutés** (repris et complétés ci-dessous en reprise Antigravity) sur code `da47ee2` avec changements documentaires utilisateur connus : BuildProject My Mac 1,501 s et simulateur iPhone 18 Pro 2,519 s réussis ; 145/145 tests Xcode sur chaque destination ; SwiftPM 97/97 ; benchmark Debug 50 000 sessions médiane 465,74 ms ; Instruments alors bloqué Cocoa 513/EPERM.

## Reprise Antigravity & Phase 01 — 30/11/2026

- **Git & préservation utilisateur (`GIT-001` — Validé sur périmètre local & push GitHub sans tag)** : commit dédié `8a88003` enregistrant `audit-2026-11-30.md` et sa référence `Aevora.xcodeproj/project.pbxproj` selon autorisation propriétaire ; faute de frappe `CloudKtesit` dans `ICLOUD_PRODUCTION.md` restaurée à `CloudKit Console` et doublon indexé/supprimé `Archives/RELEASE_WORKFLOW.md` désindexé ; `main` synchronisée sans tag à `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe` et branche `transform/quiet-sophistication` créée proprement.
- **Xcode Cloud (`CI-001` — En cours)** : confirmation utilisateur enregistrée (`Default` : tags `testflight-*` et manuel `main` uniquement, aucun déclencheur branche/PR, Build/Test/Archive iOS+macOS, `Aevora` `Required To Pass`, Internal TestFlight iOS+macOS groupe `Test`, aucun autre workflow actif branche/PR). **Non vérifié directement sur les serveurs Apple** ; aucune distribution TestFlight iOS/macOS prouvée sans run réel.
- **Re-validation `TEST-001` (Validé)** : re-exécuté sur `96946e3` + modifications doc utilisateur (code/ressources identiques à `8a88003`) : `BuildProject` iPhone 18 Pro (4,025 s, 0 warning) et My Mac (1,364 s, 0 warning), `RunAllTests` **145/145** sur iOS et **145/145** sur macOS, SwiftPM **97 tests / 12 suites**, parité `ci_post_clone.sh` OK, 5 catalogues `.xcstrings` × 7 langues (0 manquante / `new` / `needs_review`).
- **Avancement `TEST-002` (En cours)** : parcours interactif iPhone 18 Pro exécuté (prêt → démarrage en une action sans tâche → actif → suspendu → dialogue Terminer/Abandonner → Tâches → Historique live → Réglages → mode sombre, session fermée proprement) + previews `iPad Pro 13-inch (M5)` (`ContentView`, `TaskQueueScreen`, `SettingsScreen`, `FocusScreen` `de`) et `iPhone 18 Pro` (`AX5`, `zh-Hans`, `BreakRecommendationScreen`, `RemoteSessionView`, `AevoraWidgets`). Timeout `RenderPreview` Mac (>5 s) et échec type-check preview `HistoryScreen` (B14) reproduits.
- **Avancement `PERF-001` (En cours)** : `xcrun xctrace` accessible sous Antigravity (Cocoa 513 levé). Matériel relevé (`MacBook Pro Mac17,9`, Apple M5 Pro 15 cœurs, 24 Go, macOS 27.2.1). Benchmark SwiftPM 50k sessions : Debug médiane **483,20 ms** (CSV 335,17 ms), Release médiane **497,93 ms** (CSV 313,24 ms). Premières traces simulateur Debug `xctrace` (`Time Profiler` 6 s : CPU lancement max 100 % / moy. 53,67 %, repos médiane 30,00 % / moy. 40,73 %, **1 hang main thread 1,32 s** à 5,33 s ; `Allocations` 5 s enregistrée). Traces Release symboliquées Mac/iPhone et énergie physique restantes.
- **Phase 02 complétée (`CORE-001`, `CORE-002`, `ARCH-001`, `ARCH-002`, `CORE-003` — Validés le 30/11/2026 sur périmètre unitaire/contrôlé)** : progression des pauses restaurées stabilisée (`breakTotalSeconds`), attribution durable avant activation (`OrganizationStore.prepareAndCaptureFocusStart`, `activeAttributionTarget`), frontière de commandes unifiée (`FocusCommands` + `FocusCommandLedger` + `transitionGeneration`), présentation dérivée et routes typées (`FocusPresentation`, `AppSceneCoordinator`, `ContentView` 882 → 499 lignes), et validation UTF-8 commune (32 768 octets, `TitleValidation`, `B17` résolu). Validation finale : **116/116 SwiftPM (15 suites)**, **182/182 Xcode `My Mac`**, **182/182 Xcode `iPhone 18 Pro`**, parité snapshots et 7 langues verts ; `XcodeListNavigatorIssues` : 0.
- **Clôture `DS-004` & Achèvement Phase 03 (`DS-001`, `DS-002`, `DS-003` — Validés le 30/11/2026)** : direction artistique `Quiet Sophistication` approuvée sur `Visual Review V2`, défauts résiduels V2 corrigés dans `Aevora/DesignLab/` (`#if DEBUG`) et rattachés aux lots cibles, puis Design System de production implémenté (`Services/AevoraDesignCore.swift`, `DesignSystem/AevoraDesignMetrics.swift`, `DesignSystem/AevoraDesignTokens.swift` + parité `AevoraWidgets/AevoraDesignTokens.swift`, `DesignSystem/AevoraSharedComponents.swift`), cadran chronographe 300° (`DurationDial.swift` + éditeur borné `1...180` + repli linéaire `AX3–AX5` sans halos), propagation multi-scènes (`AevoraApp`, `FocusScreen`, `BreakRecommendationScreen`, `SessionPreparationViews`, `ContentView`, `MenuTimerView`, `RemoteSessionView`, `AevoraLiveActivity`, `AevoraWidgets`). Validation finale Phase 03 : **122/122 SwiftPM (16 suites)**, **189/189 Xcode `My Mac`**, **189/189 Xcode `iPhone 18 Pro`**, rendus réels + OCR (`dial_*`, `ds003_*` fr/en/`de`/`zh-Hans`/`AX5` à `0` troncature), parité tokens/snapshots, `Release` macOS `BUILD SUCCEEDED` avec **0 symbole `DesignLab`**, et 7 langues `.xcstrings` vertes.
- **Suite recommandée** : achever la recette macOS réelle de **Phase 04 (`MENU-001`, `MENU-002`, `MAC-001`)**, code désormais implémenté sur `transform/quiet-sophistication`.

## Phase 05 — démarrage autorisé, 01/12/2026

Le propriétaire rapporte un premier essai manuel favorable de la phase 04 (« semble fonctionnelle ») et autorise explicitement la phase 05. Aucun scénario précis n’est attesté par ce retour. Les recettes physiques, VoiceOver, multi-écrans/Spaces/veille et énergie Release de la phase 04 restent ouvertes.

Premier lot MAC-002/MAC-003 en cours : composition Focus macOS séparée de la composition mobile, AnyLayout conservant l’identité du champ de préparation pendant le reflow, sidebar pilotée par largeur, scène Settings indépendante avec catégories natives et mêmes clés de préférences. Moteur et runtime inchangés. BuildProject macOS réussi ; 204/204 tests Xcode macOS réussis. Une preview étroite de Focus a été générée et inspectée, sans validation interactive revendiquée.
# Notes / Calendrier 3.3 — 07/12/2026

Travail local non livré : accès Notes étendu, notes ajoutées aux nouvelles écritures Calendrier et à la mise à jour explicite depuis l'historique ; marqueur reconnu sur sa première ligne complète. Validation partielle seulement : voir VALIDATION.md et HANDOFF.md. Le chantier iCloud préexistant reste à auditer avant livraison.
