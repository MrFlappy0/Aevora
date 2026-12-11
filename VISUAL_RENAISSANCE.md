# Aevora — Product Reinvention

## État local — 10 décembre 2026

Cette passe fait évoluer l’expérience native Focus, History et Tasks, durcit le retry CloudSync et prépare les visuels locaux à partir des captures finales. Elle reste locale : aucun commit, push, upload ou publication. Les captures propriétaire nommées dans le brief n’étaient pas disponibles; le propriétaire a demandé d’utiliser les captures locales.

## Direction visuelle retenue

Trois directions haute fidélité du Design Lab ont été rendues côte à côte sur iPhone 18 Pro / iOS 27.2 : **Pure Precision**, **Quiet Intelligence** et **Refined Atmosphere**. La comparaison et ses critères sont dans [Comparisons/Design Directions/README.md](Delivery/Visual%20Renaissance/Comparisons/Design%20Directions/README.md), avec les trois rendus Xcode. **Quiet Intelligence** a été retenue pour son équilibre entre cadran précis, contexte utile, simplicité native et sobriété. L’implémentation finale reprend ces principes en simplifiant le prototype : l’action et le cadran 300° dominent, la préparation reste facultative, les états iCloud n’apparaissent qu’en cas d’attente ou d’action requise. Les prototypes sont des previews SwiftUI, pas des captures de l’app exécutée; ils ne sont pas inclus dans le manifeste des assets authentiques.

## Produit intégré

- **Focus** : hiérarchie d’accueil allégée; cadran à ouverture 300° avec repères de durée 15–180 min; préparation et action principale plus lisibles; état Shared Focus silencieux en fonctionnement normal et visible lorsqu’une commande attend ou qu’un blocage requiert l’attention. Le moteur, les bornes, le démarrage sans tâche et les réglages accessibles restent en place.
- **History** : aperçu hebdomadaire et statistiques réorganisés; le premier écran mobile met en avant le graphique et les chemins vers les détails; la carte des moyennes apparaît à côté du graphique sur large iPad et plus bas sur téléphone. Aux tailles Dynamic Type d’accessibilité, les raccourcis trimestriels se replient en grille et la légende passe en pile verticale. Les filtres, sessions et périodes restent accessibles.
- **Tasks / préparation** : All représente le filtre global; une sélection de projet supprimée retombe sur Tous; une recherche ou un filtre sans correspondance affiche un état neutre et un retour global. L’état terminé seul est regroupé sans liste vide « À faire »; Mac conserve une table compacte. Le modèle ne possède pas de catégorie distincte : le regroupement utilise les projets.
- **CloudSync** : le backoff transitoire est exponentiel, jitteré et plafonné à 10 min; les erreurs réseau et d’archive invalide conservent les données locales et restent visibles. Le minimum `retryAfter` CloudKit reste prioritaire, y compris après recréation du service et lors d’un retry manuel; après réinitialisation de l’uptime, le délai complet est repris prudemment. Tests simulés seulement; aucune convergence CloudKit réelle n’est revendiquée.

## Contributions des agents

- **Focus Experience** : FocusScreen.swift et SharedFocusViews.swift; statut Shared Focus contextuel, commandes et composition Focus simplifiés.
- **History Experience** : WeeklyReviewScreen.swift; isolation des valeurs de prévisualisation et fixture de revue hebdomadaire synthétique. Le travail de composition du résumé hebdomadaire a aussi été intégré et relu dans la passe principale.
- **Planning & Tasks** : TaskQueueScreen.swift et tests de filtres; sections terminées, états sans résultat et réinitialisation des filtres.
- **CloudKit Reliability** : revue du cycle de vie des commandes en attente et signalement d’un état qui pouvait disparaître pendant l’envoi. Cette revue n’a pas modifié de fichier; la correction/présentation de l’état a été intégrée dans les vues Focus et couverte par les tests simulés.

## Captures et supports

Les captures XCTest finales sont dans Delivery/Visual Renaissance/Original Captures/, sous Product Reinvention Final 2026-12-10 v4/{Light,Dark} pour iPhone 18 Pro et iPad Air 13-inch (M4). Elles couvrent Focus, Tasks, History et la revue hebdomadaire avec données synthétiques.

Le kit App Store actif contient six compositions iPhone/iPad régénérées depuis les captures v5 du dernier état validé. Les trois compositions Mac anciennes et les exports Press Kit du 9 décembre sont archivés et exclus des galeries actives. Le Product Reinvention Press Kit contient une composition horizontale iPad+iPhone, une carrée et une verticale. Les quatre exports Web actifs proviennent aussi des captures v5. Sources, dimensions et empreintes sont consignées dans les manifestes et [ASSET_INVENTORY.md](Delivery/Visual%20Renaissance/ASSET_INVENTORY.md).

Les supports restent des brouillons locaux soumis à revue propriétaire. Aucune soumission App Store, publication Web ou distribution externe n’a eu lieu.

## Preuves et limites

