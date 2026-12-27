# Archives documentaires — consolidation du 30 novembre 2026

Référence historique uniquement. Aucun statut ni ordre de travail de cette archive ne constitue une instruction active. Copies intégrales avant consolidation ; les procédures historiques et preuves restent conservées. Références relatives originales à résoudre depuis la racine du dépôt.

## Copie originale de ROADMAP.md

# ROADMAP — Aevora, expérience Apple aboutie

## Refonte graphique demandée sur captures — 29 novembre 2026

Implémentation de U-01/U-05/U-06/U-07/U-08 sur le périmètre demandé : accueil et préparation compacts, cadran réglable expressif, file recentrée sur Préparer, réglages plus directs, Live Activity/Dynamic Island enrichies. Contrôles suspendre/reprendre de la concentration via ouverture de l’app et validation de la session courante ; les pauses proposent l’ouverture simple. Données et moteur unique conservés ; fr/en/vi/es maintenus.

**Compilation réussie ; validation fonctionnelle et visuelle reportée explicitement par l’utilisateur. Aucun test exécuté pour cet incrément.** V-03/U-09 restent ouverts, et les preuves de la précédente UI ne s’appliquent pas automatiquement à cette version. Détails, limites et recette finale à effectuer dans [VALIDATION.md](VALIDATION.md), entrée « Refonte graphique accueil, tâches, réglages et Dynamic Island ». Aucun envoi TestFlight effectué.


## Incrément des cinq priorités UI — 29 novembre 2026

Cinq chantiers autorisés et implémentés : (1) accueil recentré sur durée/tâche, profils et pause repliables ; (2) cadran adapté à sa largeur et compteur compact ; (3) commandes explicites et adaptées aux grandes tailles ; (4) catalogues fr/en/vi/es pour app, permissions, Raccourcis et widget ; (5) textes calculés, recherche et contrôles auparavant français rendus localisables. Défaut clavier découvert pendant la recette corrigé puis revérifié. Données et contrats conservés.

Preuves de cet incrément : BuildProject final réussi, **98/98 tests natifs**, recette iPhone 17 simulateur (minuteur et accueil/réglages/recherche en vi/en/es), **557 entrées par nouvelle langue**, aucune entrée new/needs_review dans les cinq catalogues. U-01, L-01 et L-02 progressent sur ce périmètre sans clôture globale : les traductions automatiques et les tests de ressources ne remplacent pas une relecture linguistique humaine ; V-03 reste ouvert pour la matrice complète. Résultats, erreurs intermédiaires et limites dans [VALIDATION.md](VALIDATION.md), entrée « Cinq priorités UI et langues ». Le bug TestFlight initial reste non reproduit faute de capture et contexte précis. Aucun nouvel envoi TestFlight effectué.

## Priorité post-TestFlight — UI et quatre langues

La demande utilisateur du 29 novembre place la refonte complète de l’interface et le support français/anglais/vietnamien/espagnol au premier plan. Plan exécutable, dépendances et matrice de recette : **P5 — Refonte UI complète après le premier TestFlight**. Les prérequis cloud ci-dessous restent applicables à toute évolution cloud, sans bloquer le chantier UI local. Ce changement de priorité n’autorise aucun nouvel envoi TestFlight ni déploiement Production.

## Priorité de la mission Cloud-First — 29 novembre 2026

L’adhésion Apple Developer payante est confirmée par l’utilisateur. Prochain incrément : terminer B-01 (ressources Apple enregistrées, droits et extension), puis exercer E-04 sur deux appareils isolés avant C-03/C-04 et C-05/C-06. iCloud devient le fonctionnement privilégié visé ; SwiftData reste durable et disponible hors ligne. L’activation automatique devra préserver un refus enregistré et le verrou de changement de compte. Le consentement à cette mission ne constitue pas une validation du transport réel.

Reconstruction du 29/11/2026 : Aevora.xcodeproj restauré, droits réels reliés et extension intégrée. Builds Mac/iOS, tests SwiftPM et signature iPhone prouvés (VALIDATION.md). Signature Mac bloquée par compte/profils macOS indisponibles ; recette cloud entre appareils encore requise. Aucun déploiement du schéma de production ni soumission d’archive autorisé. Recette de sortie : [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md), section « Recette de sortie B-01 / E-04 ».

## Premier envoi TestFlight — 29 novembre 2026, 16:19

**Aevora 1.0 (1) téléversée avec succès sur TestFlight interne par l’utilisateur via Organizer**, capture « App upload complete ». L’ancien blocage d’envoi est levé pour ce parcours ; traitement Apple et installation depuis TestFlight restent à confirmer. B-01 reste ouvert pour la signature Mac, E-04 pour la convergence réelle à deux appareils ; aucun déploiement CloudKit Production démontré. À chaque mise à jour importante destinée aux testeurs, valider puis livrer un nouveau build TestFlight ; procédure dans LOCAL_DEVELOPMENT.md.

## Les cinq recettes et évolutions indépendantes

1. **V-01 — Prouver la continuité locale réelle** : fenêtres/menu Mac, veille, fermeture, quitter/relancer et changement d’heure ; appareil pour la reprise. C’est le préalable au contrôle distant.
2. **V-02 — Prouver la récupération après erreur de stockage** : ouverture, fin, correction ; aucune perte ni session dupliquée. Indépendant de la signature Apple.
3. **V-05 — Achever la recette de restauration JSON** : nouveaux éléments, conflits, annulation et plusieurs fenêtres. Sécurise toute évolution iCloud.
4. **T-01 — Rendre l’état local et les permissions compréhensibles** : aide très courte et diagnostic factuel, sans ralentir le premier départ. Réalisable en fonctionnement hors ligne.
5. **C-01 — Concevoir puis éprouver le protocole de continuité** : décision d’architecture et scénarios simulés avant tout transport de session. Livrable local indépendant de B-01 ; mise en service dépendante d’E-04 et des preuves de sécurité.

Ces priorités ne remplacent pas les recettes V-03/V-04/V-06. Dès que la configuration signée existe, **B-01 puis E-04** ouvrent le chantier central iCloud. Les numéros de phase organisent le produit, pas un calendrier séquentiel.

## Cap produit et lecture

État documentaire : **29 novembre 2026**. Un Pomodoro premium, iCloud privilégié lorsque les capacités et le compte sont disponibles, immédiatement utilisable hors ligne grâce au stockage local durable, centré sur concentration, continuité Apple et suivi fiable du travail. Tâches et projets restent des étiquettes facultatives de préparation et d’analyse. Aucun agenda généraliste, dépendance à un serveur externe, réseau social, gamification envahissante ou IA gadget.

Sources : AGENTS.md (supprimé depuis) porte les contrats ; [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) les propriétaires, fichiers et suites ; [VALIDATION.md](VALIDATION.md) les preuves ; [LOCAL_DEVELOPMENT.md](LOCAL_DEVELOPMENT.md) les capacités et la signature. Cette roadmap ne les recopie pas et ne change aucun contrat. Toute évolution de modèle, format, partage ou règle métier ci-dessous exige une décision explicite et une migration compatible avant implémentation.

**Statuts** : DONE = périmètre décrit livré et prouvé ; VALIDATION REQUIRED = implémenté, recette indiquée restante ; BLOCKED = obstacle réel identifié ; TODO = livrable nouveau à réaliser ; EXPERIMENTAL = hypothèse bornée, à abandonner si elle ne prouve pas sa valeur. Les nouveaux développements dépendant d’une capacité absente restent TODO avec dépendance explicite ; les intégrations déjà codées mais inaccessibles restent BLOCKED. Aucun statut n’est rehaussé par cette mission.

**Priorité** : critique = intégrité/sécurité ; haute = cœur de la promesse ; normale = profondeur utile ; exploration = décision avant investissement. **Valeur** décrit le bénéfice utilisateur. **Effort** XS/S/M/L/XL inclut conception, migration éventuelle et validation du périmètre ; c’est une estimation relative, pas un délai. Pour une ligne DONE, effort = taille indicative du périmètre existant ; pour une recette, effort = travail restant.

Les IDs existants D-01–D-08, V-01–V-07, B-01–B-02, T-01–T-02, E-01–E-04 et Q-01–Q-06 sont conservés. Les nouveaux IDs désignent seulement de nouveaux incréments. Aucun build, test, audit d’interface ou essai système n’a été exécuté pour cette réécriture documentaire.

## P0 — Fiabilité du socle

Conserver l’architecture actuelle tant qu’un défaut ou une limite mesurée ne justifie pas son évolution. Les fonctionnalités DONE ci-dessous ne sont pas à réimplémenter ; leurs limites système restent dans les lignes de recette.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| D-01 | DONE | Hôte Xcode isolé et procédure Mac/simulateur | critique | Vérifications sans données personnelles | M | Aucune nouvelle | Preuves historiques conservées ; audit post-rebuild puis bêta : 89/89 simulateur et iPhone physique après corrections, exécution Mac bloquée EPERM ; procédure dans VALIDATION |
| D-02 | DONE | Moteur local : échéance, suspension, restauration, interruption, identité et réessais | critique | Concentration fiable | L | D-01 | Logique et relance contrôlée prouvées ; V-01/V-02 restent ouvertes pour les conditions réelles |
| D-06 | DONE | Migration additive historique et sauvegarde JSON v1, validation/fusion/annulation service | critique | Données récupérables | L | D-01 | Migration sur disque, tests et aller-retour identique UI prouvés ; V-05 couvre les nouveaux conflits UI |
| D-07 | DONE | Runtime partagé hors fenêtre, sauvegarde/réessai/enchaînement ; fusion cloud pure et liens/snapshots | critique | Fin conservée sans fenêtre | L | D-02, D-06 | Lot 5 : 11 mini-tests SwiftPM exécutés, builds Mac/iPhone 17 ; transport CloudKit et surfaces système non certifiés |
| V-01 | VALIDATION REQUIRED | Cycle de vie, fenêtres/menu Mac, veille, fermeture, quitter/relancer, interruption/redémarrage, horloge/fuseau | critique | Aucune fin perdue ou doublonnée | M | D-02, D-07 ; Mac interactif et appareil pour reprise ; B-01 si physique | Même session entre fenêtres/menu ; échéances avant/après relance réconciliées ; temps actif hors suspensions ; pas de transition rétroactive inventée ; distinguer fermeture et arrêt du processus |
| V-02 | VALIDATION REQUIRED | Erreur disque : ouverture, fin et correction | critique | Réessai sans perte | S | D-02, D-05, D-06 ; erreur reproductible isolée | Message/action utilisables ; fin en attente bloquante conservée ; aucun effacement, doublon ni rollback global |
| V-05 | VALIDATION REQUIRED | Import UI : nouveaux éléments, conflits et annulation | critique | Restauration maîtrisée | S | D-06 ; archives de référence | Bases vide/remplie préservées, choix local/importé effectif ; annulation conditionnelle ; garde relue au clic entre fenêtres et pendant intervalle |
| B-01 | VALIDATION REQUIRED | Configuration Apple Development, capacités et lancement iPhone physique | haute | Accès aux preuves système | M | Projet reconstruit, équipe C5W2TS5D3V et profils iOS Aevora/app+widget confirmés ; profil Mac app/extension désormais disponible et signature Apple Development vérifiée au dernier audit | Builds natifs Mac/iOS et extension réussis, build iPhone signé Aevora réussi ; icône reliée ; tests simulateur 83/83 et iPhone 85/85 avec sondes isolées ; compte iCloud/App Group/CloudKit Development validés ; terminer signature Mac et recettes restantes ; voir LOCAL_DEVELOPMENT et VALIDATION |

