# Rapport de consolidation Aevora — 30 novembre 2026

Mission préparatoire effectivement réalisée sur la documentation. **Aucun développement de la transformation**, aucune livraison et aucune opération Git mutante. Vision : Quiet Sophistication. Rapport de tri et de vérification ; les tâches futures restent dans ROADMAP, leur suivi compact dans TRANSFORMATION_PROGRESS.

## A — Résultat du pré-tri

Tous les Markdown du dépôt recensés par `rg --files -g '*.md'` (hors .git/.build) : **11 documents initiaux**. Les nouveaux documents ajoutent les deux références demandées (Design System et suivi), ce rapport et une archive unique. Les versions remplacées sont copiées intégralement, aucun document supprimé ou déplacé.

| Document initial / contexte | Catégorie / action | Périmètre et informations conservées | Obsolescence, doublons ou dépendances | Importance future |
| --- | --- | --- | --- | --- |
| AGENTS.md, règles permanentes 29–30/11 | Conserver et actualiser | Invariants détaillés, compatibilité, sécurité, Git/livraisons | Version figée 2.0 (2) retirée ; ordre de lecture et priorité du mandat ajoutés ; règles métier non réduites à un résumé fragile | Obligatoire, entrée des agents |
| CURRENT_STATE.md, checkpoints 2.0 | Remplacer par version consolidée ; original archivé | Inventaire présent, version lue 2.0 (4), preuves datées, limites | Retirer procédures répétées et backlog ; 119/127/145 replacés dans leur contexte ; dépend de VALIDATION et code | Obligatoire, présent uniquement |
| PROJECT_CONTEXT.md, index opérationnel | Conserver et actualiser | Routage par domaine, propriétaires, modules et suites ; architecture cible argumentée | Clarifier modes Intents ; compléter nouvelles suites et distinguer graphe cible/actuel ; pas de journal ni roadmap recopiée | Lecture des sections utiles |
| ROADMAP.md, phases P0–P7 et ajouts 29–30/11 | Remplacer ; original intégral archivé | Tous anciens IDs tracés ; intents futurs et critères historiques accessibles | Statuts hétérogènes, sujets déjà codés, anciennes langues et blocages ; nouvelle source unique pour futur | Référence des tâches exécutables |
| VALIDATION.md, journal multi-lots | Conserver intégralement et compléter | Commandes, artefacts, résultats et échecs historiques, récupération | Chronologie parfois non triée ; ne pas réécrire les preuves ; ajout d’un index courant et d’une entrée documentaire | Source unique des cas exécutés |
| LOCAL_DEVELOPMENT.md, reconstruction/livraison | Simplifier et actualiser ; original archivé | Identités, signature, builds/tests, récupération, archives, Organizer/Git Cloud | Répétitions de compte/profil Mac et version périmées ; procédures consolidées, état produit renvoyé à CURRENT_STATE | Référence spécialisée procédures |
| ICLOUD_PRODUCTION.md, diagnostic 29/11, modifié avant mission | Conserver intégralement, aucun octet modifié | Cause serveur, schéma, recette, accès/autorisation | « pas exécuté » historique vs témoignage ultérieur : nuance dans CURRENT_STATE, pas réécriture du travail utilisateur | Critique, lire pour schéma/distribution |
| ACTIVE_SESSION_PROTOCOL.md, décision 30/11 | Conserver intégralement | Contrats, identité, outbox, révisions, incertitude, compte, schéma et recette | IDs C-01/C-07 historiques maintenus ; correspondance ROADMAP ; pas d’amendement de protocole pour B05 | Critique pour toute évolution distante |
| AUDIT_PROGRESS.md, audit correctif 29/11 | Référence historique à emplacement conservé | Corrections et mesures alors exécutées, limites/procédures | Statuts de signature/Production ensuite dépassés ; simple bannière vers état courant, corps intact | Approfondissement daté, pas ordre actif |
| audit-2026-11-30.md, audit 2.0 (4), ajouté/indexé avant mission | Conserver intégralement comme référence historique | Inventaire, niveaux de preuve, B/T/U/V/W et résultats | Ne remplace pas vérification du checkout ; ses propositions sont arbitrées dans ROADMAP | Référence approfondie sur demande |
| Delivery/README.md, candidat 1.0 (1) | Référence historique à emplacement conservé | Livrable Development, vérifications ZIP/dSYM, reprise Organizer | Ne décrit pas build 4 ni blocages actuels ; bannière seule, procédures intégrales gardées | Critique si réemploi archive historique |

