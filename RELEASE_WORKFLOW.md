# Aevora — git, versionnement et livraison

Ce guide décrit le processus courant. Les autorisations ponctuelles et résultats d’anciens builds ne se réutilisent pas; leur preuve historique reste dans [VALIDATION.md](VALIDATION.md).

## Développement sur `main`

1. Vérifier branche, `HEAD`, `origin/main`, index et fichiers locaux avant de toucher au dépôt.
2. Préserver tous les changements préexistants. Indexer uniquement les chemins du lot; ne jamais utiliser `git add .`.
3. Lancer les validations correspondant aux chemins modifiés et consigner les preuves/limites dans `VALIDATION.md`.
4. Après autorisation de développement, créer un commit Conventional Commit, vérifier le diff indexé et pousser en fast-forward. Vérifier ensuite le SHA de `origin/main`. Ne pas réécrire l’historique.

Un commit/push de développement ne vaut pas approbation de distribution.

## Jalons nécessitant une autorisation distincte

Obtenir l’autorisation explicite du jalon et du canal avant :

- tout bump de `MARKETING_VERSION` ou `CURRENT_PROJECT_VERSION`;
- tout tag `testflight-*`, lancement manuel Xcode Cloud, archive signée, export ou upload;
- toute distribution TestFlight ou App Store Connect;
- tout déploiement CloudKit Production;
- toute publication/déploiement du site public.

Les anciens numéros, groupes, déclencheurs et confirmations visuelles de Xcode Cloud ou App Store Connect peuvent avoir changé. Les inspecter à nouveau directement avant le jalon; une ancienne autorisation ne s’étend pas à un nouveau build ou canal.

## Préflight de distribution

Après confirmation du propriétaire :

1. Partir d’un `main` propre et synchronisé; examiner le diff, l’index, le SHA et les fichiers ignorés/non suivis.
2. Confirmer plateformes, version/build, équipe/signature, export, confidentialité, droits, langues et canal.
3. Exécuter `./scripts/validate.sh release-preflight`, les tests pertinents, les builds/signatures et la recette manuelle du SHA exact.
4. Vérifier que les captures sont authentiques et correspondent au candidat; relire texte, prix, disponibilité, support, confidentialité et droits.
5. N’exécuter qu’une seule action Cloud/Apple explicitement autorisée; vérifier séparément démarrage, compilation, archivage, traitement et disponibilité.
6. Consigner SHA, commande, résultat, artefacts et limites dans `VALIDATION.md`; mettre à jour `CURRENT_STATE.md`, `TRANSFORMATION_PROGRESS.md` et `HANDOFF.md`.

## Limites actuelles

Aevora 3.4 (18) est le dernier état communiqué; aucun prochain build applicatif n’est approuvé. La configuration serveur Xcode Cloud/ASC n’est pas considérée actuelle sans inspection. Avant distribution, fermer les tâches listées dans [RELEASE_READINESS.md](RELEASE_READINESS.md) et [ROADMAP.md](ROADMAP.md).
