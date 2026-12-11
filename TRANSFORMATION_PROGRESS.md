## README et site mis à jour — 11 décembre 2026

- README réorganisé autour du produit réel, des plateformes, de la confidentialité, des versions et des commandes locales; preuves Xcode datées et limites iCloud explicites.
- Accueil, Support, Confidentialité, styles et interactions du site actualisés. Nouvelles captures authentiques Focus iPhone/History Mac, graphique annuel de 12 mois, aide sur le réglage iCloud, focus clavier et métadonnées/SEO; pages robots et sitemap ajoutées.
- Quatre sous-agents de revue ont trouvé des affirmations de migration obsolètes, un positionnement trop proche d’un gestionnaire d’équipe, un hero iPad trop vide et des informations de disponibilité trop affirmatives. Les changements ont retiré ces écarts et conservé les assets/CNAME du dépôt web.
- Dépôt associé `MrFlappy0/Aevora-site`, branche `main`: refresh `6ed99b685d057ed2fbe54b3e850407b4c566047e`, puis harmonisation de la navigation sur les pages secondaires `847566ba29a42de44fb62a37b0f7624d1ed4d541`. Le domaine `https://aevora.mrflappy.com/` sert la version actuelle après le dernier push. Pas de publication App Store ou release applicative.
- Le navigateur a confirmé le parcours Focus Start/Pause/Resume/Reset, l’état annuel à 12 mois et la FAQ d’iCloud. Les validations statiques passent. L’inspection visuelle de ce tour s’est faite à 721 × 854 pt; d’autres largeurs, VoiceOver et appareil physique restent à contrôler.
- La revue publique finale a révélé puis corrigé la navigation différente sur Support et Privacy; les trois pages partagent maintenant les liens Experience, History, iCloud et FAQ. Les deux pages secondaires ont été rechargées sur le domaine après le commit `847566b`.

## Intégration source sur main terminée — 11 décembre 2026

- Revue de l’arbre, du diff, des actifs, des livrables et de l’ascendance distante : avant le commit, la branche candidate était 26 commits devant `main`; le SHA distant n’avait aucun commit propre. Commit d’implémentation `40214f4f56a8c341bbea4fc7b8b3fb86d84b72f5` poussé en fast-forward; GitHub l’a confirmé sur `origin/main` au moment du push. Les caches `.codex-validation-temporary/`, les deux répertoires `scripts/__pycache__/` et les `.pyc` sont restés hors commit. La présente mise à jour est documentaire seule.
- Deux défauts de test découverts avant intégration ont été corrigés : l’assertion du message History comparait du français malgré la locale anglaise; le test d’annulation du feed attendait une requête sans avoir activé la synchronisation. Les deux tests ciblés passent.
- Run Xcode complet exact sur My Mac : **459 réussis, 0 échec, 1 ignoré**, dont 8 tests UI réussis. Build générique iOS via Xcode réussi. CloudSync + Shared Focus **73/73**; SwiftPM **168/168**.
- Validation structurelle : `validate-static.py` PASS (1 158 clés, Swift 6 strict sur quatre cibles), `validate-agent-skills.py` PASS (31 skills), `git diff --check` PASS, catalogue JSON valide.
- À cette étape de l’intégration du code, le site n’avait pas encore été synchronisé. La mise à jour postérieure du README et du site est consignée dans la section prioritaire en tête de ce fichier.
- Restent partiels/non testés : transaction réelle CloudKit/APNs et convergence entre appareils, VoiceOver/haptique physiques, recette iPad physique, profilage Release signé. Aucune promesse de validation réelle n’est faite à partir des transports simulés.
- Le propriétaire a explicitement autorisé l’intégration à `main`; commit et vérification distante sont terminés. La suite est la recette manuelle Mac+iPhone Development, puis VoiceOver, Dynamic Type et haptique physiques. Aucun tag, Xcode Cloud lancé manuellement, TestFlight, upload applicatif ou CloudKit Production.

## Audit iCloud ciblé et correction du retry History — 11 décembre 2026

- **Quatre missions Luna Max effectivement déléguées :** CloudSync a vérifié la borne automatique, la persistance et l’échéance monotone; Shared Focus a vérifié les commandes et `retryAfter`; l’architecte lifecycle a trouvé une course possible au premier affichage et ajouté un nouvel enregistrement de présence après initialisation; le reviewer indépendant a contrôlé History, les chaînes et les contrats de migration.
- **Correction prioritaire :** après huit erreurs du feed History, l’échéance `retryAfter` serveur est conservée malgré la suspension du retry automatique. Le bouton et `retryHistory()` attendent cette échéance; elle est enregistrée/restaurée, et aucun nouvel appel `changes()` ne part avant sa fin. Le délai s’applique à ce feed; les lectures canoniques Shared Focus demeurent indépendantes.
- **Finition :** chaînes History et bouton traduits dans dix locales; assertions de tests rendues indépendantes de la langue; binding Swift corrigé dans la gestion du token expiré. Aucun changement de compte, suppression de données ou écriture CloudKit réelle.
- **Validation exacte :** Xcode MCP, My Mac, **6/6 tests ciblés**; `python3 scripts/validate-static.py` passe (1 158 clés, concurrence stricte Swift 6 sur 4 cibles); `git diff --check` passe. Aucun test global n’a été relancé.
- **À arbitrer/documenté :** la documentation 3.1 exige une confirmation de migration V1→V2, mais le code actuel migre automatiquement sous le consentement iCloud déjà activé. Aucun changement de politique appliqué. CloudKit réel, APNs et convergence interappareils restent non vérifiés.

## Correction iCloud et contrôles finaux — 11 décembre 2026

Les paragraphes ci-dessous décrivent l’étape précédant l’audit ciblé en tête de fichier; leurs mentions de tests non lancés sont historiques et remplacées par le run 6/6 final documenté dans `VALIDATION.md`.

### Petite passe corrective suivante

- Feed History Shared Focus : annulation et libération du slot au changement de génération, avec jeton de propriété afin qu’une tâche ancienne ne libère pas la place de sa remplaçante; test déterministe ajouté, non exécuté.
- Erreur transitoire : état périmé signalé dans Focus avec la dernière lecture confirmée, sans bloquer le minuteur local; état de désactivation décrit correctement.
- iOS : le lien ouvre les réglages Aevora, et le texte donne le chemin manuel vers iCloud.
- **Quatre agents Luna Max utilisés :** l’architecte Swift a corrigé le slot du feed History et ajouté son test; l’agent fiabilité produit a rendu les erreurs transitoires visibles sans bloquer Focus local; l’agent iOS a clarifié l’accès aux réglages; le reviewer indépendant n’a trouvé aucun défaut critique et son point UX d’affichage dans Focus a été corrigé. Skills consultés : `aevora-architecture`, `aevora-continuity`, `aevora-design`, `aevora-quality`, `swift-concurrency-pro` et `swift-testing-pro`.
- Aucun build/test, essai CloudKit réel, commit ou publication n’a été fait dans cette passe; la campagne a été volontairement différée. Voir `VALIDATION.md` pour les contrôles réellement faits et la prochaine étape.

**Retour propriétaire postérieur :** le propriétaire rapporte que son test iCloud fonctionne. Le scénario/appareil n’étant pas précisé, cela confirme son essai manuel sans établir séparément propagation, conflit 60/38, reprise hors ligne ou APNs. L’ancienne sonde physique `noAccount` date d’avant ce retour; la sonde `noAccount` postérieure ciblait un simulateur, Xcode ne listant plus l’iPhone physique. Si une preuve détaillée est nécessaire, reconnecter l’iPhone à Xcode et consigner les scénarios réellement exercés dans `MANUAL_DEVICE_VALIDATION.md`.

- **Audits réellement délégués** : quatre sous-agents ont examiné indépendamment le transport/compte, Shared Focus, les commandes d’erreur et la qualité CloudKit. La revue a trouvé la confusion entre retour du même compte et changement réel, une session partagée suspendue sans chemin fiable de reprise, un bouton manuel affiché avant `retryAfter`, des commandes d’interface sans effet et une aide inexacte pour l’archive illisible. Les missions et arbitrages sont détaillés dans `CLOUDKIT_RELIABILITY_REPORT.md`.
- **Corrigé** : classification plus précise des statuts et erreurs partielles; validation du propriétaire autour des opérations; reprise automatique quand la même identité revient; réactivation explicite si le compte a vraiment changé; motif de suspension Shared Focus conservé après relance et reprise possible uniquement après vérification du compte d’origine; commande conservée; bouton manuel absent durant `retryAfter`; erreurs permanentes expliquées sans faux recours.
- **Correctifs après les captures utilisateur** : le toggle iCloud peut lancer une vérification explicite du compte d’origine après un changement; son journal est aussi lié au conteneur. Focus ne sauvegarde plus l’attribution d’une tâche/projet avant confirmation du Shared Focus. L’opt-out ne déclenche plus une récupération de compte, et le délai serveur n’est pas effacé.
- **Validation** : `python3 scripts/validate-static.py` et `git diff --check` passent (1 153 clés, Swift 6 strict sur 4 cibles). Les tests iCloud ciblés passent **6/6**, l’UI annuelle AX5 **1/1** séparément. Le plan complet sur `My Mac` passe **451/452, 0 échec, 1 test iPad ignoré**; le test complet a donc une preuve actuelle sur l’état final du code.
- **Partiellement validé / non testé** : les tests de code iCloud sont simulés. La sonde physique en lecture seule du 11/12 (avant le retour positif du propriétaire) indiquait Mac `available`, iPhone `noAccount`; aucune transaction CloudKit/APNs n’a été instrumentée dans cette reprise. Le propriétaire rapporte depuis un essai fonctionnel, mais sans scénario détaillé; latence, quota, `retryAfter` serveur, APNs et convergence restent sans preuve indépendante.
- **Prochaine action** : connecter manuellement l’iPhone au compte Development du Mac, confirmer `available` sur les deux, puis exécuter les étapes 60/38, hors ligne/reprise, relance et Shared Focus de `MANUAL_DEVICE_VALIDATION.md`. Aucun compte n’a été modifié; aucune écriture CloudKit Production ou publication n’a eu lieu.

## Reprise finale — 11 décembre 2026

- **Implémenté / préservé** : Focus prêt et contrôles hiérarchisés; Tasks comme intentions légères; History avec synthèse hebdomadaire/annuelle et navigation trimestrielle; retry CloudKit borné, persistant, respectant `retryAfter`; contrôle de provenance du compte. Aucun modèle tâche ni donnée utilisateur supprimé ou migré.
- **Parcours exercés** : Mac XCUITest **444/444**, 0 omis, le 10/12 à 22:59; clic Start réellement exécuté à 918 × 766 pt puis Pause. iPad Air M4 **438/442**, 0 échec et quatre tests Mac non exécutés à 22:54. iPhone 18 Pro **437/442**, 0 échec, quatre tests Mac non exécutés et un test iPad ignoré à 22:49; le fallback AX `label`/`value` est inclus dans ce run final. SwiftPM **168/168 en 21 suites** à 22:29.
- **Avant → après, supports** : dimensions exportées corrigées aux pixels réels; History iPhone utilise Sessions v7, iPad Summary v7; neuf compositions App Store aux tailles listées, sources et empreintes vérifiées; 11 anciens visuels déplacés sans altération sous Archive avec manifeste.
- **Documentation** : quatre rapports release/design/CloudKit/appareils ajoutés; `CURRENT_STATE`, `TRANSFORMATION_PROGRESS`, `VALIDATION`, `CODEBASE_MAP` et cette passation alignés sur les preuves finales. Les résumés Xcode et limites sont détaillés dans `VALIDATION.md`.
- **Ouvert / non prouvé** : appareils physiques; VoiceOver et Dynamic Type manuels; haptique; deux appareils CloudKit Development, APNs et convergence; Release signé, profilage, mémoire/fuites/énergie; revue propriétaire du texte et des captures; champs éditeur/support/URLs publics.
- **Livraison** : changements gardés localement. Pas de commit, push, tag, versionnement, upload, publication du site, TestFlight ou CloudKit Production.

## Suivi des recettes — 11 décembre 2026

- **iPhone physique** : iPhone 18 Pro / iOS 27.2.1 autorisé par le propriétaire. Le scénario XCTest Focus→History, corbeille/restauration passe **1/1** sur stockage synthétique isolé. Le test de file Tasks/captures puis la tentative AX5 ont été interrompus sans résultat et ne sont pas comptés comme réussis.
- **CloudKit réel — état de la sonde avant retour propriétaire** : le compte de test était annoncé prêt, mais le contrôle de conteneur donnait alors `available` sur My Mac et `noAccount` sur l’iPhone. Aucun changement de compte ni enregistrement n’a été fait. Depuis, le propriétaire rapporte que son essai fonctionne; Xcode liste actuellement `My Mac` et l’iPhone physique `Théo’s iPhone`. La lecture postérieure `noAccount` visait un simulateur.
- **Site** : Chrome a inspecté Accueil, Support et Privacy en `file://` à 320/390/768/1280 px; aucun débordement horizontal ou message console. Les interactions principales et liens ont fonctionné. Pas d’audit HTTP, VoiceOver ou clavier complet; aucun fichier/site déployé.
- **Suite** : gestes Mac manuels (inspecteur, redimensionnement, clavier), VoiceOver/Dynamic Type/haptique restent ouverts. La grille mise à jour est dans `MANUAL_DEVICE_VALIDATION.md`; preuves et limites détaillées dans `VALIDATION.md`.

## Environnement de développement Codex — 9 décembre 2026

- Terminé : inventaire/revue des skills déjà présents, intégration du routage concis à `AGENTS.md`, carte déterministe des points d’entrée et empreinte de fraîcheur, consigne documentée des sources, outils, licences et limites.
- Validé : génération de carte, contrôle structurel des 31 skills, aperçu `Cadran AX5` sur iPhone 18 Pro / iOS 27.2 en contraste accru, recherche de documentation SwiftUI.
- À compléter : confirmation d’un rechargement dans une nouvelle session Codex; audit web exhaustif clavier/lecteur d’écran, contrastes et Core Web Vitals. L’URL publiée a été trouvée via CNAME et inspectée à 320/390/768/1280 px; aucun débordement horizontal, mais le menu 320 px est tassé et ses cibles petites. Pas de test CloudKit physique ni de nouvelle campagne applicative dans ce lot.
- Périmètre livré : uniquement routage, skills ciblés, carte et documentation d’environnement; modifications locales `ContentView`, CloudSync, tests, `HANDOFF.md` et suppressions de skills préexistantes conservées hors de ce lot.

## Continuity Engine — compactage de l’asset CloudKit, 8 décembre 2026

- L’upload CloudKit encode maintenant `LocalBackup` en JSON trié sans espaces. Les clés et valeurs Codable restent identiques; les décodeurs existants acceptent ce JSON. L’export/restauration de l’utilisateur conserve l’encodeur indenté. Validation et plafond 20 000 000 octets s’appliquent aux deux chemins; aucune suppression, hausse de limite, migration ou changement de schéma.
- Mesure synthétique SwiftPM Debug : 50k sessions 18 444 935 → 13 843 600 octets (−24,9 %); 100k 36 884 935 → 27 683 600 octets (−24,9 %). À 100k, l’archive demeure au-dessus de 20 Mo et doit être partitionnée par un futur format compatible avant de pouvoir être synchronisée. Encodage médian 100k 334,08 → 315,29 ms (−5,6 %); validation incluse des deux côtés. Mesure ponctuelle du même hôte/configuration, pas une mesure réseau ni un budget garanti.
- Validation : test benchmark SwiftPM activé 1/1; `WorkspaceMigrationTests` + `CloudSyncServiceTests` 25/25; suite applicative macOS `AevoraTests` 284/284 en 32 suites; build iOS générique non signé réussi; `git diff --check` propre. Les tests Xcode ont dû être exécutés hors sandbox parce que le plugin Preview échouait avant compilation dans le sandbox.
- Reste ouvert : pas d’appareil de test disponible selon le propriétaire, donc pas de recette CloudKit/APNs Development, de métrique réseau physique ni de convergence réelle. Profilage utilisable, énergie, allocations/RSS isolés restent à établir. Production, signature, installation personnelle et release non touchées.

## Fiabilité du snapshot actif — 8 décembre 2026

Audit ciblé : le chemin de restauration supprimait silencieusement les bytes JSON invalides et les formats plus récents que v4. Correction : mettre les bytes d’origine en quarantaine avant de libérer la clé active; verrouiller les écritures si la copie ne peut pas être relue. Les suites ciblées vérifient la conservation des données et la restauration des formats connus. Pas de changement au format v4, au moteur du minuteur ou à l’historique.

Les audits UI n’ont pas identifié de défaut code immédiat étayé; les écarts restants sont des recettes appareil, une relecture humaine des traductions et la revue responsive du site. La roadmap détaillée garde des statuts antérieurs au 3.4 et doit être réconciliée avant de choisir le prochain lot.

## Continuity Engine — lot initial, 8 décembre 2026

- Corrigés : `retryAfter` CloudKit n’est plus borné à 300 s ou raccourci par jitter; les déclencheurs automatiques, y compris événement/reconnexion/polling, vérifient une échéance monotone. Les commandes locales restent durables en attente.
- Renforcé : lease partagé retourne expiration/horloge/incertitude; la mutation d’archive vérifie qu’il reste valide avant de démarrer. Un ancien UUID d’acquisition ne récupère pas un fence expiré; le renouvellement CAS retourne un nouveau fence. Un payload v1 sans fence attend aussi l’expiration `modificationDate`. Les invalidations survenant pendant la réservation déclenchent un fast follow.
- Optimisé sans migration : l’archive CloudSync demande les champs système seulement et saute le download/decode de l’asset si son `recordChangeTag` est celui déjà en mémoire.
- Garde compte/temps revue : aucun `accountStatus`/`userRecordID` entourant une écriture privée ni nonce d’horloge critique supprimé; coût réseau exact inconnu, séparation de compte et échéances strictes conservées.
- Preuves : suites ciblées **35 tests** (Shared Focus **18/18**, dont invalidation pendant acquisition et libération); `AevoraTests` **281/281 (32 suites)** avant l’ajout de ce seul test; build iOS générique Debug réussi; benchmark synthétique SwiftPM Debug 0/1k/10k/50k/100k. À 100k, 36,88 Mo dépassent le plafond archive 20 Mo; aucun contenu supprimé.
- Mesure Instruments tentée : trace Time Profiler `xctest` 16,217 s, mais export à un seul échantillon pondéré; aucun hotspot CPU exploitable. Deux mesures du benchmark de capacité rapportent un RSS maximal de 541 523 968 octets pour toute l’invocation SwiftPM; cette valeur inclut le runner et les fixtures, sans isoler les allocations de l’app ni fournir d’avant/après. CKSyncEngine a été évalué contre l’archive monolithique : les lots portent sur des records, et obtenir du différentiel exige une décomposition/migration compatible, non incluse car Production n’est pas autorisée. Le cache reste mémoire seule et n’atomise pas les commits SwiftData/CloudKit.
- À poursuivre : profilage suffisamment échantillonné, mesures réseau/allocations/énergie, puis CloudKit/APNs signé Development à deux appareils; comparaison avant/après à build identique. Aucun Production ou distribution touché.

