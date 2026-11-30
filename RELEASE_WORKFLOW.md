# Aevora — Git, versionnement et livraison

Source de vérité permanente, **30 novembre 2026**. Remplace les anciennes consignes d’auto-livraison à chaque changement majeur. Development et Milestone autorisent commits/push ordinaires après validation et contrôle des conséquences. **Release/TestFlight exige une autorisation explicite du jalon et du canal.** App Store et CloudKit Production exigent chacun leur propre autorisation. Aucun envoi TestFlight pendant cette mission documentaire.

## Infrastructure existante et niveau de preuve

| Élément | Constat vérifié / provenance | Portée et limite |
| --- | --- | --- |
| Dépôt | `https://github.com/MrFlappy0/Aevora.git`, privé, branche par défaut main ; GitHub connecté confirme accès push/admin | Aucun token à documenter ni à versionner |
| Branches | `git branch -vv` et `git ls-remote origin` : main seule, HEAD distante `ff89b4f406f5628fffa273790f10c7f759ed7b2e` au début de mission | Lecture actuelle, pas une garantie contre un push concurrent |
| Tags distants | testflight-2.0 et testflight-2.0-b2 → f735a6d ; b3 → d4ac1f6 ; b4 → d979e34 (commits déréférencés) | Tags annotés existants, aucun nouveau tag créé ici |
| Historique | 6ab62cd configure auto-push/tag ; f5d887c ajoute script ; d979e34 prépare 2.0 (4) ; ff89b4f dernière référence documentaire | Un message de commit n’est pas une preuve de configuration serveur |
| Alias local | `.git/config` : `release = !./scripts/release-testflight.sh` | Local au clone, non transmis par Git ; autre clone : utiliser directement le script |
| Hook local | `.git/hooks/post-commit` : sur main, `git push origin main`, sortie masquée, échec non bloquant ; `AEVORA_SKIP_AUTOPUSH=1` le désactive ponctuellement | Local/non versionné ; succès de commit ne prouve pas succès de push ; neutraliser avant commit si déclencheurs inconnus |
| GitHub Actions | Aucun `.github/workflows` ni workflow Actions versionné au checkout examiné | Pas de deuxième CI à créer par défaut ; statut GitHub combiné de ff89b4f vide, ce qui ne prouve pas absence de checks Xcode Cloud |
| Xcode Cloud manifest | `Aevora.xcodeproj/xcshareddata/xcodecloud/manifest.json` : IDs du produit et cible Aevora | Aucun trigger/action/post-action/compteur ; ne décrit pas la configuration serveur. Présent avant reconstruction : association réelle à confirmer dans Xcode |
| Scheme partagé | `Aevora.xcscheme` : app+extension via dépendances, tests AevoraTests ; test/launch/analyze Debug, profile/archive Release | Pas de scheme de release séparé nécessaire ; pas de target Watch/UI Tests existante |
| CI locale versionnée | `ci_scripts/ci_post_clone.sh` contrôle l’égalité octet des deux TimerSurfaceSnapshot puis échoue si divergence | Pas de build/tests explicites dans ce script ; aucune garantie SwiftPM sur serveur |
| Script de release | `scripts/release-testflight.sh`, relu intégralement ; main propre obligatoire ; parité ; version facultative ; build +1 ; commit du projet ; tag annoté ; push main et tag | Ne lance ni tests locaux, ni archive locale, ni upload ; pas de vérification distante préalable du tag, push non atomique, commit historique non Conventional Commit |
| Version locale | Six valeurs MARKETING_VERSION = 2.0 et six CURRENT_PROJECT_VERSION = 4, configurations app/widget/tests | App multiplateforme : mêmes valeurs Mac/iOS ; App Intents inclus dans app/snapshot extension, aucun numéro indépendant |
| Signature/export | Automatic, équipe C5W2TS5D3V, droits par SDK ; export app-store-connect/Production/automatic/destination export, uploadSymbols vrai | Options d’export locales ≠ configuration Cloud distante. Export n’est pas upload ; aucun réglage modifié ici |
| Delivery | ZIP Development 1.0 (1), README et Verification.json déjà versionnés | Archive historique seulement ; ne pas en faire le dossier des nouvelles releases ni ajouter de nouveaux binaires dans Git |
| CloudKit | Archive historique et projection séparées ; ICLOUD_PRODUCTION et ACTIVE_SESSION_PROTOCOL préservés | Fonctionnement archive rapporté par utilisateur, convergence/projection signées ouvertes ; jamais déployer le schéma pour « réparer » un pipeline sans autorisation |

