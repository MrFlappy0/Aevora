# Aevora — Git, versionnement et livraison

## Consigne finale 3.2 (16) — push source uniquement

Le propriétaire confirme le push main, puis reprend lui-même le lancement Xcode Cloud. Pousser les sources configurées en 3.2 (16) sans tag testflight ni appel au script de release ; ne pas démarrer Default manuellement. L'autorisation précédente de déclenchement automatisé est remplacée par cette consigne. Next Build Number 16 a été vérifié ; résultats du run à relever après le lancement du propriétaire.

## Livraison 3.2 (16) — autorisée le 6 décembre 2026

Demande explicite : valider, pousser puis build 16 version 3.2. Canal existant Testeur Interne, workflow Default. Contrôle Safari direct après connexion du propriétaire : build Cloud 15 réussi, Next Build Number 16 ; Default actif, dernière modification 3 décembre 11:47. Main distant f1e303e intégré au candidat, preuves dans VALIDATION. Exécuter le préflight depuis main propre/synchronisé puis une seule fois `./scripts/release-testflight.sh --build 16 3.2 --confirm testflight-3.2-b16`. Aucun autre incrément automatique ; vérifier déclenchement/révision et résultat Cloud séparément. Pas de publication App Store ou déploiement CloudKit Production.

## Préparation 3.1

Canal autorisé pour cette mission : **Testeur Interne**, workflow existant **Default**. La cible est 3.1 (13). Contrôle Safari du 5 décembre 2026 : TestFlight iOS et macOS affichent 3.0 (12), Next Build Number 13, Default actif, déclencheur testflight-*, démarrage manuel main, Build/Test/Archive iOS et macOS, Test Required to Pass, post-actions internes Testeur Interne. La procédure 3.0 ci-dessous est historique. En 3.1, valider la continuité d’archive sur comptes mixtes ou la procédure de transition, puis appliquer le mécanisme de confirmation du script. Si le tag ne déclenche aucun run, vérifier le SHA et l’absence de run équivalent avant de lancer manuellement Default depuis la révision de release.

## Release 3.0 (12) — exécution autorisée, 3 décembre 2026

Confirmation directe du propriétaire : build 11 Xcode Cloud **Build iOS/macOS, Test macOS et Archive iOS/macOS réussis** ; seul échec Test iOS sur iPhone SE, corrigé et testé localement. Le correctif de lancement macOS `CI-003` est donc **validé dans Xcode Cloud sur le build 11**, selon cette confirmation humaine (pas une lecture API). **Next Build Number = 12** confirmé ; autorisation explicite TestFlight interne reçue.

Départ `main` propre et synchronisé sur `adada37617bbbfcd18812a553b9de030d85d73a1`. Préflight exact `./scripts/release-testflight.sh --dry-run --build 12 3.0` réussi. Exécution **une seule fois** de `./scripts/release-testflight.sh --build 12 3.0 --confirm testflight-3.0-b12` : contrôles Git/parité/886 clés et sept langues/signature réussis ; SwiftPM **146/146, 20 suites, 1,219 s**. Après bump, sandbox bloquant `.git/index.lock` ; reprise des seules étapes Git avec droits nécessaires, sans relancer le script ni les tests. Diff vérifié : uniquement les huit `CURRENT_PROJECT_VERSION` de 11 à 12 ; version 3.0 et signature conservées.

Commit release **`d6ca2ab2c0b1ddbf43bb11d5643fadd54f410bf1`**, tag annoté **`testflight-3.0-b12`**, objet **`918aa4cd9497dc486f057c9ddd397edf48cddd30`**. Push **atomique main + tag réussi**, SHA et cible du tag vérifiés sur origin ; arbre/index propres après release. Les deux cibles de tests restent actives (`skipped = NO`), archive Release ; obligations Cloud iPhone/iPad/Mac Required To Pass conservées selon configuration serveur confirmée. Aucune nouvelle suite Xcode ni recette physique revendiquée pour ce bump.

**Déclencheur transmis ; résultats Cloud build 12, traitement Apple, disponibilité et installation TestFlight interne encore non confirmés.** Validation Cloud du correctif iPhone SE restante. Réserves sur les warnings Apple `SwiftUI.InputAccessoryBar` conservées, six occurrences Cloud non rapprochées individuellement ; recettes physiques **R1–R7 ouvertes**. Aucun nouveau développement/audit, changement de workflow, lancement manuel additionnel, distribution externe automatique ni publication App Store. Trace documentaire sauvegardée séparément par commit/push ordinaire sans nouveau tag.

