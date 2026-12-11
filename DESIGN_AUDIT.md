# Aevora — design audit

## Revalidation de l’interface — 11 décembre 2026

Le dernier plan My Mac passe **459/460** avec **8 tests UI réussis**; le seul ignoré est le test iPad propre à une autre plateforme. Le build iOS générique passe. Les captures runtime récentes et les parcours Tasks/History restent ceux décrits dans les sections ci-dessous; les validations physiques VoiceOver, Dynamic Type, haptique, clair/sombre et navigation clavier demeurent ouvertes. Les compositions App Store sont locales et hashées; aucun actif n’a été publié.

**Revue du 10 décembre 2026.** Revue visuelle indépendante des captures runtime actuelles, des compositions App Store locales et des parcours XCUITest. Elle ne prétend pas couvrir chaque vue, langue, taille, apparence ou appareil physique.

## Correctif du parcours annuel AX5 — 11 décembre

Le test iPhone en très grande taille de texte avait placé les raccourcis trimestriels au bord inférieur du viewport. La navigation annuelle garde maintenant les commandes d’année sur une rangée horizontale compacte; les quatre trimestres sont atteignables dès l’ouverture. `testCaptureHistoryAnnualAccessibilitySize()` passe **1/1** sur iPhone SE simulé et confirme que Q4 révèle les dates d’octobre. Le contrôle annuel d’un test de capture ne remplace pas VoiceOver sur appareil physique; cette recette reste ouverte.

## Direction retenue

Quiet Intelligence reste le socle : palette neutre, accent bleu, SF Symbols, commandes système et hiérarchie claire autour du minuteur. La qualité vient du cadran, des proportions, de la typographie et du rythme des états, pas de décorations ajoutées.

## Focus

La capture iPhone 18 Pro v6 montre une lecture immédiate : « At your own pace », temps 25:00, cadran circulaire, presets 20/30/60/90, préparation repliée puis bouton Start large et constant. La hiérarchie donne une action principale; profils et cycles restent secondaires. La variante sombre conserve le contraste et l’accent sans éclaircir toute la surface.

Sur iPad, l’état prêt se centre lorsque le contenu tient et revient au début du défilement lorsque la taille d’affichage l’exige. Sur Mac, l’inspecteur reste natif et la fenêtre 918 × 766 pt a été exercée au clic. L’agent design note que les options de préparation Mac sont denses; aucune capture ne révèle un blocage, mais l’allègement de cet inspecteur mérite une vérification manuelle.

**Décision :** garder le cadran 300° existant. Les captures n’établissent pas de défaut de proportion qui justifierait de changer sa géométrie; le temps reste lisible et la sélection conserve sa plage. Les retours haptiques et les animations n’ont pas été validés sur matériel physique.

## Tasks — choix produit

| Approche | Utilité | Coût / risque | Décision |
| --- | --- | --- | --- |
| Gestionnaire complet | Peut gérer plusieurs projets, échéances et organisation sans quitter Aevora. | Duplique les gestionnaires existants, augmente filtres, états, migrations et maintenance; dilue Focus. | Écartée pour ce produit. |
| File légère d’intentions de concentration | Aide à choisir la prochaine tâche, la préparer puis démarrer Focus. Complète le minuteur sans l’alourdir. | Conserve le modèle de tâches actuel et ses vues, donc nécessite une discipline de périmètre. | **Retenue.** |
| Tâches uniquement dans Focus | Surface la plus simple; une intention par session. | Rend la découverte, la réorganisation et les tâches ouvertes moins visibles hors du minuteur. | Écartée comme unique expérience. |

Aucune tâche, préférence ni archive n’a été supprimée ou migrée. Sur la capture Mac active, le premier rang « Prepare launch brief » est visible/sélectionné; Prepare figure dans l’inspecteur et précise qu’il ne lance pas le minuteur. Ce parcours est aussi couvert par le test XCUITest de workspace.

## History — des sessions aux repères

History hiérarchise la durée et les sessions sélectionnées, les périodes et projets, la semaine, les rythmes/moyennes, l’activité annuelle et le détail des sessions. Les totaux conservent l’attribution au jour local de départ; les jours vides sont inclus dans la période moyenne. Les graphiques exposent titres, unités et bornes; la grille trimestrielle AX5 utilise deux colonnes et la légende annuelle s’empile verticalement.