- Les captures XCTest v4 ont réussi 1/1 sur iPhone 18 Pro et 1/1 sur iPad Air 13-inch (M4); quatre vues en apparence claire et sombre. Les trois directions ont été rendues via Xcode Preview sur iPhone. Les previews Mac Focus, Tasks et Weekly Review existent aussi; Tasks à 360 × 480 pt est sous la largeur minimale de fenêtre de 480 pt, et le preview History a expiré pendant le type-check après 30 s. Les previews ne prouvent pas l’exécution runtime.
- Le test d’interaction Mac 918 × 766 pt a échoué trois fois avant l’activation de l’app; aucune assertion de fenêtre ou du bouton Start n’a été atteinte et aucune capture Mac courante n’est revendiquée.
- Les recours isolés n’ont pas donné de runtime : le binaire lancé directement a quitté avec le code 134, le test CLI Xcode a buté avant les tests sur le plugin macro Preview, et LaunchServices n’a pas laissé Aevora ouverte. Aucun clic Start ni capture actuelle Mac n’est revendiqué.
- Le build Xcode pour tests macOS a réussi après les changements de retry et de filtre. Les suites ciblées CloudSyncService et TaskWorkspaceFilter ont passé **32/32** sur My Mac/fournisseurs simulés. Elles couvrent jitter borné, retry-after persistant après recréation/reset d’uptime, merge après serverRecordChanged, réseau indisponible, archive invalide, conflits de préférence, filtre global, recherche et projet supprimé/renommé.
- Les tests ciblés Mac précédents avaient passé 61/61 avant la dernière correction History; ce nombre n’est pas présenté comme validation après celle-ci.
- Le scénario précis d’un conflit « Focus Duration 60 contre 38 » n’a pas pu être reproduit : la capture qui le décrivait n’était pas disponible localement et aucun CloudKit réel n’a été utilisé. Le code confirme les règles de fusion et la récupération concurrente testée avec transport simulé, pas la cause du cas observé.
- Le rendu navigateur du site n’a pas été vérifié : le serveur local n’a pas pu ouvrir son socket et le navigateur disponible a refusé les URL file://. Les sources et les JPEG ont été régénérés et vérifiés statiquement.
- Aucun appareil physique, VoiceOver réel, profilage Instruments exploitable, latence réseau mesurée, transaction CloudKit/APNs réelle ou validation de convergence interappareils n’a été exécuté.

**Prochaine action exacte :** reprendre la validation Mac avec un runner Xcode/UI alternatif aux chemins déjà échoués, stockage et préférences isolés, puis vérifier la fenêtre 918 × 766 pt, l’inspecteur et le clic Start. Ensuite, inspecter le site via un aperçu navigateur autorisé. Garder la reproduction du conflit 60/38 et les recettes matérielles CloudKit/APNs ouvertes jusqu’à disponibilité d’une capture, d’un compte et d’appareils de test.

## Reprise visuelle et revue croisée — 10 décembre 2026

La capture iPad de suivi a été rendue après la correction d’alignement Focus. Le contenu prêt se centre lorsque sa hauteur tient dans l’écran et s’aligne en haut lorsque le défilement devient nécessaire. Le cadran, l’action Start et la préparation apparaissent ensemble et équilibrés dans les PNG Light/Dark. Les anciens originaux v4 sont conservés. Le contrôle visuel du site local aux formats 1280 × 720, 320 × 900 et 768 × 1024 confirme le chargement du hero, des images iPad/iPhone et des vues Tasks/History; l’illustration History passe du mode semaine à l’année. Le serveur d’aperçu a été arrêté après la revue. Voir `VALIDATION.md` pour les dimensions, chemins et limites de cette vérification.

La revue croisée a confirmé quatre points suivis dans le code :

- Focus : sur iPad portrait, l’état prêt de v4 laissait un grand vide sous le cadran; le centrage de suivi a réduit ce déséquilibre. Une autre revue a relevé que `pending` confondait commande utilisateur et réservation d’archive; `hasPendingCommand` pilote désormais le message et l’action de retry, tandis que le verrou de réservation reste conservé.
- History : les calculs et la navigation des périodes restent présents. La capture annuelle synthétique AX5 a révélé que les raccourcis trimestriels horizontaux débordaient; aux tailles d’accessibilité ils utilisent maintenant une grille adaptative, tandis que la légende se verticalise. Le test de capture passe sur iPhone et iPad; le Q4 iPhone est sous la barre flottante au premier écran et atteint par défilement. Les états annuels vides et sélectionnés et une validation VoiceOver réelle restent à couvrir. Aucun défaut de calcul n’a été établi par cette revue.
- Tasks : « Clear filters » remettait auparavant l’état à To Do; la recherche vide pouvait alors rester vide s’il n’y avait que des tâches terminées. La remise à zéro utilise maintenant All. La capture Mac garde un léger rognage supérieur du premier rang; l’état reste à réexaminer dans une fenêtre active.
- CloudSync : une suppression de baseline ignorée pouvait permettre qu’un ancien baseline serve d’ancêtre après changement de compte. Le baseline est maintenant associé au propriétaire CloudKit courant et son usage est refusé si la provenance manque ou ne correspond pas. Le test simulé de régression passe; aucun compte réel ou scénario multiappareil n’a été exercé.

Les huit PNG iPad de suivi par apparence et quatre PNG annuels AX5 (iPhone/iPad, vue annuelle/légende) sont ajoutés sans remplacer les originaux. L’asset Website Focus iPad, la composition App Store iPad Focus et l’export horizontal Press dérivent du Focus de suivi; les autres scènes continuent d’utiliser v4. Le manifeste recense **97 originaux**, quatre dérivés Website, neuf compositions App Store (les trois Mac restent historiques) et trois exports Press. Les previews Design Lab restent des prototypes SwiftUI, séparés des captures authentiques.

**Prochaine action exacte :** débloquer l’activation de l’app par le runner Xcode en environnement Mac isolé, puis rejouer le test 918 × 766 pt et vérifier Start; réexaminer le premier rang Tasks Mac dans une fenêtre active. L’annuel History et sa légende AX5 sont capturés sur iPhone et iPad; les états annuels vides/sélectionnés restent à considérer. Garder la recette CloudKit/APNs à deux appareils en attente d’un compte et d’un appareil de test dédiés. Aucun commit, push, upload, distribution ou publication.