## Release corrective 3.0 (11) — 3 décembre 2026

Autorisation explicite du propriétaire : distribution TestFlight **interne** et Next Build Number Xcode Cloud **11** vérifié par lui. Départ propre/synchronisé sur `34622d38c77a0198dcb10e90b45bae2b205c56eb`. Les **30/30** contrôles CI/Release et le préflight `--dry-run --build 11 3.0` réussissent. La limite locale ad hoc persiste : sonde `os.openpty()` → `Errno 1 Operation not permitted`, sans nouvelle investigation ni nouvelle validation ad hoc revendiquée.

Exécution **unique** de `./scripts/release-testflight.sh --build 11 3.0 --confirm testflight-3.0-b11` réussie : SwiftPM **146/146**, 20 suites (1,159 s), commit `7c99cce61528680c3c46b2ce05c43ef4f9bba553`, tag annoté `testflight-3.0-b11` (objet `46707455e72352aeb2e70cc9c9f2e53ec2dcc2ea`), push **atomique** réussi et références distantes vérifiées. Seules les huit clés `CURRENT_PROJECT_VERSION` passent de 10 à 11 ; version commerciale 3.0, entitlements Release, signature et workflow inchangés. `testflight-3.0-b10` conserve son objet `8e1d7bbc5143e69bb6c2f9cddd65549675122dad` et sa cible `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae`.

**Statut : déclencheur de release transmis par tag ; succès Cloud et distribution effective non confirmés.** Aucun outil connecté ne fournit ici le statut authentifié du nouveau run/ASC. Les tests iPhone/iPad/Mac restent obligatoires selon le workflow confirmé par le propriétaire ; les deux cibles de tests sont toujours actives dans le scheme, archive Release. Les suites Xcode et Release signées du correctif restent les preuves locales précédentes, elles n’ont pas été relancées lors de ce bump seul. Attendre les résultats du nouveau run, les archives App Store Connect, le traitement puis la disponibilité et l’installation TestFlight interne. **CI-003 reste non définitivement validé.** Aucun lancement manuel, distribution externe ni publication App Store ; aucun second incrément.

## Point courant — hotfix build 10 (`CI-003`, 3 décembre 2026)

Le dépôt est désormais en **3.0 (10)** ; `testflight-3.0-b10` pointe historiquement vers `5a2eb26610f31baf7d0e1d9ae99e0fbbd8feb4ae` (objet tag `8e1d7bbc5143e69bb6c2f9cddd65549675122dad`). Les chiffres `2.0 (4)` et préparatifs ci-dessous sont historiques. Le run 10 a échoué au lancement des tests Mac ; correctif et preuves dans `VALIDATION.md` (`CI-003`). Un push ordinaire de ce hotfix ne crée aucun tag et ne déclenche pas le workflow selon les conditions serveur confirmées par le propriétaire.

**Proposition uniquement pour 3.0 (11)** : relire Next Build Number Cloud, maxima effectivement reçus ASC iOS/macOS et tags ; appliquer la formule ci-dessous, sans supposer que 11 est encore libre. Achever/relire les validations locales, en particulier la séquence ad hoc dans un terminal non restreint. Obtenir l’autorisation explicite du jalon, du numéro retenu et du canal interne `Testeur Interne`. Ensuite seulement préparer les huit valeurs, préflight `--dry-run --build <N> 3.0`, puis procédure de release autorisée. Exiger les tests iPhone/iPad/Mac Required To Pass, archives App Store Connect, inspection des signatures/profils/droits des archives, traitement ASC et installation iOS/macOS. Ne jamais déplacer `testflight-3.0-b10`. Aucun compteur, tag, lancement Cloud ni livraison modifiés par le hotfix.

Source de vérité permanente, **30 novembre 2026** (mise à jour préparation locale Phase 13 le **2 décembre 2026**, puis fusion `main` et vérifications serveur propriétaire le **3 décembre 2026**). Remplace les anciennes consignes d’auto-livraison à chaque changement majeur. Development et Milestone autorisent commits/push ordinaires après validation et contrôle des conséquences. **Release/TestFlight exige une autorisation explicite du jalon et du canal.** App Store et CloudKit Production exigent chacun leur propre autorisation. Aucun envoi TestFlight, aucun changement de version effectif ni aucun tag exécutés lors de cette préparation.

