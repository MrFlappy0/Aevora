# Transformation Aevora — point de reprise

**Kickoff du 30/11/2026. Phase 01 en cours.** La roadmap Quiet Sophistication est la référence validée dans son principe ; aucun code de refonte, moteur, modèle ou version changé. Lire AGENTS → CURRENT_STATE → tâche ROADMAP ; RELEASE_WORKFLOW avant Git et DESIGN_SYSTEM pour UI.

| Tâche | État réel / prochaine action |
| --- | --- |
| DOC-001 | Validé, consolidation conservée ; ne pas recommencer |
| TEST-001 | **Validé** : builds Mac/iOS, 145/145 chaque destination, 97 SwiftPM, parité, sept langues ; preuves VALIDATION kickoff |
| TEST-002 | **En cours** : 4 previews fictives rendues/inspectées ; autres états/formats et parcours réels manquants |
| PERF-001 | **En cours** : benchmark synthétique exécuté et protocole prêt ; Instruments Cocoa 513 bloque traces, pas toute la préparation locale |
| DS-004 | **Prêt à implémenter** : planches haute fidélité isolées et approbation artistique obligatoire avant DS-001/propagation ; aucune planche cible codée au kickoff |
| CORE-001/002/003, A11Y-001 | **Prêt à implémenter**, baseline acquise ; choisir un lot ciblé, préserver snapshots/données et ne pas attendre CloudKit |
| TEST-003 / SYS-001 | Ouverts, preuve physique CloudKit distincte ; pas un blocage de la conception fictive/corrections locales |
| GIT-001 / CI-001 | Prérequis Git non confirmés : triggers serveur et décision de sauvegarde utilisateur demandés, aucune réponse à ce stade |

Résultats : Mac arm64/macOS 27.2.1, simulateur iPhone 18 Pro/iOS 27.2, code da47ee2 avec seulement les trois changements documentaires utilisateur. Benchmark Debug 50 000 sessions : médiane 465,74025 ms, CSV 335,597625 ms ; aucune mesure énergie/fluidité. Captures/logs et SHA256.json dans `/private/tmp/aevora-kickoff-baseline-20261130/`, temporaires hors Git ; copie durable à prévoir. Racine Xcode et limites dans VALIDATION.

Constats visuels : Focus prêt clair/actif sombre inspectés ; Tasks AX5 allemand reproduit B02 ; Settings preview rognée par largeur forcée. History preview échoue type-checking B14 ; Mac/iPad timeout. Aucun test appareil/permission système ni VoiceOver vocal effectué.

Git : branche actuelle main. Commits de consolidation `5cb00bb` et `da47ee2` vérifiés, origin/main relu à ff89b4f. Audit original indexé, sa référence projet et ICLOUD_PRODUCTION « CloudKtesit » conservés tels quels, hors lot agent. Sauvegarder ces trois fichiers ensemble seulement si propriétaire l’autorise ; ne pas corriger le texte ni masquer l’arbre par stash/reset. Le kickoff sauvegarde ses seuls documents avec auto-push neutralisé ; retrouver SHA réel dans git log.

Reprise : si confirmation tag-only reçue, vérifier tous les workflows distribuant puis pousser main sans tag et comparer SHA serveur. Si sauvegarde inchangée des trois fichiers autorisée, commit séparé des éléments utilisateur après revue ; arbre propre ensuite, main synchronisée puis `git switch -c transform/quiet-sophistication`. Sinon conserver la branche main et le travail intact. Aucun tag, TestFlight, version ou CloudKit Production autorisé par le kickoff.

Prochaine mission recommandée : DS-004 pour la conception ambitieuse et/ou CORE-001 pour un premier correctif limité (indépendants) ; sécuriser CORE-002 avant ARCH-001 et multiplication des départs. Statut Implémenté ≠ Validé : approbation artistique explicite requise pour DS-004 ; preuves de cas exécutés dans VALIDATION à chaque lot.
