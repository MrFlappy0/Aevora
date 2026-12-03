# Aevora — Git, versionnement et livraison

Source de vérité permanente, **30 novembre 2026** (mise à jour préparation locale Phase 13 le **2 décembre 2026**). Remplace les anciennes consignes d’auto-livraison à chaque changement majeur. Development et Milestone autorisent commits/push ordinaires après validation et contrôle des conséquences. **Release/TestFlight exige une autorisation explicite du jalon et du canal.** App Store et CloudKit Production exigent chacun leur propre autorisation. Aucun envoi TestFlight pendant cette mission de préparation locale.

## Infrastructure existante et niveau de preuve

| Élément | Constat vérifié / provenance | Portée et limite |
| --- | --- | --- |
| Dépôt | `https://github.com/MrFlappy0/Aevora.git`, privé, branche par défaut main ; GitHub connecté confirme accès push/admin | Aucun token à documenter ni à versionner |
| Branches | `main` (dernière synchro documentée `cbc0e70d63a003d6c0f3653e327f2f0b7ecf81fe`) et branche de transformation `transform/quiet-sophistication` (base Phase 12 `2c9bdc6bd6ff10177d2b41951bd129af46ca2952`) | Lecture locale/distante, pas une garantie contre un push concurrent |
| Tags distants | `testflight-2.0` et `testflight-2.0-b2` → `f735a6d` ; `b3` → `d4ac1f6` ; `b4` → `d979e34` (commits déréférencés) | Tags annotés existants, aucun nouveau tag créé ici |
| Historique | `6ab62cd` configure auto-push/tag ; `f5d887c` ajoute script ; `d979e34` prépare `2.0 (4)` ; `ff89b4f` dernière référence documentaire pré-transformation | Un message de commit n’est pas une preuve de configuration serveur |
| Alias local | `.git/config` : `release = !./scripts/release-testflight.sh` | Local au clone, non transmis par Git ; autre clone : utiliser directement le script |
| Hook local | `.git/hooks/post-commit` : sur main, `git push origin main`, sortie masquée, échec non bloquant ; `AEVORA_SKIP_AUTOPUSH=1` le désactive ponctuellement | Local/non versionné ; succès de commit ne prouve pas succès de push ; neutraliser avant commit si déclencheurs inconnus |
| GitHub Actions | Aucun `.github/workflows` ni workflow Actions versionné au checkout examiné | Pas de deuxième CI à créer par défaut |
| Xcode Cloud manifest | `Aevora.xcodeproj/xcshareddata/xcodecloud/manifest.json` : IDs du produit et cible Aevora (`8006fe4f-...` / `2f4a4761-...`) | Aucun trigger/action/post-action/compteur ; ne décrit pas la configuration serveur. Association réelle à confirmer dans Xcode |
| Scheme partagé | `Aevora.xcodeproj/xcshareddata/xcschemes/Aevora.xcscheme` : app + extension via dépendances, cibles `AevoraTests` et `AevoraUITests` ; test/launch/analyze Debug, profile/archive Release | Pas de scheme de release séparé nécessaire ; aucune cible watchOS existante |
| CI locale versionnée | `ci_scripts/ci_post_clone.sh` contrôle l’égalité octet des deux `TimerSurfaceSnapshot.swift` puis échoue si divergence | Garde post-clone Xcode Cloud ; n’exécute pas SwiftPM sur serveur à lui seul |
| Script de release (`CI-002`) | `scripts/release-testflight.sh` durci : préflight bloquant (`main` obligatoire, worktree/index/untracked propres, parité `TimerSurfaceSnapshot.swift` + `AevoraDesignTokens.swift`, 5 `.xcstrings` × 7 langues, 8/8 versions/signature `pbxproj`, synchro `origin/main`, absence tag local/distant et monotonie `-bN`), `--dry-run` sans mutation, `--build <N>` optionnel, tests SwiftPM obligatoires en exécution réelle (`--with-tests` optionnel en `--dry-run`, `--with-xcode-tests` facultatif), confirmation explicite (`--confirm` / saisie exacte du tag), Conventional Commit `chore(release): prepare TestFlight ...`, tag annoté et `git push --atomic` | Testé sur 13 scénarios dans un dépôt temporaire isolé ; aucune distribution réelle ni modification serveur |
| Version locale | **Huit valeurs** `MARKETING_VERSION = 2.0` et **huit** `CURRENT_PROJECT_VERSION = 4` (Debug et Release des 4 cibles `Aevora`, `AevoraWidgets`, `AevoraTests`, `AevoraUITests`) | App multiplateforme : mêmes valeurs Mac/iOS ; App Intents inclus dans app/extension, aucun numéro indépendant |
| Signature / export / confidentialité | `CODE_SIGN_STYLE = Automatic`, équipe `C5W2TS5D3V`, droits par plateforme dans `Configuration/` (`Aevora.entitlements`, `Aevora-macOS.entitlements`, `AevoraWidgets.entitlements`, `AevoraWidgets-macOS.entitlements`), `ExportOptions-TestFlight.plist` (`app-store-connect`, `Production`, `automatic`, `uploadSymbols=true`), `PrivacyInfo.xcprivacy` app (`CA92.1` + `1C8F.1`) & widget (`1C8F.1`), `IPHONEOS_DEPLOYMENT_TARGET = 27.2`, `MACOSX_DEPLOYMENT_TARGET = 27.2` | Options d’export locales ≠ configuration Cloud distante. Export n’est pas upload ; aucun réglage modifié ici |
| Actifs widget & `WidgetBackground` | 16 modifications utilisateur indexées dans `AevoraWidgets/Assets.xcassets/` préservées à l’identique ; suppression indexée de `WidgetBackground.colorset` et suppression Option A de `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME` (`Debug`/`Release` de `AevoraWidgets`) | Warning `WidgetBackground` éliminé (`0` warning Release iOS & macOS) sans modifier ni commiter les 16 actifs utilisateur indexés |
| Delivery | ZIP Development 1.0 (1), README et Verification.json déjà versionnés | Archive historique seulement ; ne pas en faire le dossier des nouvelles releases ni ajouter de nouveaux binaires dans Git |
| CloudKit | Archive `PomodoroArchive` (zone par défaut, `pomodoro.organization.v1`) et projection `AevoraActiveSession` (zone `AevoraActiveSessions-v1`) ; `ICLOUD_PRODUCTION.md` et `ACTIVE_SESSION_PROTOCOL.md` préservés | Schéma Production et convergence/projection signées à vérifier avant diffusion ; jamais déployer le schéma sans autorisation |

