# Aevora — état actuel

État documentaire consolidé le **30 novembre 2026**. Produit présent : **2.0 (4)**, vérifié dans `Aevora.xcodeproj/project.pbxproj`. La transformation « Quiet Sophistication » est engagée en préparation technique : TEST-001 validé au kickoff, TEST-002/PERF-001 partiels ; aucun code de refonte modifié. Reprise : [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md).

## Implémentation et maturité

| Domaine existant | Preuve disponible | Limite / suite |
| --- | --- | --- |
| Moteur unique, échéance absolue, segments actifs, cycles, auto-start indépendant, +5 min, recommandation/report, restauration, fin idempotente | Code et suites métier historiques | B01 jauge de pause restaurée ; B10 attribution après départ ; endurance à recetter |
| Préparation, profils/préféré, titres récents/épinglés, immersion | Code ; modèles/préférences testés | Parcours complets à revalider ; profils et épingles locaux |
| Tâches/projets, estimations, ordre, filtre projet, gestes iOS | Code et tests de données ; recettes synthétiques datées | Recherche et détail dédiés absents ; B02 AX5 ; B17 borne des titres |
| Historique, jours/semaine/mois/année/personnalisé, comparaisons, moyennes/rythmes, heatmap, objectifs, répartition projet/tâche | Code et calculs testés | UI bilan/sessions encore mêlée ; preview B14 ; sélection heatmap B16 ; tout l’historique chargé |
| Correction titre/projet, corbeille, CSV sécurisé, bilan texte, JSON v1 ≤20 Mo avec fusion/annulation | Tests de logique et migrations ; recettes partielles | Pas de purge définitive, CSV sans restauration ; JSON exclut profils/épingles/objectif hebdo/repos |
| Menu Mac, menu système, raccourcis locaux, mini-minuteur flottant | Implémentés et builds/tests historiques | Menu sans choix tâche/profil/durée ni conserver/abandonner/bilan ; Spaces/multi-écrans/clavier à recetter |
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

[AGENTS](AGENTS.md) : règles ; [PROJECT_CONTEXT](PROJECT_CONTEXT.md) : architecture ; [ROADMAP](ROADMAP.md) : futur ; [DESIGN_SYSTEM](DESIGN_SYSTEM.md) : cible UI ; [TRANSFORMATION_PROGRESS](TRANSFORMATION_PROGRESS.md) : reprise ; [CONSOLIDATION_REPORT](CONSOLIDATION_REPORT.md) : tri/traçabilité documentaire ; [audit complet](audit-2026-11-30.md) : référence approfondie ; [archives](Archives/CONSOLIDATION_2026-11-30.md) : versions antérieures inactives.

## Workflow permanent — complément du 30/11

[RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md) centralise Git/versionnement/distribution. Development et Milestone autorisent commits et push contrôlés, pas TestFlight ; release uniquement pour jalon explicitement autorisé. main actuelle, transformation future sur branche dédiée après arbre propre. Script et infrastructure existants conservés ; version **2.0 (4)** inchangée. Compteur Cloud distinct du build local à vérifier. Triggers tag-only historiquement documentés, **configuration serveur actuelle à confirmer avant push** ; aucune livraison dans cette mission. Suivi du commit/push dans TRANSFORMATION_PROGRESS et VALIDATION.

Sauvegarde du complément : commit local `5cb00bb` (consolidation/design/roadmap/workflow), puis relevé documentaire de suivi. main distante lue à `ff89b4f` avant commit ; **aucun push effectué tant que les conditions de distribution serveur ne sont pas confirmées**. Les trois changements utilisateur initiaux restent séparés et préservés. Les anciennes phrases de non-commit dans les rapports datés décrivent la mission initiale, remplacées ensuite par cette autorisation Git complémentaire.

## Baseline kickoff — 30/11/2026, 19:10–19:20 Paris

Résultats **nouvellement exécutés**, code da47ee2 avec changements documentaires utilisateur connus : BuildProject My Mac 1,501 s et simulateur iPhone 18 Pro 2,519 s réussis ; 145/145 tests Xcode sur chaque destination ; SwiftPM 97/97 (12 suites) ; parité et catalogues sept langues réussis. Aucun warning/error trouvé dans les deux logs de build. Durées incrémentales, pas lancement utilisateur.

Benchmark synthétique Debug activé, 50 000 sessions/7 itérations : médiane 465,74 ms, CSV 335,60 ms, 11 000 résultats et 50 001 lignes. Quatre captures de previews fictives inspectées ; Mac/iPad sans rendu exploitable, History type-checking de preview en échec. Instruments bloqué Cocoa 513/EPERM y compris réessai élargi. Aucun CPU/RAM/énergie/latence UI mesuré ; pas de recette CloudKit physique. Détail et artefacts : dernière entrée VALIDATION, copie temporaire `/private/tmp/aevora-kickoff-baseline-20261130/`.

Direction artistique : DS-004 prêt, planches haute fidélité et approbation explicite du propriétaire avant DS-001/propagation. CORE-001/002/003 et A11Y-001 prêts pour corrections ciblées, sans attendre CloudKit. Git : main reste utilisée tant que les triggers serveur et la sauvegarde des trois modifications utilisateur ne sont pas confirmés ; aucune branche forcée, aucun tag/version/distribution.