Infrastructure locale pertinente conservée sans nouveau script, hook ou pipeline. Pas de modification de version, de scheme, de signature ou de script durant cette mission.

## Déclencheurs : historique, cible et contrôle serveur

**Historique documenté** dans VALIDATION/CURRENT_STATE précédents : ancien workflow `Default` avec Start Conditions **Tag Changes → Any Tag**, archive iOS **TestFlight Internal Testing Only**, post-action **TestFlight Internal Testing**.

**Confirmation utilisateur (30 novembre 2026 — non vérifiée directement sur le serveur Apple)** : le propriétaire a configuré manuellement le workflow `Default` dans Xcode Cloud et confirmé que les modifications sont enregistrées sur App Store Connect sans autre workflow actif écoutant les changements de branche ou PR :
- **Déclencheurs (`Default`)** : `Tag Changes` (tags commençant par `testflight-` uniquement) et `Manual Start` (branche `main` uniquement) ; **aucun** déclencheur automatique par changement de branche (`main`, `transform/*`) ou pull request.
- **Actions (`Default`)** : Build iOS, Build macOS, Test iOS, Test macOS, Archive iOS, Archive macOS.
- **Configuration des tests** : Scheme `Aevora`, `Required To Pass`, `Use Scheme Settings`.
- **Distribution** : TestFlight Internal Testing iOS et TestFlight Internal Testing macOS, groupe de testeurs `Test`.

**Non vérifié directement par outils serveur Apple** : lecture API/Xcode Cloud directe des workflows actifs, compteurs `CI_BUILD_NUMBER`, résultats des builds b3/b4 et disponibilité réelle sur TestFlight iOS/macOS. GitHub connecté fournit métadonnées et refs ; il ne remplace pas App Store Connect. Aucune livraison TestFlight iOS ni macOS n’est déclarée validée tant qu’un run réel n’a pas téléversé, traité et rendu disponible un build pour le groupe `Test`.

**Cible retenue** : conserver ce seul workflow `Default` sans créer de pipeline concurrent ; déclenchement limité aux tags `testflight-` ou au lancement manuel autorisé sur `main`. Un éventuel workflow CI sans distribution se justifie uniquement si un besoin de vérification continue apparaît ; il ne fait pas partie des changements de cette mission.

Contrôle manuel avant premier push sans preuve récente :

1. Xcode → Integrate → Manage Workflows → produit Aevora → ouvrir **tous** les workflows actifs. Alternative : App Store Connect → Aevora → Xcode Cloud → Workflows.
2. Inspecter Start Conditions : Branch Changes (main/Any Branch), Pull Request Changes, Tag Changes, Schedule et Manual Start ; examiner filtres de fichiers aussi. Un workflow peut avoir plusieurs conditions.
3. Identifier ceux qui archivent et distribuent via post-action. Vérifier qu’un push documentaire sur la branche choisie n’est éligible à aucun de ces workflows. Ne pas se fier à `[skip ci]`, non configuré ici.
4. Vérifier actions de tests iOS/macOS nécessaires, scheme Aevora, destinations disponibles, Required To Pass, Archive iOS Release, Deployment Preparation interne et groupe de testeurs ; relever date/nom/capture sans secret dans VALIDATION.
5. Si un push ordinaire pourrait distribuer : ne pas pousser. Faire approuver la correction des conditions du workflow existant ou une destination effectivement exclue. Créer une branche sans connaître les triggers Any Branch ne rend pas le push sûr.