## Continuity Engine — ordonnancement par scène, 8 décembre 2026

- `ContentView` transmet l’identité de chaque scène, son cycle actif/inactif et la sélection de Focus à `SharedFocusController`. La boucle de polling se suspend lorsqu’aucune scène n’est au premier plan; reprise et visibilité Focus interrompent la période endormie et réveillent la lecture. `NWPathMonitor` signale aussi le retour d’une route réseau pendant qu’une scène est active et réveille Shared Focus avant CloudSync; ce signal n’atteste pas l’accès CloudKit et respecte les délais `retryAfter`.
- Secours nominal : 2 s avec commande en attente; 5 s quand Focus est visible (départ distant sans session locale et pause distante si APNs manque); 15 s session active sur une autre route; 60 s repos. Le backoff et le minimum serveur restent appliqués.
- Preuves : `SharedFocusControllerTests` **20/20**; cible complète `AevoraTests` **284/284 en 32 suites**; build iOS générique Debug non signé **BUILD SUCCEEDED**. Tentative du scheme complet interrompue seulement par `AevoraUITests-Runner` tué avant connexion; les tests applicatifs passent avec sélection de cible.
- Le scénario trois contrôleurs vérifie notes, démarrage, pause/reprise, ajustements, conflit de révision, perte de réponse, finish et abandon avec convergence. Protocol-level recommendations, `prepareFocus` et `reconcile` restent couverts dans leur suite dédiée; pas de réseau matériel.
- Limites : cycle de vie testé par transport simulé; absence d’appareil de test confirmée par le propriétaire. Pas de preuve de latence CloudKit/APNs, UX multi-fenêtres, trafic ou énergie physiques. Aucun changement de schéma/Production ou release.

## Site vitrine 3.4 — 7 décembre 2026

- Reprise visuelle de l’accueil sur les codes d’un site produit cinématique : fond sombre, hero à forte échelle, navigation vitrée qui se compacte, éléments révélés au scroll et scène sticky reliant Focus, Tasks et History.
- Démonstrations timer/sync/notes/historique préservées, mouvement réduit pris en charge, pages support/confidentialité alignées sur la version source 3.4.
- Validé statiquement : JavaScript, 64 liens/références locales, 3 SVG, CSS et diff. Aperçu visuel navigateur local bloqué par la politique du protocole `file:`; aucune publication web.
- Commit site `011b416` poussé sur le dépôt app; le même site est synchronisé dans `MrFlappy0/aevora-site:main` au commit `d6f398ca36fa093866188652ac4b36993ee5f6b5`, en conservant `CNAME` et assets existants. Tag `3.4` conservé sur `f88d38e`. Le push de sources ne confirme pas le déploiement public; aperçu visuel responsive à compléter quand un aperçu autorisé est disponible.

## Jalon source Aevora 3.4 (18) — 7 décembre 2026

- Configuration version alignée à **3.4 (18)** dans les huit configurations Xcode des cibles app, widgets et tests.
- UI : Focus Mac natif avec inspecteur/notes éditables, surfaces système et séparateurs fins; continuité iCloud silencieuse en état normal, diagnostic actionnable seulement si bloquant; ligne Historique alternative pour tailles Dynamic Type d’accessibilité; widgets/Live Activity harmonisés avec le moteur commun.
- Fiabilité/site : message d’erreur Shared Focus traduit dans les dix langues avec commentaire traducteur; échec de nettoyage Calendar conservé et diagnostiqué; animations fluides réduites et initialiseurs indépendants pour les composants du site.
- Documentation : README avec fonctionnalités et roadmap; matrice de validation, état et passation mis à jour.
- Vérification : SwiftPM **161/161**, Xcode Debug/Release Mac+iOS générique **4/4**, `AevoraTests` Mac **268/268**; aucun test UI validé (runner tué avant connexion), aucun test iOS/simulateur (CoreSimulator indisponible). Cinq catalogues compilés, contrôles statiques du site réussis, `git diff --check` propre.
- À terminer : revue visuelle sur appareils et recettes CloudKit/EventKit réelles. Le commit et le tag `3.4` locaux existent; la refonte du site est le lot courant avant le push source `main`. Aucun CloudKit Production ni Xcode Cloud.

## Neutralisation Continuity et finition Mac — 07/12/2026

Statut iCloud silencieux pendant la synchronisation/polling normal; mentions et actions réservées aux erreurs bloquantes/conflits. Inspecteur macOS natif repliable, matériaux et canevas sémantiques, séparateurs fins, cadran/typographie affinés; canevas Mac harmonisé dans Tasks, History et Settings.

Builds Debug macOS + iOS générique **2/2 réussis**, SwiftPM **161 tests/21 suites réussis**, `git diff --check` propre. Rendu visuel Mac post-changement et essais appareil restent la prochaine étape. Aucun bump de version, tag, déploiement CloudKit Production, Xcode Cloud ni push `main` effectué.

# Transformation Aevora — point de reprise

## Récupération locale et mesure historique — 8 décembre 2026

Les bytes du snapshot illisible ou de format futur restent en quarantaine; Sauvegarde permet désormais d’enregistrer chaque copie brute en JSON, sans suppression ni import implicite. Dix langues ont les nouveaux libellés. `TimerSessionTests` passe 24/24 et le build Debug macOS non signé réussit. Benchmark Release synthétique : agrégats 50k 332,09 ms, CSV 321,41 ms; archive 50k 18 444 935 octets (~92 % de la limite 20 000 000), encode/decode/fusion 145,21/141,53/101,76 ms. C’est une mesure ponctuelle du harness, pas une preuve UI/RAM/énergie.

Réservation Shared Focus : enveloppe versionnée, bail 10 min basé sur l’horloge serveur avec borne d’incertitude, fencing token UUID, récupération par CAS/change tag et compatibilité avec les payloads v1 sans date d’expiration (délai depuis `CKRecord.modificationDate`). Le journal persiste le fence et une réponse d’acquisition perdue se résout avec le même UUID; l’ancien propriétaire ne libère plus la nouvelle réservation. Le polling de secours passe de 2 s fixes à 2 s si commande en attente, 15 s si session active et 60 s au repos; backoff borné avec jitter et `retryAfter` CloudKit. `SharedFocusControllerTests` **13/13**; suite Xcode app macOS complète **276/276 sur 32 suites**. Confidentialité Calendrier : réglage distinct d’inclusion des notes; migration conserve le choix historique pour les installations ayant explicitement activé Calendrier, et les installations sans préférence restent privées. Pas de CloudKit/EventKit réel ni de mesure des requêtes. L’écriture SwiftData locale n’est pas atomique avec CloudKit; recette signée Development multiappareil et preuve que la fusion ultérieure reste sans perte sont requises. Aucun changement de schéma/Production.

## Revalidation ciblée de l’audit UI — 07/12/2026

Retouches natives stabilisées et recompilées : Debug macOS et iOS générique **2/2 réussis** hors sandbox, sans signature; cible complète `AevoraTests` Mac **268/268 en 32 suites**, plus sélection Focus/Shared Focus/rendu **20/20 en 3 suites**. Le runner distinct `AevoraUITests` a été tué avant connexion; recette UI non validée. Les tentatives sandboxées Mac échouent sur la macro Preview `PreviewsMacros.Common`/réponse mal formée de `swift-plugin-server`. Les cinq catalogues `.xcstrings` compilent avec `xcstringstool`. Site : JS syntaxiquement valide, **52** références HTML locales/ancres sans erreur, **3/3** SVG XML valides, `git diff --check` propre. CoreSimulatorService/CoreDevice indisponibles; aucun test simulateur/iPhone lancé. Les limites appareil et CloudKit/EventKit restent ouvertes; voir `VALIDATION.md`.

## Audit graphique Apple-like — validation du 7 décembre 2026

Focus : statut réservé 88 pt portrait / 96 pt paysage, Dynamic Type élargi; pas de flash `busy`, pas de doublon iPad/Mac; notes Mac directes sans scroll de démarrage. Settings : libellés de sélection lisibles; Tasks : filtres opaques sans bleed; widgets/Lock Screen : cadran compact et titre privé dans une surface secondaire quand autorisé. Builds Debug/Release macOS+iOS génériques **4/4 verts** avec DerivedData neuf hors sandbox; tests Mac **268/268, 32 suites**, rendu final **3/3**, diff check propre. `PreviewsMacros.Common` a été contourné par le mode de build hors sandbox, sans changement du macro. Rendus et Dynamic Type iPhone/iPad physiques, simulateur et recettes Apple réelles restent ouverts (VALIDATION.md).

## Historique — correction iCloud/UI depuis capture, 7 décembre 2026

Le label « Connecting to the shared session… » clignotait parce que `busy` s’activait à chaque poll. Retiré du rendu et du texte de statut ; seules les confirmations en attente ou erreurs/action requise restent visibles. La zone réservée demeure stable. Mac : suppression du scroll automatique au démarrage et édition inline des notes dans l’inspecteur sur largeurs confortables. Build macOS **BUILD SUCCEEDED** et 31 tests iCloud simulés réussis en 3 suites après diff ; rendu actualisé et iCloud Production à deux appareils restent à faire (VALIDATION.md).

## Historique — UI Focus avant audit, 7 décembre 2026

Diff SwiftUI visible dans `FocusScreen.swift` : statut iCloud réservé au-dessus du cadran iPad/Mac (56 pt, 112 pt en accessibilité), messages conditionnels retirés du flux sous le cadran ; immersion inchangée. `git diff --check` propre. Build après diff non validé, arrêté sur macro Preview Widgets Xcode (`PreviewsMacros.Common`). Les builds verts et 31 tests iCloud simulés précèdent le diff ; pas de recette CloudKit réelle, rendu physique ni Dynamic Type rejoué. Voir `VALIDATION.md`.

## État source et audit de finition — 7 décembre 2026

HEAD `384e2f8` correspond à `main` et `origin/main`. Le pointeur local `codex/aevora-3.2` est également à ce commit ; `origin/codex/aevora-3.2` est encore à `9cfe1bc`. Le tag `3.3` et la configuration **3.3 (17)** sont vérifiés dans Git/Xcode. Cette passe n’a changé aucun fichier Swift. Audit UI statique : aucune pop-up de partage, connexion ou confirmation de statistiques ; notes de session éditables inline sur Mac. La zone d’état occupe 88 pt sur iPhone (144 pt en Dynamic Type accessibilité), mais les compositions iPad/Mac sont différentes et n’ont pas fait l’objet d’une vérification visuelle exhaustive.

Préflight build ultérieur : Mac Debug/Release et iOS générique Debug/Release **BUILD SUCCEEDED** sans signature ; tests Xcode ciblés CloudSyncService/SharedFocusController/SharedFocusProtocol **31/31 Swift Testing en 3 suites**. Les premiers essais sandboxés ont échoué sur `sandbox_apply`; les résultats verts viennent des relances hors sandbox. Cela ne teste ni signature/archives ni transport CloudKit réel. Le schéma Production est noté déployé, mais les recettes multiappareils restent distinctes. La confirmation visuelle antérieure du propriétaire figure dans `VALIDATION.md`; aucune revue visuelle app n’a été refaite pendant le préflight. Site synchronisé sur `MrFlappy0/aevora-site:main`, commit `160062c`. Aucun push au dépôt app. Voir `VALIDATION.md` et `HANDOFF.md`.


## Site et skills — passe du 7 décembre 2026

Skills locales relues. Site : aperçu statistique interactif, démonstration de continuité, SVG dédiés et timer accessible ; contrôles statiques et aperçu desktop réussis. Publication sur le dépôt dédié `MrFlappy0/aevora-site:main`, dernier commit `160062c`. La version au chemin cache-busté est rendue à jour ; l’URL canonique servait encore du cache ancien à la dernière vérification. Voir `VALIDATION.md`.

## Résultats de l’orchestration antérieure — consignés avant l’audit

Le catalogue principal a été reconstruit depuis `HEAD` selon le choix du propriétaire et complété. Les cinq catalogues `.xcstrings` incluent pt-BR, ja et ko ; `xcstringstool` passe. Ces trois traductions machine restent à faire relire nativement et aucun rendu localisé n’est certifié. Le run complet macOS du 18:17:50 avait réussi **273/273** et un build iOS générique antérieur avait réussi. Ces résultats précèdent l’audit en tête et ne le remplacent pas. Le site avait passé des contrôles statiques, sans revue navigateur. Voir VALIDATION.md.

## Historique et démarrage macOS — 7 décembre 2026

Refonte de l’ajout manuel en cartes adaptatives Session/Détails/Notes avec barre d’actions fixe, sans changer l’enregistrement ni l’identité des sessions. Nouveau Réglage Général macOS : ouverture à la connexion via `SMAppService.mainApp`, état système observé et approbation guidée ; aucune activation implicite. Tests `ManualSessionTests` 4/4 ; compilation iOS générique réussie ; 6 chaînes traduites sur les 7 locales. Recette visuelle et essai de prochaine connexion sur Mac restent ouverts.

## Notes/continuité — 7 décembre 2026

Notes postérieures synchronisées automatiquement dans l’événement Calendrier existant après sauvegarde locale/validation partagée, sans prompt ni création ; titre, dates et UUID préservés. Statut confirmé retiré de Focus hors état transitoire/erreur. Debounce CloudSync ramené à 200 ms ; polling Shared Focus de secours inchangé à 2 s. Tests simulés macOS **268/268**, build iOS générique réussi. Recette EventKit/iCloud et validation visuelle sur appareils restent ouvertes (VALIDATION.md).

## 3.3 — 7 décembre 2026

Calendrier : écriture explicite unique, UUID et ancien format conservés ; notes partagées, retry et redémarrage testés. Changements : migration d’archive automatique après consentement, compte valide et minuteur inactif ; statut de connexion partagé discret ; TextEditor de notes inline sur Mac avec sauvegarde/persistance existante. Validation post-changement : Mac 266 tests Swift/32 suites + UI 5/5 ; iPhone physique 265 tests Swift/32 suites + UI 2/2 ; 0 échec. Le test d’upgrade injecte une écriture concurrente et confirme retry/fusion. Pas de run iPad après ces changements. Aucune modification hors périmètre ni version. Traduction auto upgrade dans 7 langues ; les parcours UI restent en français. Restent iPad physique, EventKit réel accord/refus, CloudKit multi-appareils hors ligne/reconnexion/retry et revue UI des 7 langues + Dynamic Type min/défaut/max. Certificat Mac Development absent ; UI Mac ad hoc sans entitlements. Branche `codex/aevora-3.2`, HEAD `9cfe1bc` ; aucun bump, merge, commit, tag, push, Production CloudKit ni Xcode Cloud.


## Sessions manuelles 3.3 — 7 décembre 2026

Formulaire Historique et persistance avec identité stable, projet et notes ; validation et rollback isolés. Compilation et tests ciblés Mac réussis ; recettes UI, Calendrier, synchronisation, exports et traductions à compléter.


## 3.3 — sécurité et concurrence, 7 décembre 2026

Séparation désactivation de sécurité/mode UI ; consentement unifié versionné et verrou durable après changement de compte/conteneur ; génération contrôlée après await ; commandes pending préservées ; historique hors chemin de confirmation ; contexte canonique isolé et métadonnées Calendrier locales conservées dans la fusion additive. **62/62 réussis sur Mac dans 7 suites**. Correction produit ciblée `LocalBackup.apply` après le round-trip initial d’états Calendrier ; corrections ultérieures limitées aux attentes et au faux transport de tests. DerivedData neuf hors sandbox. Recettes physiques/interactives et revue linguistique restent ouvertes.


## Passation pour demain — 3.3

Cadrage complet dans 3.3enhance.md, copies des captures conservées. Développement interrompu à la demande du propriétaire : sept fichiers Swift WIP, sans compilation/test ni commit/push. Premier travail de reprise : relire le diff et corriger le chemin de désactivation iCloud avant de stabiliser les nouvelles règles de concurrence et la sync active. Sessions manuelles, notes Calendrier, localisation et validations restent à réaliser.

## Retour Cloud — warnings et recette Historique

Échec après clic signalé par capture, sans xcresult Cloud disponible. Correction de la visibilité des points d'interaction dans la recette UI ; ajout d'un identifiant de scroll sans changement visuel. Deux warnings applicatifs supprimés, builds/tests ciblés relancés. Pas de test désactivé ni d'assouplissement des assertions métier. Conserver 3.2 (16) et repousser vers main ; le propriétaire relance lui-même Cloud.

## Version poussée pour lancement Cloud par le propriétaire

Instruction finale : pousser uniquement 3.2 (16), sans déclencher Xcode Cloud. Bump des huit configurations, validations ciblées de cohérence ; ne pas créer testflight-3.2-b16 ni exécuter release-testflight.sh. Les preuves fonctionnelles précédentes sont conservées. Suivi Cloud à reprendre après lancement du propriétaire.

## Prêt pour le passage main — 3.2 (16)

Validation complémentaire terminée : iPhone physique, iPhone simulé, UI Mac et deux anciens iPad en échec, builds Release signés Mac/iOS. Branche candidate poussée à 429ade6. Revue automatique bloque spécifiquement le push de main en attendant son autorisation explicite ; aucun contournement ni déclenchement partiel. Prochaine action : accord main, puis fast-forward/push/préflight/release 3.2 (16) une seule fois et suivi Cloud. La validation réseau multi-appareils et EventKit réel restent ouvertes.

## Validation avant 3.2 (16)

