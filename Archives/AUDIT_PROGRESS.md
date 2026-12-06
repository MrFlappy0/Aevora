> **Référence historique, conservée à son emplacement.** Ce rapport décrit le lot daté ci-dessous ; ses blocages et instructions de livraison ne sont pas l’état actuel. Lire [CURRENT_STATE](../CURRENT_STATE.md) et [LOCAL_DEVELOPMENT](../LOCAL_DEVELOPMENT.md). Aucun livrable historique n’est une preuve de l’archive courante.

# Audit production — 29 novembre 2026

## Résultat et périmètre

Audit statique de l’architecture, du moteur, des modèles/migrations, des sauvegardes et fusions, des services CloudKit/EventKit/notifications/Spotlight, des Intents, des surfaces widgets/Live Activity, des écrans SwiftUI, des paramètres de signature, des catalogues, des tests et de la documentation. Recette visuelle des cinq écrans principaux sur simulateur. Aucune reconstruction, dépendance, migration ou suppression de données. PROJECT_CONTEXT inchangé : architecture conservée.

L’application était déjà solide localement (119 tests verts). Les corrections renforcent la confidentialité, les réessais cloud, les diagnostics, les grandes polices et la maintenabilité. Elles ne constituent pas une certification App Store ni une preuve de convergence iCloud Production.

## Constats traités

| Priorité | Défaut confirmé | Correction et preuve |
| --- | --- | --- |
| Haute | Une réponse iCloud pouvait rester valide après notification de changement de compte | Invalidation immédiate de génération ; test avec fetch suspendu, aucune fusion/écriture, réactivation exigée après contrôle du propriétaire |
| Haute | Une indexation Spotlight déjà en cours pouvait republier des titres après désactivation | Remplacements sérialisés et générations ; deux tests de désactivation pendant suppression/publication |
| Haute | badContainer/permissionFailure masqués comme absence de compte | Conservation du diagnostic CloudKit ; quatre cas testés, dont missingEntitlement/invalidArguments |
| Moyenne | Les événements locaux et retours au premier plan contournaient le backoff cloud | Tous les déclenchements automatiques respectent le délai ; le bouton manuel permet toujours un réessai explicite |
| Moyenne | Mini-minuteur débordant de la capsule système de 48 pt en Dynamic Type maximal | Présentation à une ligne avec décompte, informations VoiceOver et bouton 44 × 44 pt ; vérification avant/après sur tâches/historique/réglages/iCloud |
| Moyenne | Comparaisons localisées répétées pour les mêmes titres et filtre de recherche appliqué deux fois | Cache limité à une passe par titre ; filtre redondant retiré ; test accents/casse/ordre/doublons/édition |
| Faible | Avertissements sur paramètres AppIntent, captures mutables et coalescences impossibles | Isolation explicite cohérente, garde de test MainActor et diagnostic simplifié ; aucun avertissement dans les trois builds finaux |
| Faible | Aperçu SwiftData de la file héritant implicitement de CloudKit | Configuration mémoire explicitement locale |

## Validations exécutées

| Validation | Résultat réel |
| --- | --- |
| Git initial | main propre et aligné avec origin/main |
| Référence BuildProject + RunAllTests | Build réussi ; 119/119 sur simulateur |
| BuildProject final avec tests, Mac / iPhone physique / simulateur | Trois builds réussis, aucune erreur ni avertissement émis |
| RunAllTests final | 127/127 sur chaque destination, zéro échec/ignoré/non exécuté |
| SwiftPM final | 91 tests / 11 suites réussis |
| Parité TimerSurfaceSnapshot | Script CI réussi ; contrat Codable inchangé |
| Signature réelle app et extension | Produits Mac et iPhone : codesign --verify --deep --strict réussi ; Apple Development, profils équipe et droits App Group/CloudKit Development concordants |
| CloudKit physique, lecture seule | Compte disponible ; record pomodoro.organization.v1 de type PomodoroArchive, asset présent et formatVersion 1. Aucun upload ni contenu privé affiché. Sonde temporaire retirée |
| Schéma CloudKit Production | Export tenté en lecture seule avec cktool : impossible, jeton de gestion absent. Aucun déploiement |
| UI simulateur iPhone 18 Pro | Navigation, tâche/annulation, historique, réglages, iCloud, portrait/paysage, immersion, sombre et Dynamic Type maximal ; correction du mini-minuteur vérifiée ; état et réglages restaurés |
| Diff | git diff --check réussi ; réordonnancement automatique du catalogue écarté après comparaison JSON, traductions conservées |

### Mesure de performance

Même benchmark SwiftPM Debug sur le Mac hôte, 50 000 sessions, 50 titres distincts, sept itérations. Agrégats + recherche : médiane **491,69 ms avant**, **461,08 ms après** (~6,2 % sur cette charge), min/max 483,40–511,77 puis 455,00–485,37 ms. Même résultat : 11 000 correspondances. CSV inchangé : 4 140 044 octets, 50 001 lignes ; 318,18 puis 324,85 ms, sans gain revendiqué. Ces chiffres ne mesurent ni la fluidité UI, ni RAM, GPU ou autonomie ; l’historique massif reste coûteux.