Nouveaux : DESIGN_SYSTEM (cible graphique), TRANSFORMATION_PROGRESS (reprise), CONSOLIDATION_REPORT (ce rapport), Archives/CONSOLIDATION_2026-11-30 (copies exactes préconsolidation). Pas de fusion physique risquant les références Xcode. Une archive logique avec bannière convient aux rapports déjà référencés ; le navigateur Xcode peut ouvrir les nouveaux fichiers depuis le disque, sans modifier le projet.

## B — Contradictions et redondances traitées

- Version 2.0 (2) dans AGENTS/LOCAL vs (4) dans projet : CURRENT_STATE possède désormais la valeur présente ; procédures ne figent plus un build.
- Tests 83/89/119/127/145 et SwiftPM 81/91/97 : événements datés, pas résultats concurrents. Le 30/11 fournit 145/145/97 historiques ; aucun nouveau résultat applicatif ici.
- Signature Mac bloquée dans les checkpoints puis réussie avec profils Apple Development : ancienne limite conservée en archive, distribution Mac et recettes toujours distinctes.
- Upload initial d’abord impossible puis confirmé Organizer, tags build 3/4 ensuite poussés : distinguer tentative shell, upload, déclenchement Cloud et disponibilité testeurs. Aucun état serveur actuel supposé.
- CloudKit Production « non déployé » dans document localement modifié et fonctionnement rapporté par utilisateur : conserver les deux provenances ; la convergence complète et le nouveau type de projection restent à prouver.
- Quatre langues anciennes contre sept catalogues actuels ; 648 contre 664 clés dans app : reprendre les langues réelles, éviter un nombre volatil comme garantie de qualité linguistique.
- Widgets décrits comme ouvrant toujours l’app contre Intents interactifs iOS : B09 conservé, correction de texte planifiée, pas déclarée déjà faite.
- App Intents « au premier plan » dans règles générales contre interactions background/main : distinguer processus propriétaire et mode d’exécution. Les commandes usuelles foreground et interactions background sont documentées ; aucun changement de contrat de code.
- B-01/B-02 anciens (signature/Instruments) ≠ B01/B02 audit (pause/AX5). Tables séparées et correspondances explicites évitent la collision.
- Machine à états, immersion, profils, statistiques, menu, Mini, Activity, widgets, cloud, projection déjà présents : aucune tâche ne les recrée sous un nouveau nom. Leur maturité produit et leur validation sont séparées de la présence de code.
- Ordres de priorité historiques Cloud-First et refonte UI : remplacés par dépendances réelles ; cloud non requis pour raffinement local, mais requis pour extension cloud. Anciennes intentions conservées au Future Backlog.
- Git auto-push et release permanente contre interdiction actuelle : mandat utilisateur prioritaire, rappel explicite dans AGENTS/LOCAL/suivi. Aucun commit « documentaire obligatoire » effectué.

## C — Hiérarchie documentaire

AGENTS = règles ; PROJECT_CONTEXT = vision/architecture et routage ; CURRENT_STATE = état livré/limites/provenance ; ROADMAP = futur et traçabilité ; DESIGN_SYSTEM = spécification UI ; TRANSFORMATION_PROGRESS = reprise ; VALIDATION = preuves exécutées ; LOCAL_DEVELOPMENT = procédures ; ICLOUD_PRODUCTION/ACTIVE_SESSION_PROTOCOL = contrats/procédures spécialisés. Rapports d’audit, Delivery et Archives = références historiques.

Ordre court : AGENTS → CURRENT_STATE → TRANSFORMATION_PROGRESS → tâche ROADMAP → sections spécialisées. Pas de relecture obligatoire de l’audit complet. Toute décision future doit modifier la source de vérité concernée plutôt que recopier la tâche partout. Aucun gain de tokens chiffré revendiqué ; l’objectif est de réduire les lectures et répétitions nécessaires.

## D — Architecture cible recommandée

Conserver les trois cibles actuelles et le banc SwiftPM indépendant. Séparation logique initiale, puis dossiers de présentation par plateforme uniquement quand des compositions indépendantes le justifient. Diagramme et justification dans PROJECT_CONTEXT : Core/Models/Services partagés, commandes dans le processus principal, Design System et présentation dérivée, Mac/iOS/iPad spécialisés, surfaces système alimentées par projections. Aucun moteur secondaire, migration de données, extraction en frameworks ou MVVM imposé.

## E — Direction artistique retenue

Anneau signature, bleu, neutralité et typographie système ; états explicites, une action principale et temps dominant. Verre sur contrôle/navigation, surfaces d’information stables ; densité desktop, parcours tactile et colonnes iPad. DESIGN_SYSTEM définit tokens, métriques initiales, états, motion, contrastes, interactions, wireframes et spécifications des écrans/surfaces. Ce sont des critères futurs, pas des maquettes validées par rendu.