## Déclencheurs : historique, cible et contrôle serveur

**Historique documenté** dans VALIDATION/CURRENT_STATE précédents : ancien workflow `Default` avec Start Conditions **Tag Changes → Any Tag**, archive iOS **TestFlight Internal Testing Only**, post-action **TestFlight Internal Testing**.

**Confirmation utilisateur (30 novembre 2026 — non vérifiée directement sur le serveur Apple)** : le propriétaire a configuré manuellement le workflow `Default` dans Xcode Cloud et confirmé que les modifications sont enregistrées sur App Store Connect sans autre workflow actif écoutant les changements de branche ou PR :
- **Déclencheurs (`Default`)** : `Tag Changes` (tags commençant par `testflight-` uniquement) et `Manual Start` (branche `main` uniquement) ; **aucun** déclencheur automatique par changement de branche (`main`, `transform/*`) ou pull request.
- **Actions (`Default`)** : Build iOS, Build macOS, Test iOS, Test macOS, Archive iOS, Archive macOS.
- **Configuration des tests** : Scheme `Aevora`, `Required To Pass`, `Use Scheme Settings`.
- **Distribution** : TestFlight Internal Testing iOS et TestFlight Internal Testing macOS, groupe de testeurs `Test`.

**Non vérifié directement par outils serveur Apple** : lecture API/Xcode Cloud directe des workflows actifs, compteurs `CI_BUILD_NUMBER`, résultats des builds b3/b4 et disponibilité réelle sur TestFlight iOS/macOS. GitHub connecté fournit métadonnées et refs ; il ne remplace pas App Store Connect. Aucune livraison TestFlight iOS ni macOS n’est déclarée validée tant qu’un run réel n’a pas téléversé, traité et rendu disponible un build pour le groupe `Test`.