Les conditions de démarrage sont une configuration serveur. Apple distingue branche, PR, tags, horaires et lancement manuel : [Configuring start conditions](https://developer.apple.com/documentation/xcode/configuring-start-conditions), consulté via DocumentationSearch le 30/11/2026. Un lancement manuel d’un workflow distribuant constitue également une release et demande l’autorisation correspondante.

## Stratégie Git simple

- **main** : intégrations cohérentes validées, pas nécessairement déjà distribuées. Documentation courante sur main ; aucun changement de branche dans l’arbre sale de cette mission.
- **Transformation majeure** : prochaine mission de code sur `transform/quiet-sophistication`, créée depuis main à jour et arbre propre, après préservation de tout travail utilisateur. Petits lots vérifiés et poussés, intégration vers main à chaque phase validée ; aucun besoin de branche develop permanente. Une PR est utile pour la revue du diff, sans obligation de multiplier les PR.
- Branches courtes `fix/<sujet>` ou `feat/<sujet>` facultatives si elles isolent réellement une évolution. Pas de branche release permanente actuellement ; une branche de stabilisation ne se justifie que si maintenance et nouvelle version doivent coexister.
- **Milestone** : commit de fin de phase Conventional Commit avec ID de phase/tâches et SHA complet dans TRANSFORMATION_PROGRESS/VALIDATION. Éventuelle milestone GitHub sans effet Git ; aucun tag tant que Any Tag n’est pas exclu côté livraison. Pas de tag `v*` « juste pour sauvegarder ».
- Ne pas changer de branche avec travail ambigu ; pas de stash/reset automatique pour rendre l’arbre propre. Aucun force push, rebase/amend d’un historique partagé, suppression de branche importante ou conflit masqué.

Conventional Commits : `feat(macOS): ...`, `fix(timer): ...`, `refactor(core): ...`, `perf(history): ...`, `test(core): ...`, `docs: ...`, `build: ...`, `chore(release): ...`. Ensemble fonctionnel cohérent ; pas de commit par détail mineur, ni mélange moteur/UI/pipeline. Le script produit encore `Release TestFlight ...` : exception héritée documentée ; correction ciblée dans CI-002 avant prochaine utilisation, sans réécrire les anciens messages.

## Development — procédure ordinaire autorisée

```sh
git status --short
git diff --stat
git diff
git diff --cached
git branch -vv
git ls-remote origin refs/heads/main
git diff --check
```

Lire aussi fichiers non suivis et hooks/alias avant mutation. Identifier ce qui appartient au lot et au propriétaire. Vérifier secrets/données/certificats/tokens, caches, DerivedData, archives temporaires ; ne jamais afficher des secrets pour prouver leur absence. Aucun `git add .`. Docs seules : cohérence/liens/projet ; code : BuildProject et tests/parcours pertinents selon AGENTS, sans prétendre exécuter des cas non lancés.

Exemple de lot documentaire simple, **uniquement si aucun fichier tiers n’est déjà indexé** et conséquences push vérifiées :

```sh
git add -- AGENTS.md RELEASE_WORKFLOW.md
git diff --cached --check
git diff --cached --stat
AEVORA_SKIP_AUTOPUSH=1 git commit -m "docs: clarify Aevora release workflow"
git push origin HEAD:refs/heads/main
git rev-parse HEAD
git ls-remote origin refs/heads/main
```

Sur branche de développement, utiliser explicitement sa destination, jamais HEAD:main par réflexe. Comparer les SHA après push ; hook non bloquant ou exit 0 d’un outil n’est pas une preuve de synchro. En cas de fichiers tiers indexés, ne pas les embarquer : index temporaire contrôlé ou sélection de hunks, puis restaurer seulement les entrées de son lot sans toucher à celles de l’utilisateur. Éviter `git commit --only project.pbxproj` si son worktree mélange références utilisateur et agent : cette option prend le contenu du fichier, pas seulement le hunk choisi.

## Milestone — point stable sans distribution

1. Relire critères d’acceptation et dépendances du lot ; tests réellement exécutés, captures/parcours/matériel nécessaires, 25 invariants préservés.
2. Actualiser tâche ROADMAP, preuves VALIDATION, reprise TRANSFORMATION_PROGRESS et CURRENT_STATE si livré fonctionnellement. Implémenté ≠ Validé ; validation matérielle restante explicite.
3. Commit cohérent, push de branche vérifié sans déclencheur de distribution, SHA de stabilité et périmètre inscrits dans le suivi. Merge vers main après revue et contrôle des triggers de destination.
4. Aucun incrément de version/build et aucun TestFlight requis pour une fin de phase interne. Une release est une décision distincte explicitement autorisée.

## Politique de versionnement

| Terme | Politique |
| --- | --- |
| Version commerciale | MARKETING_VERSION/CFBundleShortVersionString numérique ; 2.x pour améliorations intermédiaires, **3.0 cible proposée** pour transformation si périmètre confirmé ; pas de changement par commit |
| Build local de release | CURRENT_PROJECT_VERSION entier commun app/widget ; incrément seulement préparation d’une distribution, toutes configurations cohérentes. Ne jamais réutiliser un couple déjà reçu par Apple |
| Développement | Identifié par branche + SHA + tâches, pas suffixe dans MARKETING_VERSION ; ni auto-bump ni upload par commit |
| Milestone | SHA stable + phase et preuves, sans nouveau numéro ni tag par défaut |
| Bêta / RC | Stade produit et notes TestFlight : « 3.0 Beta », puis « 3.0 RC », avec nouveaux builds ; ne pas écrire `3.0-beta` dans MARKETING_VERSION |
| Version distribuée | Version et **build réellement traités par Apple**, canal, SHA/tag, exécution CI et date, pas simplement valeur du pbxproj |

Attention : **compteur Xcode Cloud distinct du build local**. Apple attribue un numéro incrémental à chaque exécution et utilise ce numéro pour les builds distribués par Cloud. Un tag `testflight-3.0-b5` identifie la préparation locale ; il ne prouve pas que TestFlight affichera `(5)`. Vérifier la correspondance tag/SHA → CI_BUILD_NUMBER/URL → version/build de l’archive → TestFlight et consigner les deux numéros. Le compteur serveur et d’éventuels overrides ne sont pas vérifiés ici. [Setting the next build number for Xcode Cloud builds](https://developer.apple.com/documentation/xcode/setting-the-next-build-number-for-xcode-cloud-builds), consulté via DocumentationSearch le 30/11.

Pour macOS, les builds doivent augmenter entre versions commerciales également ; fixer une séquence monotone suffisante après lecture des builds déjà reçus. Avant toute release, vérifier App Store Connect et le compteur Cloud ; éviter collisions entre Organizer manuel et Cloud. Ne pas modifier un compteur serveur pendant cette mission. App/widget embarqués doivent avoir des versions cohérentes dans l’archive finale. AevoraTests n’est pas une app distribuée, mais ses valeurs actuelles sont alignées par le script. Intents/Siri ne créent pas de version autonome et leurs identifiants de compatibilité restent stables.

## Release — livraison explicitement autorisée

```mermaid
flowchart TD
    Dev[Lot local et revue du diff] --> Check[Builds et tests pertinents]
    Check --> Docs[Preuves et documentation]
    Docs --> Commit[Commit sélectionné]
    Commit --> Guard{Push sans distribution vérifié ?}
    Guard -->|Oui| Push[Push branche et comparaison SHA]
    Guard -->|Non ou inconnu| Hold[Conserver local et contrôler le serveur]
    Push --> Milestone[Milestone stable sans tag]
    Milestone --> Approval{Release et canal autorisés ?}
    Approval -->|Non| Next[Lot de développement suivant]
    Approval -->|Oui| Full[Builds Mac et iOS, suites et recette release]
    Full --> Version[Version, build et capacité signée vérifiés]
    Version --> Tag[Script existant, tag testflight autorisé]
    Tag --> Cloud[Xcode Cloud, tests bloquants puis archive signée]
    Cloud --> Upload[App Store Connect reçoit le build]
    Upload --> Process[Traitement Apple terminé]
    Process --> TF[TestFlight groupe et installation vérifiés]
```

Préflight obligatoire : builds Mac et iOS ; tests Xcode complets des destinations pertinentes + SwiftPM et parité ; pas de régression bloquante ; 25 invariants, stockage historique/migrations, sept langues, widgets/extension/Intents, entitlements/App Groups/CloudKit réellement disponibles, manifestes de confidentialité, archive/signature et canal. Tests simulés ne valident pas permissions Calendrier, livraison notifications, transport CloudKit ou commandes sur appareil verrouillé. Exigences détaillées : VALIDATION et RELEASE-001/002 dans ROADMAP.

Après autorisation et contrôles serveur, main propre et stable, sans changements utilisateur à masquer :

```sh
git ls-remote origin 'refs/tags/testflight-*' refs/heads/main
./scripts/release-testflight.sh --dry-run 3.0
# Après revue de l’aperçu et autorisation du jalon :
git release 3.0
# Si alias absent dans ce clone :
# ./scripts/release-testflight.sh 3.0
```

**Ne lancer qu’une seule** des deux variantes exécutantes. `git release` sans version garde la version commerciale et augmente le build local. `--dry-run` vérifie/parité et calcule mais n’écrit ni ne pousse ; l’arbre propre n’est pas exigé en dry-run, ce n’est donc pas une validation de disponibilité à livrer. Ne jamais créer deux tags parce qu’une exécution Cloud tarde.

Le script actuel pousse main et un tag ensemble sans `--atomic` ; une réussite partielle reste possible. Il ne vérifie pas le remote avant calcul ni les builds/tests ; ces gardes restent dans la procédure jusqu’au lot CI-002. Pas d’exécution du script de release dans cette mission.

### Suivre et prouver la livraison

1. Vérifier `git ls-remote origin refs/heads/main 'refs/tags/testflight-3.0-bN*'` avec le **vrai** N de l’aperçu ; comparer tag déréférencé et commit préparé. Le push transmet un déclencheur, pas un résultat de build.
2. Xcode → Report Navigator → Cloud, ou App Store Connect → Aevora → Xcode Cloud : ouvrir l’exécution du tag/SHA exact. Noter URL, numéro Cloud, OS/Xcode, tests réussis et archive. Si pas de run, contrôler trigger, association SCM et état workflow.
3. Examiner archive app+extension, versions réellement produites, droits/profils/dSYM/privacy ; vérifier la post-action et l’absence d’échec d’upload.
4. App Store Connect → Aevora → TestFlight → plateforme **iOS** : build reçu, traitement terminé, exigences de conformité/export renseignées, accès du groupe interne ; noter version/build réels et date. Ne pas confondre reçu, traité et disponible.
5. Installer la mise à jour depuis TestFlight sans désinstaller, vérifier données et parcours affectés. Consigner résultat et limites dans VALIDATION/CURRENT_STATE et suivi. Une bêta interne n’autorise ni test externe ni soumission publique.

### macOS et alternative Organizer

Le code, les versions et la validation locale couvrent Mac et iOS. Selon la **confirmation utilisateur du 30/11/2026** (non vérifiée directement sur serveur), le workflow `Default` inclut désormais **Build macOS**, **Test macOS**, **Archive macOS** et **TestFlight Internal Testing macOS** (groupe `Test`). Toutefois, ni un build Mac local réussi, ni l’option `app-store-connect`, ni une confirmation de réglage workflow ne prouvent une archive Mac distribuée ou une livraison TestFlight effective : tant qu’aucun run réel n’a été uploadé, traité par Apple et installé via TestFlight sur Mac et iOS, la distribution sur les deux plateformes reste **configurée côté utilisateur, non prouvée en livraison**.

Organizer reste le secours existant : archive iOS/macOS Release signée → Distribute App → TestFlight Internal Testing Only → vérifier profils/entitlements Production et version unique → upload → traitement/groupe/installation. `Configuration/ExportOptions-TestFlight.plist` prépare un export, pas un téléversement à lui seul. Les erreurs shell `No Accounts`/trousseau historiques n’annulent pas l’upload Organizer 1.0 (1) confirmé par utilisateur le 29/11 à 16:19 ; il ne prouve pas le build 4.

## Récupération après échec

| Incident | Réponse sûre |
| --- | --- |
| Build/test échoué | Garder logs et code local ; corriger puis relancer checks concernés ; aucun push d’état non validé ni release |
| Commit réussi, push refusé | Hook désactivé ne signifie pas sauvegarde distante ; lire erreur, `git ls-remote`, fetch ciblé et comparer ; pas de force push, ni rebase automatique du travail utilisateur |
| Push réseau incertain | Vérifier refs distantes avant tout réessai ; renvoyer uniquement la référence manquante et autorisée, pas `--tags` |
| Script interrompu après bump/commit/tag | Examiner status/log/versions/refs locales et distantes ; pas de deuxième bump automatique, pas de reset/tag déplacé ; finir seulement les étapes manquantes sous l’autorisation de release existante |
| Tag poussé, Cloud absent | Contrôler SCM/conditions/association manifeste/workflow ; lancement manuel du même SHA seulement si autorisé ; pas de tag factice pour tester |
| Tests CI ou archive échoués | Lire étape exacte et artefacts ; conserver preuve, réparer dans un nouveau commit ; nouveau build/tag de livraison après revalidation, aucun tag réécrit |
| Build Apple déjà reçu / numéro collision | Lire les numéros Cloud et Apple réels ; choisir un nouveau build, synchroniser séquence Mac/iOS ; ne pas réutiliser ni supprimer un build pour contourner |
| Signature/export refusé | Vérifier compte, équipe, profils app/extension et droits effectifs ; Organizer si trousseau CLI indisponible ; jamais retirer capacités ou produire ad hoc |
| CloudKit Production indisponible | Diagnostic séparé, données locales conservées ; procédure ICLOUD_PRODUCTION et autorisation spécifique ; ne pas reset conteneur/magasin |
| Régression après distribution | Suspendre diffusion du build via action explicitement autorisée, analyser et préparer correctif validé avec nouveau build ; aucune restauration destructive des données ni réécriture Git |

## Suivi permanent et tâches restantes

À chaque fin de lot, noter branche/SHA, fichiers sélectionnés/exclus, checks, éventuelle preuve de sécurité des triggers et résultat du push ; à chaque release ajouter tag, version/build local, numéro Cloud, URL/run et état Apple réel. Ne pas inscrire « livré » sans preuve de disponibilité. Source des états courants : CURRENT_STATE ; journal : VALIDATION ; reprise : TRANSFORMATION_PROGRESS.

Restent ouverts : **CI-001** confirmation utilisateur enregistrée (`Default` `testflight-*` + manuel `main`, sans déclencheur branche/PR), inspection serveur directe et premier run restants ; **CI-002** durcissement ciblé du script hérité (Conventional Commit, refs distantes et stratégie de push partiel) ; **VERSION-001** correspondance compteur local/Cloud/Apple ; **TESTFLIGHT-001** recette bout en bout autorisée (iOS et macOS), y compris incident. **GIT-001** validé sur son périmètre Phase 01 (`main` synchronisée sans tag à `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe`, branche `transform/quiet-sophistication` créée depuis un arbre propre). Ces autres tâches ne sont pas Validé parce que la procédure est écrite ou confirmée manuellement.