## F — Nouvelle roadmap

14 phases 00–13 et Future Backlog séparé ; unités cohérentes, chaque tâche possède statut, priorité, plateforme, contexte/objectif, dépendances, fichiers, complexité/risque/impact/maintenance, acceptation et validation. DOC-001 seule clôturée. Registre B01–B18 avec preuve/gravité/plateforme/fichiers/correction/tests/phase ; 25 invariants T ; 10 U + 10 V + 13 W tous tracés et ancienne roadmap indexée. Aucun P0 inventé.

## G — Nombre de tâches

| P0 | P1 | P2 | P3 | Total |
| --- | --- | --- | --- | --- |
| 0 | 24 | 25 | 11 | 60 |

| Phase | P0 | P1 | P2 | P3 | Total |
| --- | --- | --- | --- | --- | --- |
| 00 — Préparation et consolidation documentaire | 0 | 1 | 0 | 0 | 1 |
| 01 — Baseline et sécurisation | 0 | 5 | 1 | 0 | 6 |
| 02 — Fondations métier et architecture | 0 | 3 | 2 | 0 | 5 |
| 03 — Design System et identité graphique | 0 | 2 | 2 | 0 | 4 |
| 04 — macOS Menu Bar Command Center | 0 | 2 | 1 | 0 | 3 |
| 05 — macOS Workspace | 0 | 2 | 2 | 1 | 5 |
| 06 — iOS Experience | 0 | 1 | 2 | 0 | 3 |
| 07 — iPadOS Experience | 0 | 0 | 2 | 0 | 2 |
| 08 — Apple System Experience | 0 | 2 | 2 | 0 | 4 |
| 09 — Performance Engineering | 0 | 1 | 4 | 0 | 5 |
| 10 — Accessibilité et localisation | 0 | 1 | 2 | 0 | 3 |
| 11 — Qualité et intégrations réelles | 0 | 2 | 1 | 0 | 3 |
| 12 — Final Polish | 0 | 0 | 2 | 0 | 2 |
| 13 — Release Readiness | 0 | 2 | 2 | 0 | 4 |
| Future Backlog | 0 | 0 | 0 | 10 | 10 |

Les tâches Future Backlog sont des décisions de portée large à étudier, pas des engagements de fonctionnalités. La distribution ne détermine pas un calendrier ; dépendances et conditions matérielles gouvernent le démarrage.

## H — Dépendances principales

Baseline avant modification ; attribution sûre avant façade commune et multiplication des points de départ ; états dérivés/Design System avant refontes ; mesures avant optimisation lourde ; identité et rejeu avant nouveaux contrôles de pause ; produits signés et protocole avant promesse distante ; recettes physiques et non-régression avant revue release. Les phases tardives d’accessibilité/performance consolidant les preuves n’autorisent pas à différer leurs exigences pendant les lots UI.

## I — Recommandations reportées ou écartées

Reportées : Flow/chronomètre, contrôle/transfert distant, Watch, planification et Calendrier avancé, profils/préférences cloud et sauvegarde versionnée étendue, purge définitive, transport incrémental et mutualisation physique du snapshot, note de reprise et insights supplémentaires. Options desktop (login, Dock/menu seul, global, palette) à étudier dans MAC-004. Raisons : bénéfice à confirmer, risque de contrat, validation préalable et coût de support. Pas de disparition silencieuse : Future Backlog et correspondances des anciens IDs.

Écartées pour la transformation : reconstruction du moteur existant, seconde logique de timer, multiplication mécanique packages/targets, Swift 6 global pour modernisation, gamification imposée et gestion de projets généraliste. W13 n’est pas rejeté définitivement, seulement différé tant que la CI de parité suffit.

## J — Risques majeurs et plan technique

Le tableau relie les fichiers demandés à un problème concret, un gain et une stratégie ; aucune extraction n’est justifiée par la longueur seule. Constats statiques de l’audit confrontés aux lectures ciblées, pas profilage actuel.

