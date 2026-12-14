# Aevora — feuille de route active

**Jalon actif : Aevora 3.6 candidate, iCloud V3 gates.** Intégration dans `main` suspendue par les UI test blockers documentés dans [VALIDATION.md](VALIDATION.md). Archive incrémentale, reprise durable, migration explicite et voie Shared Focus V3 sont implémentées localement. Le lecteur V1/V2 est en lecture seule pendant la migration; la preuve distante ferme les lectures/écritures d’archive V1/V2. L’écran de revue existe. Les validations synthétiques exhaustives, la recette Development multiappareil et la mesure mémoire/latence restent ouvertes. Aucun cutover réel n’a été effectué.

## Priorité 0 — iCloud V3

### ICLOUD-01 — Contrat et stockage V3

**État : implémenté localement.** `CloudSyncV3Archive` produit un manifeste et des indices/shards adressés par contenu; le transport utilise les zones privées Control/Data. Le codec borne tailles, relations et nombres d’enregistrements, fusionne par identité et ne déduit aucune suppression de l’absence. Le lecteur V1/V2 est en lecture seule avant cutover; après marqueur, le transport d’archive ne consulte plus cette génération. Shared Focus conserve sa route V2 seulement jusqu’à son marqueur de migration.

**Acceptation :** aucun transfert d’historique complet lors d’une modification isolée; les volumes par record sont bornés; chaque type de donnée a un propriétaire et une politique de fusion vérifiables.

### ICLOUD-02 — Moteur automatique et reprise durable

**État : moteur d’archive et transport transactionnel Focus implémentés localement.** Un seul `CKSyncEngine` pour l’archive privée V3; état, outbox et inbox sont persistés localement; checkpoint et modifications reçues sont enregistrés ensemble. Les shards et manifeste sont écrits par l’engine; les conflits manifestes sont rebasés après refetch. APNs et fallback silencieux au premier plan invalident les changements V3; la lecture de métadonnées legacy ne sert qu’avant cutover. Shared Focus utilise une voie directe V3 avec journal durable et reçus; l’adaptateur garde V2 comme autorité jusqu’au marqueur vérifié.

**Acceptation :** interruption à chaque étape ne perd aucun changement; curseur expiré déclenche une relecture idempotente; changement de compte isole l’ancien scope; une commande n’est acquittée qu’après reçu canonique.

### ICLOUD-03 — Continuité Focus et données historiques

**État : implémenté localement, migration et validation réelle ouvertes.** Le lane V3 inclut journal durable, identifiant idempotent, révision attendue, CAS du canon et reçu atomique avant ACK, avec conservation des fins, recommandations, claims Calendrier et fences de réservation. Les marqueurs V2/V3 sont atomiques. L’application continue à router V2 jusqu’à preuve de migration; aucun CloudKit réel n’a été exercé.

**Acceptation :** une commande retardée, dupliquée ou à réponse perdue ne crée ni second intervalle ni second historique; les changements entrants hors ordre se réconcilient sans écrasement silencieux.

### ICLOUD-04 — Migration V1/V2 vers V3

**État : migration codée, cutover non exécuté.** L’écran demande l’inventaire et l’attestation des installations; le lecteur legacy est en lecture seule, intègre les écritures V2 antérieures et revalide le change tag avant de publier la preuve dans le manifeste V3. Après ce marqueur, l’archive V3 ne lit ni n’écrit les enregistrements V1/V2. Shared Focus relit le snapshot V2 sous lease/fence, copie fins, reçus, recommandations et claims, vérifie les commandes pendantes, puis écrit canon et marqueur atomiquement. Les données anciennes restent conservées pour récupération; aucune migration distante n’a été lancée.

**Acceptation :** toute migration est marquée terminée seulement après validation des nombres, identités et relations; commandes V2 en attente et appareils hors ligne ne sont pas déclarés migrés par défaut; ancien client et données locales restent en échec fermé, sans écrasement ni effacement.

### ICLOUD-05 — Performance, diagnostic et recette

**État : mesure locale partielle; réseau non mesuré.** L’encodeur borne les shards; le fetch décode maintenant chaque lot de shards avant de demander le suivant afin d’éviter de conserver simultanément l’ensemble des `CKRecord` bruts et l’ensemble des shards décodés. Les caches et objets métier peuvent encore augmenter le pic mémoire : mesurer avec Instruments sur iPhone/iPad avant d’ajuster les plafonds. Le benchmark Release synthétique ne mesure pas CloudKit, APNs ni latence entre appareils.

**Acceptation :** publier p50/p95/p99, build, appareils, OS, réseau, octets et opérations observées. Les cibles initiales de recette sont p95 ≤ 5 s avec notification reçue et appareils actifs, ≤ 20 s en activité sans notification, ≤ 70 s au repos; elles restent des objectifs expérimentaux, jamais une promesse CloudKit. Aucun schéma Production n’est déployé dans ce jalon.

**Acceptation :** un parcours compréhensible et consenti, une migration additive vérifiée, une preuve sur données historiques synthétiques et une documentation sans contradiction.

## Priorité 1 — après iCloud V3

### RLS-02 — Convergence CloudKit Development Mac + iPhone

**État : prochaine étape après l’interface de revue/cutover.** Avec deux appareils de test autorisés, relever le statut du conteneur et le build sur chaque appareil avant toute écriture. Tester propagation, conflits, mode hors ligne/reprise, arrêt puis relance, changement de compte, édition concurrente et commandes Shared Focus retardées, dupliquées et désordonnées.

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