Accès appareils et automatisation obtenus hors sandbox. Tests sur iPhone physique réussis après déverrouillage ; parcours Mac exécutés, défaut sur sélection d'un jour vide corrigé et retesté. Identifiants de catégories ajoutés sans changement visuel ; test de frontière CI adapté aux droits APNs. Main récupéré et intégré en préservant son site enrichi, ses captures et son rangement. Compteur Cloud 16 vérifié après connexion du propriétaire ; autorisation de livraison interne 3.2 (16) acquise. Transport CloudKit/APNs multi-appareils et EventKit réel restent à recetter.

## Finalisation du lot restant — 6 décembre 2026

Reprise effective du kit/passation non poussés et raffinement local du site. Sources HTTP identifiées sur port distinct pour exclure un rendu étranger/cache ; accueil desktop/mobile et assistance petite largeur inspectés. ZIP du site actualisé. Recettes matérielles bloquées à l'initialisation CoreDevice, sans résultat de synchronisation inventé. Prochaine étape : appareils accessibles, puis revue de l'URL publique confirmée.

## Revue site anglais, kit App Store et passation — 6 décembre 2026

Le site anglais local a été relu statiquement (index, assistance, confidentialité, CSS et liens). Sa vérification visuelle en ligne reste à reprendre depuis un navigateur disposant du réseau et de l’URL GitHub Pages confirmée. Aucune promesse iCloud n’a été élargie avant validation CloudKit réelle.

Les textes anglais App Store (What’s New, App Review et FAQ) décrivent maintenant les changements 3.2 éprouvés sans promettre de latence matérielle. La capture iPhone Settings utilise le rendu anglais du code courant ; galleries EN et ZIP anglais/complet actualisés. Aevora reste en pré-livraison ; aucun upload ni release.

Création locale de `AGENTS.md` compact (55 lignes), symlink `GEMINI.md -> AGENTS.md` et `HANDOFF.md` conforme au modèle ; `HANDOFF.md` est ignoré par Git comme demandé. La racine n’a pas de `package.json` : la stack observée est Swift/SwiftUI/Xcode avec harness SwiftPM sans dépendance.

## Sauvegarde complète du workspace — 6 décembre 2026

Demande explicite : inclure les éléments préexistants jusque-là préservés hors des lots iCloud/ergonomie. Site statique, deux dossiers de préparation App Store, trois ZIP et réordonnancement de référence Xcode inclus dans le lot de sauvegarde. Aucun fichier supprimé ni contenu de livraison réécrit. Le site et les dossiers contiennent des champs de préparation : leur versionnement ne signifie pas soumission ou publication validée. Les recettes matérielles précédentes restent ouvertes.

## 3.2 — ergonomie et vérification Calendrier automatique

Steering confirmé par la capture propriétaire : « Needs verification » doit déclencher une vérification automatique, sans passer par Modifier. Raccordement des lignes/détails à CalendarHistoryService aux événements de visibilité, premier plan et EventKit ; vérification par UUID, sans deviner le lien d’une session historique, sans permission demandée automatiquement et sans réinsertion. Les brouillons non enregistrés empêchent une écriture automatique. Ajout/mise à jour explicites restent indépendants de la correction d’historique.

Lot : clic requis pour sélectionner une date Swift Charts sur Mac ; Settings aligné via une ligne Label native (application Luna sous direction Sol) ; réglages regroupés et titres multilignes ; correction d’un contraste sombre découvert dans les rendus ; état iCloud/dernière réussite/actions remontés. Symboles natifs contour, texte associé aux états, couleurs sémantiques conservées. Données, moteur, version, signature et distribution inchangés.

Reprise : recette interactive trackpad/date/clic et navigation Settings à compléter sur un système permettant l’automatisation. Les cas Calendrier accordé/refusé/indisponible sont contrôlés par fournisseurs simulés ; autorisations réelles restent à exercer sur appareil. iCloud réel Mac/iPhone/iPad, délais/APNs et références d’organisation restent ouverts comme au lot précédent ; aucune prétention de perfection ni activation par défaut.

## 3.2 — iCloud unifié, 6 décembre 2026

Demande active : une seule méthode maintenable pour tous les utilisateurs compatibles Mac/iPhone/iPad, abandon de la projection historique. Retrait de ses transports/DTO/vues/tests ; branchements Focus et premier plan sur le contrôleur canonique ; souscriptions archive et zone Shared Focus, réception APNs, invalidations regroupées et polling de secours. Les tests existants de commandes partagées sont conservés ; un test protège l’absence de migration implicite du consentement V1.

Le rejet d’archive est reproduit avec le validateur HEAD dans une copie temporaire : les statuts Calendrier actuels étaient absents de l’allowlist. Correction additive, test fusion/réimport sans doublon et conflits de durée concrets. Anciennes données, formats de récupération, opt-out, version et identités de signature conservés. APNs Development ajouté ; aucune distribution ni modification de schéma Production.

Prochaine étape : recette signée de réception APNs et transport Mac/iPhone/iPad, mesures séparées minuteur/historique, réseau absent/rétabli et changement de compte. Examiner aussi une session attribuée reçue avant ses définitions d’organisation sur un appareil vierge. L’archive refuse toujours les liens absents ; cette contrainte n’est pas masquée par un assouplissement du validateur. Pas d’activation par défaut avant validation du rejet réel et des mesures. Les preuves locales ne clôturent pas cette recette.

## 3.2 — démarrage le 6 décembre 2026

Premier lot retenu pour sa portée ciblée : fiabilisation de l’export CSV de l’historique et régression dédiée aux préfixes CRLF, LF et CR dans les titres et les projets. La roadmap du dépôt ne définit pas encore de périmètre propre à la 3.2. Branche de développement `codex/aevora-3.2`, issue du dernier correctif 3.1 `b0c6da4`.
## Préparation 3.2

Les retours du 6 décembre et les critères de recette sont regroupés dans le [cahier des correctifs 3.2](AEVORA_3_2_FIXES.md). Les causes et solutions restent à vérifier sur la version concernée.

## Rangement du dépôt

Lot documentaire indépendant de la transformation 3.1. Les anciennes revues sont regroupées dans `Archives/`, y compris dans le navigateur Xcode. La procédure de récupération de l’archive Development 1.0 (1) est conservée dans [Delivery](Delivery/README.md).

## TestFlight 3.1 — reprise après le build 13

Le build 13 a réussi les compilations et archives iOS/macOS et les tests macOS. Les deux échecs iOS (iPad 10e génération et iPad mini 6) ont bloqué les post-actions internes. Le test ouvre désormais la corbeille et le retour depuis la barre d’outils ou son menu Plus, selon la largeur. 3.0 (12) reste la dernière distribution interne confirmée.

## 3.1 — clôture fonctionnelle et passage en recette

Les lots Focus, organisation, continuité, Calendrier, bilan, réglages et guide sont raccordés. Le point de départ inclut `10ee92a`, avec recommandations de consentement et refus explicite des commandes indisponibles. Le README et le changelog couvrent le produit candidat. La recette matérielle et la décision sur la coexistence des archives 3.0/3.1 restent ouvertes. Le cahier Enhance V10 mentionné dans les traces historiques n’a pas été retrouvé au chemin indiqué lors de cette clôture. La revue repose sur la matrice et les décisions consignées.

## 3.1 — derniers contrôles avant préparation TestFlight

Corbeille testée sur iPhone SE simulé et sidebar Réglages testée au clic sur Mac. Catalogue et widgets préservés, pont Intent corrigé. La 3.1 lit l’archive V1. La 3.0 refuse une archive V2 avant toute réécriture et reste hors des commandes partagées V2. Recettes CloudKit, EventKit, intégrations Apple et endurance sur appareils toujours ouvertes.

## 3.1 — validation autonome depuis 1e2454f

Trois contrôleurs isolés couvrent le départ, les commandes distantes, le changement de durée en pause, les révisions concurrentes et la sauvegarde unique après perte du reçu. Le parcours UI Mac n’a pas révélé de panne sur préparation, fin, réessai ou corbeille. BUG-004 reste sans description permettant de conclure. L’iPhone physique contient déjà Aevora 3.0 (12), sans iPad physique associé. Le cahier V10 et les validations réelles CloudKit/EventKit restent ouverts.

## 3.1 — derniers correctifs de continuité

Réservation CAS sur le même enregistrement que le démarrage distant, y compris au premier démarrage. La transaction locale vérifie de nouveau le stockage après acquisition. Si le propriétaire perd la connexion ou quitte l’app, rouvrir Aevora sur cet appareil avec le compte d’origine pour libérer la réservation, sans rejouer la restauration.

Recommandation partagée après 90 minutes conservées, report durable côté serveur, choix 10/15 min idempotent par reçu. À valider physiquement avec la même version sur chaque appareil. BUG-004 reste sans scénario reproductible dans le dépôt. V10 introuvable dans les emplacements accessibles et la Corbeille est inaccessible. La matrice ROADMAP reste une source secondaire.

## 3.1 — reprise du 5 décembre

Rejeu Continuity corrigé et testé avec une nouvelle session déjà démarrée ailleurs. Suivi Calendrier ciblé sur le reçu sauvegardé, fixture SQLite stabilisée sans retirer le contrôle des octets. Accueil animé et retour entre étapes, barre latérale native sur Mac, sept langues renseignées. Les changements préexistants ont été préservés, dont le déplacement de référence xcconfig dans le projet.

Restent : autorité partagée du compteur 90 min et du report, concurrence entre restauration d’archive et départ distant, recettes CloudKit/EventKit sur appareils, anomalie Mac BUG-004 à reproduire et revue d’accessibilité interactive. `enhance_v10.md` absent du chemin historique, maquettes disponibles dans Téléchargements. Le bridge Xcode est installé mais ses outils ne sont pas exposés dans ce chat. Aucune action de livraison ni mutation Production.

## 3.1 — continuation du 4 décembre

Démarrages partagés retournent un état en attente et conservent le UUID de commande ; brouillon de notes/activité conservé jusqu'au reçu, sans effacer un brouillon modifié entre-temps. Raccourcis et commandes Mac annoncent l'attente. Les mutations d'archive attendent la lecture d'un état partagé inactif, y compris pendant une commande en attente. Accueil ne préactive plus iCloud ni Calendrier et sa réouverture repart de la première étape. Traductions partielles en cours : 159 nouvelles clés par langue avant cette passe. Reste : compléter les six traductions cibles, relire et valider les écrans et parcours, ainsi que CloudKit/EventKit sur appareils. Détail de la vérification d'intégrité dans VALIDATION.

L'éditeur de contexte partagé reste ouvert jusqu'à confirmation et conserve sa saisie en cas de conflit. État de commande affiché aussi en immersion et dans le menu Mac. La garde d'archive repose sur la dernière lecture confirmée : concurrence réelle entre appareils et transport restent à éprouver, aucune garantie matérielle revendiquée.

Calendrier : les anciennes sessions sans UUID peuvent maintenant préparer explicitement une identité persistante pour le parcours de vérification et d'ajout. L'interface rappelle qu'un événement historique peut déjà exister ; aucun ajout automatique n'est déduit de l'absence de correspondance.

Les jours de repos de l'objectif hebdomadaire rejoignent les préférences portables. Les anciens clients qui ne connaissent pas cette clé peuvent refuser l'archive V2 ; ne pas contourner leur validation ni écraser leur archive. Localisation toujours partielle, notamment variantes plurielles ; reprendre via les outils de catalogue.

Point métier encore ouvert : le compteur local de recommandation des 90 minutes n'est pas alimenté par les reçus de concentration partagée ; le choix de pause recommandée n'est pas raccordé à l'autorité partagée. Concevoir une comptabilisation durable et idempotente et une décision synchronisée avant de revendiquer la parité complète du minuteur.

## 3.1 — reprise du 4 décembre, lot interrompu toujours en cours

Branche `enhance/aevora-3.1`, HEAD `e68effa` ; les commits `19d1c05` et `e68effa` suivent le SHA de référence. L'index et l'arbre contiennent les travaux interrompus de Sol (historique hebdomadaire, accueil, guide, réglages, traductions, raccordement et édition partagée) : ils restent à relire et terminer, sans les écraser. BuildProject de cet état réussi. Correction ajoutée : un éditeur ouvert sur une session partagée refuse désormais de retomber sur une écriture locale si la continuité est désactivée pendant l'édition. Six tests ciblés du protocole réussis, dont révision, rejeu et données invalides des notes. Détails dans VALIDATION.

Prochaine action : vérifier les changements non commités, notamment confirmation et erreurs des commandes en attente, historique hebdomadaire, accueil/réglages et couverture des sept langues ; terminer les exigences Enhance et les validations finales. Le transport CloudKit réel, EventKit matériel et contrôle bidirectionnel entre appareils ne sont pas validés. Aucun commit ni push de ce lot, aucune mutation production.

## 3.1 — cycles partagés et Calendrier, 3 décembre 2026 22:16

Plan partagé capturé au départ, pauses prêtes/longues, reprise et enchaînement après reçu conservé ; identités de successeurs déterminées par le prédécesseur, aucun rattrapage rétroactif. Calendrier : service raccordé aux transitions confirmées et reçus historiques, réservation CAS privée par session/installateur, statut durable avant EventKit, notes privées exclues. Détail Historique : choix du calendrier, ajout volontaire, contrôle de présence, réinsertion explicitement confirmée après absence ; catégories/activités/notes/statut dans les lignes. Corrections historiques ne réécrivent pas les événements ; dates/durées originales utilisées pour l’ajout. Consentements existants conservés.

Preuves : Mac 11 tests ciblés réussis à 22:14, puis 6 ciblés après gestion des anciens statuts et ajout des lignes à 22:16 (`Test-Aevora-2026.12.03_22-16-23-+0100.xcresult`). Compilation via ces tests réussie. Réservation CloudKit compilée, non exercée sur réseau ; EventKit simulé, recettes physiques toujours ouvertes. Aucune campagne globale/capture/mesure. Reçu précédent poussé et comparé : `19d1c0548d8dd8646340c67a99836b25bb5b99c0`.


## 3.1 — raccordement partagé, 3 décembre 2026 22:08

Contrôleur observable connecté à CalendarCoordinator.execute, commandes normales/menu/Mini/Intents et TimerRuntime. Opt-in distinct dans iCloud ; journal atomique séparé du format4, compte/révision/UUID/outbox avant réseau, aucune fin locale sous autorité partagée. Reçus confirmés matérialisés avec identité stable et attribution/notes, transaction locale isolée, conflits explicites sans rebasage. Polling en exécution et réconciliation au premier plan. Pas de preuve réseau réelle ; cycles/enchaînements partagés et claim Calendrier restent à compléter avant clôture. Aucun déploiement, version, tag ou merge main.

Preuves ciblées Mac : 4 tests protocole réussis ; 3 tests contrôleur réussis (réponse de fin perdue + relance/idempotence, changement de compte, deux appareils simulés et conflit). BuildProject réussi ; dernier run ciblé `Test-Aevora-2026.12.03_22-07-58-+0100.xcresult`. Un premier échec de fixture SwiftData corrigé par stockage explicitement local ; essais CLI bloqués par macros/PTY, sans valeur de validation. Galerie/campagne globale reportées. Suite : Calendrier/statuts/rétroactif, Bilan/semaine, réglages/accueil/guide, traductions et validation finale.


## 3.1 — point de reprise immédiat, continuité V2 en cours

- Lot données/environnement sauvegardé et poussé : `97f4f9f59de11f36cd0ce84437d7661c47bd7505`, SHA distant confirmé. Détail du lot juste ci-dessous ; aucune capture ni campagne complète ajoutée.
- Ajout `SharedFocusProtocol.swift` : identité unique, révision, segments actifs, pause/reprise, ±5, conserver/abandonner/réconciliation ; bornes, rejets concurrent/périmé/étranger, ledger de commandes, temps serveur exclusivement. `SharedFocusCloudStore.swift` : base privée, zone isolée `AevoraSharedFocus-v2`, type existant AevoraActiveSession/payload ; écritures CAS et transaction atomique état + reçu de fin, fin durable par UUID et récupération de réessais après session suivante. Échantillon d’horloge serveur par modificationDate, incertitude exposée et retrait refusé près de la borne incertaine ; vérification du compte avant/après opérations. Aucun objet de ce transport n’est activé dans l’app, aucune opération CloudKit exécutée par cette passe.
- **Pilotage partagé NON encore disponible** : ne pas masquer la lecture seule ni annoncer le contrôle. Prochaine action exacte : ajouter contrôleur @Observable + outbox locale durable (commande UUID/session/révision/compte, sauvegardée avant réseau), états pending/offline/stale/conflict, récupération du reçu canonique/finished après réponse perdue, et polling/foreground sans promesse de réveil. Brancher CalendarCoordinator.execute après ses gardes, TimerRuntime et TimerSessionModel avec un marqueur d’autorité partagé persisté séparément AVANT restauration : une session partagée ne doit jamais finaliser localement hors CAS. Matérialiser chaque fin confirmée via SessionHistoryStore, UUID inchangé. Ensuite cadran normal/menu/Mini/surfaces/Intents, suppression de la carte redondante seulement quand le contrôle est réellement connecté. Ne pas recopier le snapshot privé format4. Définir auto-enchaînements/cycles et claim Calendrier avant activation réelle.
- Finition intégrité : notes et édition historique refusent un sidecar/une attribution modifiés pendant l’édition, brouillon conservé. Test ajouté de notes concurrentes.
- Vérifications indispensables : **10 tests ciblés / 2 suites**, 0,048 s (`/private/tmp/aevora31-protocol-storage.log`) ; BuildProject My Mac réussi 10,295 s (journal 215218). Les 4 tests protocole simulent transitions/CAS, pas du transport réseau. Adaptateur CloudKit compilé uniquement ; R1–R7 ouverts. Aucune campagne finale exécutée.
- Restent après raccordement B : Calendrier historique/claims/statuts, dashboard/semaine, réglages/accueil/guide, traductions nouvelles, campagne finale groupée. JSON V2 inclut notes/organisation/préférences portables ; CSV reste historique. Dernier SHA = HEAD du commit de fondation après sauvegarde. Aucun merge main, version/build, tag, release, schéma Production ou distribution.


## 3.1 — reprise du 3 décembre, données et environnement portable

