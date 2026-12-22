# Aevora — CloudKit reliability report

## Revalidation du code — 11 décembre 2026, 21:44 CET

Après la correction du setup du test de tâche History et de son assertion localisée, les tests ciblés CloudSync + Shared Focus passent **73/73** et le plan Xcode complet My Mac passe **459/460** (0 échec; 1 test iPad ignoré). Build générique iOS réussi, SwiftPM **168/168**, validateurs statiques et 31 skills valides. Résumés courants : `VALIDATION.md`.

Ces résultats valident le code et des transports synthétiques. Ils ne valident pas une transaction CloudKit/APNs réelle : la propagation à deux appareils, le conflit 60/38, l’offline/reprise et `retryAfter` serveur restent non testés. Le propriétaire rapporte un essai iCloud fonctionnel, sans scénario détaillé. L’écart documentaire V1→V2 reste une décision pré-distribution.

**État du code et des tests au 11 décembre 2026.** Cette revue distingue le comportement couvert par transport simulé du comportement non exercé contre les serveurs CloudKit/APNs.

## Revue complète ciblée — 11 décembre 2026, 17:56 CET

Quatre sous-agents Luna Max ont réellement examiné des zones distinctes, sans edits concurrents :

| Mission | Résultat indépendant | Arbitrage / correction |
| --- | --- | --- |
| CloudSync retry | L’échéance serveur pouvait ne plus être exposée après la borne automatique; un réveil fondé sur l’horloge murale risquait des tentatives trop rapprochées. | Deadline monotone persistée et réutilisée par l’automatisme et l’action manuelle; test de borne CloudSync. |
| Shared Focus retry | Le contrôle initial de la reprise n’incluait pas toute l’interaction entre feed History et délai serveur. | Échéance History distincte et durable; fix additionnel du cas au huitième échec ci-dessous. |
| Lifecycle | La scène pouvait être signalée avant que le contrôleur partagé ait fini son initialisation. | Réenregistrer la présence de scène après `handleInitialAppearance`; pas de test lifecycle dédié. |
| Reviewer indépendant | `retryAfter` pouvait être contourné au huitième échec History; quatre clés manquaient au catalogue; la doc V1→V2 divergeait du code. Aucun double bouton History n’a été confirmé. | Le délai et les traductions sont corrigés. La divergence de migration est consignée comme contrat à arbitrer, sans changement silencieux du comportement. |

### Correctifs iCloud de cette passe

- À huit erreurs du feed History, le contrôleur conserve maintenant `historyRetryObservedUptime` et `historyRetryDeadlineUptime` même s’il suspend les tentatives automatiques. `canManuallyRetryHistory` vérifie toujours l’échéance; `retryHistory()` la vérifie avant d’effacer les champs; la date monotone est restaurée au lancement. Le délai s’applique à l’opération CloudKit History `changes`; les lectures canoniques Shared Focus peuvent continuer séparément pendant cette attente.
- Le test `exhaustedHistoryRetriesStillHonorServerRetryAfter` couvre huit erreurs synthétiques, `retryAfter=500 s` au dernier essai, la recréation du contrôleur et l’éligibilité manuelle après expiration. Les messages et l’action Retry History sont localisés dans les dix locales du catalogue.
- La revue de compilation a aussi corrigé un binding de type dans le catch `.changeTokenExpired` : le retry reprend le `CKError` expiré, pas l’erreur générique du stockage du curseur.

### Contrat de migration V1→V2 à clarifier

`ICLOUD_PRODUCTION.md` décrit une confirmation distincte (« Mettre à niveau l’archive iCloud »), mais aucun Swift ne consomme cette chaîne. Le code détecte une archive distante V1 avec une copie locale V2 et téléverse le résultat fusionné après activation explicite de Sync iCloud; le test `legacyArchiveUpgradesAutomaticallyAndMergesLateOfflineEdits` confirme ce comportement avec un transport simulé. **Aucune modification de migration n’a été faite dans cette passe.** Avant distribution, décider si l’opt-in iCloud est le seul consentement requis ou si une confirmation de conversion est toujours attendue, puis aligner le code et la documentation. Le test ne valide ni une transaction CloudKit Production ni la compatibilité des versions installées sur appareils.

### Validation exacte de cette passe