## Infrastructure existante et niveau de preuve

| Élément | Constat vérifié / provenance | Portée et limite |
| --- | --- | --- |
| Dépôt | `https://github.com/MrFlappy0/Aevora.git`, privé, branche par défaut main ; GitHub connecté confirme accès push/admin | Aucun token à documenter ni à versionner |
| Branches | `main` (reçoit en fast-forward `transform/quiet-sophistication` `ebd009cdb6fd80de0d4add05f0c3c7636272736d`, puis lot documentaire Phase 13 sur `main`) et branche de transformation `transform/quiet-sophistication` conservée à `ebd009cdb6fd80de0d4add05f0c3c7636272736d` | Lecture locale/distante, pas une garantie contre un push concurrent |
| Tags distants | `testflight-2.0` et `testflight-2.0-b2` → `f735a6d` ; `b3` → `d4ac1f6` ; `b4` → `d979e34` (commits déréférencés) | Tags annotés existants, aucun nouveau tag créé ici |
| Historique | `6ab62cd` configure auto-push/tag ; `f5d887c` ajoute script ; `d979e34` prépare `2.0 (4)` ; `ff89b4f` dernière référence documentaire pré-transformation | Un message de commit n’est pas une preuve de configuration serveur |
| Alias local | `.git/config` : `release = !./scripts/release-testflight.sh` | Local au clone, non transmis par Git ; autre clone : utiliser directement le script |
| Hook local | `.git/hooks/post-commit` : sur main, `git push origin main`, sortie masquée, échec non bloquant ; `AEVORA_SKIP_AUTOPUSH=1` le désactive ponctuellement | Local/non versionné ; succès de commit ne prouve pas succès de push ; neutraliser avant commit si déclencheurs inconnus |
| GitHub Actions | Aucun `.github/workflows` ni workflow Actions versionné au checkout examiné | Pas de deuxième CI à créer par défaut |
| Xcode Cloud manifest | `Aevora.xcodeproj/xcshareddata/xcodecloud/manifest.json` : IDs du produit et cible Aevora (`8006fe4f-...` / `2f4a4761-...`) | Aucun trigger/action/post-action/compteur ; ne décrit pas la configuration serveur. Association réelle à confirmer dans Xcode |
| Scheme partagé | `Aevora.xcodeproj/xcshareddata/xcschemes/Aevora.xcscheme` : app + extension via dépendances, cibles `AevoraTests` et `AevoraUITests` ; test/launch/analyze Debug, profile/archive Release | Pas de scheme de release séparé nécessaire ; aucune cible watchOS existante |
| CI locale versionnée | `ci_scripts/ci_post_clone.sh` contrôle l’égalité octet des deux `TimerSurfaceSnapshot.swift` puis échoue si divergence | Garde post-clone Xcode Cloud ; n’exécute pas SwiftPM sur serveur à lui seul |
| Script de release (`CI-002`) | `scripts/release-testflight.sh` durci : préflight bloquant (`main` obligatoire, worktree/index/untracked propres, parité `TimerSurfaceSnapshot.swift` + `AevoraDesignTokens.swift`, 5 `.xcstrings` × 7 langues, 8/8 versions/signature `pbxproj`, synchro `origin/main`, absence tag local/distant et monotonie `-bN`), `--dry-run` sans mutation, `--build <N>` optionnel, tests SwiftPM obligatoires en exécution réelle (`--with-tests` optionnel en `--dry-run`), `--with-xcode-tests` facultatif pour la seule suite macOS `My Mac`, confirmation explicite (`--confirm` / saisie exacte du tag), Conventional Commit `chore(release): prepare TestFlight ...`, tag annoté et `git push --atomic` | Testé sur 13 scénarios dans un dépôt temporaire isolé ; aucune distribution réelle ni modification serveur |
| Version locale | **Huit valeurs** `MARKETING_VERSION = 2.0` et **huit** `CURRENT_PROJECT_VERSION = 4` (Debug et Release des 4 cibles `Aevora`, `AevoraWidgets`, `AevoraTests`, `AevoraUITests`) | App multiplateforme : mêmes valeurs Mac/iOS ; App Intents inclus dans app/extension, aucun numéro indépendant |
| Signature / export / confidentialité | `CODE_SIGN_STYLE = Automatic`, équipe `C5W2TS5D3V`, droits par plateforme dans `Configuration/` (`Aevora.entitlements`, `Aevora-macOS.entitlements`, `AevoraWidgets.entitlements`, `AevoraWidgets-macOS.entitlements`), `ExportOptions-TestFlight.plist` (`app-store-connect`, `Production`, `automatic`, `uploadSymbols=true`), `PrivacyInfo.xcprivacy` app (`CA92.1` + `1C8F.1`) & widget (`1C8F.1`), `IPHONEOS_DEPLOYMENT_TARGET = 27.2`, `MACOSX_DEPLOYMENT_TARGET = 27.2` | Options d’export locales ≠ configuration Cloud distante. Export n’est pas upload ; aucun réglage modifié ici |
| Actifs widget & `WidgetBackground` | 16 modifications `AevoraWidgets/Assets.xcassets/` vérifiées et intégrées dans `f8e4963` (`chore(assets): finalize widget branding assets`) ; Option A appliquée (`054a389`) sur `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME` | Catalogue widget aligné octet pour octet sur `Aevora/Assets.xcassets/`, `0` warning Release, dépôt propre |
| Delivery | README et Verification.json versionnés, ZIP Development 1.0 (1) récupérable depuis Git | Archive historique seulement ; ne pas en faire le dossier des nouvelles releases ni ajouter de nouveaux binaires dans Git |
| CloudKit | Archive `PomodoroArchive` (zone par défaut, `pomodoro.organization.v1`), projection `AevoraActiveSession` (zone `AevoraActiveSessions-v1`, `payload` Bytes, index Queryable/Sortable, aucun GRANT public `_world`/`_icloud`/`_creator`) et `Users` ; schéma Production confirmé visuellement par le propriétaire le **3 décembre 2026** | Confirmation visuelle humaine ≠ validation complète du transport CloudKit entre deux appareils (`R1` / `TEST-003` ouverte) |

