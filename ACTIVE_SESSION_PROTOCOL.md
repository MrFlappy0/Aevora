# Session active partagée — protocole V2 et compatibilité V1

## Contrat actif en 3.1

`SharedFocusController` raccorde l’autorité CloudKit à `CalendarCoordinator.execute` et à `TimerRuntime`. Une installation active explicitement le pilotage partagé. Les appareils participants utilisent le même compte iCloud. Le départ prend l’autorité canonique puis les commandes start, pause, reprise, ajustement et fin portent un UUID et une révision attendue. Une révision obsolète exige une nouvelle lecture et un nouveau choix. Le journal durable associé au compte permet de réessayer après une réponse perdue. En mode partagé, une vue hors ligne ne peut confirmer une mutation ou enregistrer une deuxième fin locale.

`SharedFocusCloudStore` utilise la base privée et la zone **AevoraSharedFocus-v2**. Le type **AevoraActiveSession** et le champ Bytes `payload` sont réutilisés pour l’état canonique, les reçus et les réservations. Les écritures conditionnelles au change tag protègent la révision. L’état terminal et son reçu sont écrits atomiquement. La matérialisation locale est idempotente et Calendrier dispose d’une réservation distincte. L’état canonique porte les segments actifs, le cycle et la recommandation de pause. Le format 4 du minuteur local et les snapshots publics app/widget gardent leurs contrats propres.

Un état en attente ou périmé reste explicite. La reconnexion et le retour au premier plan déclenchent la réconciliation. Aucun délai de propagation n’est garanti. Les anciens clients restent sur V1 et ne prennent pas l’autorité sur V2. Des minuteurs locaux ou anciens peuvent donc coexister avec une session V2 sans fusion automatique. Les preuves actuelles sont issues de transports simulés. [Validation](VALIDATION.md)

## Historique — projection V1 en lecture seule

Les sections suivantes décrivent le contrat historique utilisé par la 3.0. Leur restriction aux projections en lecture seule est obsolète pour le pilotage V2.

Décision du 30 novembre 2026. Incrément **lecture seule**, autorisé par la demande utilisateur. C-08 (commandes) et C-09 (transfert) restent hors périmètre : ce protocole ne prouve aucune exclusivité globale des démarrages. Il préserve l’exclusivité du moteur **par session**. Deux appareils peuvent démarrer deux sessions indépendantes ; aucune élection ni fusion de durées ne les transforme silencieusement en une session commune.

## Sources de vérité et confidentialité

Le moteur partagé `CalendarCoordinator.shared.timerSession`, son snapshot privé format 4 et `TimerRuntime` restent propriétaires de l’exécution locale, des segments et de la sauvegarde idempotente des fins. Le lecteur ne reçoit aucun moteur, callback de commande, contexte SwiftData, titre, attribution, événement Calendrier ou profil. Les widgets restent inchangés.

`ActiveSessionProjection` est un DTO public distinct de `TimerSurfaceSnapshot` et de `LocalBackup` JSON v1. Aucune migration ni extension de l’archive historique. Le consentement `activeSessionSharingEnabled.v1`, désactivé par défaut et indépendant de l’archive iCloud, permet à la fois publication et consultation. Il doit être activé sur chaque installation. Le titre de tâche n’est jamais transmis dans cet incrément, même si son affichage dans les surfaces système a été autorisé séparément.

`activeSessionDeviceID.v1` est une identité UUID d’installation, stable à la relance ; type générique iPhone/iPad/Mac + préfixe de l’identité dans l’interface, sans nom personnel de machine. Ne pas copier cette identité entre installations. Une restauration intégrale système dupliquant les UserDefaults peut nécessiter une future stratégie d’identité matérielle ; le contrôle de révision et le change tag refusent une écriture incohérente, sans arbitrage temporel.

## Contrat et schéma CloudKit à préparer