- Branche Enhance, base `eb68cfc5ecb613a31fa5c01c249a798da161ed2c`, arbre initial propre ; aucun travail précédent recommencé.
- Lot A implémenté : schéma V3 additif (`FocusCategory`, `FocusActivity`, sidecar privé `SessionDetail`), anciennes entités inchangées ; catégories/activités renommables, archivables, ordonnées, favorites, associations explicites et suggestions Focus ; quota facultatif (0 = sans objectif) sans réécriture des anciens quotas. Notes avant/pendant/après via action secondaire ; attribution capturée avant départ avec le moteur existant, brouillon consommé seulement après activation. Éditeur historique titre/date/durée/tâche/projet/catégorie/activité/notes, identité stable et données originales conservées, rollback sur erreur.
- Lot B partiel : archives/sauvegardes JSON V2 et fusion à trois versions par identité des nouveaux objets ; préférences portables explicitement autorisées (profils, épingles, objectifs, durées, apparence, cycles…). Permissions, opt-outs iCloud/Calendrier/notifications, confidentialité, matériel, fenêtres et minuteur exclus. Ancien JSON V1 lisible ; ancien client 3.0 refuse V2, donc ne peut l’écraser après lecture. Aucun schéma CloudKit Production déployé ; type existant PomodoroArchive conservé. Notes dans JSON privé, CSV historique inchangé pour l’instant.
- Fichiers principaux : WorkspaceModels, WorkspaceScreen, ActivitySuggestionsView, PortablePreferences, OrganizationModels/AppPersistence, LocalBackup/CloudMerge/CloudSyncService, FocusScreen, CalendarCoordinator, HistoryScreen, TaskQueueScreen.
- Preuves indispensables seulement : migration/réouverture V2→V3, roundtrip/fusion notes, rollback édition, préférences/opt-outs/conflits et refus de liens invalides ; 18 tests ciblés stockage puis 5 nouveaux ciblés réussis. BuildProject Mac final réussi 12,837 s. Pas de nouvelle campagne UI, capture, benchmark ou suite complète. Traductions nouvelles et matrice finale encore à compléter.
- Prochaine action : session partagée autoritative et commandes CAS CloudKit (état actuel v1 toujours en lecture seule), puis Calendrier historique/dédoublonnage, Bilan/semaine, réglages/accueil/guide, validation finale groupée. Les notes/suggestions ne sont pas publiées sur surfaces publiques. R1–R7 ouverts. Dernier SHA = HEAD du lot de données après commit ; reçu précédent ci-dessus.


## Transformation 3.1 — reprise compacte, 3 décembre 2026 20:56

**Transformation incomplète.** Branche `enhance/aevora-3.1` ; reçus poussés et comparés `0f8c5208712a4b94213e205d023e890de984b736` (Focus), `e71c5bf51cb9c53ae417c4ac5d6951c429bc4c32` (titre/heatmap). Le lot profils suivant est identifié par HEAD. Version **3.0 (12)**, main, signature, correctifs CI macOS/SE et design widgets conservés ; aucune release/tag/production.

Sources retrouvées : `/Users/theo/Downloads/Aevora_enhance_v10_visuel/enhance_v10.md` et `/Users/theo/Downloads/aevora_enhance_designs/` (chemin Bureau absent). Cahier lu ; V01/V06/V12 inspectés. Prompt actif prioritaire : contrôle partagé complet et une seule direction d’accueil.

| Périmètre traité | État et preuves |
| --- | --- |
| ENH-008 | Recommandations 20/30/60/90, clé/valeurs personnalisées et éditeur existants conservés ; choix20 vérifié iPad |
| ENH-009 | −5 local moteur/commandes/Focus/Mini développé/menu ; refus <= 300 s, segments/identité/persistance conservés, Calendrier par circuit existant. iPad actif ±5 et suspendu jusqu’à 4:38 vérifiés ; distant restant |
| ENH-010 | Quatre recommandations 20/5,25/5,60/10,90/20, icônes/descriptions en sept langues, section répétée supprimée. Anciens IDs reading/deep-work/revision conservés ; tout tableau enregistré (même vide) relu sans réécriture. Édition/Annuler et liste SE vérifiés |
| BUG-005 | Structure de thème stable, Automatique/Clair/Sombre conserve Réglages et suspension sur iPad ; autres recettes restantes |
| BUG-007 | Retours après sauvegarde corrigés, y compris abandon pause prête révélé par contre-épreuve SE. Retest : préparation vide, historique unique Compta / 1 min intact. Autre brouillon indépendant préservé |
| BUG-008 | En-tête mobile deux rangées + reflow AX ; viewport mois courant/dernière activité historique. SE : Par mois lisible et décembre initial confirmés ; AX5/matrice complète restants |

Preuves distinctes : SwiftPM **152 tests/20 suites** ; lots A : Xcode iPad135 réussis + 1 cas Mac non exécuté, SE34/34, Mac161/161 ; profils : Mac116/116 puis SE116/116 (comptes rapportés par outil, pas additionnés), BuildProject final SE2,779s/Mac4,673s réussis. Détails et contre-épreuves dans VALIDATION. Galerie **sept captures interactives isolées**, `/Users/theo/Desktop/Aevora 3.1 — Enhance Review/index.html`. Toutes sessions DeviceInteraction fermées ; destination finale My Mac. Pas de nouvelle suite Xcode globale, Release signée, énergie/performance ni preuve matérielle.

**Prochaine action exacte : poursuivre B, modèles/migrations**, sans nouvel audit global. Fichiers : `OrganizationModels.swift` V1/V2, `PomodoroSession` inchangé, `AppPersistence` ouvre V2, `LocalBackup` JSON v1, `CloudMerge`, TaskQueue/HistoryTitleEditor. Concevoir migration additive testée catégories/activités/quota facultatif/notes/édition complète, puis compatibilité sauvegardes. Aucun de ces modèles n’a été modifié ici. Ensuite C : `ActiveSessionProjection`, `ActiveSessionSync`, `ACTIVE_SESSION_PROTOCOL`, `FocusCommands`, `CalendarCoordinator`, `TimerRuntime`. Projection v1 **toujours en lecture seule** ; aucune commande distante ni sync étendue mise en œuvre. D Calendrier → E Bilan/semaine → F réglages/accueil/guide → G validations globales. Matrice exhaustive ENH/BUG/KEEP en tête de ROADMAP. BUG-004 Mac : description/reproduction demandée, réponse attendue. R1–R7 ouverts. Profils non encore synchronisés avec iCloud ; migration CloudKit à préparer sans déploiement.

## Release 3.0 (12) — exécution autorisée, 3 décembre 2026

Confirmation directe du propriétaire : build 11 Xcode Cloud **Build iOS/macOS, Test macOS et Archive iOS/macOS réussis** ; seul échec Test iOS sur iPhone SE, corrigé et testé localement. Le correctif de lancement macOS `CI-003` est donc **validé dans Xcode Cloud sur le build 11**, selon cette confirmation humaine (pas une lecture API). **Next Build Number = 12** confirmé ; autorisation explicite TestFlight interne reçue.

Départ `main` propre et synchronisé sur `adada37617bbbfcd18812a553b9de030d85d73a1`. Préflight exact `./scripts/release-testflight.sh --dry-run --build 12 3.0` réussi. Exécution **une seule fois** de `./scripts/release-testflight.sh --build 12 3.0 --confirm testflight-3.0-b12` : contrôles Git/parité/886 clés et sept langues/signature réussis ; SwiftPM **146/146, 20 suites, 1,219 s**. Après bump, sandbox bloquant `.git/index.lock` ; reprise des seules étapes Git avec droits nécessaires, sans relancer le script ni les tests. Diff vérifié : uniquement les huit `CURRENT_PROJECT_VERSION` de 11 à 12 ; version 3.0 et signature conservées.

Commit release **`d6ca2ab2c0b1ddbf43bb11d5643fadd54f410bf1`**, tag annoté **`testflight-3.0-b12`**, objet **`918aa4cd9497dc486f057c9ddd397edf48cddd30`**. Push **atomique main + tag réussi**, SHA et cible du tag vérifiés sur origin ; arbre/index propres après release. Les deux cibles de tests restent actives (`skipped = NO`), archive Release ; obligations Cloud iPhone/iPad/Mac Required To Pass conservées selon configuration serveur confirmée. Aucune nouvelle suite Xcode ni recette physique revendiquée pour ce bump.

**Déclencheur transmis ; résultats Cloud build 12, traitement Apple, disponibilité et installation TestFlight interne encore non confirmés.** Validation Cloud du correctif iPhone SE restante. Réserves sur les warnings Apple `SwiftUI.InputAccessoryBar` conservées, six occurrences Cloud non rapprochées individuellement ; recettes physiques **R1–R7 ouvertes**. Aucun nouveau développement/audit, changement de workflow, lancement manuel additionnel, distribution externe automatique ni publication App Store. Trace documentaire sauvegardée séparément par commit/push ordinaire sans nouveau tag.

## Préparation corrective 3.0 (12) — arrêt avant mutation, 3 décembre 2026

Autorisation explicite de nouvelle tentative TestFlight interne reçue, conditionnée par la vérification des résultats Cloud du build 11 et du prochain numéro serveur. Référence initiale `main` propre, local/distant **`9c60ab5ff8f8dc202e829785007c3e08be76e3a1`**. Les informations disponibles restent les sept destinations iPhone/iPad réussies, le SE en échec et six warnings rapportés précédemment ; résultat macOS final et **Next Build Number actuel non confirmés**. Aucun outil disponible ne lit ces données authentifiées ; demande d’information au propriétaire en attente. L’autorisation de distribution est acquise, la vérification serveur reste à fournir.

Contrôles exécutés : **30/30** CI/protection Release ; `./scripts/release-testflight.sh --dry-run --build 12 3.0` **réussi sans mutation** (parité, cinq catalogues/sept langues/886 clés, huit configurations **3.0 (11)**, signature automatique/équipe conservées, tag b12 absent local/distant, monotonie 12 > 11, SHA origin égal). SwiftPM **146/146, 20 suites**, 1,250 s ; journal `/private/tmp/aevora-b12-preparation-swiftpm.log`. Correctif SE présent ; FocusScreen, fichiers de droits normaux et correctif CI macOS identiques au commit release b11. `git diff --check` propre. Les suites Xcode et builds signés du hotfix restent les preuves précédentes, sans nouvelle exécution revendiquée pour cette préparation.

**Arrêt avant exécution réelle** : script `--build 12 3.0 --confirm testflight-3.0-b12` non exécuté, aucun incrément, commit de release, tag b12, push atomique de release ni lancement Cloud. Version **3.0 (11)** conservée, b10/b11 inchangés. Seule la présente trace documentaire est sauvegardée par commit/push ordinaire, sans déclencheur branche selon le workflow confirmé. À réception de la valeur serveur et du résultat final build 11, refaire le préflight depuis HEAD documentaire propre/synchronisé puis, si conforme, exécuter **une seule fois** la commande autorisée. En cas d’échec, aucun nouvel incrément automatique.

Réserves maintenues : attribution locale du warning à `SwiftUI.InputAccessoryBar` Apple, six occurrences Cloud non rapprochées individuellement, ligne exacte de l’échec Cloud SE non confirmée faute de XCResult, validations physiques **R1–R7** ouvertes. Aucun succès du correctif sur Xcode Cloud ni disponibilité TestFlight revendiqué. Aucun changement de workflow, entitlement Release, test, Fixed Focus Layout, déploiement CloudKit, distribution externe ou publication App Store.

## Hotfix Xcode Cloud build 11 — 3 décembre 2026

Mandat ciblé, **3.0 (11)** et tags `testflight-3.0-b10/b11` conservés, correctif des droits macOS Cloud intact. Les résultats Cloud rapportés par le propriétaire montrent sept destinations iPhone/iPad réussies, le SE en échec et six warnings ; artefacts Cloud absents du Bureau.

Échec reproduit sur **iPhone SE 3e génération / iOS 27.2 / 375 × 667 pt**, source release : `AevoraUITests.swift:287`, attente de Restaurer. Menu Modifier recouvert par l’accessoire de pause ; `isHittable` accepté par XCTest mais tap reçu par Commencer la pause. Contre-épreuve manuelle : défilement, menu et restauration fonctionnent, pause toujours prête. Correction **du test UI uniquement** : cellule ciblée par titre, défilement si recouvrement, assertion de non-démarrage de la pause ; aucune assertion retirée ni délai ajouté. Focus fixe/adaptatif et toute production inchangés.

Trois répétitions indépendantes des deux tests SE : **6/6 réussies** ; suite SE complète **239 réussis + 1 iPad-only ignoré préexistant**, zéro échec/warning runtime (322 feuilles réussies, 3 cas macOS non disponibles). Deux UI iPhone 18 Pro **2/2**, iPad Pro 13 pouces M5 **2/2** (deux warnings runtime persistants). SwiftPM **146/146**, contrôles CI/Release **30/30**, parité et sept langues (**886 clés**) OK. Release macOS/iOS signées **3.0 (11)** réussies, sans warning de compilation, vérification codesign stricte réussie.

Les warnings iPad reproduits sont émis **dans le processus Aevora** par **SwiftUI.InputAccessoryBar** lors du retrait du champ focalisé au démarrage : pile LLDB de 132 frames capturée à `13:37:18.303762`, aucun calcul de dimension Aevora. L’ancienne attribution « exclusivement driver XCTest » est corrigée : composant clavier Apple, relayé par XCTest. Les **six occurrences Cloud restent à rapprocher individuellement** sur leurs XCResult/diagnostics complets absents. Détails et pièces locales : [VALIDATION.md](VALIDATION.md), section hotfix build 11. Aucun bump, tag, déclenchement Cloud, déploiement CloudKit ni distribution autorisé/exécuté par ce lot.

## Release corrective 3.0 (11) — 3 décembre 2026

Autorisation explicite du propriétaire : distribution TestFlight **interne** et Next Build Number Xcode Cloud **11** vérifié par lui. Départ propre/synchronisé sur `34622d38c77a0198dcb10e90b45bae2b205c56eb`. Les **30/30** contrôles CI/Release et le préflight `--dry-run --build 11 3.0` réussissent. La limite locale ad hoc persiste : sonde `os.openpty()` → `Errno 1 Operation not permitted`, sans nouvelle investigation ni nouvelle validation ad hoc revendiquée.

Exécution **unique** de `./scripts/release-testflight.sh --build 11 3.0 --confirm testflight-3.0-b11` réussie : SwiftPM **146/146**, 20 suites (1,159 s), commit `7c99cce61528680c3c46b2ce05c43ef4f9bba553`, tag annoté `testflight-3.0-b11` (objet `46707455e72352aeb2e70cc9c9f2e53ec2dcc2ea`), push **atomique** réussi et références distantes vérifiées. Seules les huit clés `CURRENT_PROJECT_VERSION` passent de 10 à 11 ; version commerciale 3.0, entitlements Release, signature et workflow inchangés. `testflight-3.0-b10` conserve son objet `8e1d7bbc5143e69bb6c2f9cddd65549675122dad` et sa cible `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`.

**Statut : déclencheur de release transmis par tag ; succès Cloud et distribution effective non confirmés.** Aucun outil connecté ne fournit ici le statut authentifié du nouveau run/ASC. Les tests iPhone/iPad/Mac restent obligatoires selon le workflow confirmé par le propriétaire ; les deux cibles de tests sont toujours actives dans le scheme, archive Release. Les suites Xcode et Release signées du correctif restent les preuves locales précédentes, elles n’ont pas été relancées lors de ce bump seul. Attendre les résultats du nouveau run, les archives App Store Connect, le traitement puis la disponibilité et l’installation TestFlight interne. **CI-003 reste non définitivement validé.** Aucun lancement manuel, distribution externe ni publication App Store ; aucun second incrément.

## Hotfix Xcode Cloud build 10 — 3 décembre 2026 (`CI-003`)

Version effective **3.0 (10)**, référence `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`, tag historique `testflight-3.0-b10` conservé. Le premier run Cloud a échoué au lancement macOS, avant les assertions UI ; les mentions antérieures « premier run restant » décrivent la préparation historique.

Cause reproduite sur les Test Products téléchargés : signature ad hoc sans profil + trois droits iCloud restreints ; `amfid` retourne `AppleMobileFileIntegrityError -424`. Sur une copie du même binaire, retirer uniquement ces droits permet le lancement, Sandbox/App Groups conservés. Correction : sélection d’un fichier de droits spécifique via xcconfig **Debug uniquement**, généré par `ci_post_clone.sh` seulement sous `CI_XCODE_CLOUD=TRUE`, `CI_PRODUCT_PLATFORM=macOS`, `CI_XCODEBUILD_ACTION=build-for-testing`. Release et les quatre fichiers de droits normaux restent intacts. Les hôtes de tests/validations isolées Debug n’initialisent plus de transport CloudKit réel via `configuredIdentifier` ; transports injectés maintenus.

Validations exécutées : Mac avec droits de test **239/239** (UI 2/2), iPhone **239 réussis + 1 iPad-only ignoré**, iPad **240/240**, SwiftPM **146/146** ; Release macOS/iOS signées Development **0 warning de compilation**, app/extension **3.0 (10)**, droits normaux et marqueurs Debug absents vérifiés. Deux warnings runtime UI iPad déjà documentés avant ce lot restent observés.

Preuves, résultats et limites dans [VALIDATION.md](VALIDATION.md), section `CI-003`. **Correction non encore validée dans Xcode Cloud** : aucun nouveau run, tag, bump, upload, distribution ni changement serveur. La séquence CLI locale reste limitée par le provisionnement ad hoc local et l’accès aux pseudo-terminaux ; les réussites Xcode ne la remplacent pas. Gel fonctionnel maintenu.

## Phase 13 — Préparation release Aevora 3.0 & fusion sécurisée vers `main` (`RELEASE-001`, `CI-001`, `CI-002`, `VERSION-001`), 3 décembre 2026

