# Phase 06 — revue de production iPhone

Date : 1 décembre 2026. Branche : `transform/quiet-sophistication`. Version **2.0 (4)** inchangée. Mission autorisée par le propriétaire ; aucune distribution, aucun tag, aucune fusion main.

## Périmètre et état

| Tâche | État | Périmètre |
| --- | --- | --- |
| IOS-001 | En cours de validation | Focus tactile, préparation facultative en sheet, cadran stable au clavier, commandes, immersion, accessoire natif |
| IOS-002 | En cours de validation | Recherche et détail Tâches, projets, navigateur Sessions distinct du Bilan, réglages natifs conservés |
| IOS-003 | Implémenté, recette physique restante | Préférence des interactions séparée du retour après sauvegarde ; aucune valeur enregistrée remplacée |

Le moteur, runtime, façade de commandes, ledger, stockage, migrations, CloudKit, snapshots et tokens ne sont pas modifiés. Les quatre onglets natifs et `ActiveSessionBarContainer` existaient ; ils sont perfectionnés, pas présentés comme une nouvelle architecture. La préparation est liée au brouillon du coordinateur et ne crée aucune tâche permanente obligatoire.

## Décisions de production

- Focus : cadran dominant, presets adaptatifs, préparation dans une sheet native indépendante de Démarrer. Les champs libres sont multilignes. Le cadran conserve son identité lors de l’apparition du clavier ; une lecture compacte sert les faibles hauteurs.
- Accessoire : matériau système unique, adaptation au placement inline, cibles principales de 44 points et désactivation si aucune commande autorisée. Toujours le moteur partagé.
- Tâches : la recherche mobile ignorée auparavant est reliée au filtre existant. Réorganisation désactivée pendant une recherche ; détail en sheet avec progression et minutes enregistrées, sans propriétaire de données supplémentaire. Reflow vertical à grand texte.
- Historique : Bilan et Sessions séparés sur iPhone. Sessions ne construit pas les graphiques, heatmaps ou rythmes ; les exports utilisent tous les résultats, le chargement supplémentaire ne change pas la préférence. Heatmap tactile 44 points, année navigable et détails annuels/rythmes ouverts progressivement.
- Projets : recherche, édition du brouillon, nombre de tâches ouvertes et temps historique par identité. Aucun renommage rétrospectif des sessions.
- Haptique : `interactionHapticsEnabled.v1` conserve par défaut l’ancien retour de sélection du cadran. `hapticFeedbackEnabled` reste exclusivement le retour après sauvegarde, avec sa valeur existante. Les interactions n’émettent aucun retour au tick et les gestes interrompus nettoient leur état.

## Preuves

Les résultats exécutés, destinations et journaux sont consignés dans [VALIDATION.md](VALIDATION.md). Les captures et rapports de parcours sont hors Git dans `scratch/phase06/` ; la galerie Bureau distingue les captures réelles de simulateur, les rendus UIKit contrôlés et les références DesignLab.

Une capture contrôlée ne prouve ni le hit testing, ni le clavier, ni VoiceOver. Un contrôle de palette opaque ne constitue pas un réglage système Reduce Transparency. Les variations de locale injectées aux rendus peuvent conserver la langue du processus pour certaines chaînes construites par Foundation ; les captures de l’app lancée en français sont identifiées séparément.

## Limites conservées

Aucune validation physique d’haptique, VoiceOver humain complet, énergie prolongée, Calendrier ou CloudKit signés. Les réserves des phases 04/05 restent ouvertes : presets Mac compacts, titre complet du Mini Player, noms de captures antérieures, CSV interactif Mac et énergie. L’autorisation de poursuivre ne les clôture pas.

La tentative Time Profiler du simulateur échoue dans Instruments avec une assertion `XRAugmentationManager`. Aucune mesure CPU, allocations, mémoire ou énergie iPhone n’en est déduite. Le benchmark synthétique de 50 000 sessions reste distinct de la fluidité de l’interface.

Les builds Release iOS signalent trois avertissements distincts autour des paramètres de `FocusControlToggleIntent`, dans les copies inchangées de `TimerSurfaceSnapshot.swift` (`nonisolated` / propriétés mutables générées). Pas de modification de contrat pour faire disparaître ces diagnostics. Release macOS sans warning lors de l’exécution initiale.

## Reprise

Consulter le point de reprise courant dans [TRANSFORMATION_PROGRESS.md](TRANSFORMATION_PROGRESS.md), les résultats datés de [VALIDATION.md](VALIDATION.md) et les critères IOS-001/002/003 de [ROADMAP.md](ROADMAP.md). Aucune phase 07 engagée.