## Preuves locales

Racine Xcode : `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/763B760B-1C93-443E-9838-D5D9B0683150/`.

- Builds finaux : `BuildProject/BuildProject-Log-20261129-225249.txt` (Mac), `225256` (iPhone), `225228` (simulateur).
- Résumés tests : `RunAllTests/6649767E-F52D-44E0-B49A-E0E9E535D2FB.txt`, `1689BE09-9B77-4E74-85A8-0F89748A608B.txt`, `DA1F9947-0EF4-4021-B251-D010C9837006.txt`.
- Lecture CloudKit : `RunSomeTests/test-console-log-2026-11-29T22-42-22+01-00.txt`.
- Captures : `DeviceInteractionSynthesize/Audit Accessibility Aevora-22_42_31_554-screenshot.png` avant ; `Verify Accessible Timer-22_48_01_988-screenshot.png` après ; autres écrans 22_48_12_401, 22_48_19_050 et 22_48_49_344.
- SwiftPM/mesures : `/private/tmp/aevora-audit-core-final.log`, `/private/tmp/aevora-audit-benchmark.log`, `/private/tmp/aevora-audit-benchmark-after.log`.

## Limites et prochaines vérifications

- **Panne iCloud signalée : résolution complète non démontrée.** Development lit l’archive réelle. TestFlight utilise Production, dont le schéma n’a pas pu être inspecté. Le message précis et l’installation affectée ont été demandés ; sans réponse à ce stade. Une concentration suspendue bloque volontairement la fusion jusqu’à sa fin, conformément au contrat ; ce verrou a été observé sur simulateur et conservé.
- Convergence à deux appareils, hors ligne/reconnexion, conflits réels, corbeille et changement de compte serveur : E-04 reste ouvert. Aucun déploiement Production sans nouvelle autorisation explicite (AGENTS.md).
- VoiceOver vocal, contrastes chiffrés de toutes les surfaces, Calendrier/permissions/reprise sur appareil, livraison notifications/sons/haptique, widgets/Intents/Live Activity système et fonctionnement prolongé : non certifiés par cette recette.
- La première commande shell de build Mac sans signature a échoué dans le sandbox des macros ; les builds et tests Mac via Xcode ont ensuite réussi avec signature officielle. Une erreur de syntaxe de la sonde temporaire a été corrigée avant son exécution ; un chemin Xcode obsolète après son retrait a été supprimé avant les builds finaux.

## Fichiers concernés

Code : ContentView ; TaskQueueScreen (aperçu) ; HistoryScreen ; HistorySummary ; CloudSyncService ; SpotlightIndexer ; deux TimerSurfaceSnapshot identiques.
Tests : CloudSyncServiceTests ; HistorySummaryTests ; HistoryPerformanceTests ; nouveau SpotlightIndexerTests.
Documentation : ce fichier, VALIDATION, CURRENT_STATE, LOCAL_DEVELOPMENT et ROADMAP. Aucun changement architectural.

Lot correctif ciblé : commit et push main requis ; pas de tag TestFlight pour ce lot sans implémentation majeure ni refonte du produit. Version conservée 2.0 (2).


## Suivi du 29 novembre — menu Mac et diagnostic Production

- Capture utilisateur : erreur serveur explicite « Cannot create new type PomodoroArchive in production schema », identique iPhone/Mac. Cause confirmée : schéma Production non publié. Procédure exacte et périmètre dans [ICLOUD_PRODUCTION.md](../ICLOUD_PRODUCTION.md). Aucun déploiement effectué : autorisation explicite et accès administrateur requis ; export cktool impossible sans jeton de gestion.
- Mac : nouveau menu natif Minuteur (démarrer/suspendre/reprendre/réessayer, +5 minutes, fenêtre principale, mini-minuteur), raccourcis et réglage persistant de visibilité en barre de menus. Libellé Aevora visible au repos ; actions partagées avec le popover existant, sans second moteur. Retour à la fenêtre principale excluant aussi le titre de la mini-fenêtre.
- Déclaration des sept langues alignée avec les catalogues existants ; deux nouveaux libellés traduits dans les sept langues, aucun libellé nouveau non traduit. Xcode a réordonné automatiquement les catalogues lors des builds.
- Validation : BuildProject Mac réussi (23:09:24), 127/127 tests Mac ; BuildProject simulateur iPhone 18 Pro réussi (23:08:57), 127/127 tests (CAFAA761-09A8-4B33-B56F-EF24B0930FAC). Zéro erreur de compilation. Lancement Mac sans débogueur réussi ; capture/inspection visuelle Mac indisponible (outil limité à iOS, capture écran hôte impossible, attachement débogueur échoué). Les interactions visuelles du nouveau menu restent à vérifier manuellement.
- Contrats de données, minuteur et archive inchangés. Production et convergence réelle entre deux appareils restent non validées ; aucune réussite iCloud revendiquée.