- **Fusion fast-forward sécurisée `transform/quiet-sophistication` (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) → `main`** (branche de transformation conservée, version locale **`2.0 (4)`** inchangée, aucune nouvelle fonctionnalité, aucun bump effectif, aucun tag, aucune distribution TestFlight/App Store).
- **Vérifications serveur visuelles du propriétaire (3 décembre 2026 — distinctes des contrôles automatisés) :**
  - Xcode Cloud `Default` (`Xcode 27.2 (27B52)`, `macOS Latest Release`, tags `testflight-*`, manuel `main`, aucun déclencheur branche/PR, tests `Recommended iPhones`/`Recommended iPads`/`Mac` `Required To Pass` + `Use Scheme Settings`, archive `App Store Connect`, post-actions `Testeur Interne`, externe manuel).
  - App Store Connect (`1.0` *Prepare for Submission*, dernier build iOS `2.0 (9)`, aucun build macOS disponible, groupe interne `Testeur Interne`, externe `Test external`, `Next Build Number = 10`). Formule `VERSION-001` réconciliée dans [RELEASE_WORKFLOW.md](RELEASE_WORKFLOW.md) (`Next Build Number` = prochain numéro attribué → cible **`3.0 (10)`**, **`testflight-3.0-b10`**).
  - CloudKit `iCloud.com.theonoel.Aevora` : schéma déployé manuellement en Production (`PomodoroArchive`, `AevoraActiveSession` avec `payload` Bytes + index Queryable/Sortable + aucun GRANT public `_world`/`_icloud`/`_creator`, `Users`) — **ne valide pas encore** le transport CloudKit bidirectionnel entre deux appareils (`R1` / `TEST-003`).
- **Fichiers modifiés dans ce lot (`ebed023`, `054a389`, `f8e4963`) :**
  - Production & actifs : `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Focus/MacFocusControls.swift`, `Aevora/Features/Focus/MenuPreparationView.swift`, `Aevora/Features/Focus/MenuTimerView.swift`, `Aevora/Features/Focus/SessionPreparationViews.swift`, `AevoraWidgets/Assets.xcassets/` (16 actifs branding intégrés dans `f8e4963`).
  - Projet & tests : `Aevora.xcodeproj/project.pbxproj` (`054a389` : suppression `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME` en Debug/Release `AevoraWidgets`), `AevoraTests/LocalizationTests.swift`, `AevoraTests/MacProductionRenderingTests.swift`.
  - Scripts & documentation : `scripts/release-testflight.sh`, `RELEASE_WORKFLOW.md`, `VALIDATION.md`, `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`.
- **Preuves :**
  - Après `f8e4963` (actifs widget) : `BuildProject(buildForTesting: true)` (`2,153 s`, `0` erreur), `GetBuildLog(severity: "warning")` = **`0`**, `XcodeListNavigatorIssues(severity: "warning")` = **`0`**, parité snapshots/tokens + `Aevora/Assets.xcassets` ↔ `AevoraWidgets/Assets.xcassets` (`diff -rq` vide, dimensions et JSON vérifiés), dépôt propre.
  - Socle complet (`ebed023` / `054a389`) : `My Mac` **238/238 tests individuels** (**321** feuilles `.xcresult`, `0` warning), `iPad Pro 13-inch (M5)` **239/239** (**322** feuilles, `2` `Runtime Warning` UI driver `Synthesize event`), `iPhone 18 Pro` **238 réussis + 1 ignoré (test iPad)** (**321/322** feuilles, `0` warning) ; `RunSomeTests` **8/8** (`TimerSurfaceTests`, `EcosystemTests`, `DesignSystemTests`) + `RenderPreview` `AevoraWidgets.swift` (`Small` clair & `Medium` sombre) ; SwiftPM **146/146 (20 suites)** ; benchmarks Phase 09 Release 50k (`371,05 ms` agg / `202,76 ms` CSV / `99,66 ms` merge) ; Release macOS & iOS signées `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `2.0 (4)`, `0` `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, **`0` warning code ET `0` warning `WidgetBackground`**) ; 7 langues (`886` clés) OK ; `scripts/release-testflight.sh` testé `13/13` en dépôt temporaire isolé + `--dry-run 3.0`.
- **Prochain point de reprise exact :**
  1. `main` synchronisée et propre après fusion FF (`transform/quiet-sophistication` préservée à `ebd009cdb6fd80de0d4add05f0c3c7636272736d`) ; préflight `./scripts/release-testflight.sh --dry-run --build 10 3.0` vérifié sans mutation.
  2. Autorisation explicite du propriétaire avant d’exécuter `./scripts/release-testflight.sh --build 10 3.0` (canal interne `Testeur Interne`, `RELEASE-002` / `TESTFLIGHT-001`).
  3. Exécution complète de la campagne humaine/physique **`R1`–`R7`** ([VALIDATION.md](VALIDATION.md)), dont la validation réelle du transport CloudKit Production entre deux appareils (`R1`), avant toute distribution externe manuelle ou soumission App Store publique.


## Phase 12 — Ultimate Quality Review (`POLISH-001`, `POLISH-002`, `B09`), 2 décembre 2026

- **Lot consolidé sur `transform/quiet-sophistication`** (commits `cf60171`, `c79e253`, `1c7121b`, `7799256`, version **`2.0 (4)`** inchangée, Phase 13 non engagée).
- **Fichiers modifiés/créés en Phase 12 :**
  - Production : `Aevora/AevoraApp.swift`, `Aevora/ContentView.swift`, `Aevora/Features/Focus/DurationDial.swift`, `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Focus/MenuDailySummary.swift`, `Aevora/Features/Focus/MenuPreparationView.swift`, `Aevora/Features/Focus/MenuTimerView.swift`, `Aevora/Features/Focus/RemoteSessionView.swift`, `Aevora/Features/History/HistoryScreen.swift`, `Aevora/Features/Settings/OnboardingGuideView.swift`, `Aevora/Features/Settings/BackupScreen.swift`, `Aevora/Features/Settings/CloudSyncScreen.swift`, `Aevora/Features/Settings/SettingsScreen.swift`, `Aevora/Localizable.xcstrings` (`826` clés).
  - Tests & UI tests : `AevoraTests/DesignSystemTests.swift`, `AevoraTests/LocalizationTests.swift`, `AevoraTests/MacProductionRenderingTests.swift`, `AevoraTests/iPhoneProductionRenderingTests.swift`, `AevoraUITests/AevoraUITests.swift`.
  - Documentation & projet : `PHASE12_ULTIMATE_QUALITY_REVIEW.md`, `Aevora.xcodeproj/project.pbxproj`, `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`.
- **Preuves post-dernière modification (`7799256`) :** `My Mac` **314/314** (`237/237`), `iPad Pro 13-inch (M5)` **315/315** (`238/238`), `iPhone 18 Pro` **314 + 1 ignoré (test iPad)** (`237/238`), SwiftPM Debug/Release **146/146 (20 suites)**, Release macOS & iOS signées `BUILD SUCCEEDED` (`0` warning code, `0` `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`, version `2.0 (4)`), parité snapshots/tokens OK, 7 langues (`886` clés) OK, profil `xctrace` & benchmarks 50k Release OK, galerie Bureau (`~/Desktop/Aevora 3.0 — Ultimate Quality Review/` + `.zip` vérifié `unzip -tq`).
- **Préservation stricte :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` restent intactes (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
- **Prochain point de reprise exact (Phase 13 — `RELEASE-001`, `RELEASE-002`, `CI-002`) :** ne pas engager automatiquement la phase 13. Exécuter la campagne physique `R1`–`R7` ([VALIDATION.md](VALIDATION.md)), contrôler les conditions Xcode Cloud (`CI-001`) et compteurs (`VERSION-001`), puis attendre une autorisation explicite du propriétaire.

## Phase 11 — Qualité, résilience, non-régression multiplateforme & endurance (`TEST-004`, `TEST-005`, `TEST-006`), 2 décembre 2026

- **Lot consolidé sur `transform/quiet-sophistication`** (version **`2.0 (4)`** inchangée, Phase 12 `POLISH-001` non engagée). Stratégie d’économie respectée : aucune refonte visuelle, aucune exploration hors périmètre et aucune galerie intermédiaire.
- **Fichiers modifiés/créés en Phase 11 (11 fichiers code/projet/tests + 4 documents de suivi) :**
  - Production : `Aevora/AevoraApp.swift`, `Aevora/Services/CalendarManager.swift`, `Aevora/Services/CalendarCoordinator.swift`, `Aevora/Services/AppSceneCoordinator.swift`, `Aevora/Features/Settings/SettingsScreen.swift`.
  - Tests & projet Xcode : `AevoraTests/Phase11ResilienceAndEnduranceTests.swift`, `AevoraTests/CalendarResilienceTests.swift`, `AevoraTests/SpotlightIndexerTests.swift`, `AevoraUITests/AevoraUITests.swift`, `Aevora.xcodeproj/project.pbxproj`, `Aevora.xcodeproj/xcshareddata/xcschemes/Aevora.xcscheme`.
  - Suivi : `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`.
- **Preuves post-dernière édition :**
  - `xcodebuild test` (`AevoraTests` + `AevoraUITests` `2/2`) : `My Mac` **295/295**, `iPad Pro 13-inch (M5)` **296/296**, `iPhone 18 Pro` **295/296 + 1 ignoré (test iPad)** (`0` échec ; `RunAllTests` MCP documenté comme limité à `180 s`).
  - SwiftPM Debug & Release : **146/146 (20 suites)** ; `GetBuildLog` & `XcodeListNavigatorIssues` : `0` warning code (`1` préexistant `WidgetBackground`).
  - Release signées macOS & iOS `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, version `2.0 (4)`, `0` `DesignLab`/`AEVORA_ISOLATED_`/`AEVORA_FAIL_SAVE`), parité `ci_post_clone.sh` + `cmp -s` tokens OK, 5 catalogues `.xcstrings` × 7 langues (`785` app / `46` widget) à `0` manquante/`new`.
- **Préservation stricte :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` restent intactes (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), sans être incluses dans le commit Phase 11.
- **Prochain point de reprise exact :** la base logicielle est prête pour la grande revue globale de **Phase 12 (`POLISH-001`)** (uniquement sur autorisation explicite du propriétaire) ; parallèlement, la campagne de recette humaine `R1`–`R7` sur appareils physiques est directement exécutable dans `VALIDATION.md`.

## Phase 10 — Accessibilité et internationalisation (`A11Y-001`, `A11Y-002`, `L10N-001`), 2 décembre 2026

- **Lot consolidé sur `transform/quiet-sophistication`** (suite de `60dbf22` Phase 09, version **`2.0 (4)`** inchangée, Phase 11 non engagée). Stratégie d’économie respectée : aucune galerie exhaustive ni revue artistique intermédiaire (reportées à la Phase 12 `POLISH-001`).
- **Fichiers modifiés en Phase 10 (24 fichiers code/ressources/tests + 4 documents de suivi) :**
  - Présentation & services : `Aevora/Services/FocusPresentation.swift`, `Aevora/Services/CloudSyncService.swift`, `Aevora/Services/CalendarCoordinator.swift`, `Aevora/Services/AppSceneCoordinator.swift`, `Aevora/Services/TimerRuntime.swift`.
  - Focus, navigation, tâches, historique & réglages : `Aevora/ContentView.swift`, `Aevora/Features/Focus/DurationDial.swift`, `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Focus/MacFocusControls.swift`, `Aevora/Features/Focus/MenuDailySummary.swift`, `Aevora/Features/Focus/MenuTimerView.swift`, `Aevora/Features/Focus/RemoteSessionView.swift`, `Aevora/Features/Focus/SessionPreparationViews.swift`, `Aevora/Features/Focus/TaskQueueScreen.swift`, `Aevora/Features/History/HistoryScreen.swift`, `Aevora/Features/Settings/BackupScreen.swift`, `Aevora/Features/Settings/CloudSyncScreen.swift`, `Aevora/Features/Settings/SettingsScreen.swift`.
  - Widgets, catalogue & tests : `AevoraWidgets/AevoraLiveActivity.swift`, `AevoraWidgets/AevoraWidgets.swift`, `Aevora/Localizable.xcstrings` (`785` clés), `AevoraTests/DesignSystemTests.swift`, `AevoraTests/LocalizationTests.swift`, `AevoraTests/iPhoneProductionRenderingTests.swift`.
  - Suivi : `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`.
- **Preuves post-dernière édition :**
  - Xcode `My Mac` **277/277**, `iPad Pro 13-inch (M5)` **277/277**, `iPhone 18 Pro` **276/277 réussis + 1 ignoré** (`ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` scopé `.enabled` iPad), SwiftPM Debug & Release **138/138 (19 suites)**, `GetBuildLog` = `0` warning code (`1` préexistant `WidgetBackground`).
  - Release signées macOS & iOS `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `0` warning code, `0` `DesignLab`/`AEVORA_ISOLATED_`, version `2.0 (4)`), parité `./ci_scripts/ci_post_clone.sh` + `cmp -s` tokens OK, 5 catalogues `.xcstrings` × 7 langues à `0` clé manquante/`new`.
- **Préservation stricte :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` restent intactes (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), sans embarquer ces fichiers dans le commit Phase 10.
- **Prochain point de reprise exact :** exécuter les validations humaines/physiques ouvertes (`VoiceOver` vocal, clavier matériel, relecture native des 7 langues, réglages d’accessibilité sur appareils physiques, `PERF-001` batterie/endurance, `TEST-003`/`005`, `SYS-001..004`), ou engager la **Phase 11 (`TEST-004`..`TEST-006`)** uniquement sur autorisation explicite du propriétaire.

## Phase 09 — Performance, mémoire et énergie (`PERF-001`..`PERF-004`, `ARCH-003`), 2 décembre 2026

- **Lot consolidé et poussé sur `transform/quiet-sophistication`** (suite de `f64dbb4` `SYS-004`, version **`2.0 (4)`** inchangée, Phase 10 non engagée). Stratégie d’économie respectée : aucune galerie ni revue artistique intermédiaire (reportées à la Phase 12 `POLISH-001`).
- **Fichiers modifiés en Phase 09 (27 fichiers code/tests + 4 documents de suivi) :**
  - Cœur minuteur, focus & surfaces : `Aevora/Features/Focus/TimerSessionModel.swift`, `Aevora/Services/FocusPresentation.swift`, `Aevora/ContentView.swift`, `Aevora/Features/Focus/DurationDial.swift`, `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Focus/MacFocusControls.swift`, `Aevora/Features/Focus/MenuTimerView.swift`, `Aevora/Features/Focus/MiniWindowAttachment.swift`, `Aevora/Features/Focus/RemoteSessionView.swift`, `Aevora/Features/Focus/TaskQueueScreen.swift`.
  - Historique & exports : `Aevora/Features/History/HistoryProjectSummary.swift`, `Aevora/Features/History/HistoryScreen.swift`, `Aevora/Features/History/HistorySummary.swift`.
  - Sauvegarde, Cloud & concurrence : `Aevora/Features/Settings/BackupScreen.swift`, `Aevora/Services/ActiveSessionProjection.swift`, `Aevora/Services/ActiveSessionSync.swift`, `Aevora/Services/AppSceneCoordinator.swift`, `Aevora/Services/CloudMerge.swift`, `Aevora/Services/CloudSyncService.swift`, `Aevora/Services/LocalBackup.swift`.
  - Tests : `AevoraTests/ActiveSessionProjectionTests.swift`, `AevoraTests/ActiveSessionSyncTests.swift`, `AevoraTests/CloudSyncServiceTests.swift`, `AevoraTests/FocusPresentationTests.swift`, `AevoraTests/HistoryPerformanceTests.swift`, `AevoraTests/HistorySummaryTests.swift`, `AevoraTests/OrganizationDataTests.swift`.
  - Suivi : `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`.
- **Preuves post-dernière édition :**
  - Xcode `My Mac` **268/268**, Xcode `iPad Pro 13-inch (M5)` **268/268**, `iPhone 18 Pro` **267/268** (`ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` dédié largeur iPad ; tous tests Phase 09 verts), SwiftPM Debug & Release **137/137 (19 suites)**, `BuildProject` & `XcodeListNavigatorIssues` = `0` erreur/diagnostic.
  - Release signées macOS & iOS `BUILD SUCCEEDED` (`codesign --verify --deep --strict`, `0` warning code / `1` préexistant `WidgetBackground`, `0` `DesignLab`/`AEVORA_ISOLATED_`), parité `ci_post_clone.sh` + `cmp -s` OK, 7 langues à `0` manquante.
  - Traces `xctrace` Mac Debug isolé (`idle` `2,00 ms` MT / `0` mise à jour SwiftUI ; actif `-74,8 %` CPU, `-79,4 %` MT, `-96,3 %` mises à jour SwiftUI, `0` fuite `Leaks`) + benchmarks 50k Release (`-17,5 %` agg, `-31,3 %` CSV, `-59,3 %` `CloudMerge.merge`) & Debug (`-19,2 %` agg, `-24,5 %` CSV). Traces temporaires `/tmp/aevora_perf_*` nettoyées.
- **Préservation stricte :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` restent intactes (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), via un commit isolé.
- **Prochain point de reprise exact :** engager la **Phase 10 (`A11Y-001`, `A11Y-002`, `L10N-001`)** ou exécuter les validations physiques restantes (`PERF-001` batterie/endurance, `TEST-003`/`005`, `SYS-001`..`004`), uniquement sur autorisation explicite du propriétaire.

## Phase 08 — Intégrations natives Apple (`SYS-001` à `SYS-004`), 2 décembre 2026

- **Achèvement `SYS-004` sur `transform/quiet-sophistication`** (suite de `f0db4f8c`, version **`2.0 (4)`** inchangée, avant engagement Phase 09) :
  - **Fichiers modifiés pour `SYS-004` (12 fichiers code/ressources/tests + 4 documents de suivi) :**
    - Production : `Aevora/Services/SpotlightIndexer.swift`, `Aevora/Services/AppSceneCoordinator.swift`, `Aevora/Services/CloudSyncService.swift`, `Aevora/ContentView.swift`, `Aevora/Features/Settings/SettingsScreen.swift`, `Aevora/Features/Settings/BackupScreen.swift`, `Aevora/Features/Focus/TaskQueueScreen.swift`, `Aevora/Features/Focus/SessionPreparationViews.swift`.
    - Localisations & tests : `Aevora/Localizable.xcstrings` (`764` clés, 7 langues à `0` manquante), `AevoraTests/SpotlightIndexerTests.swift`, `AevoraTests/FocusPresentationTests.swift`, `AevoraTests/LocalizationTests.swift`.
    - Suivi : `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`.
  - **Preuves `SYS-004` post-dernière édition :** Xcode `iPad Pro 13-inch (M5)` **261/261**, Xcode `My Mac` **261/261**, Xcode `iPhone 18 Pro` **260/261** (`ipadImmersionStageAndSplitSettingsAdaptWithoutRegression` dédié largeur iPad ; tous tests `SYS-004` verts), SwiftPM **132/132 (19 suites)**, Release iOS & macOS signés (`BUILD SUCCEEDED`, `codesign --verify --deep --strict`, `0` `DesignLab`/`AEVORA_ISOLATED_`, `0` warning code / `1` préexistant `WidgetBackground`), parité `ci_post_clone.sh` + `cmp -s` OK, 7 langues à `0` clé manquante, `XcodeListNavigatorIssues` = `0`.
  - **Préservation stricte :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` restent intactes (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`).
  - **Jalon suivant immédiat :** engager la **Phase 09 (`PERF-001`..`PERF-004`, `ARCH-003`)** après commit distinct de `SYS-004`.