Xcode MCP, scheme `Aevora`, My Mac : **6 tests ciblés réussis**; résumé final et limites d’artefact dans `VALIDATION.md`. `python3 scripts/validate-static.py` passe (1 158 clés, concurrence stricte Swift 6 sur quatre cibles), ainsi que `git diff --check` et le parsing du catalogue. La suite globale n’a pas été relancée. CloudKit réel, APNs et convergence entre appareils restent **non testés**. Les missions, limites et prochaine recette manuelle sont aussi consignées dans `TRANSFORMATION_PROGRESS.md`.

## Correctif du blocage d’activation — captures du 11 décembre

### Retour de recette manuelle du propriétaire

Après la sonde en lecture seule décrite plus bas, le propriétaire indique avoir testé iCloud et que cela fonctionne. Le scénario exact, les appareils et les observations ne sont pas précisés; ce rapport qualifie donc le résultat de **validation manuelle rapportée**, sans lui attribuer les cas propagation interappareils, conflit 60/38, reprise hors ligne, commandes Shared Focus ou APNs. L’ancienne sonde physique `noAccount` date d’avant ce retour. Xcode liste actuellement `My Mac` et l’iPhone physique `Théo’s iPhone`; le `CKAccountStatus(rawValue: 3)` lu après le retour provenait du simulateur. Pour obtenir des preuves instrumentées supplémentaires, suivre les scénarios restants de `MANUAL_DEVICE_VALIDATION.md`.

Cette section et les résultats de `VALIDATION.md` la plus récente priment sur les compteurs des lots historiques plus bas.

Skills effectivement consultés pour ce lot : `aevora-continuity` (journal, compte, retry), `aevora-architecture` (frontières de service et préflight) et `aevora-design` (accès AX5 History). Aucun skill n’a été installé. Le skill d’interaction manuelle Xcode n’est pas disponible dans cette session; les contrôles d’interface ont donc été automatisés par XCUITest et l’état de compte lu sans mutation via Xcode.

Quatre sous-agents Luna Max ont relu des parties indépendantes avant modification :

| Mission | Constat vérifié | Correction retenue |
| --- | --- | --- |
| `toggle_gate_audit` | Le gate empêchait de réactiver iCloud tant qu’une session ou commande ancienne restait retenue, sans chemin de vérification du propriétaire. | Le toggle propose une vérification explicite; seul le compte d’origine dans le même conteneur peut reprendre la commande. |
| `focus_attribution_audit` | Focus pouvait enregistrer l’attribution tâche/projet avant la première lecture canonique; le démarrage échouait ensuite avec un message trompeur. | Pré-vérifier Shared Focus avant toute mutation locale; exposer l’erreur de disponibilité directement et désactiver Start tant que l’état n’est pas confirmé. |
| `icloud_optin_audit` | L’opt-out partageait le chemin de suspension de changement de compte, laissait l’autorité partagée active et risquait d’effacer le retry serveur. | Un opt-out idle libère l’autorité partagée, garde `retryAfter` et ne se présente pas comme changement de compte. |
| `independent_cloud_reviewer` | Le journal n’était pas lié au conteneur CloudKit; une commande conservée pouvait être présentée à une configuration différente. | Persister le conteneur avec le journal et suspendre toute différence de portée, sans supprimer la commande. |

### Résultats du code et limites actuelles