## Déclencheurs : historique, cible et contrôle serveur

**Historique documenté** dans VALIDATION/CURRENT_STATE précédents : ancien workflow `Default` avec Start Conditions **Tag Changes → Any Tag**, archive iOS **TestFlight Internal Testing Only**, post-action **TestFlight Internal Testing**.

**Confirmation visuelle humaine du propriétaire (3 décembre 2026 — non vérifiée par API serveur Apple)** : le propriétaire a inspecté visuellement Xcode Cloud et App Store Connect et confirmé les éléments suivants, sans autre workflow automatique actif sur branche ou PR :
- **Workflow Xcode Cloud (`Default`)** : actif, **Xcode `27.2 (27B52)`**, **`macOS Latest Release`**.
- **Déclencheurs (`Default`)** : déclenchement automatique sur `Tag Changes` (tags commençant par `testflight-` uniquement) et déclenchement manuel (`Manual Start`) limité à `main` ; **aucun** déclencheur automatique branche/PR visible.
- **Actions & Tests (`Default`)** : Build iOS et macOS ; Tests `Recommended iPhones`, `Recommended iPads` et `Mac` avec **`Required To Pass`** sur les deux actions de test et **`Use Scheme Settings`**.
- **Archive & Post-Actions (`Default`)** : Archive iOS et macOS (`Distribution Preparation = App Store Connect`) ; Post-Actions internes iOS et macOS vers le groupe **`Testeur Interne`** ; distribution externe volontairement manuelle.
- **App Store Connect (confirmation visuelle du 3 décembre 2026)** : plateformes iOS et macOS enregistrées dans la même fiche Aevora ; fiches App Store `1.0` encore en *Prepare for Submission* ; dernier build TestFlight iOS : **`2.0 (9)`** ; aucun build macOS spécifique actuellement disponible selon le propriétaire ; groupe interne : **`Testeur Interne`** ; groupe externe existant : **`Test external`** ; **Next Build Number Xcode Cloud : `10`**.

