# Handoff — Aevora 3.6 (19)

## Objectif actif
Aevora 3.6 (19) est intégrée et poussée sur `main`. Reprendre pour les validations physiques et la préparation distincte d’une éventuelle distribution.

## Jalon
3.6 (19), code source uniquement. Aucun déploiement CloudKit Production, tag, GitHub Release, TestFlight ou App Store.

## Branche et commit de référence
`main` — HEAD et `origin/main` : `5f94a67007e9f76fb774ec90b8023e7d0db63c53`. Commit du code candidat : `33f57e03ff01e2dbc9d21fc50a656721e792eff1`.

## État du working tree
`HANDOFF.md` est modifié localement et non indexé. Deux dossiers `Delivery/Visual Renaissance/Original Captures/` non suivis sont conservés, non indexés et hors publication. Artefacts `.codex-validation-temporary/`, `.serena/` et `graphify-out/` restent locaux/ignorés.

## Fichiers modifiés
55 fichiers du candidat au commit `33f57e0` couvrent services, modèles, vues, tests/localisation, versions et documentation/outils. Commit documentaire `5f94a67`. `AevoraUITests/AevoraUITests.swift` isole les captures iOS et teste une nouvelle fenêtre macOS; aucun code applicatif Swift n’a été changé par ces deux corrections UI.

## Décisions techniques importantes
V2 reste l’autorité canonique Shared Focus avant marqueur; aucun cutover CloudKit Production. Les captures UI de tests vont dans un répertoire temporaire UUID puis sont supprimées après ajout en pièce jointe XCTest; originaux préservés.

## Tests réalisés et résultats
- SwiftPM : 209/209.
- Xcode My Mac : 533 réussis, 0 échec, 3 cas iOS-only non lancés sur macOS; les deux tests iPhone passent sur iPhone 18 Pro Max, le test iPad passe sur iPad Air 11″.
- Suite iOS 27.2 : 407 réussis, 0 échec, 1 cas iPad-only ignoré sur iPhone; test ciblé iPad réussi.
- Test macOS fenêtre/Start→Pause et test iOS de captures : chacun passe deux fois.
- macOS Release avec widgets, build iOS Simulator, validation statique et `git diff --check` : réussis.

## Risques et blocages
Pas de validation CloudKit Development multiappareils ou physique, APNs, convergence réelle ni cutover. Gitleaks/TruffleHog indisponibles; aucun candidat de secret détecté par les contrôles heuristiques précédents. Vérifier les fichiers explicitement avant staging.

## Tâches restantes
1. Recette CloudKit Development sur deux appareils, incluant compte, réseau interrompu/repris, convergence et APNs.
2. Recettes physiques de Dynamic Type, VoiceOver, permissions EventKit/notifications, widgets et Live Activities.
3. Avant toute distribution, suivre `RELEASE_WORKFLOW.md` et `RELEASE_READINESS.md`; V2 reste autorité canonique avant validation du marqueur V3.

## Prochaine action exacte
Effectuer la recette iCloud Development multiappareils uniquement après confirmation manuelle du compte sur chaque appareil; ne pas lancer de cutover Production.