| Fichier / responsabilité | Problème / bénéfice attendu | Tâche et risque à contrôler | Validation requise |
| --- | --- | --- | --- |
| ContentView.swift | Navigation par entiers, liens/reprise/commandes/attribution mêlés ; isoler parcours testables | CORE-002, ARCH-001/002 ; perte de route ou double effet | Ancien lien/Handoff/filtre, multi-fenêtre, départ attribué et retry |
| HistoryScreen.swift | Nombreuses passes, Query complète, Bilan/Sessions mêlés et preview fragile ; composants cohérents puis calcul mesuré | HIST-001, PERF-003 ; cache périmé/totaux amputés | Équivalence DST/filtres/CSV, preview et trace du vrai écran |
| SettingsScreen.swift | Catégories et effets regroupés, aide périmée ; scènes natives sans perdre préférences | MAC-003, IOS-002 ; perte de clé/choix | Inventaire préférences avant/après, permission refusée et thème multi-scène |
| MenuTimerView.swift | Commandes réduites, timeline au repos ; autonomie et moindre réveil | MENU-001/002, PERF-002 ; nouveau chemin de départ divergent | Journée menu seule, parité commandes, réveils mesurés |
| FocusScreen.swift | Présentation commune sous-exploitant largeur, styles répétitifs ; lisibilité et adaptation | DS-001/002, MAC-002, IOS-001 ; modification involontaire de l’état | Captures/matrice et même moteur/temps/attribution |
| TaskQueueScreen.swift | HStack AX5, recherche absente, compteurs complets ; reflow et navigation directe | TASK-001, CORE-003, PERF-003 ; filtre/réordre incorrect | AX5, titre UTF-8, ordre sous filtre, compteurs exacts |
| CalendarCoordinator.swift | Orchestration dépasse le nom, attribution post-départ, effets dispersés ; frontière de commandes plus fiable | CORE-002, ARCH-001, TEST-005 ; rollback incomplet et doublon EventKit | Crash/save/replay, calendrier capturé, permissions et événements réels |
| TimerSessionModel.swift | Progression de pause volatile ; stabiliser sans reconstruire états/temps | CORE-001 ; compatibilité v4 et ancien décodeur | Pauses restaurées, segments, cycles et anciens snapshots |
| TimerRuntime.swift | Déjà propriétaire unique ; conserver save avant auto-start et clarifier commande appelée | ARCH-001, TEST-004 ; callback doublé/fin acquittée tôt | Hors fenêtre, retry disque, transition concurrente et relance |
| CloudSyncService.swift | Snapshots/JSON complets et MainActor, dépendances globales ; réduire coût seulement après mesure | PERF-004, ARCH-003 ; local modifié pendant upload ou réponse compte obsolète | Tests contrôlés déterministes, 20 Mo, mesure et convergence signée |
| ActiveSessionSync.swift | Boucle opt-out et sémantique de fraîcheur ; économie sans fausse présence | PERF-002, SYS-001 ; tombstone perdu/confirmation artificielle | Compte/génération/outbox/opt-out, polling identique et appareil signé |
| TimerSurfaces.swift | Réconciliation sérielle déjà présente ; garder projections dédupliquées et harmoniser commandes | SYS-002/003, ARCH-003 ; activité doublée et titre exposé | Activity réelle foreground/background/stale, parité, titre opt-in et aucun publish par tick |

Risques transversaux : schémas/v4/v1 et anciennes identités, erreurs attribution/rejeu, fausse preuve de vie, title leakage, cache d’agrégats, état multi-fenêtre, environnement Development confondu avec Production. Aucun gain énergie/RAM annoncé avant PERF-001.

## K — Fichiers créés et modifiés

Créés : DESIGN_SYSTEM.md, TRANSFORMATION_PROGRESS.md, CONSOLIDATION_REPORT.md, Archives/CONSOLIDATION_2026-11-30.md. Modifiés : AGENTS.md, CURRENT_STATE.md, PROJECT_CONTEXT.md, ROADMAP.md, LOCAL_DEVELOPMENT.md, VALIDATION.md ; bannière seulement dans AUDIT_PROGRESS.md et Delivery/README.md. Aucun déplacement. ICLOUD_PRODUCTION.md, ACTIVE_SESSION_PROTOCOL.md et audit intégral préservés.

## L — Vérifications réalisées

État Git inspecté avant écriture : project.pbxproj et ICLOUD_PRODUCTION modifiés, audit ajouté/indexé. Empreintes SHA-256 initiales relevées sur 89 fichiers sources/configurations/catalogues/Markdown pertinents ; contrôle final différentiel. Lecture des documents et rapprochement audit/code avec XcodeRead/XcodeGrep : intervalProgress/snapshot, runtime, attribution UI/Intent, polling/receipts, popover, lignes de tâches, heatmap, Activity tint, textes widgets et bridge. Métadonnées projet/Package/entitlements/plists/scripts et couleurs inspectées en lecture seule. Recherche Apple locale DocumentationSearch pour Liquid Glass ; skills architecture-context-manager et apple-design-pro consultés.