**Non vérifié directement par outils serveur Apple** : lecture API/CLI Xcode Cloud directe depuis le poste local, résultats des runs antérieurs `2.0 (9)` et disponibilité réelle d’un futur build `3.0 (10)` sur TestFlight iOS/macOS. GitHub connecté fournit métadonnées et refs ; il ne remplace pas App Store Connect. Aucune livraison TestFlight iOS ni macOS `3.0` n’est déclarée validée tant qu’un run réel autorisé n’a pas téléversé, traité et rendu disponible un build pour le groupe **`Testeur Interne`**.

**Cible retenue** : conserver ce seul workflow `Default` sans créer de pipeline concurrent ; déclenchement limité aux tags `testflight-` ou au lancement manuel autorisé sur `main`.

Contrôle manuel avant premier push sans preuve récente ou avant déclenchement d’une release :

1. Xcode → Integrate → Manage Workflows → produit Aevora → ouvrir **tous** les workflows actifs. Alternative : App Store Connect → Aevora → Xcode Cloud → Workflows.
2. Inspecter Start Conditions : Branch Changes (main/Any Branch), Pull Request Changes, Tag Changes, Schedule et Manual Start ; examiner filtres de fichiers aussi. Un workflow peut avoir plusieurs conditions.
3. Identifier ceux qui archivent et distribuent via post-action. Vérifier qu’un push documentaire sur la branche choisie n’est éligible à aucun de ces workflows. Ne pas se fier à `[skip ci]`, non configuré ici.
4. Vérifier actions de tests iOS/macOS nécessaires, scheme Aevora, destinations disponibles, Required To Pass, Archive iOS/macOS Release, Distribution Preparation App Store Connect et groupe de testeurs `Testeur Interne` ; relever date/nom/capture sans secret dans VALIDATION.
5. Si un push ordinaire pourrait distribuer : ne pas pousser. Faire approuver la correction des conditions du workflow existant ou une destination effectivement exclue.