| Élément | Valeur |
| --- | --- |
| Conteneur | `iCloud.com.theonoel.Aevora` |
| Base | Private Database |
| Zone personnalisée | `AevoraActiveSessions-v1`, propriétaire utilisateur courant |
| Nouveau type | `AevoraActiveSession` |
| Nouveau champ | `payload`, type **Bytes** (`Data`), maximum applicatif 4 096 octets |
| Record name | UUID complet `ownerID.uuidString`, un emplacement par installation |
| Lecture | `recordZoneChanges`, depuis token nil, toutes les pages, 100 résultats/page, maximum 256 emplacements |
| Index | Aucun index de query requis ; lecture par zone et identité |
| Écriture | Enregistrement relu, sauvegarde au change tag existant ; aucune politique `allKeys` |

Le `payload` JSON Codable v1 contient exactement : `version=1`, `ownerID` UUID, `device` (iPhone/iPad/Mac), `sessionID` UUID, `revision` Int64 strictement positif, `phase` (`focus`, `focusPaused`, `rest`, `restPaused`, `ended`), `issuedAt` Date, `deadline` Date facultative, `remaining` entier 0…10 800 secondes. Dates encodées selon le défaut JSONEncoder Swift (secondes depuis 2001). Dates source bornées entre 1970 et 2100 ; échéance finie et durée cohérente à deux secondes près. Valeurs incompatibles, tailles excessives, phases inconnues et identités d’enregistrement incohérentes sont rejetées avant modification de l’inbox. Une page invalide fait échouer la lecture complète : les reçus précédents restent datés, sans publication d’un succès partiel.

Pour les concentrations, `sessionID` est celui du moteur, conservé jusqu’à sa fin ; pour une pause, une identité indépendante est créée au premier partage puis conservée à la suspension/reprise et à la relance dans `activeSessionBreakIdentity.v1`, même après désactivation/réactivation pendant cette pause. Une nouvelle concentration ou pause utilise une autre identité. Les anciens clients ignorent ce nouveau type et continuent leur archive inchangée.

**Aucun déploiement Production effectué ou autorisé par ce document.** Préparer le type et le champ dans Development (console ou premier essai signé autorisé). Examiner les différences exactes avant tout Deploy Schema Changes, en particulier les autres types éventuellement présents. Un administrateur doit ensuite recevoir une **nouvelle autorisation explicite** pour publier ce seul ajout compatible. Ni index de recherche, ni modification de `PomodoroArchive`, ni suppression/réinitialisation de conteneur requis. Sans ce schéma en Production, le binaire distribué reste utilisable localement et signale la projection indisponible ; il ne crée pas de type Production lui-même.

## Ordre, réessais et compte

- Le callback de transition déjà détenu par TimerRuntime appelle `ActiveSessionSync.capture`. Aucun second callback ni moteur. Le capture ignore les changements de secondes pendant une échéance inchangée : aucun tick réseau.
- L’outbox `activeSessionPublisher.v1` contient la dernière projection désirée ; `activeSessionRevision.v1` conserve son compteur monotone, y compris après changement de compte. Écriture locale avant lancement du transport. Les états intermédiaires peuvent être coalescés : le slot décrit le dernier état, pas un journal de travail. Seul l’historique du propriétaire mesure le travail.
- Une seule synchronisation par processus. Une transition pendant un upload reste dans l’outbox et déclenche une passe suivante. Une réponse réseau perdue est réessayée avec **le même** payload/révision ; le transport accepte comme déjà acquis un enregistrement identique. Même révision et contenu différent, ou révision serveur supérieure : refus sans écrasement. Conflit de change tag : relecture au prochain réessai.
- L’inbox retient le plus grand numéro de chaque propriétaire ; anciens résultats ignorés, doublons sans rafraîchissement de `receivedAt`, fin conservée comme watermark. Aucune comparaison d’horloges pour choisir un gagnant. Deux propriétaires produisent deux cartes et un avertissement de sessions indépendantes, même si une session locale existe ; aucune projection distante ne remplace le minuteur local.
- Lecture toutes les 30 secondes tant que le processus s’exécute, ainsi qu’au premier plan. Publication aux transitions, relance ou réessai uniquement. Erreurs : conservation des reçus et outbox, backoff 30/60/120/240/480/600 s et respect d’un `retryAfterSeconds` supérieur ; pas de boucle intensive. Pas de souscription push ni garantie en arrière-plan.
- Consentement lié à `containerIdentifier:userRecordID` dans `activeSessionAccount.v1`. Comparaison avant publication et application ; contrôles du compte dans le transport avant requêtes de zone et sauvegarde. Notification `CKAccountChanged` ou différence de scope : génération invalidée, inbox/outbox retirées, consentement désactivé, réactivation explicite exigée. Les retours asynchrones de l’ancienne génération ne peuvent repeupler l’interface. Une requête déjà remise à CloudKit ne peut pas être rappelée ; aucune promesse d’annulation réseau atomique lors d’un changement système. Le lecteur relit le compte après le fetch.
- Désactivation : consultation arrêtée immédiatement, outbox remplacée par un tombstone `ended`, réessayé uniquement dans le scope précédemment confirmé. Hors ligne, l’ancienne projection peut rester visible sur un autre appareil jusqu’à ce retrait ; aucune nouvelle information active n’est envoyée. L’intervalle local continue inchangé.