**Cible retenue** : conserver ce seul workflow `Default` sans créer de pipeline concurrent ; déclenchement limité aux tags `testflight-` ou au lancement manuel autorisé sur `main`.

Contrôle manuel avant premier push sans preuve récente ou avant déclenchement d’une release :

1. Xcode → Integrate → Manage Workflows → produit Aevora → ouvrir **tous** les workflows actifs. Alternative : App Store Connect → Aevora → Xcode Cloud → Workflows.
2. Inspecter Start Conditions : Branch Changes (main/Any Branch), Pull Request Changes, Tag Changes, Schedule et Manual Start ; examiner filtres de fichiers aussi. Un workflow peut avoir plusieurs conditions.
3. Identifier ceux qui archivent et distribuent via post-action. Vérifier qu’un push documentaire sur la branche choisie n’est éligible à aucun de ces workflows. Ne pas se fier à `[skip ci]`, non configuré ici.
4. Vérifier actions de tests iOS/macOS nécessaires, scheme Aevora, destinations disponibles, Required To Pass, Archive iOS/macOS Release, Deployment Preparation interne et groupe de testeurs `Test` ; relever date/nom/capture sans secret dans VALIDATION.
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

En cas de fichiers tiers indexés (tels que les **16 modifications widget utilisateur** dans `AevoraWidgets/Assets.xcassets/`), ne pas les embarquer : utiliser un `GIT_INDEX_FILE` temporaire initialisé depuis `HEAD` avec `AEVORA_SKIP_AUTOPUSH=1`, puis pousser explicitement vers `origin/transform/quiet-sophistication` (jamais vers `main` par réflexe) et comparer le SHA distant avec `git ls-remote`.

## Politique de versionnement & procédure sûre vers Aevora 3.0 (`VERSION-001`)

| Terme | Politique |
| --- | --- |
| Version commerciale | `MARKETING_VERSION` / `CFBundleShortVersionString` numérique ; **3.0 cible commerciale** ; aucun changement par commit |
| Build local de release | `CURRENT_PROJECT_VERSION` entier commun app/widget/tests (**8 clés identiques** dans `project.pbxproj`) ; incrément seulement à la préparation autorisée d’une distribution |
| Développement | Identifié par branche + SHA + tâches, pas de suffixe dans `MARKETING_VERSION` ; ni auto-bump ni upload par commit |
| Bêta / RC | Stade produit et notes TestFlight : « 3.0 Beta », puis « 3.0 RC » ; ne jamais écrire `3.0-beta` dans `MARKETING_VERSION` |
| Version distribuée | Version et **build réellement traités par Apple** (compteur `CI_BUILD_NUMBER` Xcode Cloud + archive + ASC iOS & macOS), pas simplement valeur locale du `pbxproj` |