## P1 — Perfectionnement du minuteur et expérience quotidienne

Départ immédiat sans tâche obligatoire. Une action principale par état ; même vocabulaire suspendre/conserver/abandonner. Personnalisation avancée progressive, jamais préalable au départ.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| D-03 | DONE | Cycles personnalisés, deux démarrages auto migrés, +5 min, report 15 min, aperçu interruption, profils favoris/ordre/duplication/préréglages | haute | Routine personnalisée simple | L | D-02 | Logique prouvée lots 3/4 ; V-01/V-03 pour recette réelle ; ne pas reconstruire cycles/profils/recommandations |
| D-04 | DONE | File facultative, projets, estimations, sélection sans départ et attribution figée | normale | Préparation légère | L | D-06 | Tests et parcours simulateur prouvés ; renommages sans réécriture historique ; multi-fenêtre V-01 |
| D-08 | DONE | Notifications simulées, PCM originaux et aperçu isolé | haute | Fin perceptible et discrète | M | D-02 | Tests lot 2/organisation ; livraison réelle et tactile restent V-04/V-06 |
| T-01 | VALIDATION REQUIRED | Aide courte et diagnostic des permissions/capacités | haute | Comprendre et démarrer immédiatement | S | États réels des services ; D-06 | Aide non bloquante ; expliquer conservation, fonctionnement hors ligne, iCloud indisponible et récupération des permissions sans dupliquer Réglages système |
| F-01 | TODO | Raffinement ciblé du cadran et des actions rapides | normale | Ajuster sans effort ni erreur | S | V-03, D-03 | Corriger seulement les frictions observées au toucher/clavier ; durées bornées ; suspension préserve le temps acquis ; +5 min et profils existants conservés |
| F-02 | VALIDATION REQUIRED | Mini-minuteur/immersion : finition Mac et fenêtre flottante facultative | normale | Garder le temps visible sans distraction | M | V-01, V-03, Q-01 | Auditer le mode compact existant avant extension ; flottement opt-in, géométrie récupérable, clavier et plein écran cohérents ; un seul moteur et aucune seconde sauvegarde |
| F-03 | TODO | Raccourcis clavier globaux Mac configurables | normale | Agir depuis le travail en cours | M | Q-01, V-01 ; étude API macOS | Vérifier API stable, permissions et collisions ; désactivation/remappage ; commande idempotente du coordinateur ; alternative menu si indisponible ; éviter un accès Accessibilité inutile |
| V-06 | VALIDATION REQUIRED | Sons livrés, aperçu et tactile | haute | Retours cohérents et respectueux | S | D-08 ; matériel compatible, B-01 si physique | Timbres/silence conformes au premier/arrière-plan ; aperçu sans remplacer l’alerte ; tactile réel ou indisponibilité expliquée ; respecter réglages système |
| F-04 | EXPERIMENTAL | Chronomètre libre, sans durée cible | exploration | Concentration ouverte pour certains usages | M | Décision produit ; D-02, V-01 ; migration si nécessaire | Prototype isolé ; définir arrêt, arrondi, plafonds, cycles, reprise et export ; aucun changement implicite du snapshot format 4 ; abandon si l’état supplémentaire nuit au départ immédiat |
| F-05 | EXPERIMENTAL | Repère de reprise après interruption, texte bref facultatif | exploration | Retrouver le fil sans nouvelle tâche | S | Règles de confidentialité et durée de conservation | Entrée jamais obligatoire, locale au départ ; pas de chat ni génération IA ; décider explicitement si donnée sauvegardée/synchronisée ; pouvoir effacer sans modifier la concentration |

## P2 — iCloud et continuité entre appareils

### Séparer trois produits

1. **Convergence des données** : l’archive CloudKit privée existante couvre historique/corbeille/tâches/projets. Fusion à trois versions, conflits explicites et référence locale atomique existent au niveau logique ; **E-04 reste bloqué** pour le transport réel.
2. **Sauvegarde de récupération** : versions conservées indépendamment de l’état synchronisé, avec prévisualisation et restauration. Une synchronisation qui propage une erreur n’est pas une sauvegarde.
3. **Session active partagée** : nouveau protocole de coordination. Ne jamais publier le snapshot privé comme un moteur distant. Les profils/préférences sont aussi des extensions nouvelles, exclues des formats actuels.

### Proposition à valider dans C-01, avant toute implémentation distante

- **Source de vérité** : SwiftData demeure le magasin local de travail et l’historique enregistré. Pour une session explicitement partagée, un enregistrement de contrôle CloudKit privé, versionné et écrit conditionnellement au change tag, arbitre propriété/révision ; il ne remplace pas le stockage local et ne constitue pas une horloge d’exécution.
- **Identité et propriétaire** : sessionID stable de bout en bout, ownerDeviceID, génération de propriété croissante, révision et commandID uniques. Un seul appareil propriétaire exécute le moteur et produit la fin ; les autres calculent un affichage depuis l’échéance publiée, avec date de dernière confirmation. Aucun tick réseau.
- **Commandes** : suspendre/reprendre/terminer portent génération et révision attendues ; file persistante et acquittement explicite par le propriétaire. Rejet des commandes périmées, déduplication des répétitions et ordre défini ; ne jamais afficher « terminé » sur simple envoi. L’identité de fin reste celle de la session.
- **Transfert** : seulement en ligne, avec propriétaire joignable. Gel de l’exécution source, segments et état durables, offre de transfert, attribution conditionnelle de la nouvelle génération, puis activation du destinataire après confirmation. Le cédant ne reprend jamais automatiquement ; un transfert ambigu reste gelé jusqu’à relecture. Définir précisément les reprises de chaque panne avant développement.
- **Hors ligne/perte réseau** : le propriétaire actuel continue localement avec son échéance et sa sauvegarde. Les lecteurs affichent un état potentiellement ancien ; commandes en attente annulables et expirables. Pas de prise de propriété automatique sur timeout : aucun bail temporel ne prouve l’arrêt d’un appareil isolé. Première version : pas de second départ partagé hors ligne si une propriété distante est incertaine ; proposer consultation ou ouverture du propriétaire. Le mode strictement local reste utilisable hors du partage.
- **Conflits et récupération** : aucun « dernier horodatage gagne » pour une fin ou une propriété. Écriture conditionnelle et génération empêchent l’ancien propriétaire de publier après transfert ; journal local durable permet les réessais. Perte définitive du propriétaire : procédure explicite séparée, sans reprise concurrente tant que l’exclusivité ne peut être prouvée. Réconciliation d’éventuelles sessions locales concurrentes sans fusion silencieuse de durées.
- **Limites Apple** : CloudKit et ses notifications n’assurent ni latence instantanée ni réveil permanent. Propriétaire suspendu/arrêté = commande potentiellement non exécutée jusqu’à ouverture. Handoff ouvre le bon contexte, sans transférer à lui seul la propriété. Aucun serveur APNs ajouté pour masquer cette limite. Annoncer une échéance commune confirmée, jamais une commande distante toujours disponible.

Cette proposition privilégie l’intégrité à la disponibilité du contrôle distant. C-01 doit démontrer l’absence de double exécution dans un modèle de pannes ; sinon réduire le produit à lecture distante et transfert explicite au premier plan.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| E-04 | BLOCKED | CloudKit privé existant : convergence réelle | haute | Retrouver ses données sur deux appareils | M | D-07, B-01 ; App Group et conteneur confirmés par profils iOS Aevora ; aller-retour CloudKit Development isolé validé sur iPhone le 29/11 ; convergence applicative à deux appareils encore requise | Hors ligne/reconnexion, conflits, corbeille/restauration, concurrence serveur/local, compte/conteneur, quota/réessai et désactivation sans perte ; exclusions actuelles conservées |
| C-01 | VALIDATION REQUIRED | Spécification exécutable du protocole de continuité | haute | Garantir une seule session propriétaire | M | D-02, D-07 ; modèle local possible sans B-01 | Décision couvrant les points ci-dessus ; scénarios panne à chaque étape, commandes doubles/désordonnées, décalage horloge et appareils isolés ; aucun transport actif avant preuve et contrat/migration approuvés |
| C-02 | VALIDATION REQUIRED | État de sync et réessais compréhensibles | haute | Savoir si les données sont protégées | S | E-04 pour recette réseau ; écran existant | Distinguer local, en attente, confirmé, conflit, quota, compte et capacité absente ; date du dernier succès ; retry-after/backoff sans boucle ; aucune ancienne préférence présentée comme service actif |
| C-03 | TODO | Synchronisation des profils par identité | haute | Mêmes préparations sur Mac/iPhone | M | E-04 ; nouveau contrat versionné | Migrer profils locaux sans doublons ; conflits édition/suppression, favoris/ordre ; suppression distante sans changer le minuteur actif ; ancien client et restauration testés |
| C-04 | TODO | Préférences synchronisées sélectivement | normale | Cohérence sans surprises matérielles | M | C-03 ; liste blanche et consentement | Durées/objectif/choix de routine décidés explicitement ; permissions, calendriers locaux, sons matériels, géométrie et session active exclus ; choix local conservé, opt-out et conflits testés |
| C-05 | TODO | Sauvegardes automatiques versionnées privées | haute | Revenir avant une erreur propagée | L | E-04, V-05 ; budget stockage et rétention explicites | Versions immuables datées, intégrité et limite 20 Mo par archive ; périmètre indiqué, rétention bornée, pas de suppression du local ; sauvegarde à l’exécution sans promesse après arrêt ; restauration prévisualisée et interdite pendant intervalle |
| C-06 | TODO | Parcours réinstallation/changement d’appareil et secours hors iCloud | haute | Récupérer sans expertise | M | C-05, D-06, V-05, Q-02 | Base vide puis remplie, compte absent/différent, archive incompatible/corrompue ; choix de version et fusion explicites ; export JSON indépendant conservé ; CSV clairement non réimportable |
| C-07 | VALIDATION REQUIRED | Lecture distante seule de la session | haute | Consulter sur iPhone un focus Mac | M | C-01, E-04 ; B-01 | Projection minimale versionnée séparée ; échéance commune, suspension figée, propriétaire/date/obsolescence visibles ; aucun moteur lecteur ni sauvegarde de fin distante ; confidentialité opt-in |
| C-08 | TODO | Suspendre/reprendre/terminer à distance, propriétaire inchangé | haute | Contrôler depuis l’appareil à portée | L | C-07 ; preuve C-01 | Acquittement propriétaire, timeout/annulation et refus périmé ; aucune réussite anticipée ; fin unique même après crash ; recette avec propriétaire endormi/arrêté et réseau dégradé |
| C-09 | EXPERIMENTAL | Transfert explicite de propriété Mac/iPhone | exploration | Continuer réellement sur l’autre appareil | L | C-08 ; protocole C-01 prouvé | Gel/transfert/reprise testés à chaque interruption réseau/processus ; pas de reprise de l’ancien propriétaire ; pas de prise de contrôle hors ligne ; possibilité de différer si sûreté non démontrée |
| C-10 | EXPERIMENTAL | Transport incrémental CloudKit/CKSyncEngine | exploration | Réduire transferts et coût d’un gros historique | XL | E-04, V-07 ; mesures taille/latence/fréquence | Décider uniquement si archive entière approche ses limites ou coût établi ; prototype records/zones, état persistant, migrations réversibles, suppressions explicites et conflits ; pas de migration SwiftData CloudKit implicite |