- Le toggle iCloud devient actionnable pour tenter la vérification d’origine même après le message « iCloud account changed ». Si l’iPhone n’a pas de compte ou si compte/conteneur ne correspondent pas, l’activation reste bloquée avec une explication et la commande est conservée. Le conteneur est désormais enregistré dans le journal Shared Focus.
- Le garde de démarrage vérifie l’état partagé avant `OrganizationStore.prepareAndCaptureFocusStart`; aucune attribution tâche/projet locale ne subsiste si la confirmation iCloud n’est pas prête. L’état de vérification apparaît dans Focus.
- Les reprises transitoires principales restent bornées et persistées; les délais `retryAfter` serveur sont respectés. Les erreurs permanentes, changement de compte/conteneur et conflits arrêtent la boucle et indiquent l’action nécessaire.
- Six tests CloudSync/Shared Focus ciblés passent après les corrections d’isolation **6/6**; le test History annuel AX5 passe **1/1**. Le plan complet final sur My Mac est **451/452, 0 échec, 1 test iPad ignoré**. Un run iOS antérieur a refusé d’écraser des PNG existants; le run Mac final ne signale aucun échec. Voir `VALIDATION.md` pour les chemins.
- **Sonde historique, antérieure au retour propriétaire** : `accountStatus` du 11/12 indiquait Mac `available`, iPhone physique `noAccount`; Xcode listait alors les deux destinations. Aucune identité n’a été lue, aucun compte modifié, aucune écriture CloudKit/APNs n’a été tentée. Depuis, le propriétaire rapporte un essai fonctionnel; Xcode liste actuellement l’iPhone physique, et une lecture ultérieure `noAccount` concernait un simulateur. Les tests synthétiques ne démontrent toujours pas la convergence.
- Le transport de notifications Shared Focus retente encore l’abonnement sur un délai fixe et le polling reste le secours. Les réponses APNs réelles n’ont pas été exercées; l’abonnement est une optimisation, et son échec n’interrompt pas la synchronisation par polling. Cela reste une limite mesurable de la recette, pas une preuve de livraison push.

**Portée du blocage résiduel** : aucun compte n’a été modifié et aucune donnée CloudKit Production touchée. Le test du propriétaire est rapporté comme fonctionnel; l’instrumentation détaillée des scénarios réels reste à établir, car son scénario exact n’a pas été précisé. Xcode liste `Théo’s iPhone`, mais aucun iPad physique ni second appareil iOS n’est disponible. Les transports simulés ne doivent pas être présentés comme une preuve matérielle de convergence.

## Reprise corrective — 11 décembre 2026

Quatre sous-agents ont mené une revue indépendante ciblée avant les modifications. Leurs recommandations ont été comparées au code, puis les correctifs ont été appliqués dans ce checkout.

| Mission | Constat indépendant | Décision appliquée |
| --- | --- | --- |
| `cloudsync_audit` — transport et reprise | `.CKAccountChanged` peut aussi signaler le retour du même compte après indisponibilité; traiter chaque notification comme un changement d’identité coupe inutilement la synchronisation. | Relire l’identité avant toute réactivation; reprendre automatiquement seulement si l’identité vérifiée reste la même. Un compte différent exige toujours une réactivation explicite. |
| `sharedfocus_audit` — commandes partagées | Une session suspendue gardait son autorité et sa commande sans moyen fiable de reprendre après redémarrage; la commande ne doit jamais être envoyée à un autre compte ni remplacée par un minuteur local. | Persister la raison de suspension et ajouter une action qui vérifie le compte d’origine avant reprise; conserver la commande et son identité. |
| `account_error_ux` — états et commandes | Le bouton de reprise pouvait apparaître avant l’échéance `retryAfter`; certaines commandes étaient sans effet pendant Focus; le texte de cadence et l’accès aux réglages variaient mal selon la plateforme. | Masquer la reprise manuelle avant l’échéance, désactiver avec explication les changements incompatibles pendant une session/commande, corriger les libellés système et supprimer la promesse fixe d’une vérification chaque minute. |
| `independent_icloud_qa` — erreurs et aide | Les erreurs partielles n’étaient pas assez classées; le message d’archive invalide proposait une restauration qui n’était pas disponible dans l’interface. | Classer les causes des échecs partiels et leurs délais serveur; expliquer qu’une réparation distante est requise et confirmer que les données locales restent intactes. |

### Correctifs livrés

- L’état CloudKit est séparé en compte absent, accès restreint, compte changé, indisponibilité temporaire et erreurs récupérables. Les erreurs `.partialFailure` inspectent les causes par élément; `retryAfter` conserve le délai serveur maximal et les erreurs non récupérables ne rentrent pas dans une boucle automatique.
- Le transport vérifie l’identité avant et après les opérations de lecture/écriture et ne crée l’abonnement qu’après activation explicite et vérification du propriétaire. La récupération du même compte reprend le consentement existant; un changement réel conserve les données locales et demande une réactivation.
- Shared Focus garde les commandes en journal, persiste l’état de suspension et ne reprend une commande qu’après vérification du compte d’origine. Un compte différent ne reçoit jamais la commande conservée.
- L’interface ne propose pas de synchronisation manuelle pendant `retryAfter`; elle explique les limites de changement pendant Focus/commandes en attente, ouvre les bons réglages sur iOS/macOS et évite les délais fixes non garantis.
- Les messages localisés couvrent les nouvelles erreurs et actions dans les neuf langues de destination du catalogue principal.

