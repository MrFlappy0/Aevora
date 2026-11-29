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
| Version / build | 1.0 / 1 |

Signature automatique sur toutes les cibles ; aucun certificat imposé en Release, aucun profil figé ni mode ad hoc dans le projet. Certificat Apple Development valide dans le trousseau. Build physique iOS signé réussi avec profils Team Provisioning officiels app et extension ; droits signés et profils inspectés, association au groupe et au conteneur confirmée. Ceci confirme les ressources iOS de l’équipe utilisables, pas une signature de distribution.

macOS : compilation réussie, mais signature officielle bloquée par `No Accounts` et absence de profil **Mac App Development** pour l’app (profil OSX du widget présent, confirmé lors de l’audit post-rebuild). Dans Xcode → Settings → Apple Accounts, rendre disponible l’équipe C5W2TS5D3V et télécharger/générer ces deux profils avec App Groups et CloudKit pour l’app, App Groups pour l’extension. Ne pas créer de nouvel identifiant ni retirer les capacités pour contourner le problème. Aucun certificat Apple Distribution local constaté ; sa disponibilité gérée par Xcode reste à établir avant export.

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