### Rappel lot `SYS-001` à `SYS-003` (`f0db4f8c`)

- **Lot consolidé sur `transform/quiet-sophistication`** (suite de `f85b238`, version **`2.0 (4)`** inchangée, Phase 09 non engagée, `SYS-004` maintenu `À faire`). Stratégie d’économie appliquée (§10) : pas de galerie exhaustive ni de revue artistique indépendante intermédiaire — la grande revue globale technique, fonctionnelle et artistique des trois plateformes et intégrations est reportée à la **Phase 12 (`POLISH-001`)**.
- **Fichiers modifiés dans le lot Phase 08 (19 fichiers code/ressources/tests + 4 documents de suivi) :**
  - Production app & extension : `Aevora/Features/Focus/RemoteSessionView.swift`, `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Focus/SessionPreparationViews.swift`, `Aevora/Features/Settings/SettingsScreen.swift`, `Aevora/Services/TimerSurfaceSnapshot.swift`, `AevoraWidgets/TimerSurfaceSnapshot.swift`, `Aevora/Services/TimerSurfaces.swift`, `Aevora/Services/CalendarCoordinator.swift`, `Aevora/Services/AevoraIntents.swift`, `Aevora/Services/AppSceneCoordinator.swift`, `Aevora/AevoraApp.swift`, `AevoraWidgets/AevoraLiveActivity.swift`, `AevoraWidgets/AevoraWidgets.swift`.
  - Localisations (7 langues) & tests : `Aevora/Localizable.xcstrings` (`752` clés), `AevoraWidgets/Localizable.xcstrings` (`46` clés), `AevoraTests/TimerSurfaceTests.swift`, `AevoraTests/FocusCommandTests.swift`, `AevoraTests/LocalizationTests.swift`, `AevoraTests/iPhoneProductionRenderingTests.swift`.
  - Suivi : `ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`.