## P3 — Intégration Calendrier avancée

L’historique enregistré est la vérité du travail mesuré ; l’événement est une projection facultative. La session active porte les opérations différées existantes. Erreurs et permissions EventKit ne bloquent jamais minuterie, sauvegarde ou enchaînement. Une correction historique n’altère actuellement aucun événement : toute nouvelle propagation doit être explicite, optionnelle et migrée.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| V-04 | VALIDATION REQUIRED | EventKit et notifications réels déjà codés | haute | Confiance dans les intégrations | M | Environnement autorisant permissions/livraison ; appareil pour Calendrier/reprise ; B-01 si physique | Refus/révocation, événement supprimé/déplacé, reprise, anciennes demandes et toucher ; +5 min/recommandation ; aucun doublon ni blocage |
| K-01 | TODO | Contrat des événements et ledger de livraison | haute | Un reflet fidèle du travail | M | V-04 ; inspection ciblée coordinateur/manager avant changement | Documenter création actuelle puis cible : sessionID, auteur, état, erreurs ; distinguer durée civile, segments actifs et minutes historiques arrondies ; aucun temps suspendu présenté comme travaillé ; migration additive si segments manquants |
| K-02 | TODO | Diagnostic et réparation des événements non synchronisés | haute | Réparer une erreur sans perdre le focus | M | K-01 | File durable par identité, statuts en attente/refus/échec/succès ; réessais bornés ; crash après écriture avant acquittement testé ; refus n’entraîne pas de demandes répétées |
| K-03 | TODO | Calendrier dédié et format sobre configurable | normale | Calendrier lisible et personnel | M | K-01, Q-01 ; permissions adaptées | Création facultative sur source inscriptible ; calendrier par défaut ou association projet facultative capturée au départ ; titres tâche/projet, notes durée active/suspensions et lien session ; aperçu, confidentialité et repli si calendrier disparu |
| K-04 | TODO | Projections multi-appareils sans double création | haute | Événements uniques | L | K-02, E-04 ; C-01 pour session partagée | Un rédacteur désigné par session ; marqueur stable de session, références EventKit propres à chaque appareil ; pas d’hypothèse d’identifiant universel ; recherche/réconciliation sous accès complet, attente si résultat ambigu ; tester même calendrier iCloud et calendriers distincts |
| K-05 | TODO | Corrections, corbeille et événements modifiés par l’utilisateur | normale | Garder le contrôle des deux historiques | M | K-02, K-04 si plusieurs appareils | Action explicite et prévisualisée pour mettre à jour/supprimer une projection ; corbeille locale ne supprime pas automatiquement Calendrier ; événement déplacé/édité/supprimé respecté, pas de recréation silencieuse ; historique jamais recalculé depuis EventKit |
| K-06 | EXPERIMENTAL | Un événement par segment actif plutôt qu’un bloc civil | exploration | Montrer les interruptions avec exactitude | M | K-01 ; besoin utilisateur confirmé | Comparer lisibilité et nombre d’événements ; durée active exacte quand disponible, pas de précision inventée pour l’ancien historique ; choix futur explicite et aucun remaniement rétroactif automatique |

## P4 — Statistiques et suivi de concentration

Tableau de bord personnel : temps observé, jamais note de productivité. Swift Charts existe déjà ; approfondir les calculs et la lecture avant d’ajouter des graphiques. Projet ou matière peuvent utiliser la même attribution facultative ; aucun nouveau gestionnaire de taxonomie.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| D-05 | DONE | Historique/recherche, graphiques semaine/mois, comparaison, projets, corrections, corbeille et CSV | haute | Comprendre son temps | L | D-06 | Tests et parcours organisation/données prouvés ; erreur réelle V-02 ; ne pas recréer ces fonctions |
| S-01 | TODO | Contrat de calcul élargi et jeux de référence | haute | Chiffres exacts et explicables | M | D-05 ; règles historiques conservées | Jours locaux, DST, voyage/fuseau, minuit, semaine/année bissextile, interruptions, arrondis et corbeille ; documenter attribution actuelle par date et choix futur pour sessions chevauchantes ; ne pas inventer des segments absents ni modifier les totaux silencieusement |
| S-02 | VALIDATION REQUIRED | Synthèse année et périodes personnalisées | normale | Lire les tendances longues | M | S-01 ; V-07 pour volume | Jour/semaine/mois existants conservés ; année et bornes personnalisées ; comparaison de périodes équivalentes explicitée et testée ; total du jour indépendant des filtres |
| S-03 | VALIDATION REQUIRED | Nombre/durée moyenne et répartition horaire/hebdomadaire | normale | Identifier ses rythmes | M | S-01, S-02 | Dénominateurs, jours sans session et intervalles incomplets expliqués ; ancien historique sans précision horaire suffisante signalé ; graphiques accessibles avec tableau alternatif |
| S-04 | VALIDATION REQUIRED | Heatmap annuelle et objectifs personnalisables approfondis | normale | Voir sa régularité sans pression | M | S-02 ; objectif quotidien existant à conserver | Calendrier local, légende et sélection accessibles ; cible/semaine choisie, jours de repos ; aucune pénalité ni série culpabilisante ; valeurs sans dépendre seulement de la couleur |
| S-05 | VALIDATION REQUIRED | Répartition tâche/matière et estimation contre réalisé | normale | Ajuster ses attentes | S | D-04, S-01 | Réutiliser projets et estimations en sessions ; afficher unités et arrondi ; jamais convertir une estimation en temps mesuré ; renommages historiques préservés, tâches sans estimation acceptées |
| S-06 | VALIDATION REQUIRED | Bilans périodiques et export statistique | normale | Garder une synthèse utile | M | S-02, S-03 | Bilan consultable à la demande, rapport partageable natif avec période/fuseau/filtres ; mêmes agrégats que l’UI ; aucune notification périodique imposée ; CSV complet sécurisé conservé |
| S-07 | EXPERIMENTAL | Records personnels et fenêtre habituelle de concentration | exploration | Reconnaître ses habitudes | S | S-03, S-04 | Opt-in discret ; pas de score de qualité, classement ni incitation à ignorer les pauses ; méthode lisible et suppression/corbeille répercutées |

**S-01/S-02 — 29/11/2026 :** prérequis directs débloqués : références 2024/2025, 29 février, frontières année/semaine ISO et sessions chevauchant minuit testées ; attribution intégrale à `startedAt` dans le fuseau courant documentée dans AGENTS.md et conservée sans migration. S-01 reste TODO pour sa recette élargie hors prérequis de S-02. Synthèse annuelle, bornes personnalisées inclusives, agrégats jours/mois et comparaisons calendaires implémentés ; 37 tests ciblés réussis, dont exactitude sur 50 000 sessions. V-07 reste requis pour la recette de performance UI ; voir VALIDATION.md, « S-01/S-02 — implémentation ».

## P5 — Refonte UI complète après le premier TestFlight

### Mandat et direction — 29 novembre 2026

Demande utilisateur : corriger le bug d’affichage de l’accueil, refaire l’UI de manière fiable et complète, et prendre en charge **français (fr), anglais (en), vietnamien (vi), espagnol (es)**. Cadrage selon le skill `apple-design-pro`, à partir de ContentView, FocusScreen, DurationDial et des écrans représentatifs tâches, historique et réglages. Cette section remplace l’ancienne harmonisation limitée U-01 ; les IDs existants sont conservés. Elle décrit le travail à réaliser, sans annoncer une refonte ou des traductions déjà livrées.

Le signalement TestFlight est prioritaire pour l’expérience visible. Le bug d’accueil reste **signalé, non reproduit** : obtenir capture, appareil, OS, build, taille de texte et état du minuteur ; ne pas attribuer une cause au seul examen du code. La publication du premier build est rapportée par l’utilisateur ; elle ne clôt aucune recette restante.

Direction retenue : calme, précision et simplicité. Palette neutre et accent bleu conservés ; typographie système, temps restant dominant, alignements et espacements cohérents. Une action principale par état ; préparation progressive plutôt qu’accumulation de réglages autour du cadran. Surfaces stables pour les informations, commandes natives pour agir. Conserver les usages pertinents du verre système sans en étendre l’emploi par défaut ; pas de cartes, bordures ou effets décoratifs sans fonction. Pas de nouvelle dépendance ni de système de composants abstrait sans répétition concrète.

La refonte conserve les fonctions, données et contrats d’AGENTS : moteur partagé, suspension/conservation/abandon, cycles, attribution au départ, préférences et historique. Une simplification visuelle ne supprime aucune fonction : les options secondaires restent accessibles dans un emplacement explicite. Aucun transfert de minuteur, changement cloud ou migration de stockage implicite.

### Ordre de réalisation et livrables

Efforts relatifs incluant conception et recette, sans engagement calendaire. Tous les nouveaux lots sont TODO ; une implémentation devient VALIDATION REQUIRED jusqu’à preuve des parcours, puis DONE pour son périmètre seulement.

