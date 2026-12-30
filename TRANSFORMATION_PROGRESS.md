# Aevora — progression actuelle

**Mise à jour : 30 décembre 2026.** Cette page suit le jalon courant, sans journaliser chaque passe. Les détails et preuves restent dans [VALIDATION.md](VALIDATION.md); les anciennes versions sont conservées dans l’historique Git.

## Refonte multiplateforme

- Cadran circulaire ou règle, accueil adaptatif, réglages dans la fenêtre principale et bilan dans les statistiques.
- Agenda unifié avec Calendrier Apple, échanges manuels avec Rappels et proposition de planning à confirmer.
- Aevora Plus en achat unique avec schéma local dédié. Compilations Mac et simulateur iOS réussies. Recette matérielle et commerciale en attente.

## Candidate 3.6 (19) — code intégré dans main

- Implémentation iCloud V3 préparée sur `codex/aevora-3.5`; V2 reste canonique avant validation du marqueur. Pas de cutover réel, de données Production, de tag ni de distribution.
- SwiftPM **209/209**; plan XCTest My Mac **533 réussis, 0 échec, 3 tests iOS-only non lancés sur macOS**. Les trois cas passent sur leurs destinations iPhone/iPad. La suite iOS 27.2 passe **407 réussis, 0 échec, 1 test iPad-only ignoré sur iPhone**; test iPad ciblé réussi. Build macOS Release, build iOS Simulator et contrôles statiques réussis.
- Les deux échecs UI précédents sont résolus dans le harnais : fenêtre macOS fraîche à 900 pt, Start → Pause vérifié deux fois; captures iOS stockées par exécution dans un dossier temporaire, test ciblé réussi deux fois sans toucher les références.
- `validate-static.py` et validation de 31 skills réussies. SwiftLint global signale 2 019 constats de style sur 112 fichiers; Periphery relève 272 candidats potentiellement inutilisés. Les références Codable, SwiftUI, AppStorage, tests et appels inter-cibles imposent une revue avant toute suppression; aucun code n’a été retiré.
- Code intégré et poussé sur `main` au commit `33f57e03ff01e2dbc9d21fc50a656721e792eff1`. Le dépôt ne contient pas de workflow GitHub Actions; aucun run/check n’est associé à ce commit. Le dépôt GitHub est public; captures originales et artefacts temporaires restent hors de l’index.

## Réalisé