Contrôles finaux : **54 tâches**, **87 dépendances sans cycle**, **51 liens locaux/ancres valides**, couverture des 76 entrées B/T/U/V/W. Résultats exécutés détaillés dans VALIDATION : liens locaux actifs, références de tâches, unicité des IDs, dépendances sans cycle, couverture B/T/U/V/W, conservation exacte des originaux archivés, fichiers protégés et index Git. Aucun build/test applicatif requis ni lancé : documentation seule selon AGENTS.

## M — Limites

Ce travail n’est pas un nouvel audit dynamique exhaustif. Vérifications de code ciblées pour les décisions structurantes ; les autres constats conservent leur niveau de preuve historique et leur besoin de reproduction. Aucun rendu, manipulation UI, profilage, test applicatif ou accès serveur actuel. Les artefacts temporaires de l’audit ne sont pas garantis encore disponibles. Qualité linguistique et accessibilité matérielle non certifiées. Les mesures et variantes colorimétriques du cahier des charges sont des cibles à valider.

L’archive conserve les références relatives originales, à résoudre depuis la racine ; elle est exclue du parcours actif. Les documents sensibles/historiques conservés peuvent mentionner des blocages dépassés : leurs bannières ou CURRENT_STATE en donnent le contexte. Aucun document volumineux historique n’est imposé à chaque nouvelle conversation.

## N — Première mission recommandée

**TEST-001 — Établir la baseline reproductible.** Inspecter le Git alors présent, choisir explicitement destinations Mac/simulateur, exécuter builds/suites/parité et consigner les vrais résultats. Ensuite CORE-001 est un premier correctif limité, avec reproduction de pause restaurée ; CORE-002 et ARCH-001 sont les fondations avant extension du menu. Ne pas commencer la refonte depuis un lot graphique couvrant tout le projet.

## O — Confirmation de non-modification du code

Cette mission écrit uniquement du Markdown. Aucun Swift/modèle/ressource/configuration Xcode/entitlement/distribution/bundle ID/schéma ni donnée utilisateur modifié par l’agent. project.pbxproj peut rester signalé modifié : c’était déjà le cas au départ et son empreinte est conservée. Même protection pour ICLOUD_PRODUCTION et l’audit indexé. Aucun commit, push, tag, stash, reset, build, téléversement ou déploiement.

## Complément autorisé — visibilité Xcode

Après la consolidation, instruction utilisateur complémentaire : ajout ciblé des références DESIGN_SYSTEM, TRANSFORMATION_PROGRESS et de ce rapport à la racine du navigateur ; groupe Archives pour copie historique et README Delivery. Aucun déplacement physique. XcodeGlob retrouve les 15 Markdown, XcodeLS confirme la racine et XcodeRead ouvre les nouvelles références. Comparaison structurelle du projet : cinq références et un groupe ajoutés, aucun réglage ni objet préexistant modifié en dehors des enfants du groupe racine, aucune appartenance aux targets/ressources. Ce complément autorisé est la seule exception aux confirmations de non-modification de configuration de la mission initiale ci-dessus. Détails dans VALIDATION ; règle permanente ajoutée à AGENTS. Aucun code, donnée ni livraison.

## Complément workflow Git et distribution

RELEASE_WORKFLOW devient la source unique des règles détaillées. L’autorisation permanente de commit/push ordinaire remplace l’interdiction initiale ; aucune release dans cette mission. Stratégie main stable + branche temporaire de transformation, Conventional Commits et jalons sans tags tant que Any Tag reste possible. Cinq tâches supplémentaires ouvertes : GIT-001, CI-001/002, VERSION-001, TESTFLIGHT-001 ; comptages ci-dessus actualisés, les 54 tâches/87 dépendances de la consolidation initiale restent une preuve historique. Un document racine Xcode ajouté, aucune version/signature modifiée. La configuration serveur Apple reste à confirmer ; état effectif du commit/push dans VALIDATION et réponse de fin de mission. Aucun sujet distant déclaré validé par la rédaction d’une procédure.

## Renvoi kickoff — baseline et validation artistique

La consolidation ne recommence pas : résultats du lancement dans VALIDATION et statuts dans TRANSFORMATION_PROGRESS. TEST-001 désormais validé, TEST-002/PERF-001 partiels ; DS-004 ajouté avant propagation avec approbation artistique explicite et fixtures isolées. Comptages actualisés à 60 tâches ; les constats de non-test/non-commit du rapport initial sont historiques, pas l’état du kickoff. Aucun moteur/interface de production modifié.