| ID | Statut | Lot / effort | Dépendances | Livrable et critères de sortie |
| --- | --- | --- | --- | --- |
| U-04 | TODO | État des lieux reproductible — M | Build TestFlight concerné ; appareil/OS à identifier | Inventaire de tous les écrans, feuilles, dialogues et états ; captures de référence sur données synthétiques ; anomalies classées bloquantes/majeures/mineures. Reproduction du bug d’accueil avec étapes et résultat attendu ; sinon le conserver explicitement non reproduit. Distinguer défaut observé, risque issu du code et choix esthétique. |
| U-05 | TODO | Spécification visuelle et navigation — M | U-04 ; Q-01 pour support effectif | Référence légère dans les vues/composants existants : styles de texte, espacements, largeurs, boutons, champs, lignes et messages. Maquettes ou previews des états prêt/actif/suspendu/pause et des quatre destinations ; adaptation iPhone/iPad/Mac, clavier et grandes tailles. Documenter les emplacements des fonctions déplacées avant leur implémentation. |
| L-01 | TODO | Préparer les quatre langues — M | U-04 ; Q-03 | Inventaire des chaînes app/extension/Intents/notifications/permissions/aide ; catalogue, pluriels, formats et libellés dynamiques. Supprimer les locales françaises forcées dans l’UI ; dissocier valeurs persistées stables et textes affichés. Aucune traduction des titres saisis ni des identifiants enregistrés ; compatibilité des anciennes préférences vérifiée. |
| U-01 | TODO | Accueil et minuteur — L | U-05 ; L-01 ; reproduction U-04 pour correction ciblée | Accueil lisible avec durée, tâche facultative et départ évident ; profils, durées rapides et file accessibles sans surcharge. Minuteur actif dominant, suspension/reprise/fin distinctes, bilan/pause et erreur de sauvegarde compréhensibles. Pas de contenu inaccessible sous commandes, clavier ou barre d’onglets ; titre long et écran compact utilisables. Captures comparables et parcours avant/après. |
| U-06 | TODO | Navigation et tâches/projets — M | U-01 ; U-05 ; L-01 | Onglets natifs iPhone, adaptation iPad, sidebar Mac et retour au minuteur actif cohérents. File, ajout/édition, réorganisation, projet, estimation, terminé et vide revus. Choisir prépare sans démarrer ; conserver clavier, sélections et commandes existantes. Feuilles adaptées aux fenêtres étroites. |
| U-03 | TODO | Historique et statistiques — L | U-05 ; L-01 ; S-02 existant | Résumé du jour puis exploration ; périodes, unités, filtres, recherche et comparaison lisibles. Graphiques accessibles avec lecture alternative. Édition titre/projet, corbeille/restauration et CSV accessibles. Totaux, dates, attribution et exclusions inchangés ; résumé quotidien indépendant des filtres et limite de liste sans effet sur export/totaux. Aucun nouveau calcul statistique requis par la refonte. |
| U-07 | TODO | Réglages et parcours de données — L | U-05 ; L-01 | Hiérarchie des réglages, recherche traduite, profils, cycles, sons, notifications, Calendrier, sauvegarde et iCloud. États désactivé/refusé/indisponible/en attente/erreur/succès explicites. Import : périmètre, aperçu, conflits, fusion et annulation ; relire l’état partagé au clic. Aucune permission imposée au départ ; aucune capacité non prouvée présentée comme active. |
| U-08 | TODO | Cohérence des surfaces Apple — M | U-01 ; L-01 ; E-01/E-02/E-03 pour recette système | Barre de session, menu Mac, widgets, Live Activity/Dynamic Island et textes de notifications/Intents revus selon contraintes réelles. Quatre langues, confidentialité, titres longs, profils supprimés et état périmé ; aucune logique de minuteur ajoutée à l’extension. Les blocages système restent distincts de la finition dans l’app. |
| U-02 | VALIDATION REQUIRED | Transitions et retours d’action — S | U-01, U-06, U-03, U-07 | États prêt/actif/suspendu/bilan/pause perceptibles, retours d’erreur et réussite sobres. Animations brèves et interruptibles, Reduce Motion respecté ; aucun effet métier lié à une animation, aucune animation décorative permanente. Préserver le temps et les sélections pendant les transitions. |
| L-02 | TODO | Traduire et relire fr/en/vi/es — L | L-01 ; textes stabilisés de chaque lot UI | Traductions complètes par lot, glossaire des actions et pluriels corrects ; fr reste langue source. Dates, nombres, durées et heures localisés. Recherche de réglages et accessibilité traduites, bundle app/extension vérifié. Relecture linguistique prévue pour les quatre langues, notamment accents vietnamiens ; aucune langue annoncée complète avec des chaînes non traitées. |
| V-03 | VALIDATION REQUIRED | Recette UI/accessibilité complète — L | Lots implémentés ; L-02 ; destinations disponibles | Exécuter la matrice ci-dessous et consigner destination/build/scénario/résultat/preuve dans VALIDATION. VoiceOver vocal, clavier Mac, Dynamic Type AX5 et contrastes mesurés. Une capture ou compilation seule ne valide pas un parcours ; tout environnement indisponible reste ouvert. |
| U-09 | TODO | Stabilisation du candidat TestFlight — M | V-03 ; L-02 ; Q-02/Q-05 selon périmètre | Corriger les régressions, exécuter la recette de mise à jour sans perte, documenter limites restantes et préparer captures réelles dans les quatre langues. Aucun défaut bloquant sur les parcours essentiels ; nouvelle livraison soumise à autorisation explicite. |
| Q-04 | VALIDATION REQUIRED | Icône et cohérence de présentation — XS | Ressources actuelles ; appareils retenus | Examiner icône écran d’accueil/Dock/petites tailles et accord avec l’UI ; modifier seulement si défaut observé. Captures avant/après si changement. |

**Séquence pratique :** U-04 → U-05 et L-01 → U-01 → U-06/U-03/U-07 → U-08 → U-02 → V-03 → U-09. L-02 accompagne chaque écran, sans attendre la fin pour découvrir les débordements. Les lots de finition indépendants n’exigent pas la disponibilité du cloud ; leurs essais système restent conditionnés aux capacités signées. Q-03 porte la conformité globale des traductions et de l’aide, sans second backlog de traduction.

### Spécification de l’accueil à éprouver

- **Prêt :** durée dominante, tâche facultative proche du départ ; action « Démarrer ». Profils/durées rapides/file en niveau secondaire identifiable, sans départ implicite. Le défilement doit permettre d’atteindre toutes les options.
- **Concentration :** temps restant et titre ; action « Suspendre ». Ajouter du temps, immersion et terminer restent accessibles avec une importance secondaire. Aucun réglage de préparation ne réécrit l’intervalle actif.
- **Suspendu :** état explicite et temps figé ; action « Reprendre ». Choix conserver/abandonner clairs avec conséquence et durée réellement enregistrable.
- **Pause et bilan :** fin enregistrée identifiable, repos distinct du travail et prochain départ compréhensible. Conserver cycles et réglages indépendants de démarrage automatique.
- **Fin non sauvegardée :** erreur récupérable et action de réessai ; ne pas masquer le blocage ni permettre de perdre la fin. Une erreur Calendrier facultative reste distincte d’un échec de sauvegarde.
- **Compact/immersion :** retirer le bruit visuel sans cacher les actions essentielles. Prévoir clavier ouvert, paysage, grands textes et titre multiligne ; aucune hauteur fixe universelle présumée suffisante.

### Matrice de validation obligatoire

| Axe | Cas à exécuter | Preuve attendue |
| --- | --- | --- |
| États minuteur | Prêt, actif, suspendu, conserver, abandonner, fin, pause courte/longue, cycles, enchaînement, réessai d’enregistrement | Parcours interactifs et résultat historique ; tests ciblés si logique affectée, sans données personnelles |
| Affichage | Plus petit iPhone supporté, iPhone courant, paysage, clavier ; iPad portrait/paysage et fenêtre redimensionnée ; Mac petites/grandes fenêtres | Captures aux tailles consignées, aucun chevauchement/troncature critique ni action inaccessible ; une indisponibilité reste signalée |
| Langues | fr/en/vi/es sur chaque écran, dialogue et état d’erreur ; langue choisie dans les réglages système de l’app ; titres longs ; pluriels 0/1/2 et valeurs limites | Inventaire couvert, absence de français résiduel involontaire, placeholders/pluriels corrects et accents vietnamiens lisibles ; vérification sur produit compilé |
| Apparence | Clair/sombre, contraste augmenté, transparence et mouvement réduits | Contraste mesuré : 4,5:1 texte courant, 3:1 gros texte/contrôles ; information jamais portée par couleur seule |
| Accessibilité | Taille standard et AX5 sur chaque écran, boutons et dialogues ; VoiceOver vocal ; clavier/focus et raccourcis Mac | Libellés/actions/ordre cohérents dans les quatre langues, cibles tactiles adaptées, aucune perte d’accès ; pas de label déclaré sur simple inspection |
| Données | Installation neuve isolée et mise à jour d’une copie de données synthétiques existantes ; préférences/profils/épingles ; import/corbeille/corrections | Données et identités préservées ; erreurs récupérables ; aucune suppression pour contourner une erreur |
| Système | Permission Calendrier/refus/reprise sur appareil ; notifications, widget, ActivityKit, Intents et menu Mac selon périmètre touché | Parcours réel identifié, distinction simulateur/appareil ; refus sans blocage du minuteur ; limites après arrêt forcé explicites |
| Fluidité | Défilement avec historique synthétique, minuteur actif, transitions et redimensionnement | Comparaison à référence équivalente ; mesure ciblée si régression observée, aucun gain CPU/mémoire supposé à partir de captures |

### Règles de sortie et découpage des changements

Chaque lot doit rester reviewable : vues affectées, raison, captures, langues et états couverts, BuildProject et parcours ciblés pour le code, tests métier seulement si comportement touché. Utiliser Swift Testing pour les cas unitaires utiles et XCUIAutomation pour les parcours automatisés stables. Les validations réelles vont dans VALIDATION ; un essai non exécuté reste à faire. Tester tôt l’anglais, l’espagnol et le vietnamien sur l’accueil avant de propager les composants.

Commencer par un incrément accueil corrigeant les défauts reproduits, puis étendre le vocabulaire visuel aux écrans suivants. Ne pas fusionner refonte UI et extension des contrats cloud. Les preuves historiques restent conservées et ne valent pas recette de la nouvelle UI. Les anciens checkpoints datés ci-dessous restent historiques ; ce mandat élargit explicitement U-01 et fixe les quatre langues de Q-03.

**Prochain incrément concret : U-04**, références visuelles et reproduction de l’accueil, puis U-05/L-01. Les captures utilisateur manquantes n’empêchent pas l’inventaire sur simulateur ; elles restent nécessaires pour relier une correction au défaut TestFlight signalé.

## P6 — Widgets, extensions et Apple Watch

Étendre l’accès au Pomodoro, sans nouvelle logique de minuterie. La présence de code compilé n’équivaut pas à une intégration disponible. Vérifier chaque disponibilité contre Q-01 et les SDK stables retenus, pas contre la seule documentation du SDK installé.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| E-01 | BLOCKED | Widgets petit/moyen Mac/iOS configurables déjà codés | haute | Accès rapide et lecture discrète | M | D-07, B-01 ; app/extension réelles | Galerie, profil/durée, partage réel ; profil supprimé/expiration/indisponibilité ; confidentialité app ET widget ; lien sans remplacement actif |
| E-02 | BLOCKED | Live Activity/Dynamic Island existantes : recette complète | haute | Temps visible sans ouvrir l’app | M | B-01 ; iPhone compatible | Une activité cohérente pause/reprise/fin/restauration ; activités obsolètes terminées ; observation partielle lot 2 non assimilée à recette ; après arrêt forcé, limite explicite et réconciliation à l’ouverture |
| E-03 | VALIDATION REQUIRED | App Intents profil/tâche/projet et anciennes commandes Siri/Raccourcis | haute | Actions Apple familières | S | D-07 ; environnement Siri/Raccourcis ; B-01 si physique | Identités et paramètres stables ; erreurs lisibles après suppression ; répétition sans effet involontaire ; attribution correcte et moteur partagé au premier plan |
| A-01 | VALIDATION REQUIRED | Interactions widget/Live Activity compatibles avec le moteur unique | normale | Suspendre/reprendre à portée | M | E-01, E-02, E-03, Q-01 | Vérifier contexte d’exécution des intents ; router vers processus propriétaire au besoin ; aucune écriture de snapshot depuis extension ; contrôle indisponible explicitement si app requise ; budget système et confidentialité respectés |
| A-02 | VALIDATION REQUIRED | Contrôle système Control Center et équivalent Mac si disponible | normale | Départ/action rapide native | M | E-03, Q-01 ; API WidgetKit Controls | Matrice OS/emplacement/capacité vérifiée ; commande idempotente et état non périmé ; ouverture app si nécessaire ; pas d’affirmation de parité de plateforme non prouvée |
| A-03 | VALIDATION REQUIRED | Spotlight : profils et tâches utiles seulement | normale | Reprendre une intention rapidement | S | E-03, C-03 si partagé ; Q-01 | Indexation opt-in et suppression fiable ; titres privés respectés ; ouvrir préparation sans départ implicite ni donnée d’historique exposée par défaut |
| A-04 | VALIDATION REQUIRED | Handoff vers la session ou préparation concernée | exploration | Retrouver le bon écran | S | C-07 pour lecture ; C-09 pour transfert ; Q-01 | NSUserActivity transporte une référence minimale ; données relues et fraîcheur contrôlée ; aucun transfert de propriété implicite ; repli si appareil/session indisponible |
| A-05 | VALIDATION REQUIRED | Intégration aux modes Concentration par Raccourcis et filtre pertinent | exploration | Réduire les distractions | M | E-03, Q-01 ; vérification App Intents/Focus | Étudier automatisation choisie par l’utilisateur ; ne pas promettre une activation arbitraire du mode système ; aucune permission imposée ni lecture inutile des autres apps |
| A-06 | EXPERIMENTAL | Apple Watch : consultation compagnon puis complications | exploration | Lire sans sortir l’iPhone | L | Q-01 watchOS, C-07 ; E-02 avant création d’app | Évaluer d’abord Live Activity/Smart Stack existants ; nouvelle cible seulement si besoin restant ; WatchConnectivity pour compagnon appairé si pertinent, limites de livraison documentées ; cache daté, confidentialité, aucun moteur indépendant |
| A-07 | TODO | Commandes Apple Watch acquittées par le propriétaire | normale | Contrôler sans interrompre le travail | M | A-06 validé, C-08 ; Q-01 | Même commandID/génération et attente visible ; hors portée/hors ligne/ancien état testés ; aucun lancement autonome ni prise de propriété ; maintenance d’une plateforme acceptée avant distribution |

