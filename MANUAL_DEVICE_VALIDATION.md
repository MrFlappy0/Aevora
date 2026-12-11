# Aevora — manual device validation

**Protocole reproductible à exécuter avant publication.** Les tests automatiques listés ici ne remplacent pas cette recette.

## Inventaire et résultats — 11 décembre 2026

**Mise à jour après le retour du propriétaire :** il rapporte avoir testé iCloud avec succès. Le parcours précis et les appareils utilisés ne sont pas connus; ne pas en déduire que les scénarios 60/38, hors ligne/reprise, redémarrage, commandes Shared Focus ou APNs ont tous été exercés. La sonde physique `noAccount` de cette recette était antérieure à son retour; la lecture `noAccount` postérieure ciblait le simulateur. Xcode liste actuellement `My Mac` et l’iPhone physique `Théo’s iPhone`, mais aucun iPad physique ni second appareil iOS. La recette ci-dessous reste le protocole reproductible pour consigner précisément les scénarios non confirmés.

Xcode MCP liste `My Mac` et l’iPhone physique `Théo’s iPhone` (iPhone 18 Pro, iOS 27.2.1); aucun iPad physique ni autre appareil iOS n’est disponible. Le propriétaire a explicitement autorisé l’iPhone et désigné le Mac+iPhone comme paire de recette. Un XCUITest ciblé a passé sur l’iPhone avec stockage synthétique isolé et CloudKit désactivé. L’API Device Interaction Xcode ne sélectionne pas cet appareil, mais `RunSomeTests` et `RunCodeSnippet` l’ont ciblé.

Vérification runtime de cette reprise : plan My Mac **459/460** (0 échec, 1 test iPad ignoré), dont 8 tests UI réussis; build générique iOS réussi. Ces résultats automatisés ne remplacent pas les gestes physiques ci-dessous. Le CloudKit réel n’a pas été exercé par ce run.

Au moment de la sonde du 11/12, le propriétaire indiquait que le compte de test était prêt; le conteneur `iCloud.com.theonoel.Aevora` renvoyait `available` sur Mac et `noAccount` sur l’iPhone. Cette sonde physique précède son retour positif. Aucune identité n’a été collectée et aucune écriture CloudKit n’a eu lieu. Xcode liste actuellement `Théo’s iPhone`, mais aucun iPad physique ni second appareil Development n’est présent. Les tests Mac 918 × 766 pt et les parcours XCUITest utilisent des fixtures isolées; ils ne valident pas clavier seul, redimensionnement manuel, VoiceOver ou haptique.

## Préparation

1. Utiliser le Mac et l’iPhone autorisés; installer le même build Development signé sur les deux.
2. Connecter l’iPhone au même compte iCloud de test que le Mac et confirmer le conteneur **Development** avant toute écriture. Ne jamais utiliser CloudKit Production pour ces scénarios.
3. Noter version/build, modèle, OS, apparence, taille/zoom d’affichage, locale et fuseau. Utiliser des titres synthétiques; vider les données seulement dans le conteneur de test isolé, jamais les données d’un propriétaire.
4. Capturer l’écran avant/après, noter résultat attendu/observé, heure locale et identifiant de session/commande quand accessible. Ne pas inclure notes privées ou identifiants de compte dans le rapport.

## Mac — fenêtre et parcours

Le clic Start automatisé à 918 × 766 pt a réussi. Rejouer manuellement pour contrôle de comportement :

1. Ouvrir une nouvelle fenêtre à **918 × 766 pt**. Sélectionner Focus et vérifier l’inspecteur Preparation.
2. Cliquer le bouton principal Start. Attendu : le bouton devient Pause, le temps restant décroît et le focus reste dans la fenêtre active.
3. Ouvrir/fermer l’inspecteur, redimensionner la fenêtre vers le minimum pris en charge puis l’agrandir. Vérifier qu’aucun bouton ne sort de la zone cliquable.
4. Dans Tasks, sélectionner le premier rang; choisir Prepare. Attendu : l’intention est reprise par Focus sans démarrer le minuteur. Tester ajouter, compléter et filtre de tâche sans perdre la sélection.
5. Dans History, alterner Summary/Sessions, plages de temps et projet; ouvrir la période annuelle puis Q1–Q4, exporter si souhaité et revenir. Vérifier navigation, légendes, axes, raccourcis clavier et focus clavier.
6. Faire les mêmes gestes avec le clavier seul, puis avec VoiceOver. Vérifier libellés, ordre, actions disponibles et absence de mise à jour vocale à chaque seconde.

## iPhone et iPad — affichage et accessibilité

1. En clair puis sombre, ouvrir Focus. Ajuster le cadran, choisir un preset, développer Preparation, revenir et lancer Start; vérifier Pause, reprise, ajout/retrait de durée, fin de session et sauvegarde exactement une fois.
2. Sur iPad, refaire portrait/paysage et redimensionner la fenêtre. Confirmer que l’état prêt reste centré quand il tient et que les contrôles peuvent défiler lorsqu’ils ne tiennent plus.
3. Dans Tasks, créer/choisir une intention et Prepare; vérifier que le minuteur ne part pas. Confirmer la persistance locale après fermeture forcée et relancement.
4. Dans History, changer All/Today/Week/Month/Year/Custom et projet, alterner Sessions/Summary, naviguer entre périodes trimestrielles et afficher l’activité annuelle. Vérifier jours vides, timezone, totaux et légende; confirmer que Q4 est accessible par navigation/défilement à AX5.
5. Activer les plus grandes tailles de texte prises en charge, Zoom/contraste accru puis VoiceOver. Vérifier aucune troncature, cibles de navigation accessibles, descriptions de graphiques et états vides parlés clairement.
6. Tester retour haptique et transitions sur un iPhone physique compatible; une capture ou un simulateur ne prouve ni le haptique ni le rythme réel d’animation.