Référence Apple : [Configuring start conditions](https://developer.apple.com/documentation/xcode/configuring-start-conditions), consulté via DocumentationSearch. Un lancement manuel d’un workflow distribuant constitue également une release et demande l’autorisation correspondante.

## Stratégie Git simple

- **main** : intégrations cohérentes validées, pas nécessairement déjà distribuées.
- **Transformation majeure** : `transform/quiet-sophistication`, créée depuis `main` à jour et arbre propre, après préservation de tout travail utilisateur. Petits lots vérifiés et poussés, intégration vers `main` à chaque jalon validé ; aucun besoin de branche develop permanente.
- **Milestone** : commit de fin de phase Conventional Commit avec ID de phase/tâches et SHA complet dans `TRANSFORMATION_PROGRESS.md`/`VALIDATION.md`. Aucun tag `testflight-*` ou `v*` « juste pour sauvegarder ».
- Ne pas changer de branche avec travail ambigu ; pas de stash/reset automatique pour rendre l’arbre propre. Aucun force push, rebase/amend d’un historique partagé, suppression de branche importante ou conflit masqué.

Conventional Commits : `feat(macOS): ...`, `fix(timer): ...`, `refactor(core): ...`, `perf(history): ...`, `test(core): ...`, `docs: ...`, `build: ...`, `chore(release): ...`. Le script `scripts/release-testflight.sh` génère désormais `chore(release): prepare TestFlight <version> (<build>)`.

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

En cas de fichiers tiers indexés, ne pas les embarquer : utiliser un `GIT_INDEX_FILE` temporaire initialisé depuis `HEAD` avec `AEVORA_SKIP_AUTOPUSH=1`, puis pousser explicitement vers la branche autorisée et comparer le SHA distant avec `git ls-remote`.

## Politique de versionnement & procédure sûre vers Aevora 3.0 (`VERSION-001`)

| Terme | Politique |
| --- | --- |
| Version commerciale | `MARKETING_VERSION` / `CFBundleShortVersionString` numérique ; **3.0 cible commerciale** ; aucun changement par commit |
| Build local de release | `CURRENT_PROJECT_VERSION` entier commun app/widget/tests (**8 clés identiques** dans `project.pbxproj`) ; incrément seulement à la préparation autorisée d’une distribution |
| Développement | Identifié par branche + SHA + tâches, pas de suffixe dans `MARKETING_VERSION` ; ni auto-bump ni upload par commit |
| Bêta / RC | Stade produit et notes TestFlight : « 3.0 Beta », puis « 3.0 RC » ; ne jamais écrire `3.0-beta` dans `MARKETING_VERSION` |
| Version distribuée | Version et **build réellement traités par Apple** (compteur `CI_BUILD_NUMBER` Xcode Cloud + archive + ASC iOS & macOS), pas simplement valeur locale du `pbxproj` |

Attention : **le compteur Xcode Cloud est distinct du build local**. Apple attribue un numéro incrémental (`CI_BUILD_NUMBER`) à chaque exécution et exige des builds strictement monotones (en particulier sur **macOS**, même entre versions commerciales différentes). **Important : `Next Build Number` dans Xcode Cloud représente le prochain numéro qui sera attribué (et non le dernier numéro consommé).** Référence Apple : [Setting the next build number for Xcode Cloud builds](https://developer.apple.com/documentation/xcode/setting-the-next-build-number-for-xcode-cloud-builds).

### Procédure sûre pour passer à Aevora 3.0 (réconciliée le 3 décembre 2026)

1. **Relever les 3 sources de compteurs réelles avant tout bump :**
   - **Local (`project.pbxproj`) :** lire les 8 clés (`2.0 (4)` actuellement) et le dernier tag `git ls-remote origin 'refs/tags/testflight-*'` (`testflight-2.0-b4` actuellement).
   - **Xcode Cloud (`CI_BUILD_NUMBER`) :** App Store Connect → Aevora → Xcode Cloud → *Settings / Build Number* → noter le *Next Build Number* courant (**`10`** relevé visuellement le 3 décembre 2026 : c’est le prochain numéro attribué, pas le dernier consommé).
   - **App Store Connect (iOS et macOS) :** App Store Connect → Aevora → TestFlight → relever le plus haut numéro de build déjà reçu/traité pour iOS (**`2.0 (9)`** le 3 décembre 2026) **et** pour macOS (**aucun build spécifique disponible** le 3 décembre 2026).
2. **Calculer un numéro `<N>` garanti libre et monotone (sans ajouter inutilement `1` au *Next Build Number*) :**
   - Choisir `<N> = max(next_CI_BUILD_NUMBER, max(build_local, max_ASC_iOS, max_ASC_macOS, max_tag_bN) + 1)`.
   - Application aux valeurs vérifiées le 3 décembre 2026 :
     - `next_CI_BUILD_NUMBER = 10`
     - `max(4, 9, 0, 4) + 1 = 10`
     - **`<N> = 10`** → version commerciale **`3.0`**, build cible **`10`**, tag prévu **`testflight-3.0-b10`** (sans modifier les compteurs Apple).
3. **Préparer sans distribuer puis vérifier avant autorisation :**
   - Une fois `main` propre, à jour et validée (sans index tiers bloquant), exécuter :
     ```sh
     ./scripts/release-testflight.sh --dry-run --build 10 3.0
     ```
   - Vérifier que les **8** clés `project.pbxproj`, la parité snapshot/tokens, les 7 langues et les tags distants passent à `[OK]` sans mutation.
   - Après autorisation explicite du jalon et du canal TestFlight interne (`Testeur Interne`), déclencher une seule fois :
     ```sh
     ./scripts/release-testflight.sh --build 10 3.0
     ```
     (ou `git release --build 10 3.0`). Lors de l’exécution via Xcode Cloud, consigner à la fois `CURRENT_PROJECT_VERSION = 10` dans le commit/tag et le `CI_BUILD_NUMBER` réellement embarqué dans l’archive finale.

## Résolution du warning `WidgetBackground` (Option A appliquée)

- **Origine exacte constatée :** `git status` montrait la suppression indexée par le propriétaire de `AevoraWidgets/Assets.xcassets/WidgetBackground.colorset/Contents.json` (`D`), tandis que les configurations `Debug` et `Release` de la cible `AevoraWidgets` dans `Aevora.xcodeproj/project.pbxproj` (lignes 398 et 774) conservaient l’ancien réglage `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME = WidgetBackground;` (rejeté comme obsolète par `UpdateTargetBuildSetting`).
- **Vérification d’absence de dépendance système :**
  - `AevoraWidgets` (`AevoraWidgets/AevoraWidgets.swift:510`, familles `[.systemSmall, .systemMedium]`) déclare déjà `.containerBackground(.fill.tertiary, for: .widget)`.
  - `AevoraLiveActivity` (`AevoraWidgets/AevoraLiveActivity.swift:14-15, 39`) utilise `.activityBackgroundTint(Color(.secondarySystemBackground))`, `.activitySystemActionForegroundColor(.primary)` et `.keylineTint(islandTint)`.
  - `AevoraFocusControl` (`AevoraWidgets/AevoraWidgets.swift:487-503`) repose sur le rendu système `ControlWidget`.
  - Aucune référence à `WidgetBackground` dans Swift, `Info.plist` ou les entitlements ; `WidgetBackground.colorset/Contents.json` dans `HEAD` était un espace réservé universel vide.
- **Correction et gel final (03/12/2026) :** suppression Option A de `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME = WidgetBackground;` dans `Aevora.xcodeproj/project.pbxproj` (`054a389`), puis intégration autorisée des **16 modifications `AevoraWidgets/Assets.xcassets/`** dans `f8e4963` (`chore(assets): finalize widget branding assets`) après vérification de parité octet-pour-octet avec `Aevora/Assets.xcassets/`, JSON, dimensions PNG et `BuildProject` (`0` erreur, `0` warning).

## Préflight `RELEASE-001` & Release — livraison explicitement autorisée

Préflight local vérifié et source gelée fonctionnellement pour `2.0 (4)`, fusionnée en fast-forward vers `main` (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) le 3 décembre 2026 :
- **Configuration Xcode & déploiement :** 4 cibles alignées (`2.0 (4)` sur 8 configurations), `IPHONEOS_DEPLOYMENT_TARGET = 27.2`, `MACOSX_DEPLOYMENT_TARGET = 27.2`.
- **Parité App / Extension :** `TimerSurfaceSnapshot.swift` (`ci_post_clone.sh`) et `AevoraDesignTokens.swift` identiques octet pour octet.
- **Entitlements & Export :** App Groups `group.com.theonoel.Aevora` et conteneur `iCloud.com.theonoel.Aevora` cohérents iOS/macOS (`App Sandbox` + `Calendar` + `User Selected Files` + `Network Client` macOS) ; `ExportOptions-TestFlight.plist` cible `app-store-connect` et `iCloudContainerEnvironment = Production`.
- **Confidentialité & exclusion Debug :** `PrivacyInfo.xcprivacy` présents et renseignés app + widget (`NSPrivacyTracking = false`) ; `#if DEBUG` exclut `DesignLab`, `AEVORA_ISOLATED_*` et `AEVORA_FAIL_SAVE_*` des binaires Release (`0` symbole/chaîne).
- **Prérequis serveur (confirmations visuelles humaines du 3 décembre 2026 vs validation réelle restante) :**
  - Schéma CloudKit Production (`PomodoroArchive`, `AevoraActiveSession` avec `payload` Bytes + index Queryable/Sortable + aucun GRANT public `_world`/`_icloud`/`_creator`, `Users`) confirmé visuellement par le propriétaire ; transport CloudKit bidirectionnel sur deux appareils (`R1` / `TEST-003`) restant à valider.
  - Workflow Xcode Cloud `Default` (`CI-001`) et compteurs App Store Connect (`VERSION-001` -> `Next Build Number = 10`, cible `3.0 (10)`) confirmés visuellement par le propriétaire ; premier run réel et vérification de disponibilité sur `Testeur Interne` restants.

```mermaid
flowchart TD
    Dev[Lot local et fusion FF main] --> Check[Builds, parité et suites complètes]
    Check --> ServerCheck[Contrôles visuels CI-001, VERSION-001, CloudKit]
    ServerCheck --> Guard{main propre et sans index tiers ?}
    Guard -->|Non| Hold[Bloqué par scripts/release-testflight.sh]
    Guard -->|Oui| Dry[release-testflight.sh --dry-run --build 10 3.0]
    Dry --> Approval{Autorisation explicite canal + saisie tag ?}
    Approval -->|Non| Stop[Aucune écriture ni push]
    Approval -->|Oui| CommitTag[Bump 8 clés pbxproj + Conventional Commit + tag]
    CommitTag --> Atomic[git push --atomic origin main refs/tags/testflight-3.0-b10]
    Atomic --> Cloud[Xcode Cloud tests puis archive signée]
    Cloud --> Upload[App Store Connect reçoit le build]
    Upload --> Process[Traitement Apple terminé]
    Process --> TF[TestFlight groupe Testeur Interne et installation vérifiés]
```

## Récupération après échec

| Incident | Réponse sûre |
| --- | --- |
| Préflight `--dry-run` bloqué | Lire la liste `[BLOQUÉ]`, corriger l’état (branche `main`, index tiers, parité, synchro `origin/main` ou `--build > max`) avant tout nouvel essai |
| Build/test échoué | Garder logs et code local ; corriger puis relancer checks concernés ; aucun push d’état non validé ni release |
| `git push --atomic` refusé | Grâce à `--atomic`, `origin` n’a subi **aucun push partiel** (`main` et `tag` tous deux refusés). Inspecter `git ls-remote origin`, diagnostiquer réseau/droits puis achever manuellement si autorisé ; ne pas relancer `git release` (qui incrémenterait une deuxième fois) |
| Script interrompu après bump/commit/tag | Le trap affiche l’état exact sans `reset` destructif ; examiner `git status`/`git log`/`git tag` et terminer ou nettoyer explicitement |
| Tag poussé, Cloud absent | Contrôler SCM/conditions/association manifeste/workflow ; lancement manuel du même SHA seulement si autorisé ; pas de tag factice pour tester |
| Tests CI ou archive échoués | Lire étape exacte et artefacts ; conserver preuve, réparer dans un nouveau commit ; nouveau build/tag de livraison après revalidation, aucun tag réécrit |
| Build Apple déjà reçu / numéro collision | Lire les numéros Cloud et Apple réels (`VERSION-001`) ; choisir `--build` supérieur, synchroniser séquence Mac/iOS ; ne pas réutiliser ni supprimer un build pour contourner |
| Signature/export refusé | Vérifier compte, équipe, profils app/extension et droits effectifs ; Organizer si trousseau CLI indisponible ; jamais retirer capacités ou produire ad hoc |
| CloudKit Production indisponible | Diagnostic séparé (`PomodoroArchive` + `AevoraActiveSession`), données locales conservées ; procédure `ICLOUD_PRODUCTION.md` et autorisation spécifique |
| Régression après distribution | Suspendre diffusion du build via action explicitement autorisée, analyser et préparer correctif validé avec nouveau build ; aucune restauration destructive des données ni réécriture Git |

## Suivi permanent et tâches restantes

Restent ouverts avant livraison interne puis publication publique :
- **CI-002 :** **Implémenté** (script durci et testé sur 13 scénarios isolés ; formule `Next Build Number` réconciliée dans la documentation).
- **CI-001 :** **En cours** — confirmation visuelle propriétaire enregistrée le **3 décembre 2026** (`Default`, Xcode `27.2 (27B52)`, `macOS Latest Release`, `testflight-*`, manuel `main`, aucun déclencheur branche/PR, tests `Recommended iPhones`/`Recommended iPads`/`Mac` `Required To Pass` + `Use Scheme Settings`, archive App Store Connect, post-actions `Testeur Interne`, externe manuel) ; vérification directe par API serveur non disponible localement et premier run réel restants.
- **VERSION-001 :** **En cours** — compteurs relevés visuellement le **3 décembre 2026** (`2.0 (4)` local, tag max `testflight-2.0-b4`, ASC iOS `2.0 (9)`, macOS aucun build disponible, `Next Build Number = 10` = prochain attribué -> cible **`3.0 (10)`**, **`testflight-3.0-b10`**) ; vérification du numéro réellement embarqué dans l’archive Xcode Cloud lors de la release autorisée restante.
- **RELEASE-001 / RELEASE-002 :** préparation locale auditée, gel fonctionnel acté (`054a389`, `f8e4963`) et fusion fast-forward vers `main` effectuée (`ebd009cdb6fd80de0d4add05f0c3c7636272736d`) ; préflight `--dry-run --build 10 3.0`, revue go/no-go, autorisation explicite du canal TestFlight interne (`Testeur Interne`), puis campagne physique `R1`–`R7` ([VALIDATION.md](VALIDATION.md)) avant toute publication App Store publique restants.
- **TESTFLIGHT-001 :** recette bout en bout autorisée (iOS et macOS vers `Testeur Interne`) à exécuter lors de la première distribution autorisée.
