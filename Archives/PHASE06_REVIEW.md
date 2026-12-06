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

- Focus : cadran dominant, presets adaptatifs, préparation dans une sheet native indépendante de Démarrer ; les presets restent sur Focus et ne sont pas répétés au-dessus du titre dans la sheet. Les champs libres sont multilignes. Le cadran conserve son identité lors de l’apparition du clavier ; une lecture compacte sert les faibles hauteurs.
- Accessoire : matériau système unique, adaptation au placement inline, cibles principales de 44 points et désactivation si aucune commande autorisée. Toujours le moteur partagé.
- Tâches : la recherche mobile ignorée auparavant est reliée au filtre existant. Réorganisation désactivée pendant une recherche ; détail en sheet avec progression et minutes enregistrées, sans propriétaire de données supplémentaire. Reflow vertical à grand texte.
- Historique : Bilan et Sessions séparés sur iPhone. Sessions ne construit pas les graphiques, heatmaps ou rythmes ; les exports utilisent tous les résultats, le chargement supplémentaire ne change pas la préférence. Heatmap tactile 44 points, année navigable et détails annuels/rythmes ouverts progressivement.
- Projets : recherche, édition du brouillon, nombre de tâches ouvertes et temps historique par identité. Aucun renommage rétrospectif des sessions.
- Haptique : `interactionHapticsEnabled.v1` conserve par défaut l’ancien retour de sélection du cadran. `hapticFeedbackEnabled` reste exclusivement le retour après sauvegarde, avec sa valeur existante. Les interactions n’émettent aucun retour au tick et les gestes interrompus nettoient leur état.

## Preuves

Les résultats exécutés, destinations et journaux sont consignés dans [VALIDATION.md](../VALIDATION.md). Les captures et rapports de parcours sont hors Git dans `scratch/phase06/` ; la galerie Bureau distingue les captures réelles de simulateur, les rendus UIKit contrôlés et les références DesignLab.

Une capture contrôlée ne prouve ni le hit testing, ni le clavier, ni VoiceOver. Un contrôle de palette opaque ne constitue pas un réglage système Reduce Transparency. Les variations de locale injectées aux rendus peuvent conserver la langue du processus pour certaines chaînes construites par Foundation ; les captures de l’app lancée en français sont identifiées séparément.

## Matrice restant ouverte

La recette de navigation n’a pas rejoué toutes les entrées App Intents, Handoff, Spotlight et URL historiques sur produit signé. Leurs contrats et tests existants sont conservés. Export/import JSON interactif, suppression définitive et restauration d’archive n’ont pas été exercés dans cette recette ; aucune nouvelle purge n’a été inventée pour contourner le protocole de données. Le CSV a atteint la feuille de partage, sans destination externe confirmée. Ces preuves restent à compléter avant clôture IOS-002.

## Limites conservées

Aucune validation physique d’haptique, VoiceOver humain complet, énergie prolongée, Calendrier ou CloudKit signés. Les réserves des phases 04/05 restent ouvertes : presets Mac compacts, titre complet du Mini Player, noms de captures antérieures, CSV interactif Mac et énergie. L’autorisation de poursuivre ne les clôture pas.

La tentative Time Profiler du simulateur échoue dans Instruments avec une assertion `XRAugmentationManager`. Aucune mesure CPU, allocations, mémoire ou énergie iPhone n’en est déduite. Le benchmark synthétique de 50 000 sessions reste distinct de la fluidité de l’interface.

Les builds Release iOS signalent trois avertissements distincts autour des paramètres de `FocusControlToggleIntent`, dans les copies inchangées de `TimerSurfaceSnapshot.swift` (`nonisolated` / propriétés mutables générées). Pas de modification de contrat pour faire disparaître ces diagnostics. Release macOS sans warning lors de l’exécution initiale.

## Résultats techniques et performance

- Xcode : 227 résultats réussis sur chaque destination ; journaux Swift Testing : 186 cas iOS et 188 cas macOS, 27 suites. Tests ajoutés : conservation du brouillon et identité active entre onglets, tâche renommée/supprimée à la relance, localisations, 47 rendus de vues de production en stockage éphémère.
- SwiftPM : 131 tests dans 19 suites. Builds Debug iOS/macOS et Release signées réussis, version 2.0 (4). Trois diagnostics iOS distincts préexistants sur les paramètres Intent partagés ; aucun warning Release Mac.
- Cinq catalogues vérifiés : 742 clés application et 37 widget, sept langues ; snapshots et tokens identiques entre application et extension. DesignLab et mécanismes de validation exclus des binaires Release vérifiés.
- Benchmark comparable Debug, 50 000 sessions, sept itérations : agrégation/recherche médiane 464,47 ms (452,49–479,45 ms), CSV 337,91 ms, 4 140 044 octets. Baseline 486,40 / 337,45 ms : pas de régression synthétique significative observée ; aucune certification de fluidité ou énergie.

## Recette et galerie

Les passes interactives isolées ont couvert titre libre multilingue et clavier, profil sans départ, bornes numériques 1–180, démarrage/suspension/reprise/prolongation, navigation avec accessoire, immersion, annulation et conservation, récupération, tâches/projets, recherche/détail, Sessions/corbeille/restauration, partage CSV natif et arrière-plan/reprise. Une erreur de sauvegarde réelle injectée a été réessayée depuis l’accessoire : une seule ligne supplémentaire et totaux cohérents. Le partage CSV ne prouve pas une écriture dans une destination externe.

Petit iPhone 17e français clair, iPhone 18 Pro portrait/paysage, grand iPhone 18 Pro Max allemand sombre AX5 et chinois simplifié clair AX3 réellement lancés. AX4, autres états et palettes ont des rendus contrôlés ; la matrice exhaustive système/locale/état n’est pas déclarée validée. Les vérifications de contraste et de VoiceOver par code ne remplacent pas une recette humaine.

Dossier attendu : `~/Desktop/Aevora 3.0 — Phase 06 Review/`, galerie HTML autonome, captures individuelles, références DesignLab, comparaisons d’itérations de cette phase (pas une fausse baseline Phase 05), diagnostics séparés, rapports de parcours, manifeste SHA-256 et ZIP homonyme vérifié. Les captures volumineuses restent hors Git.

## Sauvegarde et continuité

Lots poussés : `22a05fd751452872069efe653ae470f9218459b1` (Focus/navigation/haptique), `09f04feac7aabf5ba04b57f481cef937364427c9` (Tâches/Historique/tests). Dernier commit fonctionnel poussé : `2015a53b2f7a2780e942f3e6be9049e56774dcd1`, SHA distant confirmé et arbre propre. Ce lot conserve les corrections issues des captures : état vide tactile, presets lisibles, clavier AX et protection des proportions Mac. Aucun changement de version/build, tag ou publication.

## Reprise

Consulter le point de reprise courant dans [TRANSFORMATION_PROGRESS.md](../TRANSFORMATION_PROGRESS.md), les résultats datés de [VALIDATION.md](../VALIDATION.md) et les critères IOS-001/002/003 de [ROADMAP.md](../ROADMAP.md). Aucune phase 07 engagée.