## P7 — Performance, accessibilité et distribution

Légèreté comme critère de sortie de chaque incrément. Pas d’optimisation spéculative, de couche abstraite ou de dépendance ajoutée sans coût démontré. Réutiliser les suites ciblées de PROJECT_CONTEXT ; les tests unitaires ne remplacent pas les transports et permissions réels.

| ID | Statut | Fonctionnalité | Priorité | Valeur | Effort | Dépendances | Critères d’acceptation |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Q-01 | TODO | Versions minimales et matrice de support stable | haute | Promesses compatibles et maintenables | S | Décision produit et API réellement utilisées | Distinguer cibles actuelles iOS/macOS 27.2 indiquées dans LOCAL_DEVELOPMENT des OS effectivement distribuables ; disponibilité stable de chaque API et repli ; watchOS non promis avant décision |
| V-07 | VALIDATION REQUIRED | Gros historique : défilement, allocations, ticks, énergie et export complet | haute | Fluidité durable | M | D-05 ; données synthétiques ; B-02 pour Instruments | Protocole reproductible avec matériel/OS/build/volume ; conserver référence calcul 50 000 sessions de VALIDATION ; mesurer CPU/mémoire/énergie et non durée de tests seule ; totaux/CSV non limités par affichage |
| B-02 | BLOCKED | Trace Instruments exploitable | haute | Mesure fiable avant optimisation | S | Cache Instruments refusé Cocoa 513, y compris tentative hors sandbox | Lever l’accès puis obtenir trace lisible V-07 ; aucune conclusion CPU/mémoire avant preuve |
| T-02 | TODO | Requêtes/pagination/agrégations si coût mesuré | normale | Historique fluide sans erreur de total | M | V-07 ; B-02 si profil nécessaire | Cibler le goulot réel et comparer charges équivalentes avant/après ; résumé quotidien indépendant des filtres et export complet ; ne rien changer sans problème démontré |
| P-01 | TODO | Budget de lancement, activité au repos et réseau | haute | App légère et batterie préservée | M | V-07 ; B-02 pour traces ; E-04 pour réseau réel | Références lancement froid/chaud, CPU au repos/actif, mémoire et réveils ; transitions seules pour surfaces, pas de réseau par seconde ; mesurer coût polling archive avant évolution ; seuils définis après référence |
| P-02 | TODO | Prévention ciblée des régressions | haute | Confiance lors des évolutions | M | D-01 ; scénarios des incréments livrés | Ajouter uniquement cas métier/frontières utiles et quelques parcours UI stables ; Swift Testing/XCUIAutomation ; migrations depuis bases historiques, crash/retry, imports et commandes concurrents ; résultat réellement exécuté dans VALIDATION |
| Q-02 | VALIDATION REQUIRED | Installation neuve, mise à jour, migration/restauration et tailles/OS retenus | haute | Mise à jour sans risque | M | Q-01, D-06 ; B-01 pour matériel signé | Préférences et données conservées ; erreurs récupérables ; distinguer build générique, aperçu et interactions ; consigner chaque destination |
| Q-03 | TODO | Traductions, aide, confidentialité et déclarations d’accessibilité | haute | Compréhension et confiance | M | T-01, V-03 ; périmètre diffusé | Traductions/catalogues et formats locaux vérifiés ; déclarations fondées sur parcours réels ; périmètres iCloud/Calendrier/export et limites système explicités ; pas de label d’accessibilité non prouvé |
| Q-05 | BLOCKED | Métadonnées, captures, version et archive de diffusion | haute | Distribution représentative et installable | M | Q-01–Q-04, B-01 ; validations du périmètre livré | Signature/archive/installabilité et schéma CloudKit production vérifiés si inclus ; captures réelles ; aucune capacité bloquée annoncée comme disponible |
| Q-06 | TODO | Bêta puis publication | haute | Qualité en conditions réelles | M | Q-05 ; accord explicite de livraison | Bêta stabilisée, anomalies priorisées et récupération testée ; limites connues ; publication seulement après validation explicite |

## Innovations retenues sous condition

Ces lignes évaluent les hypothèses déjà identifiées, sans créer un deuxième backlog. Valeur, dépendances et acceptation figurent dans les phases ; décision de poursuite limitée à un prototype et une recette ciblée.

| ID | Valeur utilisateur spécifique | Complexité | Risques | Dépendances majeures | Coût de maintenance et décision |
| --- | --- | --- | --- | --- | --- |
| F-05 | Une phrase pour retrouver le fil après une interruption | Faible | Saisie distrayante, texte privé | Politique de conservation | Faible si local et facultatif ; retenir seulement si usage prouvé |
| C-07 | Voir explicitement la fraîcheur et l’appareil responsable | Moyenne | Fausse impression de direct | C-01, E-04 | Moyen ; élément de confiance prioritaire, pas indicateur décoratif |
| K-06 | Représenter les plages effectivement travaillées | Moyenne | Calendrier surchargé, ancien historique incomplet | K-01 | Moyen/élevé avec réconciliation ; garder expérimental tant que bénéfice non démontré |
| S-07 | Repérer les horaires habituels et progrès personnels sans score | Faible | Culpabilisation, inférence excessive | S-03/S-04 | Faible avec agrégats existants ; opt-in, supprimer si redondant |
| A-06 | Coup d’œil au poignet via surfaces existantes avant app dédiée | Élevée si nouvelle cible | Batterie, données périmées, coût de support | C-07, Q-01, E-02 | Élevé pour app Watch ; privilégier Smart Stack/Live Activity si suffisants |

## Ordonnancement, sorties et limites Apple

**Travaux indépendants** : V-01/V-02/V-05 et T-01 peuvent avancer sans CloudKit signé ; C-01 est une conception/test de protocole locale ; S-01/S-02 n’exigent pas iCloud ; V-03 ouvre F-01/U-01 sans réarchitecture. V-04 et V-06 dépendent de l’environnement système, pas de C-09. P0 n’interdit pas des raffinements sûrs en parallèle.

**Chaînes structurantes** : B-01 → E-04 → C-03/C-05 ; C-01 + E-04 → C-07 → C-08 → C-09 ; V-04 → K-01 → K-02 → K-04 ; S-01 → S-02 → S-03/S-04 ; Q-01 borne toutes les nouvelles API. Le transfert actif, la Watch et le transport incrémental ne conditionnent pas une première version premium locale.

