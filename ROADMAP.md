# Aevora — feuille de route active

**État au 11 décembre 2026 :** le produit 3.4 (18) est intégré à `main`. Le prochain jalon est la fermeture des risques de release, pas l’ajout de nouveaux domaines fonctionnels. Les preuves courantes sont dans [VALIDATION.md](VALIDATION.md); le protocole détaillé des gestes est dans [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md).

## Priorité 0 — décisions avant distribution

### RLS-01 — Aligner le contrat de migration iCloud V1 → V2

**État : ouvert.** `ICLOUD_PRODUCTION.md` demande une confirmation distincte avant conversion; le code et son test simulent une migration après activation explicite de Sync. Déterminer le contrat produit voulu, vérifier compatibilité des données et clients historiques, puis aligner code, test, documentation et textes. Aucun déploiement Production ni changement destructif n’est autorisé par cette tâche.

**Acceptation :** un parcours compréhensible et consenti, une migration additive vérifiée, une preuve sur données historiques synthétiques et une documentation sans contradiction.

## Priorité 1 — recettes réelles et accessibilité

### RLS-02 — Convergence CloudKit Development Mac + iPhone

**État : non testé de bout en bout.** Le propriétaire rapporte un essai fonctionnel, sans scénario reproductible. Avec les deux appareils de test autorisés, relever le statut du conteneur et le build sur chaque appareil avant toute écriture. Tester propagation, conflit Focus 60 contre 38 avec choix explicite, mode hors ligne/reprise, arrêt puis relance, changement de compte, édition concurrente et commandes Shared Focus retardées, dupliquées et désordonnées.

**Acceptation :** aucune perte ni écrasement silencieux, un reçu par commande, convergence après reconnexion; valeurs, latences observées, appareils et limites consignés. Garder `retryAfter`, quota serveur et APNs réels distincts des tests simulés. Utiliser exclusivement CloudKit Development.

### RLS-03 — Terminer la recette interactive multi-plateforme

**État : partiel.** Mac Start à 918 × 766 pt, premier rang Tasks et un parcours physique iPhone sont couverts par des tests; les gestes physiques complets restent à exécuter. Tester Start et hit testing, inspecteurs, redimensionnement, navigation et raccourcis Mac; Focus, Tasks et History sur iPhone/iPad; clair/sombre, VoiceOver, Dynamic Type et haptique sur appareil compatible.

**Acceptation :** chaque parcours reçoit un statut `Réussi`, `Échec`, `Non testé` ou `Bloqué` avec build, appareil/OS et preuve. Un simulateur ne remplace pas l’iPad ou l’haptique physiques.

### RLS-04 — Fermer les écarts d’accessibilité et de rendu

**État : partiel.** Les contrôles automatisés de structure/AX5 sont consignés; VoiceOver réel, navigation clavier complète et les plus grandes tailles de texte restent ouverts. Revoir aussi la densité de l’inspecteur Focus Mac relevée dans [DESIGN_AUDIT.md](DESIGN_AUDIT.md).

**Acceptation :** actions principales accessibles, graphiques et états vides parlés clairement, aucune troncature bloquante et aucune information transmise à chaque seconde.

### RLS-05 — Revalider le site et les supports commerciaux

**État : partiel.** La source `MrFlappy0/Aevora-site:main` a été mise à jour et le site public rechargé; la dernière inspection post-navigation couvre 721 × 854 pt. Refaire le rendu responsive aux largeurs de référence, tester clavier, console, liens, FAQ, contraste et lecteur d’écran. Relire les captures, texte, confidentialité, URLs de support et informations éditeur contre la version courante.

**Acceptation :** captures authentiques uniquement, aucune capacité non implémentée annoncée, pages publiques cohérentes. Une mise à jour ou un déploiement du site requiert son autorisation de jalon.

## Priorité 2 — candidat distribuable

### RLS-06 — Valider l’archive Release et les performances de la build exacte

**État : non testé dans cette passe.** Après fermeture des tâches ci-dessus et autorisation d’un candidat, produire une archive signée, mesurer lancement, consommation mémoire/énergie et rechercher les fuites sur les parcours convenus.

**Acceptation :** tests pertinents relancés sur le SHA final; signature/droits/export vérifiés; aucun résultat CloudKit, APNs, Performance ou appareil revendiqué sans exécution.

### RLS-07 — Go/no-go de publication

**État : non autorisé.** Confirmer version/build, disponibilité et prix, métadonnées, confidentialité, droits, politique de données, groupe TestFlight et canal. Revalider Xcode Cloud et App Store Connect directement au moment de la livraison.

**Acceptation :** demande explicite pour le canal précis. L’autorisation historique d’un ancien build ou d’un ancien tag ne vaut pas autorisation de nouvelle distribution.

## Décisions produit conservées

- Focus est l’écran emblématique; le cadran 300° reste en place tant qu’une observation réelle ne justifie pas son changement.
- Tasks reste une file d’intentions liée à Focus, pas un gestionnaire généraliste.
- History aide à comprendre les périodes et le rythme sans ajouter de scores ou de gamification forcés.
- iCloud reste facultatif; le minuteur et les données locales restent utilisables hors ligne.

Watch, Flow autonome, calendrier avancé, contrôle distant et gestionnaire de projets généraliste sont hors du jalon actif. Toute proposition devra être appuyée par un besoin utilisateur et un coût de maintenance explicite.