Attention : **le compteur Xcode Cloud est distinct du build local**. Apple attribue un numéro incrémental (`CI_BUILD_NUMBER`) à chaque exécution et exige des builds strictement monotones (en particulier sur **macOS**, même entre versions commerciales différentes). Référence Apple : [Setting the next build number for Xcode Cloud builds](https://developer.apple.com/documentation/xcode/setting-the-next-build-number-for-xcode-cloud-builds).

### Procédure sûre pour passer à Aevora 3.0 (non exécutée ici)

1. **Relever les 3 sources de compteurs réelles avant tout bump :**
   - **Local (`project.pbxproj`) :** lire les 8 clés (`2.0 (4)` actuellement) et le dernier tag `git ls-remote origin 'refs/tags/testflight-*'` (`testflight-2.0-b4` actuellement).
   - **Xcode Cloud (`CI_BUILD_NUMBER`) :** App Store Connect → Aevora → Xcode Cloud → *Settings / Build Number* → noter le *Next Build Number* courant (et le dernier run exécuté).
   - **App Store Connect (iOS et macOS) :** App Store Connect → Aevora → TestFlight → relever le plus haut numéro de build déjà reçu/traité pour iOS **et** pour macOS (y compris en `1.0` / `2.0` / builds manuels Organizer).
2. **Calculer un numéro `<N>` garanti libre et monotone :**
   - Choisir `<N> = max(build_local, next_CI_BUILD_NUMBER, max_ASC_iOS, max_ASC_macOS, max_tag_bN) + 1`.
   - Ne jamais présumer que `5` est libre côté Apple sans cette lecture serveur préalable.
3. **Préparer sans distribuer puis vérifier avant autorisation :**
   - Une fois `main` propre, à jour et validée (sans index tiers bloquant), exécuter :
     ```sh
     ./scripts/release-testflight.sh --dry-run --build <N> 3.0
     ```
   - Vérifier que les **8** clés `project.pbxproj`, la parité snapshot/tokens, les 7 langues et les tags distants passent à `[OK]`.
   - Après autorisation explicite du jalon et du canal TestFlight interne, déclencher une seule fois :
     ```sh
     ./scripts/release-testflight.sh --build <N> 3.0
     ```
     (ou `git release --build <N> 3.0`). En cas de reprise via Xcode Cloud, consigner à la fois `CURRENT_PROJECT_VERSION = <N>` dans le commit/tag et le `CI_BUILD_NUMBER` réellement embarqué dans l’archive finale.

## Résolution du warning `WidgetBackground` (Option A appliquée)

- **Origine exacte constatée :** `git status` montrait la suppression indexée par le propriétaire de `AevoraWidgets/Assets.xcassets/WidgetBackground.colorset/Contents.json` (`D`), tandis que les configurations `Debug` et `Release` de la cible `AevoraWidgets` dans `Aevora.xcodeproj/project.pbxproj` (lignes 398 et 774) conservaient l’ancien réglage `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME = WidgetBackground;` (rejeté comme obsolète par `UpdateTargetBuildSetting`).
- **Vérification d’absence de dépendance système :**
  - `AevoraWidgets` (`AevoraWidgets/AevoraWidgets.swift:510`, familles `[.systemSmall, .systemMedium]`) déclare déjà `.containerBackground(.fill.tertiary, for: .widget)`.
  - `AevoraLiveActivity` (`AevoraWidgets/AevoraLiveActivity.swift:14-15, 39`) utilise `.activityBackgroundTint(Color(.secondarySystemBackground))`, `.activitySystemActionForegroundColor(.primary)` et `.keylineTint(islandTint)`.
  - `AevoraFocusControl` (`AevoraWidgets/AevoraWidgets.swift:487-503`) repose sur le rendu système `ControlWidget`.
  - Aucune référence à `WidgetBackground` dans Swift, `Info.plist` ou les entitlements ; `WidgetBackground.colorset/Contents.json` dans `HEAD` était un espace réservé universel vide.
- **Correction appliquée (03/12/2026) :** suppression de `ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME = WidgetBackground;` dans les configurations `Debug` et `Release` de `AevoraWidgets` (`Aevora.xcodeproj/project.pbxproj`). Les **16 modifications utilisateur indexées** dans `AevoraWidgets/Assets.xcassets/` restent strictement préservées dans l’index sans commit ni altération (`8c5c51904b448cd1cf27821e1124a84e28ff841a13a010dc9040fbf4a8c47f3b`). Résultat vérifié : `0` warning (y compris `WidgetBackground`) en Debug (`BuildProject`, `XcodeListNavigatorIssues`) et en Release signée iOS/macOS, plus rendus `RenderPreview` (`Small` clair & `Medium` sombre) valides.

## Préflight `RELEASE-001` & Release — livraison explicitement autorisée

Préflight local vérifié pour `2.0 (4)` (à reconfirmer sur `main` après éventuelle fusion et intégration explicite des 16 modifications `AevoraWidgets/Assets.xcassets/` sur accord du propriétaire) :
- **Configuration Xcode & déploiement :** 4 cibles alignées (`2.0 (4)` sur 8 configurations), `IPHONEOS_DEPLOYMENT_TARGET = 27.2`, `MACOSX_DEPLOYMENT_TARGET = 27.2`.
- **Parité App / Extension :** `TimerSurfaceSnapshot.swift` (`ci_post_clone.sh`) et `AevoraDesignTokens.swift` identiques octet pour octet.
- **Entitlements & Export :** App Groups `group.com.theonoel.Aevora` et conteneur `iCloud.com.theonoel.Aevora` cohérents iOS/macOS (`App Sandbox` + `Calendar` + `User Selected Files` + `Network Client` macOS) ; `ExportOptions-TestFlight.plist` cible `app-store-connect` et `iCloudContainerEnvironment = Production`.
- **Confidentialité & exclusion Debug :** `PrivacyInfo.xcprivacy` présents et renseignés app + widget (`NSPrivacyTracking = false`) ; `#if DEBUG` exclut `DesignLab`, `AEVORA_ISOLATED_*` et `AEVORA_FAIL_SAVE_*` des binaires Release (`0` symbole/chaîne).
- **Prérequis serveur hors périmètre local :** schéma CloudKit Production (`PomodoroArchive` **et** `AevoraActiveSession` dans `AevoraActiveSessions-v1` selon `ICLOUD_PRODUCTION.md`), inspection directe workflows Xcode Cloud (`CI-001`), compteurs Apple (`VERSION-001`) et métadonnées App Store Connect.

```mermaid
flowchart TD
    Dev[Lot local et revue du diff] --> Check[Builds, parité et suites complètes]
    Check --> Docs[Preuves, R1-R7 et documentation]
    Docs --> Guard{main propre et sans index tiers ?}
    Guard -->|Non| Hold[Bloqué par scripts/release-testflight.sh]
    Guard -->|Oui| Dry[release-testflight.sh --dry-run --build N 3.0]
    Dry --> Approval{Autorisation explicite canal + saisie tag ?}
    Approval -->|Non| Stop[Aucune écriture ni push]
    Approval -->|Oui| CommitTag[Bump 8 clés pbxproj + Conventional Commit + tag]
    CommitTag --> Atomic[git push --atomic origin main refs/tags/testflight-...]
    Atomic --> Cloud[Xcode Cloud tests puis archive signée]
    Cloud --> Upload[App Store Connect reçoit le build]
    Upload --> Process[Traitement Apple terminé]
    Process --> TF[TestFlight groupe Test et installation vérifiés]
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
- **CI-002 :** **Implémenté (script durci et testé sur 13 scénarios dans un dépôt temporaire isolé)**.
- **CI-001 :** confirmation utilisateur enregistrée (`Default` `testflight-*` + manuel `main`, sans déclencheur branche/PR) ; inspection serveur directe et premier run restants.
- **VERSION-001 :** procédure documentée ; lecture réelle `CI_BUILD_NUMBER` + ASC iOS/macOS requise lors de la prochaine release autorisée.
- **RELEASE-001 / RELEASE-002 :** préparation locale auditée (`WidgetBackground` résolu via Option A, `0` warning Release) ; intégration explicite des 16 actifs widget indexés, campagne `R1`–`R7` ([VALIDATION.md](VALIDATION.md)) et dossier go/no-go restants.
- **TESTFLIGHT-001 :** recette bout en bout autorisée (iOS et macOS) à exécuter lors de la première distribution autorisée.