**Vérifications Apple ciblées utilisées pour le cadrage** :
- [CKSyncEngine](https://developer.apple.com/documentation/cloudkit/cksyncengine) planifie des transferts et gère certains réessais ; les conflits demandent une logique applicative. Il ne résout pas la propriété d’un moteur ni la disponibilité instantanée.
- [EventKit : niveaux d’accès](https://developer.apple.com/documentation/eventkit/accessing-calendar-using-eventkit-and-eventkitui) distingue écriture seule et accès complet ; lecture/réconciliation/corrections nécessitent de vérifier le niveau adapté sur chaque plateforme. Permission facultative et proportionnée.
- [Live Activities](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities) et [mises à jour APNs](https://developer.apple.com/documentation/activitykit/starting-and-updating-live-activities-with-activitykit-push-notifications) sont des surfaces système, pas une exécution permanente ; une notification peut ne pas être reçue. Aucune infrastructure serveur ajoutée dans le plan de base.
- [Widgets interactifs](https://developer.apple.com/documentation/widgetkit/adding-interactivity-to-widgets-and-live-activities) et [Controls](https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system) imposent de vérifier contexte d’exécution, disponibilité et contraintes de la plateforme avant de modifier les Intents existants.
- [Handoff](https://developer.apple.com/documentation/foundation/implementing-handoff-in-your-app) transporte le contexte d’une activité, pas les données persistantes ni un verrou distribué.
- [Liquid Glass](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views) doit rester cohérent avec les composants système et les réglages d’accessibilité ; aucune refonte de l’identité actuelle n’est requise.

**Règle de clôture** : un ID devient DONE uniquement pour son périmètre prouvé : migrations éventuelles, vérifications ciblées, builds/tests appropriés et parcours réels requis consignés dans VALIDATION. Lever B-01/B-02 n’achève pas les recettes associées. Aucun développement ne doit effacer les données pour résoudre une erreur ni étendre implicitement les contrats d’AGENTS. La présente mission s’arrête à la cohérence documentaire de ROADMAP.

## Checkpoint reconstruction Aevora — 29/11/2026

Projet natif restauré à la racine, cibles app/widget/tests, identité et ressources harmonisées. Package de validation renommé AevoraCore et conservé ; contrats SwiftData, snapshots, clés de préférences, anciens liens et identités des Intents préservés. Sources et données Mac sauvegardées hors projet. Anciennes données iPhone non bloquantes selon nouvelle mission.

B-01 reste BLOCKED pour les profils macOS et la recette complète, E-04 pour le transport réel entre appareils. Aucun nouveau statut DONE pour les fonctions cloud ou tests natifs non exécutés. Les archives Release non signées ne valident pas Q-05/TestFlight. La signature physique iOS et l’association extension/App Group sont désormais prouvées. Les étapes cloud suivantes restent dépendantes d’E-04 ; ne pas activer un transfert du minuteur pour compenser ces blocages.


## Checkpoint audit Post-Rebuild — 29/11/2026

Tests Xcode simulateur : **83/83**, SwiftPM : **81 tests / 11 suites**, après correction de cinq configurations de test qui héritaient implicitement de CloudKit. App et extension iOS Debug ainsi qu’archive Release officiellement signées, droits/profils concordants. Assemblage Release Mac réussi uniquement sans signature officielle. App Group : aller-retour fichier isolé validé sur simulateur et iPhone ; compte iCloud disponible et aller-retour CloudKit Development avec nettoyage validés sur iPhone. Suite physique complète : 85/85, dont deux sondes temporaires ensuite retirées ; partage depuis le processus widget reste à vérifier.

B-01 reste BLOCKED : profil Mac de l’app absent, Xcode qualifie l’équipe de personnelle malgré les profils iOS existants ; adhésion payante à vérifier côté compte. Le profil Mac widget existe. Tests hôte Mac bloqués EPERM. E-04 reste BLOCKED : transport isolé Development prouvé sur iPhone, mais convergence applicative à deux appareils, conflits et hors ligne non testés. Q-05 reste ouvert : export TestFlight local réellement tenté, bloqué par absence des deux profils App Store ; Production non validé. Aucune production modifiée, aucune nouvelle fonctionnalité. Preuves détaillées et limites dans VALIDATION, section Audit Post-Rebuild.


## Candidat bêta iPhone/iPad — 29/11/2026

Corrections vérifiées : saisie/clavier et compteur compact en paysage, exclusion des fusions cloud pendant un intervalle et des erreurs obsolètes, suppression des envois/écritures identiques, résumé du jour optimisé sans changement de périodes. Six tests natifs de synchronisation ajoutés ; bilan final **89/89 simulateur et 89/89 iPhone physique**, **81 tests SwiftPM**. Médiane du scénario synthétique 50 000 sessions : **1 114,82 → 534,68 ms** ; aucune mesure d’énergie/allocations revendiquée. Manifestes PrivacyInfo app/widget ajoutés et vérifiés dans l’archive.

Recette iPhone/iPad : interruption/conservation/abandon, historique, titre, cycle N1, réconciliation au retour premier plan, pause auto et absence de focus auto, relance avec échéance conservée, clavier et paysage. Notifications/Live Activity observées sur simulateur uniquement ; permissions réelles, son/tactile, galerie widget et Raccourcis restent ouverts. Q-02 progresse sans clôture globale. Le protocole actif cloud et la propriété du minuteur ne sont pas étendus.

Livrable local : `Delivery/Aevora-1.0-1-iOS.xcarchive.zip`, signé Development, dSYM et manifestes contrôlés ; `Delivery/Verification.json` et `Delivery/README.md`. Le ZIP évite les attributs FinderInfo rajoutés par iCloud Drive aux bundles décompressés. **Q-05/TestFlight reste bloqué** : `No Accounts` même avec signature automatique autorisée à mettre à jour les profils, profils App Store app/widget absents. **E-04 reste bloqué** : aucun accès de gestion pour inspecter Production, convergence applicative à deux appareils non exécutée. B-01 signature Mac/adhésion courante et B-02 Instruments restent ouverts. Aucun téléversement ni déploiement Production exécuté. Voir VALIDATION pour preuves et limites exactes.

Complément recette : création projet/tâche, préparation sans départ et correction/corbeille/restauration UI validées sur données synthétiques ; sauvegarde/import/profils UI restent non testés après interruption de l’agent par limite d’usage. Aucun statut DONE supplémentaire.

## Incrément C-01/C-07 — 30 novembre 2026

Décision et schéma préparé : [ACTIVE_SESSION_PROTOCOL.md](ACTIVE_SESSION_PROTOCOL.md). Première version strictement en lecture seule, un propriétaire par session, slots distincts par appareil pour les démarrages indépendants ; aucun arbitrage global ni commande/transfert. La proposition initiale de contrôle ci-dessus reste une piste pour C-08/C-09, pas une capacité implémentée. C-01 limité à ce sous-protocole et C-07 sont codés ; recettes signées et schéma Production restent ouverts. E-04 : l’utilisateur rapporte avoir corrigé le problème Production et confirme la sync historique ; ce témoignage ne constitue pas une recette de la nouvelle projection. Preuves exécutées dans VALIDATION.md.


## Copie originale de CURRENT_STATE.md

# État actuel d’Aevora — Guide de reprise pour les prochaines sessions

> **Dernière mise à jour :** 30 novembre 2026
> **À lire en premier** en début de session pour connaître immédiatement la version en cours, les fonctionnalités livrées, les commandes utiles, le pipeline Git / Xcode Cloud / TestFlight et les pièges à éviter.

---

## 1. Identité, version actuelle et dépôts

| Élément | Valeur |
| --- | --- |
| **Application** | Aevora (iOS / iPadOS / macOS — SwiftUI + SwiftData + WidgetKit + ActivityKit) |
| **Version actuelle** | **2.0 (build 4)** dans `Aevora.xcodeproj/project.pbxproj` |
| **Dernier tag TestFlight** | `testflight-2.0-b4` pointant sur `d979e34` |
| **Dépôt GitHub** | `https://github.com/MrFlappy0/Aevora.git` (branche principale : `main`) |
| **E-mail Git local (obligatoire)** | `240461765+MrFlappy0@users.noreply.github.com` (protection GitHub `GH007`) |
| **Équipe Apple / App ID** | `C5W2TS5D3V` / Apple ID App Store Connect `6840643996` |
| **Bundle IDs** | App : `com.theonoel.Aevora` · Extension : `com.theonoel.Aevora.Widgets` |
| **Capacités partagées** | App Group : `group.com.theonoel.Aevora` · CloudKit privé : `iCloud.com.theonoel.Aevora` |
| **Cibles SDK / déploiement** | iOS 27.2 / macOS 27.2 (Xcode 27.2) |
| **Derniers résultats de tests** | **145/145** tests Xcode sur simulateur et Mac pour C-07 (iPhone physique non retesté) · **97/97** tests SwiftPM (`AevoraCore`, 12 suites) · BuildProject simulateur iOS/macOS : **aucune erreur rapportée** ; transport nouveau sur deux appareils signés non vérifié |

---

## 2. Ce que contient Aevora 2.0

### Minuteur, accueil & immersion
- **Moteur unique partagé** (`TimerSessionModel`, `TimerRuntime`, `CalendarCoordinator.shared`) : échéance souveraine, suspension figeant le temps restant, conservation arrondie à la minute supérieure (min 1 min), abandon sans enregistrement, identité de fin stable jusqu’à sauvegarde réussie, cycles personnalisés (N = 1…12), démarrages automatiques pause/concentration indépendants, recommandation de pause après 90 min (+ report 15 min), `+5 min`.
- **Cadran vivant (`DurationDial.swift`, `FocusScreen.swift`)** : progression réelle en lecture seule (`intervalProgress(breakMinutes:now:)` sans changement de snapshot), teinte par état (bleu concentration, vert doux pause, orange suspendu/erreur), halo de glissement, retour haptique `.sensoryFeedback(.selection)` par minute sur iOS, transitions `.snappy` respectant `accessibilityReduceMotion`.
- **Écran Concentration & Immersion (`FocusScreen.swift`)** : pilule d’état, halo atmosphérique radial discret, heure de fin + `+5 min`, pastilles de cycle (`● ● ○ ○`), mode immersion centré autour d’un cadran agrandi (jusqu’à 310 pt).
- **Pause longue & Profils (`BreakRecommendationScreen.swift`, `SessionPreparationViews.swift`)** : médaillon vert `leaf.fill` + boutons pleine largeur 10/15 min ; profils favoris avec symbole SF `star.fill` ambre et badges capsule de durée.

### Expérience macOS dédiée (`F-02`)
- **Barre de menus vivante (`MenuTimerView.swift`, `AevoraApp.swift`)** : `MenuBarTimerLabel` affiche l’icône et Aevora au repos (aucun réveil périodique), le décompte tabulaire en direct pendant un intervalle actif (`TimelineView(.periodic)`), et un temps figé en pause / fin de cycle. Popover repensé avec jauge, heure de fin et actions directes.
- **Fenêtre Mini-minuteur flottante opt-in (`MiniTimerView`)** : fenêtre utilitaire flottante `Window("Mini-minuteur", id: "mini-timer")` (`248 pt`, `.windowLevel(.floating)`, `.ultraThinMaterial`, déplaçable par `WindowDragGesture()`, anneau de progression, décompte, Suspendre/Reprendre, `+5 min`, retour fenêtre principale), adossée au moteur unique.

### File de tâches & Projets
- **`TaskQueueScreen.swift` & `OrganizationModels.swift`** : tâches facultatives, projets, estimations en sessions (`1…999`), attribution figée au départ (`OrganizationStore.capture`), barre horizontale de filtre rapide par projet (*Tous* + projets, état vide dédié, `.moveDisabled` sous filtre), gestes de balayage iOS (*Préparer* à gauche, *Terminer / Rouvrir* à droite).

### Historique, Statistiques & Exports (`S-02` à `S-06`)
- **`HistoryScreen.swift`, `HistorySummary.swift`, `HistoryProjectSummary.swift`** :
  - Périodes Jour, Semaine, Mois, Année et bornes personnalisées inclusives + comparaisons calendaires.
  - **Rythmes et moyennes (`S-03`)** : moyennes avec dénominateurs explicites, graphiques Swift Charts par jour de semaine et par heure locale de `startedAt` + tableaux alternatifs accessibles.
  - **Heatmap annuelle & objectifs (`S-04`)** : grille annuelle 365/366 jours (5 intensités), sélection interactive VoiceOver, objectif quotidien + objectif hebdomadaire facultatif + jours de repos sans pénalité (`restWeekdays.v1`).
  - **Estimations vs réalisé (`S-05`)** : suivi par tâche strictement en nombre de sessions.
  - **Bilans partageables (`S-06`) & CSV** : rapport textuel partageable (`HistoryReportSheet` + `ShareLink`) basé sur les mêmes agrégats que l’UI + export CSV complet sécurisé contre les formules + corbeille sans expiration.

### Intégrations écosystème Apple (`A-01` à `A-05`)
- **Live Activity & Dynamic Island (`AevoraLiveActivity.swift`, `TimerSurfaces.swift`)** : contrôles interactifs `Suspendre/Reprendre` et `+5 min` en arrière-plan via `LiveActivityTimerIntent` (`supportedModes = .background`, `allowedExecutionTargets = .main`).
- **Widgets interactifs (`A-01`, `AevoraWidgets.swift`)** : actions directes sans logique de minuteur dans l’extension.
- **Control Center iOS (`A-02`, `AevoraWidgetsBundle.swift`)** : contrôle système `AevoraFocusControl` via `FocusControlToggleIntent`.
- **Spotlight opt-in (`A-03`, `SpotlightIndexer.swift`)** : indexation désactivée par défaut, limitée aux profils et tâches ouvertes (jamais l’historique), suppression complète à la désactivation ; ouvre la préparation sans démarrer le minuteur.
- **Handoff (`A-04`, `FocusContinuity.swift`, `Aevora-Info.plist`)** : `NSUserActivity` (`com.theonoel.Aevora.focus-context`) transportant uniquement des références minimales validées (fraîcheur ≤ 1 h, durée `1...180`, UUID valides, sans texte privé ni transfert de propriété du moteur).
- **Filtre de mode Concentration Apple (`A-05`, `FocusSelectionIntents.swift`)** : `AevoraFocusFilterIntent` (`SetFocusFilterIntent`) associant un mode Concentration iOS/macOS à un profil et/ou un projet Aevora (applique au repos uniquement, sans démarrage automatique).
- **Siri / Raccourcis, Calendrier EventKit, Notifications & sons PCM** (`AevoraIntents`, `CalendarManager`, `NotificationManager`, `NotificationTone`).

### Données, sauvegarde locale, iCloud & Réglages
- **SwiftData local durable** (`AppPersistence.swift`), **sauvegarde/fusion JSON v1** ≤ 20 Mo (`LocalBackup.swift`, `BackupScreen.swift`), **synchronisation CloudKit privée** à 3 voies avec gestion d’erreurs, backoff, détail des conflits (`CloudMerge.swift`, `CloudSyncService.swift`, `CloudSyncScreen.swift`).
- **Réglages (`SettingsScreen.swift`)** : iCloud mis en avant dans *Intégrations*, diagnostic local & capacités (`T-01`), statut *Activités en direct*, sélecteur *Langue*, section *Retour tactile* iOS, validation en ligne des durées rapides.

### Localisation — 7 langues complètes
- **`fr` (source), `en`, `vi`, `es`, `nl`, `de`, `zh-Hans`** sur les **5 catalogues `.xcstrings`** (`Aevora/Localizable.xcstrings` : 648 clés, `Aevora-InfoPlist.xcstrings`, `AppShortcuts.xcstrings`, `AevoraWidgets/Localizable.xcstrings`, `AevoraWidgets/InfoPlist.xcstrings`) — **0 clé manquante, 0 état `new` / `needs_review`**, pluriels complets vérifiés par `LocalizationTests.swift`.

---

## 3. Commandes essentielles

### Build, tests et parité
- **Build Xcode iOS (MCP)** : `BuildProject(buildForTesting: true)`
- **Tests complets Xcode iOS (MCP)** : `RunAllTests` (scheme `Aevora`, `iPhone 18 Pro` → 119/119)
- **Build diagnostic macOS (sans signature)** :
  ```sh
  xcodebuild -project Aevora.xcodeproj -scheme Aevora -destination 'platform=macOS' -derivedDataPath /private/tmp/aevora-mac-dd CODE_SIGNING_ALLOWED=NO build && rm -rf /private/tmp/aevora-mac-dd
  ```
- **Tests SwiftPM `AevoraCore`** :
  ```sh
  CLANG_MODULE_CACHE_PATH=/private/tmp/aevora-validation/cache SWIFTPM_MODULECACHE_OVERRIDE=/private/tmp/aevora-validation/cache swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build
  ```
- **Contrôle de parité `TimerSurfaceSnapshot.swift`** :
  ```sh
  ./ci_scripts/ci_post_clone.sh
  ```

### Git & auto-push sur `main` (OBLIGATOIRE)
- **Consigne permanente (voir `AGENTS.md`)** : **tout agent qui modifie le code doit** commiter avec un message clair et pousser sur `origin/main` dès que build + tests sont verts.
- **Hook local actif** : `.git/hooks/post-commit` pousse automatiquement chaque commit fait sur `main` vers `origin/main` (non bloquant hors ligne ; `AEVORA_SKIP_AUTOPUSH=1` pour sauter ponctuellement).
- **Important** : les push simples sur `main` **ne déclenchent PAS** Xcode Cloud ni TestFlight.

### Publier une nouvelle version sur TestFlight (bientôt App Store)
Le workflow **Xcode Cloud (`Default`)** est configuré sur **Start Conditions : `Tag Changes → Any Tag`**, **Actions : `Archive - iOS` (*TestFlight Internal Testing Only*)**, **Post-Actions : `TestFlight Internal Testing`**.

- **Consigne permanente** : déclencher **`git release`** (script [`scripts/release-testflight.sh`](scripts/release-testflight.sh)) **dès qu’une modification apporte une optimisation importante ou une implémentation majeure** (et après build + tests verts + contrôle `./ci_scripts/ci_post_clone.sh`), ou sur demande directe de l’utilisateur.
- **Ne pas** créer de tag pour de la documentation seule ou des micro-ajustements sans impact utilisateur.
- **Soumission App Store publique & CloudKit Production** : restent soumis au feu vert explicite de l’utilisateur tant que le canal App Store public n’est pas ouvert.
```sh
git release              # même version, build +1 (ex: 2.0 (2) -> 2.0 (3), tag testflight-2.0-b3)
git release 2.1          # passe en 2.1, build +1 (tag testflight-2.1-b3)
git release v3           # normalisé en 3.0, build +1 (tag testflight-3.0-b3)
git release --dry-run v3 # aperçu sans rien modifier ni pousser
```
Ce que fait `git release` : vérifie branche `main` + dépôt propre + parité `TimerSurfaceSnapshot.swift`, met à jour `MARKETING_VERSION` et `CURRENT_PROJECT_VERSION` sur les 6 configurations de `project.pbxproj`, commite `Release TestFlight <version> (<build>)`, crée le tag annoté et pousse `main` + tag → déclenche Xcode Cloud → TestFlight interne.

---

## 4. Règles d’or & pièges connus

1. **Tags Git = livraison TestFlight immédiate** : Xcode Cloud écoute `Any Tag`. Utiliser **`git release`** pour pousser sur TestFlight lors d’**optimisations importantes ou d’implémentations majeures** (build + tests verts obligatoires), et ne jamais créer de tag sur de la doc seule ou un micro-changement.
2. **Parité stricte de `TimerSurfaceSnapshot.swift`** : les fichiers `Aevora/Services/TimerSurfaceSnapshot.swift` et `AevoraWidgets/TimerSurfaceSnapshot.swift` doivent rester identiques octet par octet (`ci_scripts/ci_post_clone.sh` échoue sinon).
3. **E-mail GitHub `GH007`** : ne jamais remplacer l’e-mail local `.git/config` (`240461765+MrFlappy0@users.noreply.github.com`) par un e-mail privé, sinon GitHub rejette le push.
4. **`.tabViewBottomAccessory` sur iOS 27** : le conteneur système fournit déjà une capsule Liquid Glass de **48 pt**. Ne jamais imbriquer un second `.glassEffect` ni dépasser 48 pt (`ActiveSessionBar` utilise `isTabAccessory: true` sur iOS et garde la carte `.glassEffect` sur macOS).
5. **Ajout de fichiers Swift** :
   - Les dossiers `Aevora/`, `AevoraWidgets/`, `AevoraTests/` sont synchronisés automatiquement par Xcode (`PBXFileSystemSynchronizedRootGroup`) — ne pas éditer `project.pbxproj` pour ajouter un fichier source.
   - Si le nouveau fichier est de la logique pure `Foundation` testée par `AevoraCore`, l’ajouter manuellement dans `sources:` de `Package.swift`.
6. **Outils Xcode MCP** : ne jamais lancer deux `XcodeUpdate` en parallèle sur le même fichier.
7. **Contrats immuables** : ne pas casser `pomodoro.activeTimer.v1` (format 4), `PomodoroSession` (V1/V2), `LocalBackup` JSON v1, ni le moteur unique `CalendarCoordinator.shared` sans migration explicite et testée.
8. **Qualité visuelle / langues** : toute nouvelle chaîne UI doit être traduite dans les **7 langues** des catalogues `.xcstrings` (y compris pluriels `one`/`other`) et vérifiée sur les langues longues (`de`) et compactes (`zh-Hans`).

---

## 5. Ce qui reste ouvert (prochaines priorités)

- **Recettes réelles / appareils signés (`VALIDATION REQUIRED` / `BLOCKED` dans `ROADMAP.md`)** :
  - `B-01` : signature Mac Apple Development et tests natifs désormais validés ; terminer la recette des fenêtres/barre de menus et surfaces système (`F-02`).
  - `E-04` : convergence CloudKit réelle entre **deux appareils** (hors ligne, conflits, corbeille).
  - Essais système sur matériel réel : Filtre Concentration (`A-05`) dans Réglages système, Handoff (`A-04`) entre iPhone et Mac, widgets/Control Center physiques (`A-01`/`A-02`/`E-01`/`E-02`), notifications/EventKit/haptique réels (`V-04`/`V-06`), VoiceOver vocal (`V-03`).
- **Audit production** : corrections de concurrence iCloud/Spotlight, backoff et diagnostics cloud, mini-minuteur accessible, recherche historique mesurée ; avertissements locaux nettoyés. CloudKit Development lu sur iPhone sans mutation ; Production non inspectable sans jeton de gestion. Rapport : `AUDIT_PROGRESS.md`, preuves : `VALIDATION.md`.
- **Évolutions futures roadmap** : `F-01` (raffinement cadran), `F-03` (raccourcis clavier globaux Mac), `C-01`/`C-07` (projection active codée, recette signée requise), `C-08`/`C-09` (commandes/transfert non implémentés), `K-01..K-05` (Calendrier avancé).

---

## 6. Carte de la documentation du projet

| Fichier | Rôle |
| --- | --- |
| **`CURRENT_STATE.md`** *(ce fichier)* | Point d’entrée rapide : version actuelle, inventaire 2.0, commandes, pipeline Git/TestFlight, pièges connus. |
| **`AGENTS.md`** | Contrats métier, persistance, compatibilité, règles d’architecture et politique Git/TestFlight. |
| **`PROJECT_CONTEXT.md`** | Propriétaires, architecture des services, fichiers et suites de tests. |
| **`ROADMAP.md`** | Backlog structuré par phases (`P0`–`P7`) et statuts honnêtes (`DONE` / `VALIDATION REQUIRED` / `BLOCKED` / `TODO`). |
| **`AUDIT_PROGRESS.md`** | Constats, corrections, mesures et limites de l’audit production. |
| **`VALIDATION.md`** | Journal chronologique factuel de tous les builds, tests, QA simulateur et limites constatées. |
| **`LOCAL_DEVELOPMENT.md`** | Signature, capacités, environnements de test, procédures Organizer et Xcode Cloud. |

### Complément menu Mac / iCloud Production — 29 novembre
Menu natif Minuteur, raccourcis et visibilité persistante ajoutés ; 127/127 tests Mac et simulateur. Voir AUDIT_PROGRESS.md pour les limites visuelles. La capture confirme le type PomodoroArchive absent de Production : suivre ICLOUD_PRODUCTION.md, sans déploiement avant autorisation explicite. Tag testflight-2.0-b3 poussé et vérifié sur origin (d4ac1f6) : déclencheur Xcode Cloud transmis ; archive et disponibilité TestFlight non encore vérifiées.

### Incrément de projection active — 30 novembre 2026

C-01/C-07 : projection minimale séparée de l’archive, consentement explicite dans Réglages → iCloud, titres exclus, concentration/pause/suspension en lecture seule, propriétaire et dates visibles, conflits de sessions indépendantes signalés. Aucun moteur lecteur, commande distante, transfert ou changement des snapshots historiques/widgets. Protocole et schéma nouveau à autoriser : [ACTIVE_SESSION_PROTOCOL.md](ACTIVE_SESSION_PROTOCOL.md). La correction de la sync historique Production est confirmée par l’utilisateur ; transport de session active iPhone/Mac non validé. Voir VALIDATION.md pour builds/tests exécutés et limites.

Livraison de cet incrément : commit fonctionnel `0631522`, release `d979e34`, tag `testflight-2.0-b4` vérifié sur origin. Déclencheur Xcode Cloud poussé ; disponibilité TestFlight et exécution Cloud non inspectées. Aucun schéma Production publié. Modification locale préexistante d’ICLOUD_PRODUCTION.md restaurée et vérifiée octet par octet.


## Copie originale de LOCAL_DEVELOPMENT.md

# Développement Aevora — 29 novembre 2026

Ouvrir **Aevora.xcodeproj**, scheme partagé **Aevora**. Cibles natives iOS/iPadOS/macOS : app Aevora, extension AevoraWidgets et tests AevoraTests. Debug/Release, SDK et minimums conservés : 27.2 (Xcode 27.2, 27B52). Les répertoires app/widgets/tests sont synchronisés par Xcode ; Configuration est référencé sans appartenance aux ressources. Package.swift constitue uniquement le banc de validation AevoraCore, sans dépendance externe.

## Identités et signature

| Ressource | Valeur |
| --- | --- |
| Équipe | C5W2TS5D3V |
| App | com.theonoel.Aevora |
| Extension | com.theonoel.Aevora.Widgets |
| App Group commun | group.com.theonoel.Aevora |
| CloudKit privé, app seule | iCloud.com.theonoel.Aevora |
| Version / build | 2.0 / 2 |

Signature automatique sur toutes les cibles ; aucun certificat imposé en Release, aucun profil figé ni mode ad hoc dans le projet. Certificat Apple Development valide dans le trousseau. Build physique iOS signé réussi avec profils Team Provisioning officiels app et extension ; droits signés et profils inspectés, association au groupe et au conteneur confirmée. Ceci confirme les ressources iOS de l’équipe utilisables, pas une signature de distribution.

macOS : le blocage de profil décrit dans les premières validations est levé au dernier audit. BuildProject sur My Mac réussit avec Apple Development et profils Mac Team Provisioning app/extension ; droits CloudKit Development et App Group vérifiés sur le produit signé, codesign strict réussi et 127 tests natifs exécutés. Cela ne certifie ni la distribution Mac ni toutes les intégrations système. Aucun certificat Apple Distribution local exigé ou ajouté par cet audit. Voir AUDIT_PROGRESS.md et VALIDATION.md.

## Capacités

`Configuration/Aevora.entitlements` : App Group et CloudKit ; variante `Aevora-macOS.entitlements` : mêmes droits plus App Sandbox, client réseau, Calendrier et fichiers choisis en lecture/écriture. Extension : App Group seulement, plus sandbox macOS. L’extension n’accède pas à CloudKit ni au moteur. Environnement CloudKit Development explicite pour les builds locaux. Aucune notification distante, infrastructure APNs ni exécution permanente de fond ajoutée : le service utilise le polling existant à l’exécution. Notifications locales, EventKit et ActivityKit restent facultatifs.

`Configuration/Aevora-Info.plist` : Live Activities, liens aevora:// et anciens pomodoro://, conteneur réel via AevoraCloudContainerIdentifier. Icône AppIcon iOS et Mac conservée, catalogue source français Localizable.xcstrings ; traduction complète reste Q-03. Les sons PCM sont générés dans Library/Sounds par NotificationTone ; noms historiques conservés pour les notifications déjà planifiées.

## Builds, tests et archives

Depuis l’audit post-rebuild, BuildProject est attaché au projet Aevora et prouve le build iOS app/extension ; Mac bloque sur le profil de l’app. Pour l’app, utiliser Product → Build dans la fenêtre Aevora.xcodeproj ou `xcodebuild -project Aevora.xcodeproj -scheme Aevora`. Produits macOS/iOS et extension compilés ; build iPhone signé réussi. Les dérogations `CODE_SIGNING_ALLOWED=NO` des commandes de diagnostic ne sont pas enregistrées dans le projet.

SwiftPM : `swift test --disable-sandbox --scratch-path /private/tmp/aevora-validation/build` avec caches CLANG_MODULE_CACHE_PATH et SWIFTPM_MODULECACHE_OVERRIDE dans /private/tmp/aevora-validation/cache. Tests natifs finaux : 89/89 sur simulateur et iPhone physique ; lancement toujours refusé par IDEPseudoTerminalDomain code 7 / EPERM sur Mac. Les premières limitations du runner simulateur ont été levées en utilisant les outils Xcode ; preuves dans VALIDATION.md. Aucun test hôte ne doit ouvrir les données ou services personnels.

Anciennes archives de diagnostic non signées : /private/tmp/Aevora-iOS.xcarchive et /private/tmp/Aevora-macOS.xcarchive. Le candidat actuel Delivery/Aevora-1.0-1-iOS.xcarchive.zip est signé Development et vérifié, sans être encore resigné pour App Store Connect. Pour TestFlight : compte App Store Connect et fiches associées, certificats/profils de distribution, archive signée avec extension, contrôle des droits et test de l’environnement CloudKit Production requis. ExportOptions-TestFlight.plist prépare l’export app-store-connect en Production, destination export. Export local réellement tenté, bloqué No Accounts/profils App Store absents ; aucun téléversement exécuté. Ne pas déployer le schéma ni envoyer d’archive sans accord explicite.

## Données et suite Cloud-First

Sauvegardes Mac antérieures conservées : /Users/theo/Library/Application Support/AevoraMigration/20261129-140933/. Point de restauration des sources : dossier Rebuild-20261129 dans le même parent, archive et empreinte dans VALIDATION.md. Aucun magasin personnel modifié. Anciennes données iPhone non bloquantes ; aucune désinstallation autorisée implicitement.

Le transport privé existant reste disponible après signature et activation explicite : historique/corbeille/tâches/projets, fusion à trois versions, limite 20 Mo. La recette réelle E-04 entre deux appareils reste indispensable avant évolution Cloud-First : vérifier compte, hors ligne, conflits, corbeille, édition pendant envoi et réessais. Schéma attendu : PomodoroArchive (archive Asset, formatVersion Int64), record pomodoro.organization.v1. Aucun schéma serveur inspecté ou déployé ici.

Ordre conservé : B-01 signé Mac/iPhone → E-04 → C-03 profils puis C-04 préférences ; E-04/V-05 → C-05 sauvegardes versionnées → C-06 restauration. Le minuteur distant exige C-01 puis C-07/C-08/C-09 ; aucun second moteur ni transfert implicite. La reconstruction ne suffit pas à déclarer ces fonctionnalités livrées.

Audit post-rebuild : 83 cas Xcode simulateur et 81 tests SwiftPM réussis ; archive iOS Release signée Development dans /private/tmp/Aevora-Post-iOS.xcarchive. Export TestFlight local bloqué par profils App Store app/widget absents ; aucun envoi. Le diagnostic Xcode Mac « Personal development teams … iCloud » impose de vérifier l’adhésion courante dans le compte Developer, sans conclure à partir des profils iOS seuls. Voir VALIDATION pour preuves et sondes runtime.

Complément runtime de cet audit : iPhone 18 Pro, 85/85 cas Xcode avec les deux sondes temporaires ; App Group écriture/lecture et compte iCloud disponible, CloudKit Development écriture/lecture d’un record isolé puis nettoyage réussis. Les sondes sont retirées du projet ; E-04 entre deux appareils reste ouvert.


## Candidat bêta corrigé — 29/11/2026

Livrable et reprise de distribution : [Delivery/README.md](Delivery/README.md), archive compressée et manifeste de vérification dans Delivery. Tests finaux 89/89 sur simulateur et iPhone physique, SwiftPM 81/81 ; six cas cloud supplémentaires isolés. Archive corrigée signée Development ; export App Store toujours bloqué No Accounts/profils manquants, même avec -allowProvisioningUpdates. cktool ne dispose pas de jeton de gestion ; Production non inspecté ni déployé.

Préférer conserver les archives compressées dans ce projet iCloud : FileProvider ajoute FinderInfo aux bundles décompressés, ce qui invalide codesign. ZIP vérifié après extraction hors iCloud Drive, sans resignature. Les manifestes PrivacyInfo sont embarqués app/widget ; le package indépendant exclut celui de l’app de ses sources. Corrections du champ/clavier/paysage et contrôles du service cloud sans changement des schémas ou préférences existantes ; détails dans VALIDATION.


## TestFlight actif — envoi initial et mises à jour

Le 29/11/2026 à 16:19 Paris, l’utilisateur a téléversé **Aevora 1.0 (1)** via Organizer, **TestFlight Internal Testing Only** : capture « App upload complete ». La fiche App Store Connect existe (Apple ID 6840643996). Ce résultat remplace les blocages historiques d’envoi via Organizer décrits plus haut ; l’accès au trousseau depuis le processus shell peut encore échouer. Traitement Apple, disponibilité aux testeurs et installation TestFlight restent à confirmer ; détails dans VALIDATION.md.

À chaque mise à jour importante destinée aux testeurs :

1. Terminer les changements et validations ciblées ; consigner les résultats dans VALIDATION.md.
2. Incrémenter le build de façon cohérente pour l’app et l’extension (1.0 (1) → 1.0 (2), etc.) ; changer la version commerciale lorsque le périmètre le justifie. Préserver identifiants et données ; toute évolution de schéma exige une migration testée.
3. Créer une nouvelle archive iOS, puis l’envoyer depuis Organizer via TestFlight Internal Testing Only pour le groupe interne actuel.
4. Vérifier le traitement dans App Store Connect → TestFlight, renseigner les notes de test et rendre le build disponible au groupe interne.
5. Installer la mise à jour depuis TestFlight et vérifier les parcours affectés ainsi que la conservation des données.

Le code modifié localement ne met pas à jour l’app distribuée. La demande utilisateur établit ce cycle de livraison pour les mises à jour importantes ; elle n’autorise ni soumission App Store publique ni déploiement de schéma CloudKit Production.

### Automatisation Git & Xcode Cloud (sur décision par tag)

- **GitHub (`origin/main`)** : **obligatoire pour tout agent** — chaque modification de code validée (build + tests verts) doit être commitée et poussée sur `main`. Un hook local `.git/hooks/post-commit` pousse également automatiquement les commits manuels effectués sur `main` sans bloquer hors ligne.
- **TestFlight interne (bientôt App Store) via Xcode Cloud** : **à déclencher par les agents lors des optimisations importantes ou implémentations majeures** (et jamais sur de la doc seule ou un micro-ajustement), via le workflow **Xcode → Integrate → Manage Workflows → Aevora (`Default`)** :
  1. **Start Conditions** : supprimer *Branch Changes (`main`)* et ajouter **Tag Changes → Any Tag** (ne jamais pousser de tag hors livraison TestFlight).
  2. **Actions** : **Test** (`Aevora`, iOS) puis **Archive** (`Aevora`, iOS, Deployment Preparation : *TestFlight Internal Testing Only*).
  3. **Post-Actions** : **TestFlight Internal Testing** sur le groupe interne.
  4. Le script [ci_scripts/ci_post_clone.sh](ci_scripts/ci_post_clone.sh) vérifie automatiquement la parité de `TimerSurfaceSnapshot.swift` avant compilation.
- **Déclencher une nouvelle version TestFlight** (uniquement quand souhaité, via [scripts/release-testflight.sh](scripts/release-testflight.sh) ou l’alias local `git release`) :
  ```sh
  git release          # même version, build +1 (ex. 1.0 (1) -> 1.0 (2), tag testflight-1.0-b2)
  git release v2       # passe en 2.0, build +1 (tag testflight-2.0-b2)
  git release --dry-run v2  # aperçu sans rien modifier ni pousser
  ```