## Temps, fin et pannes

En exécution, `deadline` fait autorité pour l’**estimation d’affichage**. En suspension, aucune échéance et temps restant figé. Le lecteur ne fait jamais `advance`, `acknowledgeCompletion` ni `SessionHistoryStore.saveIfNeeded`. Arriver à zéro signifie « échéance publiée atteinte, confirmation requise », jamais « fin enregistrée ». Une fin naturelle, une conservation, un abandon ou une pause achevée publie le même tombstone minimal `ended` ; distinguer leurs conséquences historiques appartient exclusivement au propriétaire.

L’interface montre les dates de publication du propriétaire et de réception locale, et annonce toujours une estimation en lecture seule. Avertissement d’incertitude si publication >120 s, publication dans le futur >30 s, dernière réception >90 s ou échéance atteinte. Les doublons lus à nouveau n’actualisent pas la confirmation du propriétaire. Ces seuils sont des avertissements, **pas des baux** autorisant une prise de propriété. Les horloges restent celles des appareils : aucun alignement serveur revendiqué, décalages modestes non détectables, grande dérive pouvant fausser le décompte. Valeur plafonnée au temps restant publié, jamais négative.

Fermer une fenêtre Mac laisse le runtime existant fonctionner. Quitter, forcer l’arrêt, suspendre le processus ou perdre le réseau peut empêcher toute publication de fin ; le lecteur conserve alors l’ancien état avec ses avertissements. À la réouverture, le runtime réconcilie l’échéance et sauvegarde sur le seul propriétaire ; sa projection est réconciliée avec l’outbox. Aucun réveil permanent, fin distante ni transfert automatique déduit d’un timeout.

Les emplacements sont bornés à un par installation ; les tombstones ne sont pas purgés automatiquement (ils empêchent une résurrection). Au-delà de 256 installations/enregistrements, erreur explicite de service plutôt que succès incomplet. Une éventuelle maintenance serveur et les identités après restauration système restent à concevoir avant extension du protocole.

## Preuves et recette encore nécessaire

Voir [VALIDATION.md](VALIDATION.md) pour les seuls cas exécutés. Les transports contrôlés et previews ne sont pas CloudKit. La correction de l’archive Production est **rapportée par l’utilisateur** ; elle ne valide ni le nouveau type, ni ses latences, ni sa convergence.

Après autorisation du schéma et préparation Development/Production appropriée, utiliser deux produits signés iPhone/Mac, même compte et même environnement : consentement sur les deux, concentration puis pause dans les deux sens, suspension/reprise, +5 min, fin/conservation/abandon, fermeture fenêtre Mac, quitter/forcer l’arrêt puis relancer après échéance. Mesurer délai de première réception et propagation, vérifier un seul historique et aucun événement Calendrier lecteur. Tester perte réseau/reconnexion dans chaque sens, deux départs hors ligne (deux identités/cartes, aucune fusion), retrait du consentement hors ligne puis reconnexion, changement de compte et réactivation. Examiner petite fenêtre, langues de-de et zh-Hans et tailles accessibles, VoiceOver vocal sur matériel. Ne pas présenter l’absence de réception immédiate comme une transition confirmée.

Références Apple consultées via DocumentationSearch : `CKDatabase.save(_:)` (change tags), `recordZoneChanges(inZoneWith:since:desiredKeys:resultsLimit:)` (pagination), SwiftUI `TimelineSchedule.periodic(from:by:)` (rafraîchissement visuel seul).