- Produit 3.4 (18) intégré à `main`; le dernier code applicatif est au commit `b890ca0`.
- Focus conserve le cadran 300° et une action Start dominante; le parcours Mac à 918 × 766 pt et le premier rang Tasks ont une preuve XCUITest.
- Tasks est cadré comme file légère d’intentions de concentration; la préparation d’une tâche ne démarre pas le minuteur.
- History hiérarchise Résumé et Sessions, avec navigation par période et parcours annuel AX5.
- La récupération iCloud est bornée et persistante dans les tests simulés; l’opt-in et le compte/conteneur restent explicites.
- README et site associés ont été actualisés; la navigation publique, Focus, History Year et la FAQ iCloud ont été exercés après le dernier push autorisé.
- Les documents courants ont été raccourcis; deux cahiers historiques sont archivés et un dérivé web sans référence active a été retiré.
- Correctifs Build 18 : annulation CloudKit non permanente, bande vide de l’en-tête Tasks iOS supprimée par le titre de navigation compact, bouton d’ajout accessible, géométrie de la feuille History Mac ajustée et test Focus Mac tolérant les tailles CI/locales.
- Correctif Build 19 : retrait de la hauteur fixe de fenêtre Mac (766 pt), dépendante de la résolution du runner, et réactivation de secours d’une fenêtre Mac inactive avant navigation. Le plan Xcode complet My Mac passe 457/460, 0 échec, 3 tests iPhone/iPad sans résultat; le résultat Cloud reste attendu.
- Le code source Aevora est sous MPL-2.0; les modifications de fichiers couverts restent sous MPL lors de leur redistribution. La visibilité publique de `MrFlappy0/Aevora` a été confirmée via l’API GitHub.
- Branche locale `codex/aevora-3.5` ouverte depuis `main` / `482fb34`; ajouts correctifs pour préserver une fiche d’historique lors d’un échec de sauvegarde, fiabiliser le snapshot d’annulation après fusion, rejeter les anciens tokens Widget/Live Activity et éviter de décoder les détails hors semaine dans Weekly Review.
- Validation ciblée sur cette branche : 57/57 tests My Mac, 57/57 simulateur iPhone 18 Pro Max, 90/90 CloudSync/Shared Focus My Mac; build iOS Simulator `buildForTesting` réussi. Aucun gain de performance chiffré; profilage Instruments de History/Tasks à planifier avant optimisation supplémentaire.
- **Direction retenue pour 3.5 : iCloud V3 complet.** Les trois revues parallèles recommandent un seul `CKSyncEngine` pour la réplication passive de la base privée, et de garder Shared Focus en voie transactionnelle directe avec journal d’outbox et reçu durable. L’état sérialisé du moteur est un checkpoint de transport, jamais le journal métier; les changements reçus peuvent être hors ordre et la cadence automatique reste indéterminée.
- **Archive V3 implémentée :** codec adressé par contenu, manifeste de commit, indices/shards bornés, zones privées Control/Data, writes par `CKSyncEngine`, journal local outbox/inbox, reprise des conflits de manifeste et ACK entrant après commit local. Un lecteur legacy en lecture seule sert uniquement avant le cutover; le change tag V1/V2 est vérifié lors de la migration, puis aucun ancien record ni tag n’est relu après preuve.
- **Service raccordé :** APNs Control déclenche le fetch incrémental; un fallback silencieux au premier plan relit les changements V3. Avant cutover, le lecteur V1/V2 peut encore intégrer une écriture tardive; après la preuve de cutover, ce chemin est fermé. Les erreurs transitoires respectent `retryAfter` et le délai persistant; les erreurs permanentes/quota restent explicites.
- **Tests finaux ciblés sur les changements iCloud :** `CloudSyncServiceTests` **39/39**; archive, journal et engine V3 **39/39**; build Xcode `buildForTesting` réussi. Aucun test CloudKit réel.
- **Performance observée sur fixture Release synthétique de 100 000 sessions :** environ 0,98 s encode / 0,84 s decode; RSS upload-only de 250,8 → 186,3 MiB pour 100k sessions +50k détails, et 301,7 → 200,3 MiB pour 100k sessions +12k notes longues. Aucune mesure de latence réseau ou Instruments; ces valeurs ne garantissent pas la propagation.
- **Shared Focus V3 intégré, migration non exécutée :** l’adaptateur raccorde la voie V3 au contrôleur et au service Calendrier tout en gardant V2 actif avant un marqueur vérifié. Le store V3 conserve journal, reçus, réservations/fences, fins, recommandations et claims; migration V2 sous lease/fence, revalidation du change tag et marqueur atomique sont codés. Elle refuse les commandes hors ligne qui ne sont pas représentées dans le snapshot. Aucun cutover n’a eu lieu.
- **Précondition d’autorité :** l’écran localisé de revue est codé. Le cutover demande que chaque installation soit mise à jour et vérifiée; cette attestation n’est pas une détection automatique des appareils hors ligne. Une fois la preuve distante publiée, l’archive V3 n’écrit et ne relit plus V1/V2.
- **Validation iCloud 3.5 :** dernier build Xcode `buildForTesting` réussi (log `BuildProject-Log-20261213-120900.txt`); suites Xcode CloudSync/archive/journal/engine/Shared Focus V3 **99/99**; suite SwiftPM **209/209**, 24 suites. Les nouveaux tests couvrent la preuve de cutover et la reprise après erreur transitoire/journal illisible. Aucun CloudKit réel, cutover, APNs, convergence multiappareil ou mesure Instruments.
- **Migration à protéger :** décodeurs d’archives V1/V2, migration SwiftData déjà V1→V2→V3, identité des sessions, notes, corbeille, préférences allowlist, références Calendar, commandes Focus en attente et appareils hors ligne. Une copie de récupération vérifiée et des marqueurs de cutover sont requis avant de rendre un ancien client incompatible. Aucun changement de schéma Production n’est autorisé par le jalon.

## Niveau de preuve

Les contrôles complets Xcode historiques listés dans [CURRENT_STATE.md](CURRENT_STATE.md) restent ceux de `40214f4`. Sur 3.5, le build Xcode `buildForTesting` compile les sources de l’app et les cibles de test; 99 tests Xcode ciblent CloudSync/archive/journal/engine/Shared Focus V3; la suite SwiftPM compte 209 tests simulés en 24 suites. Le plan complet sur My Mac de 457/460 reste une preuve antérieure, pas un résultat de ce commit. Xcode Cloud et iCloud réel ne sont pas validés.

Les interactions CloudKit/APNs réelles, les tests physiques d’accessibilité/haptique, la recette manuelle complète Tasks/History et le profilage Release ne sont pas validés. Un essai iCloud rapporté par le propriétaire n’établit pas à lui seul ces scénarios.

## Suite, dans cet ordre

1. Exécuter les migrations V3 sur jeux synthétiques isolés et vérifier les interruptions, pertes de réponse et reprises avant toute recette distante.
2. Exécuter d’abord la migration Shared Focus sur données synthétiques isolées, puis une recette signée CloudKit Development à deux appareils avec les cas d’interruption/reprise.
3. Instrumenter les flux et consigner p50/p95/p99, volume, opérations, push, activité, repos et limites; aucune cible ne devient promesse avant mesure.
4. Reprendre les autres évolutions produit et release après fermeture du jalon iCloud V3.

Aucun modèle ou donnée utilisateur n’a été supprimé ou migré par ce tri. Les travaux futurs non requis pour le jalon de release (Watch, Flow autonome, calendrier avancé, gestionnaire de projets généraliste) ne font pas partie du plan actif.