- **Préservation stricte des changements utilisateur :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` sont conservées intactes avant et après commit (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), sans modification de ressource pour le warning `WidgetBackground`, grâce à un commit isolé ciblant uniquement les fichiers Phase 08.
- **Preuves post-dernière édition :** Xcode `iPad Pro 13-inch (M5)` **249/249**, Xcode `My Mac` **249/249**, SwiftPM **132/132 (19 suites)**, Debug `BuildProject` `iPhone 18 Pro` (`2,465 s`, `0` erreur, `AevoraWidgets.appex` présente), lancement isolé `iPhone 18 Pro` FR, Release iOS & macOS signés (`BUILD SUCCEEDED`, `codesign --verify --deep --strict`, `0` `DesignLab`/`AEVORA_ISOLATED_`, `0` warning code / `1` préexistant `WidgetBackground`), parité `cmp -s` / `ci_post_clone.sh` OK, 7 langues à `0` manquante, et 2 rendus représentatifs OCR (`phase08-remote-session-light.png`, `phase08-remote-session-multi-dark.png`).
- **Prochain point de reprise exact :** traiter **`SYS-004`** (Spotlight diagnostiquable & recette continuité/Focus Filter) ou exécuter les **validations physiques restantes** (`SYS-001..003` sur iPhone/Mac signés + `IPAD-001..002`), uniquement sur autorisation explicite du propriétaire ; ne pas démarrer automatiquement la Phase 09.

## Phase 07 — reprise d’urgence & revue indépendante iPadOS (1 décembre 2026)

- **Lot consolidé sur `transform/quiet-sophistication`** (suite de `c87bada`, récupération complète du travail de GPT-6.1 Sol + finalisation et revue indépendante Antigravity ; version `2.0 (4)` inchangée, Phase 08 non engagée).
- **Fichiers modifiés dans le lot Phase 07 :** `Aevora/Features/Focus/FocusScreen.swift`, `Aevora/Features/Focus/TaskQueueScreen.swift`, `Aevora/Features/Settings/SettingsScreen.swift`, `Aevora/Features/History/HistoryScreen.swift`, `Aevora/Localizable.xcstrings`, `Aevora.xcodeproj/project.pbxproj`, `AevoraTests/FocusPresentationTests.swift`, `AevoraTests/LocalizationTests.swift`, `AevoraTests/iPhoneProductionRenderingTests.swift`, `PHASE07_REVIEW.md` et documents de suivi (`ROADMAP.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `VALIDATION.md`). Moteur unique (`TimerSessionModel`), `TimerRuntime`, `CalendarCoordinator`, modèles SwiftData, sauvegardes, iPhone Fixed Focus Layout et macOS préservés intégralement.
- **Préservation stricte des changements utilisateur :** les **16 modifications déjà indexées** dans `AevoraWidgets/Assets.xcassets/` sont conservées intactes avant et après commit (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`), via un commit explicitement borné aux seuls fichiers de la mission.
- **Améliorations livrées :**
  1. Immersion iPad dédiée dans `padWorkspace` (sans retour en colonne téléphone 460 pt), pilule flottante `Quitter l’immersion`, mentions `Échap` et `↑/↓ Durée`, contrôles horizontaux proportionnés (`ViewThatFits`), « Profils et pause » sur 1 ligne en portrait 11" et continuité `UITextField` / brouillon validée sur `1032 → 640 → 375 → 1032`.
  2. `SettingsScreen` adapté iPad (`NavigationSplitView` native dès `760 pt` hors AX, sidebar épurée sans section `Minuteur` redondante, repli `mobileSettings` en compact/AX, suppression de double `NavigationStack` sur Historique poussé via `embedsInNavigationStack: false`).
  3. `TaskQueueScreen` (surlignage `isInspected`, `.onKeyPress(.escape)` pour fermer l’inspecteur `.inspector`, suppression `Terminé` redondant en push compact, `.hoverEffect(.highlight)`) et `HistoryScreen` (cartes Bilan côte à côte dès largeur iPad).
- **Preuves post-dernière édition (`SettingsScreen.swift`) :** Xcode `iPad Pro 13-inch (M5)` **234/234**, `My Mac` **234/234**, SwiftPM **131/131 (19 suites)**, Debug `BuildProject` (`0` issue), Release iOS & macOS signés (`BUILD SUCCEEDED`, `codesign --verify --deep --strict`, `0` warning code / `1` préexistant `WidgetBackground`, `0` `DesignLab`/`AEVORA_ISOLATED_`), parité `cmp -s` OK, 7 langues OK (`0` manquante app/widget `Localizable`), galerie Bureau `~/Desktop/Aevora 3.0 — Phase 07 Review/` (`63` images, `118` entrées SHA-256) + `.zip` (`54M`, `unzip -tq` OK).
- **Prochain point de reprise exact :** valider sur **iPad physique** (tactile, clavier matériel, trackpad/pointeur, Split View / Slide Over / Stage Manager multi-apps, VoiceOver humain complet et autonomie) avec le propriétaire avant de passer `IPAD-001` et `IPAD-002` à `Validé`, puis — uniquement sur autorisation explicite — engager la **Phase 08 (`SYS-001..003`)**.

Les points de reprise Phase 06 et antérieurs ci-dessous sont historiques ; leurs réserves non levées restent ouvertes.

## Reprise historique — Phase 06 · Fixed Focus Layout (01/12/2026)

- **Correctif ciblé sur `transform/quiet-sophistication`** (suite de `ce52e48`) : `Aevora/Features/Focus/FocusScreen.swift` (composition iPhone fixe/adaptative lorsque tout tient + défilement conditionnel sur débordement réel) et `AevoraTests/iPhoneProductionRenderingTests.swift` (couverture rendus `immersed`, `recovery-paused`, `17e` et titre long `375×667`). Moteur, schémas SwiftData, Design System, 7 langues, parité app/extension et macOS inchangés ; Phase 07 non engagée.
- **Validations post-dernière édition :**
  - Xcode `iPhone 18 Pro` (iOS 27.2) **234/234**, Xcode `My Mac` (macOS 27.2.1) **234/234**, SwiftPM **131/131 (19 suites)** ; `ci_post_clone.sh` + `cmp -s` tokens OK ; Release iOS & macOS `BUILD SUCCEEDED` (`0` symbole `DesignLab`, `2.0 (4)`).
  - Recette simulateurs multi-tailles (`iPhone 18 Pro`, `iPhone 17e`, `iPhone 18 Pro Max` FR/DE, clair/sombre, portrait/paysage, standard vs `AX5`, `AEVORA_FAIL_SAVE_FLAG`) : `0,0 pt` de dérive sur balayage vertical dans les 7 états standard ; rotation cadran `25 → 53 min` intacte ; défilement automatique vérifié en `AX5` ; galerie Bureau `~/Desktop/Aevora 3.0 — Phase 06 Fixed Focus/` (+ `.zip` vérifié `unzip -tq`).

## Reprise immédiate — Phase 06 (revue indépendante & polish iPhone Antigravity), 01/12/2026

- **Lot consolidé sur `transform/quiet-sophistication`** (suite de `10d63b7` / `2015a53`) : revue indépendante et finition iPhone sur `TimerSurfaceSnapshot.swift` (app + widget), `FocusScreen.swift`, `DurationDial.swift`, `SessionPreparation.swift`, `SessionPreparationViews.swift`, `TaskQueueScreen.swift`, `HistoryScreen.swift`, `HistorySummary.swift`, `ContentView.swift`, `SettingsScreen.swift`, `AevoraSharedComponents.swift`, `Localizable.xcstrings`, `project.pbxproj`, `LocalizationTests.swift` et `iPhoneProductionRenderingTests.swift`. Moteurs, schémas SwiftData, `DesignLab` et surfaces spécifiques macOS strictement préservés ; phase 07 non engagée.
- **Validations post-dernière édition (`HistoryScreen.swift`) :**
  - Xcode `iPhone 18 Pro` (iOS 27.2) **234/234**, Xcode `My Mac` (macOS 27.2.1) **234/234**, SwiftPM **131/131 (19 suites)**.
  - **4 Builds `BUILD SUCCEEDED` avec `0` warning :** macOS Debug, macOS Release signée (`0` `DesignLab`), iOS Simulator Debug, iOS Device Release signée (`0` `DesignLab` ; 3 diagnostics `nonisolated` sur `FocusControlToggleIntent` résolus). Parité app/widget `diff -u` vide ; 7 langues vertes.
  - **Recettes interactives isolées (`AEVORA_ISOLATED_*`) :** 27 captures simulateur (`iPhone 18 Pro` portrait/paysage, `iPhone 17e`, `iPhone 18 Pro Max DE Dark AX5` & `ZH-Hans AX3`), récupération `05:00` non obstruée, petit écran sans collision, rotation cadran/scroll isolé, écriture CSV externe vérifiée (`Aevora.csv` 139 octets), injection `AEVORA_FAIL_SAVE_FLAG` + retry sans doublon (`2 sessions · 2 min`), Bilan `1 min · 1 session` vérifié en simulateur FR après correctif final.
  - **Galerie finale Bureau (hors Git) :** `~/Desktop/Aevora 3.0 — Phase 06 Final Review/` (27 captures simulateur, 58 rendus contrôlés, 2 références `DesignLab`, 12 comparaisons Avant/Après, `index.html`, `VALIDATION_REPORT.md`, `SHA256.json`) + `Aevora 3.0 — Phase 06 Final Review.zip` vérifié `unzip -tq`. `Phase 06 Review` intacte.
- **Prochain point de reprise exact :** exécuter sur iPhone physique signé le protocole `IOS-003` (`VALIDATION_REPORT.md` §5), compléter VoiceOver humain, énergie physique, JSON interactif et intégrations Apple signées (`TEST-003`) avant de clôturer `IOS-001`/`IOS-002`/`IOS-003` en `Validé`, puis — uniquement sur autorisation explicite — engager **Phase 07 (`IPAD-001`)**.

## Sauvegarde Phase 06 antérieure (Codex) — lots de production

Premier lot poussé : `22a05fd751452872069efe653ae470f9218459b1` (Focus/navigation/haptique). Deuxième lot poussé : `09f04feac7aabf5ba04b57f481cef937364427c9` (Tâches/Historique/tests de rendu). Les SHA distants ont été comparés après chaque push. Troisième lot poussé et SHA distant confirmé : `2015a53b2f7a2780e942f3e6be9049e56774dcd1` — corrections finales issues des captures et rapport, sans artefacts volumineux. Arbre propre après push.

## Reprise immédiate — Phase 06 (Codex), 1 décembre 2026

- IOS-001/002/003 implémentés, **pas Validé** : critères physiques, VoiceOver humain, matrice exhaustive et intégrations signées résiduels dans PHASE06_REVIEW. Version 2.0 (4), branche exclusive conservée ; phases 04/05 non clôturées, phase 07 non engagée.
- Fichiers : ContentView, FocusScreen, DurationDial, SettingsScreen, AppSceneCoordinator, TaskQueueScreen, HistoryScreen, catalogues et tests FocusPresentation/Localization/iPhoneProductionRendering. Aucune modification du moteur, schéma, snapshot ou token.
- Dernières décisions : presets sur Focus, non répétés dans la sheet de préparation ; titre AX5 allemand intégral au-dessus du clavier vérifié après réinstallation. État vide Tâches dans List avec bouton 44+ points ; proportions du cadran, éditeur et accessoire Mac préservées.
- Recettes isolées détaillées dans `scratch/phase06/INTERACTIVE_PASS_*.md` : petit FR, grand DE sombre AX5 et ZH-Hans AX3, paysage, titre/profil/durée, session/accessoire, tâches/projets, historique/CSV/corbeille, erreur réelle de sauvegarde et réessai sans doublon. Les diagnostics antérieurs restent séparés de la galerie finale.
- Preuves : builds Debug et Release signées Mac/iOS, tests Xcode 227 résultats verts par destination (journaux Swift Testing 186 iOS / 188 Mac, 27 suites), SwiftPM 131/19. Parité snapshots/tokens et sept langues OK. Release Mac sans warning ; trois diagnostics iOS distincts sur l’Intent partagé inchangé. Benchmark 464,47 ms et CSV 337,91 ms, pas de mesure UI/énergie iPhone : xctrace échoue par assertion interne.
- Galerie et archive : `~/Desktop/Aevora 3.0 — Phase 06 Review/` et ZIP homonyme ; manifeste SHA-256, captures réelles/contrôlées/références/diagnostics séparés. Détails définitifs dans PHASE06_REVIEW et VALIDATION.
- **Première action exacte à reprendre :** exécuter IOS-003 sur iPhone compatible physique avec interaction/fin on/off, glissement interrompu, fin et erreur, premier/arrière-plan ; compléter VoiceOver et matrice IOS-001/002 puis preuves JSON/CSV et liens système avant clôture. Ne pas démarrer Phase 07.

## Reprise immédiate — Phase 05 (revue finale Antigravity), 01/12/2026

- **Lot consolidé sur `transform/quiet-sophistication`** (commit fonctionnel `f750beb1`, suite de `00910af0` / doc `370a949`) : revue indépendante et finition premium macOS sur `ContentView.swift`, `FocusScreen.swift`, `TaskQueueScreen.swift`, `HistoryScreen.swift`, `SettingsScreen.swift`, `Localizable.xcstrings`, `LocalizationTests.swift`, `MacFocusSurfaceTests.swift`, `MacProductionRenderingTests.swift`. Moteur unique, schémas SwiftData, `AppStorage`, Phase 04 et `DesignLab` strictement préservés ; `MAC-004` maintenu reporté ; aucune phase 06 engagée.
- **Validations post-dernière édition :**
  - Xcode `My Mac` **217/217**, Xcode `iPhone 18 Pro` (iOS 27.2) **217/217**, SwiftPM **131/131 (19 suites)**, Navigator `0` issue.
  - Release macOS signée réussie (**`0` warning**, `codesign --verify --deep --strict`, `0` symbole `DesignLab`, `0` `AEVORA_ISOLATED_`, version `2.0 (4)`).
  - Parité tokens/snapshots `cmp -s` OK ; 740 clés × 7 langues (`de, en, es, fr, nl, vi, zh-Hans`) OK.
  - Benchmark 50 000 sessions : médiane **486,40 ms** (plage `467,13–542,90 ms`), CSV **337,45 ms** ; traces `xctrace` 4 s isolées (`idle.trace`, `active_focus.trace`, `active_history.trace`).
  - Recette interactive réelle isolée (`AEVORA_ISOLATED_VALIDATION_DIR` dans conteneur sandbox + `AEVORA_ISOLATED_DEFAULTS_SUITE`) : 16 captures réelles vérifiées + 146 rendus contrôlés + 12 paires Avant/Après dans `~/Desktop/Aevora 3.0 — Phase 05 Final Review/` (+ `.zip` vérifié `unzip -tq`).
- **Prochain point de reprise exact :** valider avec le propriétaire la courte liste manuelle restante (`NSSavePanel` CSV, VoiceOver complet, énergie physique prolongée, éventuel test visuel `AEVORA_FAIL_SAVE_FLAG=1`) pour clôturer `MAC-002`/`TASK-001`/`HIST-001`/`MAC-003` en `Validé`, puis — uniquement sur autorisation explicite — engager Phase 06 (`IOS-001`).

## Reprise historique — Phase 04

- **Dernier lot** : Revue indépendante & perfectionnement Phase 04 (`MENU-001`, `MENU-002`, `MAC-001`, `PERF-001` partiel). Statut honnête conservé tant que la check-list physique macOS (clic `MenuBarExtra`, `VoiceOver`, multi-écrans/Spaces/plein écran/veille, Énergie Release) n'est pas validée par le propriétaire. Aucune phase 05 engagée.
- **Branche / base** : `transform/quiet-sophistication`, suite du commit fonctionnel `9bedc52` et du checkpoint `85896a4`. Version **2.0 (4)** inchangée.
- **Fichiers modifiés dans cette passe** : `AevoraApp.swift`, `ContentView.swift`, `MenuTimerView.swift`, `MenuPreparationView.swift`, `MenuDailySummary.swift`, `MacFocusControls.swift`, `MiniWindowAttachment.swift`, `SessionPreparation.swift`, `TimerSessionModel.swift`, `AppPersistence.swift`, `AppSceneCoordinator.swift`, `CalendarCoordinator.swift`, `Localizable.xcstrings`, `LocalizationTests.swift`, `MacFocusSurfaceTests.swift`, `MacProductionRenderingTests.swift`, et documents de suivi (`VALIDATION.md`, `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md`, `ROADMAP.md`).
- **Correctifs majeurs** :
  1. Remplacement de `TimelineView` dans `MenuBarTimerLabel` (`MenuTimerView.swift`) par `.task(id:)` 1 Hz -> élimination du pic `100 %` CPU / `1,82 Go` RSS pendant la concentration (`170–174 Mo` plats, `4,3–9,2 %` CPU `ps`).
  2. Garde d'idempotence sur `MenuBarExtra(isInserted:)` + `.handlesExternalEvents(matching: ["*"])` sur `WindowGroup("main")` (`AevoraApp.swift`) -> `0,0 %` CPU au repos et réutilisation de fenêtre unique.
  3. Mini Player horizontal compact (`300 pt`) / développé (`324 pt`), progression `TimelineView` synchronisée, repli `AX3–AX5`, amélioration visuelle Menu Bar & bilan quotidien.
  4. Élimination des derniers warnings Swift 6 (`0` warning Xcode) + extraction testable `MiniWindowFrameRecovery.clampedFrame`.
- **Preuves exécutées après la dernière modification** : `BuildProject` Mac (`0` warning) & iOS ; **204/204 Mac**, **204/204 iOS**, **126 SwiftPM / 17 suites** ; Release macOS signé (`codesign --verify --deep --strict`, `0` symbole `DesignLab`) ; parité tokens/snapshots ; 7 langues (`698` clés app + `37` widget, `0` manquante) ; 2 captures réelles isolées (`real_fr_ready.png`, `real_fr_focusing.png`) + 62 rendus contrôlés + `PERF-001` (`steady_idle.trace`, `focus_windowless.trace`).
- **Artefacts Bureau (hors Git)** : `~/Desktop/Aevora 3.0 — Phase 04 Final Review/` (`real_captures/`, `controlled_renders/`, `before_after/`, `index.html`, `VALIDATION_REPORT.md`) et `~/Desktop/Aevora 3.0 — Phase 04 Final Review.zip` (vérifié `unzip -tq`).
- **Prochain point exact** : exécuter la courte check-list physique macOS décrite dans `VALIDATION_REPORT.md` (clic réel `MenuBarExtra`, brouillon après fermeture/réouverture, multi-écrans/Spaces/plein écran/veille, `VoiceOver`, Énergie Release) ; une fois validée par le propriétaire, passer `MENU-001`, `MENU-002` et `MAC-001` à `Validé` et démarrer **Phase 05 (`MAC-002`)**.

### Reçu Git du lot Phase 04

- Commit fonctionnel : `9bedc52b29897fa9a57dd9506fa1c7eeae59fab5` — `feat(macOS): implement phase 04 menu command center and mini player`, 20 fichiers sélectionnés explicitement ; index initial propre et aucun changement utilisateur préexistant. `git diff --check` et index vérifiés ; scratch/PNG/ZIP hors Git.
- Push explicite vers `origin/transform/quiet-sophistication` réussi, SHA distant confirmé par `git ls-remote`. Aucun tag, push main, merge ni distribution. Conditions CI inchangées selon la confirmation propriétaire du 30/11 (pas de trigger branche/PR), toujours distincte d’une inspection directe des serveurs Apple.
- Incident local après push : écriture du lock de remote-tracking refusée dans le shell restreint ; la ref serveur est bien `9bedc52b29897fa9a57dd9506fa1c7eeae59fab5`. Rafraîchissement ciblé de la ref de suivi exécuté hors shell restreint ; aucune réécriture d’historique. Le présent reçu est sauvegardé par un commit documentaire suivant ; le dernier commit se lit avec `git log -1`.

| Tâche | État réel / prochaine action |
| --- | --- |
| DOC-001 | Validé, consolidation conservée ; ne pas recommencer |
| TEST-001 | **Validé** (re-exécuté sous Antigravity) : builds Mac/iOS (0 warning), 145/145 chaque destination, 97 SwiftPM, parité, 7 langues |
| TEST-002 | **En cours** : parcours iPhone live (prêt/actif/suspendu/fin/onglets/sombre) + previews iPhone/iPad ; Mac preview timeout (>5 s), B14 preview History reproduit, matériel/Mac live restants |
| PERF-001 | **En cours** : SwiftPM 50k (483/498 ms), traces iOS + traces Mac isolées Debug (`steady_idle.trace` 0,0 % CPU / 33 ms MT ; `focus_windowless.trace` 170–174 Mo plat vs fuite 1,82 Go corrigée) ; Release symboliqué & énergie physique restants |
| CI-001 | **En cours** : configuration `Default` confirmée par propriétaire (tags `testflight-*`, manuel `main`, iOS+macOS Build/Test/Archive, Internal Testing `Test`, aucun workflow branche/PR) ; non vérifiée directement sur serveur Apple |
| GIT-001 | **Validé** (périmètre Git/push sans tag) : `8a88003` + `cbc0e70` poussés sur `main` (`cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe`), branche `transform/quiet-sophistication` créée proprement ; `CI-001` serveur reste En cours |
| VERSION-001 | **À faire** : `2.0 (4)` local vérifié ; compteurs Cloud/Apple à relever sur prochaine release autorisée |
| DS-004 | **Validé** (30/11/2026 — **direction artistique approuvée par le propriétaire** sur 244 captures `Visual Review V2`) : prototypes SwiftUI isolés `#if DEBUG` (`Aevora/DesignLab/`), `Quiet Intelligence` + `Pure Precision` + `Refined Atmosphere`, puis corrections résiduelles obligatoires vérifiées visuellement/OCR (`AX5`, Menu Bar confirmation/lisibilité, Mini Player localisé sans `+5 min` en `pendingCompletion`, `arrow.clockwise`) et critères rattachés aux lots cibles |
| DS-001 | **Validé** (30/11/2026) : `AevoraDesignCore` (`#0060D6`/`#4099FF`, CTA `#116AD5`/`#13743F`/`#A24E00`, WCAG `AevoraRGBA`), `AevoraDesignMetrics`, `AevoraDesignTokens` (app + `AevoraWidgets`), `.aevoraSceneTheme` (`AevoraApp`), `AevoraLiveActivity`/`AevoraWidgets`/`RemoteSessionView`, `DesignSystemTests` |
| DS-002 | **Validé** (30/11/2026) : cadran 300° (`DurationDial.swift`, `AevoraDialScale` 1–60 / 60–180 + repère `60` + graduations linéaires actives, suppression halos `FocusScreen`, clavier + éditeur numérique `1...180` `AevoraDurationInput` 7 langues, repli linéaire `AX3–AX5` sans troncature) |
| DS-003 | **Validé** (30/11/2026) : `AevoraSharedComponents.swift` (`AevoraStatusPill`, `AevoraPrimaryButtonStyle`, `AevoraSecondaryButtonStyle`, `AevoraCardSurface`, `AevoraSectionHeader`, `AevoraProgressTrack`, `AevoraErrorBanner`, `AevoraEmptyState`, `.aevoraFloatingChrome` opaque sous `reduceTransparency`/`increasedContrast`), intégré dans `FocusScreen`, `DurationDial`, `BreakRecommendationScreen`, `SessionPreparationViews`, `ContentView` et `MenuTimerView` |
| CORE-001 | **Validé** (30/11/2026) : `breakTotalSeconds: Int?` additif dans `TimerSnapshot` (format 4, décodage 1…4 conservé), `intervalProgress` stabilisé ; 100/100 SwiftPM, 26/26 iOS & macOS |
| CORE-002 | **Validé** (30/11/2026) : `OrganizationStore.prepareAndCaptureFocusStart`, `pruneUnactivatedPreparations`, `TimerSessionModel.activeAttributionTarget` et `CalendarCoordinator.startFocus` sécurisent et persistent l’attribution avant l’activation sur toutes surfaces + `autoStartFocus` ; 104/104 SwiftPM, 68/68 iOS & macOS |
| ARCH-001 | **Validé** (30/11/2026, périmètre contrôlé) : `FocusCommands.swift` (`FocusCommand`, `FocusCommandContext`, `FocusCommandOutcome`, `FocusCommandLedger`), `transitionGeneration`, `CalendarCoordinator.execute(...)`, `TimerRuntime` seul propriétaire de la sauvegarde de fin, jetons `commandToken` app/widget/intents et unification des surfaces (`ContentView`, `MenuTimerView`, `AevoraIntents`, `FocusSelectionIntents`, `AevoraApp`, `AevoraLiveActivity`, `AevoraWidgets`) ; 109/109 SwiftPM, 164/164 Mac & iPhone 18 Pro ; matériel `TEST-005` ouvert |
| ARCH-002 | **Validé** (30/11/2026, périmètre contrôlé) : `FocusPresentation.swift` (`AppRoute`, `AppIncomingURL`, `FocusPresentation`, `FocusPresentationPhase`, `FocusSemanticTone`, `FocusPrimaryAction`), `AppSceneCoordinator.swift` + `AppSceneEffects` (allégement `ContentView` 882 → 499 lignes), adaptation `FocusContinuity` / `FocusLaunchRequest`, et unification `FocusScreen` / `ActiveSessionBar` / `MenuTimerView` / `MiniTimerView` sur états dérivés uniques ; 112/112 SwiftPM, 170/170 Mac & iPhone 18 Pro |
| CORE-003 | **Validé** (30/11/2026) : `Services/TitleValidation.swift` (borne 32 768 octets UTF-8, 60 caractères profil), sauvegarde transactionnelle `OrganizationStore.saveTask`/`saveProject`, `FocusSelectionCommands`/`AevoraCommands`/`CalendarCoordinator`/`LocalBackup`, erreurs inline 7 langues sans perte de brouillon ni troncature destructive et lecture/correction des anciens titres longs ; 116/116 SwiftPM (15 suites), 182/182 Mac & iPhone 18 Pro |
| TEST-003 / SYS-001 | Ouverts, preuve physique CloudKit distincte ; pas un blocage de DS-004 ni des correctifs locaux |

Résultats : Mac arm64 (`Mac17,9`, Apple M5 Pro, 24 Go, macOS 27.2.1), simulateur `iPhone 18 Pro` / `iPad Pro 13-inch (M5)` (iOS 27.2), code `96946e3` / `8a88003` (documents utilisateur seuls ajoutés). Captures TEST-002 copiées hors Git dans l’espace de travail temporaire de session (`/Users/theo/Library/.../scratch/test002/`) et traces `xctrace` dans `/private/tmp/aevora-perf-baseline/`. Aucun test sur appareil physique, transport CloudKit ou livraison TestFlight revendiqué.

Git : commit utilisateur `8a88003` (`audit-2026-11-30.md` + `project.pbxproj`), faute de frappe `ICLOUD_PRODUCTION.md` annulée, doublon `Archives/RELEASE_WORKFLOW.md` désindexé ; `main` synchronisée sans tag à `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe` et branche `transform/quiet-sophistication` ouverte depuis cet état propre (`9206248` `CORE-001`, `a13abe6` `CORE-002`, `0393de3` `ARCH-001`, `8c10925` `ARCH-002`, `7e8a9c5` `CORE-003`, `bd4070c` `DS-004`, `398cfc0` `DS-001`, `ac80175` `DS-002`, `8d386cf` `DS-003`).

Prochaine action requise : **recette interactive et matérielle Phase 04**, selon le point de reprise du 01/12 ci-dessus. Code implémenté ; aucune validation physique ni phase 05 implicite.

## Phase 05 — démarrage autorisé, 01/12/2026

Le propriétaire rapporte un premier essai manuel favorable de la phase 04 (« semble fonctionnelle ») et autorise explicitement la phase 05. Aucun scénario précis n’est attesté par ce retour. Les recettes physiques, VoiceOver, multi-écrans/Spaces/veille et énergie Release de la phase 04 restent ouvertes.

Premier lot MAC-002/MAC-003 en cours : composition Focus macOS séparée de la composition mobile, AnyLayout conservant l’identité du champ de préparation pendant le reflow, sidebar pilotée par largeur, scène Settings indépendante avec catégories natives et mêmes clés de préférences. Moteur et runtime inchangés. BuildProject macOS réussi ; 204/204 tests Xcode macOS réussis. Une preview étroite de Focus a été générée et inspectée, sans validation interactive revendiquée.

Point de reprise Phase 05 : base 1c9d762, fichiers AevoraApp/ContentView/FocusScreen/SettingsScreen. Prochaine action : rendre Focus en 900×700 et 1180×760, perfectionner préparation et navigation compacte ; poursuivre TASK-001/HIST-001 puis compléter MAC-003/MAC-004. Phase 05 non achevée ; aucune recette matérielle déduite des tests.

## Phase 05 — tables et composition, 01/12/2026

Lot suivant : table macOS Tâches avec recherche titre/projet, filtres projet/sans projet/état, sélection UUID, inspecteur de progression et durée réellement conservée, édition via sheet existante, préparation sans départ, ordre via menus Monter/Descendre et ajout ⌘N. Historique : Bilan et Sessions séparés, table Mac avec correction/corbeille/restauration/export complet ; calcul de la table isolé des graphiques, année de heatmap navigable et cellules 20 pt. Cadran Mac agrandi avec lecture proportionnelle ; correction d’un inset vide qui proposait une hauteur nulle au GeometryReader. Aucun modèle de persistance ni runtime modifié.

Preuves : BuildProject macOS après derniers correctifs réussi ; 208/208 tests Mac ; iOS build et 208/208 tests avant les derniers ajustements mineurs (à répéter en clôture) ; SwiftPM 129 tests/18 suites ; parité snapshots. 46 rendus contrôlés synthétiques générés, exportés depuis xcresult car accès au conteneur de tests refusé même après escalade. Focus standard, Focus actif étendu, Tâches, Bilan et Réglages inspectés ; nouveau Focus standard corrigé inspecté en preview Xcode. Rendus hors écran distincts d’une capture interactive. L’outil DeviceInteraction refuse My Mac et n’offre que les simulateurs iOS : aucune recette interactive Mac revendiquée. Le contrôle final visuel, langues, Release, performances et galerie reste en cours.

## Phase 05 — reprise et finitions du 01/12/2026, 17:57 Paris

Lot précédent `8b0e619777cf3ad69f9a5a4a0df2e563f337a7c4` poussé et SHA distant confirmé. Finitions : commande Focus ancrée en bas en faible largeur/hauteur et grand texte ; état de finalisation sans action métier interdite ; inspecteur de tâche extrait sans propriétaire de données supplémentaire ; tri natif Sessions par date/titre/durée et chargement progressif sans modifier la préférence initiale ni l’export ; sélection de graphique affichée/effaçable dans Sessions et réinitialisée lors du changement de période/dates ; repères jours/mois de heatmap ; deux previews peuplées de HistoryScreen isolées sous DEBUG.

Après la dernière modification : BuildProject iOS 4,178 s, macOS 4,992 s ; 210/210 tests chaque destination (logs 17:56:34 iOS et 17:56:47 Mac) ; SwiftPM 131/19 suites (1,104 s) ; Release signée réussie, codesign --verify --deep --strict reconfirmé ; aucun symbole DesignLab, fixture de preview ou marqueur Debug dans le binaire ; Navigator 0 issue ; snapshots/tokens identiques, 703 clés app/37 widget avec six traductions cibles complètes. Rendus Mac contrôlés : 54 ; previews compact AX allemand et Historique Bilan/Sessions français générées et inspectées. Aucun clic Mac réel : DeviceInteraction n’offre pas My Mac, System Events UI elements enabled=false hors sandbox. Aucun changement de droits système effectué.

La phase 05 reste En cours : pas de recette clavier/VoiceOver/multifenêtre réelle, captures interactives et matrice complète restantes, pas de mesure CPU/RSS/énergie nouvelle ni validation matérielle/serveur. Galerie et ZIP Bureau actualisés, intégrité vérifiée ; aucune distribution/version/tag.
# 07/12/2026 — Notes / Calendrier 3.3

Tests logiciels ciblés terminés : 62/62 sur 7 suites macOS ; trois nouvelles chaînes présentes dans les sept langues. La validation visuelle, le Dynamic Type et les recettes iCloud/EventKit sur Mac, iPhone et iPad restent à exécuter (VALIDATION.md).
# Finition visuelle — 7 décembre 2026

Statut iCloud en attente compacté et débarrassé de son bouton de relance désactivé; graphiques Historique harmonisés avec une surface de tracé discrète et une hauteur commune mobile/Mac. Live Activity conserve le compte à rebours, la fin prévue, la progression et les commandes existantes. Build Debug macOS réussi et `git diff --check` propre. Rendu appareil/Dynamic Type non rejoué; voir `VALIDATION.md`.

## Autonomous QA & Deep Clean — clôture logicielle, 9 décembre 2026

Correction `FocusScreen` après preuve de hit-testing: commandes macOS séparées du ScrollView et hauteur réservée; trois échecs UI initiaux résolus, diagnostics Xcode à zéro, rendus et UI iPhone/iPad réussis. Pipeline Quick/Standard/Full couvre contrôles d’intégrité, tests et builds Mac/iPhone/iPad, UI simulateurs, benchmark, configuration CI temporaire et Instruments. Voir la matrice et les logs dans `VALIDATION.md`.

Nettoyage vérifié: seuls `.build` et `build/XCBuildData` supprimés (sorties ignorées/régénérables); preuves `scratch`, 51 fichiers Delivery, 10 archives et données préexistantes conservés. Revue indépendante Continuity sans défaut bloquant démontré. Mesures CPU/temps synthétiques établies, non physiques; limite d’archive compacte 100k >20 MB reste ouverte.

Commit `246f5b49123f40fe2677cb77550336be4b22127a` poussé sur `codex/aevora-quality-continuity`; remote confirmé au même SHA. Les modifications préexistantes du propriétaire restent locales et exclues.

Prochaine action exacte: résoudre/mesurer le plafond d’archive 100k avant d’annoncer cette capacité; effectuer plus tard les recettes CloudKit/APNs/EventKit/énergie sur appareils et comptes de test autorisés. Ne pas utiliser l’iPhone personnel, CloudKit Production ou release sans instruction de jalon; aucun changement `main`.
## 09/12/2026 — migration Swift 6 et contrôle initial du dépôt

- Les quatre targets (`Aevora`, `AevoraWidgets`, `AevoraTests`, `AevoraUITests`) sont réglées sur Swift 6 (`SWIFT_VERSION = 6.0`) et `SWIFT_STRICT_CONCURRENCY = complete` en Debug/Release. SwiftPM conserve `swift-tools-version: 6.0` et compile en mode Swift 6. Aucun minimum iOS/macOS, schéma de persistance ou format CloudKit n’a changé.
- Corrections de diagnostics : le `ModelContext` de la scène reste sur `MainActor` et n’est plus transféré aux tâches enfants; les tâches distantes et EventKit restent structurées. La libération des observateurs du mini-player utilise `isolated deinit`, sans `@unchecked Sendable`. La méthode locale de formatage de statut est explicitement `nonisolated`.
- Les builds Debug macOS/iOS générique et Release macOS/iOS générique passent. Xcode : 417 cas, 411 réussis, 3 échecs UI avant le démarrage, 3 tests de rendu iPhone/iPad sans résultat sur la destination My Mac. Même échec de démarrage observé avant la migration; recette interactive à reprendre. SwiftPM : 162 tests/21 suites réussis.
- Les capacités stables vérifiées sont Xcode 27.2 (27B52), Swift 6.4.2 et SDK 27.2. Xcode Cloud n’a pas été déclenché; sa version serveur reste à confirmer dans le workflow Default.
- Photo initiale avant ce lot : 264 fichiers versionnés, 0 non-suivi, 15 entrées ignorées; 3 811 fichiers réguliers (~634 392 Kio) hors `.git`; dépôt Git 144,69 Mio packé. `.build`, `build` et `scratch` dominent les fichiers générés, mais `scratch` contient des preuves UI. Dix archives versionnées conservées. Aucun retrait sûr démontré parmi les doublons; `Delivery/App Store 2` reste à revoir. Les deux suppressions `.agents/skills` préexistantes et les modifications locales Continuity ont été préservées.
- Niveaux réutilisables ajoutés : `scripts/validate.sh quick|standard|full|release-preflight`; `quick` validé (diff + 162 tests SwiftPM). Le lot de migration, concurrence, diagnostics UI et documentation est poussé sur `codex/aevora-quality-continuity`.
## Toolchain développeur Aevora — 9 décembre 2026

Environnement Codex spécialisé configuré au niveau projet : dix skills Aevora et 21 skills tiers installés après audit de structure, scripts, compatibilité et licence; aucune configuration MCP, dépendance de site ou source applicative modifiée. Les routes de sélection et les limites sont documentées dans [DEVELOPER_TOOLCHAIN.md](DEVELOPER_TOOLCHAIN.md). Carte du code générable avec `python3 scripts/generate-codebase-map.py`. Vérification structurelle : 31 skills valides, dont dix personnalisés. Les suppressions locales antérieures sous `.agents/skills/` restent intactes.

## Renaissance visuelle — reprise du 9 décembre 2026

### Réalisé

- Build macOS de baseline réussi et suite SwiftPM 162/162; preview Focus rendue et examinée sur Mac/iPhone. La direction de production existante reprend les principes DS-004 : cadran 300°, palette bleue mesurée, préparation latérale Mac, action principale évidente.
- Corrigée localement la navigation du site aux largeurs ≤520 px : deux rangées, liens d’au moins 44 px de haut, état courant explicite et focus clavier visible. Cache CSS accueil/support mis à jour.
- Ajout du test reproductible `testCaptureVisualKitFocusStates()` et de trois captures iPhone 18 Pro/iOS 27.2 exécutées en anglais avec stockage isolé : Focus prêt, actif et suspendu, 1206×2622 PNG. Galerie HTML locale et inventaire JSON/Markdown avec hashes générés par `scripts/generate-visual-assets.py`.

### Reste à faire

- Inspecter le site dans un navigateur à 320, 390, 768, 1280 et 1440 px; contrôler les liens, le menu, clavier, console et captures avant/après. Le navigateur a refusé l’ouverture `file:`; aucune recette visuelle web n’est revendiquée.
- Revoir les écrans de production Focus, Tasks, History, Settings, onboarding, Menu Bar, Mini Player, widgets et Live Activities sur Mac/iPhone/iPad; valider layouts iPadOS en portrait/paysage et redimensionnement avec recettes adaptées.
- Produire les captures originales de l’application réellement exécutée et les kits Website, App Store, Press, plus galerie locale, sources reproductibles et inventaire d’assets. Les previews observées ne sont pas déclarées captures marketing.

La première série iPhone et la galerie sont maintenant présentes, mais ne constituent pas encore les séries iPad/Mac ni les compositions marketing finales. L’essai UI `My Mac` a échoué à initialiser l’automatisation; le résumé contradictoire du runner ne sert pas de preuve. Les captures Mac restent à obtenir avec un parcours Xcode valide.

Le site publié a été observé à 320 et 390 px : la navigation chevauche les liens, ce qui correspond au défaut visé par la correction CSS locale, encore absente de la version publiée. La navigation `file:` du site local reste refusée; ne pas servir ces fichiers sous localhost pour contourner ce refus. Les vues locales à 320/390/768/1280/1440 px, clavier et console restent à vérifier dans une surface autorisée.

Prochaine action exacte : faire examiner le site local dans une surface navigateur explicitement autorisée, valider la correction responsive aux cinq largeurs demandées et ses états clavier, puis poursuivre les previews par surface et les captures authentiques avant de produire les kits marketing.

Après les éditions, `node --check website/assets/site.js` et `git diff --check` réussissent. `./scripts/validate.sh quick` atteint le contrôle statique puis s’arrête sur une traduction allemande absente dans `Aevora/Localizable.xcstrings`. Ce catalogue, non modifié lors du statut de reprise et hors de mon lot, reste intact; provenance à établir avant réexécution.

### Complément de reprise — captures et intégration du site — 9 décembre 2026

- Trois captures iPad Air 13-inch (M4) / iPadOS 27.2 ont rejoint les trois captures iPhone 18 Pro / iOS 27.2. Le test XCTest identifie maintenant le simulateur et runtime depuis son environnement au lieu d’écrire sous un chemin iPhone fixe.
- La galerie/inventaire régénérés couvrent six originaux et une dérivation JPEG web. Chaque fichier original a un SHA-256, dimension, orientation, plateforme et indication de résolution App Store. La conversion iPhone 603 × 1311, ~93 Ko, est référencée dans le hero du site statique.
- Les dimensions acceptées ont été vérifiées dans la documentation App Store Connect Apple actuelle et consignées dans le kit. Les captures iPhone/iPad correspondent à une taille listée et sont sans canal alpha; aucun habillage final App Store n’est validé.
- Mac, autres surfaces natives, contenus Website/App Store/Press finalisés, site local en navigateur, audit accessibilité/performance web et livraison distante demeurent à faire.

Prochaine action exacte : obtenir le rendu visuel du site local dans une surface navigateur explicitement autorisée; créer ensuite des compositions de kits fondées sur les originaux iPhone/iPad et reprendre la capture Mac avec un runner Xcode UI fonctionnel.

### Couverture des vues principales — 9 décembre 2026

Le second test UI de capture `testCaptureVisualKitWorkspaceScreens()` a été exécuté et réussi séparément sur iPhone 18 Pro puis iPad Air 13-inch (M4), OS 27.2. La galerie compte maintenant douze originaux : Focus prêt/actif/suspendu et états de première utilisation Tasks, History et Settings pour chaque appareil. Les vues de première utilisation n’illustrent pas encore des données de démonstration métier et ne constituent pas les séries App Store finales. L’essai déclenché avec `My Mac` actif a expiré avant l’automatisation; après sélection explicite d’iPhone, les deux destinations mobiles ont réussi.

### Renaissance visuelle — production locale partielle, 9 décembre 2026

- Captures réelles par XCTest isolé : Focus prêt/actif/suspendu, Tasks, History et Settings sur iPhone 18 Pro et iPad Air 13-inch (M4), soit 12 PNG originaux.
- Série App Store composée et source Swift éditable : trois JPEG iPhone et trois iPad aux dimensions vérifiées; galerie et manifeste séparés, sans upload.
- Press & Launch : exports horizontale, carrée et verticale réalisés depuis l’original Focus-ready; empreintes documentées, brouillons pour revue propriétaire.
- Website Kit : hero de la page d’accueil branché sur une dérivation JPEG; le CSS du header mobile ≤520 px a été corrigé localement.
- À poursuivre : déverrouillage physique puis capture native du Mac; inspection navigateur autorisée du checkout local; tailles 320/390/768/1280/1440 px, clavier, console et performance; compositions desktop/iPad, données non vides et comparatifs avant/après; rapport indépendant et validation consolidée.
- La direction native existante a été inspectée en preview/captures, mais aucune refonte générale de vues Swift n’est établie dans cette passe. Ne pas revendiquer une renaissance complète de l’app avant une revue comparative qui justifie et valide tout ajustement produit.

- Complément QA du site : inspection Playwright locale autorisée terminée sur 320/390/768/1280/1440 px; aucune largeur excédentaire, liens de navigation 44 px jusqu’à 768 px, skip link clavier et FAQ vérifiés, aperçu web Focus démarré, console sans erreurs ni avertissements. Captures de contrôle temporaires sous `/private/tmp/`; le point navigateur est clos. Mesures de performance, tests sur appareil et déploiement restent hors validation.

- Mac : écran déverrouillé et fenêtre Focus inspectée dans CUA; aucun changement au compte iCloud. L’utilitaire de capture n’a produit aucun fichier (« could not create image from display »); la série Mac reste absente et l’avertissement de changement de compte empêche d’utiliser ce rendu comme marketing.
- Destination Xcode restaurée et relue : scheme Aevora, iPhone 18 Pro / iOS 27.2.

- Le contrôle Playwright couvre désormais accueil, Support et Privacy aux cinq largeurs; les trois pages n’ont pas de débordement ni erreur/avertissement console. Navigation clavier et FAQ exercées sur le parcours support. Revue de code SwiftUI Focus/Dial avec swiftui-accessibility-auditor sans défaut confirmé; recette VoiceOver réelle et Accessibility Inspector restent ouvertes.

- Mise à jour visible du site : le hero est recomposé autour des nouvelles captures authentiques iPad + iPhone. Les dérivations JPEG optimisées, leurs sources/hashes, le README et les manifestes de galerie sont raccordés. Rendu contrôlé sur 320/768/1440, mesures sur les cinq largeurs, images chargées et console sans erreur; aucun déploiement.

- Comparatifs avant/après Web créés et conservés pour 320 × 900 et 1440 × 900; before provient d’une archive read-only du HEAD initial, after du checkout courant. Ils documentent le défaut de nav mobile corrigé et le hero refait avec les captures authentiques iPad/iPhone.


- Clôture de la tentative Mac : permission Terminal accordée temporairement par l’utilisateur, puis désactivée et vérifiée après échec de `screencapture -x -w` (code 134, erreur `dispatch_source_create`). Aucun PNG Mac ni composition Mac marketing; aucune modification de compte iCloud. Le dossier temporaire vide est retiré.
- État de mission : livrables Website, App Store, Press & Launch, comparatifs et 12 captures simulées iPhone/iPad disponibles localement. Pas de refonte SwiftUI généralisée démontrée ni de captures Mac; les vues de Tasks/History restent des états initiaux. La validation `quick` conserve son échec de traduction allemande dans le diff préexistant du catalogue. Voir `VALIDATION.md` pour preuves et limites.


## Visual Renaissance — clôture de la passe locale — 9 décembre 2026

**Réalisé :** site et kits locaux raccordés à des visuels réels; comparatifs Web 320/1440 px; galerie/inventaire régénérés (14 captures); données synthétiques Tasks/History/Settings capturées sous XCTest isolé sur iPhone/iPad; correction de compression de la ligne History; validations finales quick, build macOS et contrôles syntaxiques réussis.

**Skills effectivement appliqués :** `aevora-design` et `swiftui-pro` pour la revue et la correction de ligne History; les skills Web/Playwright documentés dans les entrées précédentes pour le site; `swiftui-accessibility-auditor` pour la revue code Focus/Dial.

**À faire avant clôture globale :** conduire une comparaison et une harmonisation natives plus larges sur iPhone/iPad/Mac; produire et inspecter une capture Mac avec une méthode compatible sans élargir les permissions; valider sur matériel physique, VoiceOver et performances mesurées; consigner une revue indépendante complète. La capture macOS actuelle a échoué (code 134) et la permission Terminal est revenue à `off`. Aucun déploiement.


## Mise à jour Visual Renaissance — captures Mac et kit App Store — 9 décembre 2026

- Une capture Mac native a été obtenue par `AevoraUITests.testCaptureVisualKitFocusStates()` puis extraite de la pièce jointe XCTest dans `Delivery/Visual Renaissance/Original Captures/MacBook Pro/macOS 27.2.1/en/focus-ready.png`. Le PNG représente la seule fenêtre Aevora, en mode sombre, 1836 × 1532 px (918 × 766 pt à 2×). Il ne s’agit pas d’une capture du bureau. Les tests Mac ciblés de capture et d’action Start ont réussi séparément (1/1 chacun). L’accès Enregistrement de l’écran de Terminal est resté désactivé; aucun compte/réglage iCloud n’a été modifié.
- Les exports App Store iPhone/iPad ont été actualisés : Focus, Tasks avec trois tâches synthétiques, et History avec une session synthétique. Le renderer Swift a produit six JPEG puis la galerie/manifeste ont été régénérés; dimensions et chemins source sont consignés. Mac n’a pas de composition App Store, car la capture 1836 × 1532 n’est pas au ratio 16:10 listé par Apple (ex. 1280 × 800).
- `python3 scripts/generate-visual-assets.py` indexe 15 originaux; l’inventaire indique `Dark`, provenance `XCUIElement.screenshot(window)` et aucune correspondance App Store pour Mac. Le site et les kits restent locaux/non publiés.
- Restent ouverts : série de captures/compositions Mac aux dimensions App Store, complétion des visuels Website/Press et variantes localisées, comparaison/inspection native plus large, validation physique, VoiceOver réelle et profilage mesuré. Les captures iPhone/iPad sont simulées, et l’avertissement de changement de compte vu dans la session interactive Mac n’a pas été traité.


## Suite créative — Mac App Store et Press multi-appareil — 9 décembre 2026

Le générateur `render-mac-app-store.swift` produit une composition Mac 1280 × 800 px à partir du PNG réel de fenêtre XCTest (18×1532, 918×766 pt à 2×). La galerie App Store comporte maintenant 7 exports : trois iPhone, trois iPad et un Mac Focus. `render-press-kit.swift` compose le visuel horizontal 2400 × 1350 avec les captures authentiques Mac sombre, iPad et iPhone; les exports carré et vertical restent centrés sur iPhone. Les trois tailles presse sont conservées. Les rendus et galeries ont été régénérés, puis l’horizontal et le Mac App Store ont été inspectés visuellement.

La composition Mac d’App Store utilise la taille listée 1280 × 800, mais un seul état Mac Focus est actuellement disponible; la série Mac n’est pas encore narrative ou variée. Garder les copies en revue et aucune publication.


## Website Kit — captures authentiques intégrées au parcours — 9 décembre 2026

Les trois images de parcours auparavant visibles dans `website/index.html` ont été remplacées par les captures authentiques Focus Mac (fenêtre sombre), Tasks iPad (trois tâches synthétiques) et History iPad (une session synthétique). Le site utilise ainsi cinq exports JPEG liés au PNG source par `scripts/generate-website-assets.sh` et `scripts/generate-visual-assets.py`; l’inventaire contient leurs chemins et SHA-256. Les PNG originaux restent préservés. README Website Kit et textes alternatifs indiquent la plateforme et les données de démonstration. La section de parcours a été observée dans le navigateur local avec les slides Tasks et History visibles; les images se chargent. Le serveur loopback a été arrêté après l’inspection.

Le navigateur Playwright CLI n’est pas installé; l’inspection visuelle de cette passe a utilisé CUA sur le site statique local, autorisé auparavant par l’utilisateur. Les mesures détaillées multi-largeurs et tests clavier/console sont celles de la QA Playwright antérieure; le CSS n’a pas changé dans cette retouche.


## Captures Mac multi-surface — 9 décembre 2026

`testCaptureVisualKitWorkspaceScreens()` exécute maintenant également les flux macOS à partir du stockage synthétique isolé. Le premier essai Xcode échouait car le champ Task Title n’avait pas de libellé de champ sur macOS; le champ de la feuille y est sélectionné via `app.textFields.firstMatch`, et les entrées sont renaviguées par la sidebar. La seconde exécution MCP Xcode a réussi **1/1**. Le résultat `.xcresult` contient quatre pièces jointes dont les noms et dimensions sont validés, extraites par `extract-mac-ui-captures.py` vers les originaux Mac. La capture Settings de fenêtre dédiée fait 1640 × 1240 (820 × 620 pt); les autres font 1836 × 1532 (918 × 766 pt).

Le set Mac App Store contient désormais trois compositions Focus/Tasks/History en **1280 × 800**; la série complète App Store compte **9** exports. La galerie et son manifeste ont été reconstruits à partir des sources, et les compositions Tasks/History Mac ont été inspectées visuellement. La destination Xcode a été restaurée à iPhone 18 Pro / iOS 27.2.

### Fermeture de la revue visuelle locale — 9 décembre 2026

Le tableau Tasks Mac a reçu des minima de colonnes plus souples pour réduire la troncature dans les fenêtres compactes; le résumé sans estimation peut s’enrouler. Le test Workspace UI passe sur My Mac, iPhone 18 Pro et iPad Air 13-inch (M4), 1/1 par destination; `validate.sh quick` passe 162/162. Après extraction de la pièce jointe XCTest, la capture Mac Tasks et sa composition App Store ont été renouvelées et inspectées; une légère coupe supérieure du premier rang reste visible dans la capture et doit être revue en interaction. Les kits restent locaux. Restent hors preuve : recette physique, VoiceOver réelle, profilage Instruments et validation de service réel.