## CloudKit et Shared Focus — deux appareils Development

Employer la même identité iCloud de test, une session de travail synthétique et noter les deux côtés :

1. **Propagation initiale :** activer Sync volontairement sur A, puis sur B. Créer une tâche/session sur A et attendre/appliquer l’invalidation sur B. Vérifier identité, titre, durée, date locale de départ et absence de doublon. Noter la latence observée sans en tirer de promesse universelle.
2. **Conflit 60/38 :** isoler B hors ligne, éditer la préférence portable à 38 sur B, conserver 60 sur A, remettre B en ligne. Attendu : l’app affiche les deux valeurs concrètes; aucune n’est choisie silencieusement. Choisir une valeur, vérifier uniquement ce choix appliqué après convergence sur A/B et relance.
3. **Hors ligne/reprise :** passer en mode avion, démarrer, mettre en pause/reprendre puis terminer une session locale. Forcer la fermeture et rouvrir toujours hors ligne. Vérifier snapshot et tâche conservés. Réactiver le réseau; attendre les reçus, vérifier une seule ligne History et un état Shared Focus canonique.
4. **Commandes rapides :** depuis A, lancer puis envoyer pause/reprise/ajustement/fin rapidement; sur B vérifier que l’état canonique converge et qu’une ancienne commande ne rouvre pas une session terminée. Refaire une fois app suspendue puis relancée.
5. **Compte et toggle :** uniquement sur appareil dédié, changer de compte iCloud ou désactiver Sync, rouvrir l’app puis revenir au compte de test. Après changement de compte, toucher explicitement le toggle doit vérifier l’identité d’origine; un mauvais compte ou conteneur doit laisser la commande retenue et expliquer comment restaurer l’origine. Confirmer ensuite que la commande ne reprend qu’après validation du compte original, que l’ancienne préférence ne se réactive pas toute seule et que les données locales restent intactes.
6. **Interruption :** couper le réseau pendant un transfert, redémarrer l’app pendant la synchronisation, puis rétablir le réseau. Confirmer que retryAfter serveur observé est respecté et que le stockage local reste lisible.

### Conditions non forçables par l’interface utilisateur

Un vrai `retryAfter`, quota ou délai serveur ne peut pas être déclenché de façon déterministe par les gestes ci-dessus. La duplication exacte ou l’inversion d’ordre d’un payload Shared Focus nécessite l’ID/révision d’une commande injectée dans un conteneur Development au moyen d’un harnais contrôlé; aucune fonction produit ne le fait actuellement. Consigner ces lignes comme « non testées en conditions réelles » tant que ce harnais n’existe pas. Utiliser les tests factices comme preuve du protocole uniquement.

## Grille de compte rendu

Pour chaque étape, inscrire `Réussi`, `Échec`, `Non testé` ou `Bloqué`, avec build, appareil/OS, heure et preuve :

| Étape | État | Observations / preuve |
| --- | --- | --- |
| Mac Start, inspecteur, 918 × 766 pt | Partiel | XCUITest sur My Mac valide fenêtre active et Start → Pause; inspecteur et redimensionnement manuel non exercés. Log final du 10/12, 22:59. |
| Mac Tasks premier rang, Prepare, clavier | Partiel | Parcours Tasks inclus aux tests runtime; test manuel clavier seul et premier rang/Prepare non consignés. |
| iPhone Focus et History | Partiel — XCUITest physique | iPhone 18 Pro / iOS 27.2.1 : `testPrepareStartPauseResumeFinishKeepTrashAndRestoreWorkflow()` passe 1/1; données synthétiques isolées. Le parcours inclut préparation, cycle Focus, History, corbeille et restauration; clair/sombre et gestes manuels non vérifiés. Résumé : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunSomeTests/7E321FF9-0E22-4254-A4DE-735716D88241.txt`. |
| iPad Focus, redimensionnement, rotation | Bloqué | Aucun iPad physique dans les destinations Xcode; simulateur seulement. |
| Tasks et persistance après relance | Bloqué — XCUITest sans résultat | `testCaptureVisualKitWorkspaceScreens()` a été lancé sur l’iPhone physique, mais Xcode a laissé `AevoraUITests` en état `started`, sans sortie; après 5 min, `StopProject` indiquait qu’aucune app ne tournait. La tentative a été interrompue sans résumé ni assertion; aucune interaction Tasks n’est revendiquée. Le test utilise un stockage isolé. |
| History périodes, périodes trimestrielles, exports | Partiel | Tests runtime et captures AX5 simulateur; recette manuelle complète et export physique non vérifiés. |
| VoiceOver, Dynamic Type, AX5, contraste | Partiel / non testé physique | AX5 a une preuve simulateur; VoiceOver réel, Dynamic Type et contraste sur appareil restent non testés. |
| Haptique physique et transitions | Non testé | Aucun contrôle tactile manuel; le XCUITest ne valide pas le retour haptique. |
| CloudKit A→B, conflit 60/38, choix explicite | Non documenté par scénario | Le propriétaire rapporte que son essai iCloud fonctionne, mais le test exact n’est pas décrit. Aucune transaction n’a été instrumentée dans cette reprise; reconnecter l’iPhone à Xcode pour consigner ces cas si nécessaire. |
| Hors ligne, fermeture, redémarrage, convergence | Bloqué | Pas de recette multiappareils CloudKit réelle. |
| Commandes Shared Focus rapides et compte changé | Non testé en réel | Les délais, doublons, ordre et gardes de compte ont seulement des tests simulés. |
| APNs réel, quota et `retryAfter` | Non testé en réel | Aucune réponse CloudKit/APNs serveur réelle provoquée. |