### Comparaison visuelle des supports

| Avant | Après | Résultat |
| --- | --- | --- |
| La composition iPhone History issue de `history-overview` laissait la barre flottante recouvrir le début de « Breakdown by Project ». | iPhone utilise la vue Sessions runtime v7; iPad utilise Summary runtime v7. | Le rang de session est entier et la Summary iPad est lisible jusqu’à Breakdown/Export. Le titre `Weekly markers` partiellement visible dans l’ancien cadrage Weekly Review a disparu du kit actif. |
| L’export mobile déclarait les dimensions logiques au lieu du bitmap Retina. | Le renderer encode les dimensions pixels App Store; manifeste recalculé après rendu. | Les neuf fichiers ont les tailles attendues et leurs SHA-256 correspondent au manifeste. |
| Le kit App Store local `Delivery/App Store 3` affichait des captures de la conception précédente. | L’aperçu actif pointe vers les neuf compositions vérifiées; 11 visuels précédents sont archivés et empreintés. | Une seule galerie indique explicitement les captures v6/v7 et les limites de validation. |

Composition iPhone History actuelle : [03-history.jpg](Delivery/Visual%20Renaissance/App%20Store%20Kit/Compositions/iPhone/03-history.jpg). Composition iPad : [03-history.jpg](Delivery/Visual%20Renaissance/App%20Store%20Kit/Compositions/iPad/03-history.jpg). La galerie App Store regroupe les neuf fichiers. Les images iPhone/iPad sont des captures de simulateur avec données synthétiques; elles ne sont pas des photos d’appareil physique.

## Cohérence par plateforme

| Plateforme | Revue observée | État |
| --- | --- | --- |
| iPhone | Focus prêt clair/sombre; History Summary, Sessions et Weekly Review; composition App Store v7 Sessions. | **Partiellement validé** : suite applicable 437/442 réussie sans échec; 1 test iPad ignoré et 4 tests Mac sans résultat sur cette destination. VoiceOver et haptique physique restent ouverts. |
| iPad | Focus, Tasks, History, Weekly Review en clair/sombre; test AX5; fenêtre History Summary v7 en paysage. | **Partiellement validé** : tests complets sur simulateur; pas de tablette physique ni VoiceOver réelle. |
| Mac | Focus, Tasks, History et Settings sous macOS clair; test de Start dans fenêtre 918 × 766 pt, premier rang Tasks et History. | **Partiellement validé** : véritable runtime Mac/XCUITest; composition sombre, clavier complet et Dynamic Type restent ouverts. |

Le site anglais source a été inspecté à 1280, 768 et 320 px; les routes, interactions de démonstration, chargement des images et console avaient été vérifiés. Les derniers JPEG ont ensuite été régénérés localement; aucun déploiement n’a suivi.

## Accessibilité et états

- Suite SwiftPM comprend les seuils de contraste du Design System; tests complets Mac/iPad passent.
- Grille annuelle et légende History AX5 vérifiées sur simulateurs iPhone/iPad; capture automatisée ne remplace pas l’usage VoiceOver.
- Filtre, chart, période, absence de sessions, erreurs de permissions et affichage des données locales restent à vérifier à la main selon [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md).
- Aucun contrôle VoiceOver, navigation clavier physique complète, retour haptique ou animation mesurée n’est revendiqué.
- Le Mac v7 courant est en apparence claire seulement; aucune comparaison sombre Mac n’a été capturée dans cette passe.

## Recommandations restantes

1. Sur appareil, vérifier VoiceOver, textes agrandis, clavier et contraste sombre; corriger toute troncature ou cible ambiguë avant soumission.
2. Revoir la densité de l’inspecteur Focus Mac avec l’utilisateur et tester les variations de largeur de fenêtre.
3. Vérifier les états vides et d’erreur réels (compte iCloud indisponible, permission Calendar refusée) sans exposer de détails internes.
4. Faire relire toutes les compositions et textes par le propriétaire; aucun fichier du kit n’est approuvé implicitement par son rendu technique.