### Validation du code local

- Build Xcode MCP `buildForTesting` réussi; journal `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/BuildProject/BuildProject-Log-20261211-093403.txt`.
- Plan Xcode complet `Aevora` : **447/447 réussis**, aucun échec, test ignoré ou non exécuté; résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/A560D5EA-E0D7-4765-9FCE-47C92FBB8980.txt`, `.xcresult` `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/Test-Aevora-2026.12.11_09-36-20-+0100.xcresult`. Ce run inclut l’assertion du bouton masqué pendant `retryAfter`.
- Revue ciblée CloudSync + Shared Focus : **60/60** avant cette dernière assertion; le run complet ci-dessus valide ensuite la source finale. `git diff --check` et `python3 scripts/validate-static.py` passent; validateur statique final : **1 134 clés localisées, 8 asset catalogs, 13 fichiers de configuration, 148 liens Markdown locaux, concurrence stricte Swift 6 sur 4 cibles**.
- Ces tests utilisent des transports et données synthétiques. La sonde physique `noAccount` du 11/12 précède le retour positif du propriétaire; aucune transaction CloudKit/APNs instrumentée n’a été exécutée dans cette reprise. Xcode liste actuellement `Théo’s iPhone`, mais la portée de l’essai manuel n’étant pas connue, les scénarios réels détaillés restent à documenter.

### État par niveau de preuve

| Niveau | Résultat |
| --- | --- |
| Validé automatiquement | Classification, reprise bornée, persistance, délais serveur, conflits simulés, commandes retardées/dupliquées, conservation locale et parcours Xcode complet. |
| Partiellement validé | Contrôle d’état de compte en lecture seule et XCTest physique Focus/History antérieur; ni transaction réelle ni recette manuelle complète. |
| Non testé | Propagation et conflit 60/38 sur CloudKit réel, offline/reprise entre appareils, changement de compte réel, APNs, quota et `retryAfter` du serveur, entitlements signés, VoiceOver/haptique physiques. |
| Partiellement validé | Le propriétaire rapporte qu’un essai iCloud fonctionne; portée exacte inconnue. La recette instrumentée Mac+iPhone et la convergence restent à documenter. |

## Architecture et garanties locales

CloudKit privé est optionnel. Le minuteur local reste maître de son échéance et de son snapshot; les widgets et Shared Focus ne possèdent pas de minuteur concurrent. L’archive CloudSync se fusionne par identité, de façon additive : l’absence d’un élément dans une copie ne l’efface pas du stockage local. Les sessions History conservent date de départ, durée et identité. Les données locales restent disponibles en cas d’erreur CloudKit.

Shared Focus utilise un journal local durable, des identifiants de commandes, une révision canonique, des reçus et des leases/fences pour protéger les réservations d’archive. Une commande hors ligne attend une confirmation; l’envoi ou la répétition ne doit pas créer une seconde session. Le compte changé invalide le contexte de synchronisation et exige une réactivation; le consentement antérieur n’est pas réactivé silencieusement.

## Retry actuel

`CloudSyncRetryPolicy` et `SharedFocusController` appliquent une politique automatique bornée à huit échecs consécutifs. CloudSync nominal : 60, 120, 240, 480 puis 600 secondes, jitter ±20 %, plafond 600 secondes. Shared Focus double la période de polling avec un plafond de 300 secondes; le rythme nominal est 2 s avec commande en attente, 5 s quand Focus est visible, 15 s pour une session active ailleurs et 60 s au repos. Une échéance serveur `retryAfter` prend priorité et ne peut pas être raccourcie par jitter ou retry manuel.

Le nombre d’échecs, le message et les échéances sont persistés localement. Un redémarrage de l’application restaure l’attente; si l’uptime redémarre avec l’appareil, la durée serveur restante est reconstituée conservativement. Après huit échecs automatiques, la boucle s’arrête et le statut propose une reprise explicite. Les erreurs non récupérables (compte/configuration/droits, archive invalide, conflit non résolu) conservent les données, stoppent l’automatisme et exposent une action adaptée. Un conflit de préférence présente les valeurs locales et iCloud pour choix explicite.

## Matrice de preuve

| Scénario | Couverture présente | Qualification |
| --- | --- | --- |
| CloudSync conflit `serverRecordChanged`, fusion des deux côtés | `CloudSyncServiceTests` avec transport simulé | **Simulé; pas deux appareils CloudKit.** |
| Durée portable 60 contre 38 | `portablePreferenceConflictRequiresExplicitChoiceAndAppliesOnlySelectedValue` | **Simulé; l’utilisateur choisit la valeur appliquée.** |
| `retryAfter`, rate limit, service occupé, backoff et arrêt après 8 échecs | tests déterministes avec uptime/jitter factices | **Simulé; le serveur réel n’a pas renvoyé ces réponses dans la passe.** |
| Délai persisté après recréation/redémarrage, opt-out puis réactivation Shared Focus | tests de journal persistant | **Simulé sur stockage de test.** |
| Commande retardée, répétée, ancienne ou désordonnée; perte de réponse; fencing/lease | `SharedFocusControllerTests` et tests de protocole | **Simulé; pas de rejeu de commande auprès de CloudKit réel.** |
| Réseau coupé, reprise locale, données locales gardées, convergence après retour | tests de service/contrôleur factices | **Partiel; convergence interappareil non démontrée.** |
| Changement de compte/conteneur et baseline lié au compte | tests des gardes de génération/provenance | **Simulé; compte Apple réel non basculé.** |
| Latence/délai de propagation entre appareils | aucune mesure CloudKit de cette passe | **Non testé. Aucune promesse de délai ou de convergence matérielle.** |
| APNs/notifications de changement CloudKit | aucun push signé de bout en bout | **Non testé. Le polling demeure secours dans l’architecture.** |
| Quotas, `retryAfter` réel et historique de service | pas d’injection/transaction réelle | **Non testé.** |

## Risques et limites

- Les tests déterministes vérifient les politiques et protocoles, pas la latence, les quotas, les notifications, l’entitlement, la connectivité ou l’état de production du conteneur.
- SwiftData locale et CloudKit restent deux systèmes de stockage distincts; la fusion et les reçus atténuent les conflits, mais ne constituent pas une transaction distribuée atomique.
- La récupération automatique cesse après huit échecs; le produit doit garder une action de reprise et une explication compréhensible. Aucun retry illimité n’est attendu.
- Les commandes hors ligne ne sont pas « terminées » avant reçu canonique; l’interface doit garder cette différence visible.
- Le cas réel 60 contre 38 ne peut être considéré validé qu’après deux produits signés en Development, modifications concurrentes, présentation des deux valeurs et choix, puis vérification des deux appareils.

## Recette réelle requise

**Contrôle en lecture seule du 11 décembre 2026 — état historique avant le retour positif :** le propriétaire autorisait explicitement `My Mac` et `Théo’s iPhone` comme paire de recette et disait que le compte de test était prêt. `CKContainer.accountStatus()` pour `iCloud.com.theonoel.Aevora` renvoyait `available` sur Mac (`CKAccountStatus` brut 1) et `noAccount` sur l’iPhone (`CKAccountStatus` brut 3). L’identité n’a pas été lue; aucun appareil n’a été changé de compte et aucune écriture CloudKit/APNs n’a été tentée. Le propriétaire rapporte depuis un essai fonctionnel. Xcode liste maintenant `My Mac` et l’iPhone physique `Théo’s iPhone`; une lecture postérieure `noAccount` provenait du simulateur.

Employer la paire Mac+iPhone autorisée, le même compte de test et le conteneur CloudKit Development. Suivre les scénarios dans [MANUAL_DEVICE_VALIDATION.md](../../MANUAL_DEVICE_VALIDATION.md) : première propagation, édition simultanée 60/38, mode avion, arrêt/reprise, compte changé, commandes rapides Shared Focus et retour de réseau. Conserver les valeurs locale/distante affichées, dates et identifiants de reçus sans inclure les données personnelles.

La duplication/le désordre exact d’un payload et un `retryAfter` déterministe exigent un transport factice ou un harnais de test isolé; l’UI utilisateur ne sait pas injecter ces conditions. Ne jamais fabriquer une fausse preuve de transaction CloudKit réelle à partir de ces tests.
