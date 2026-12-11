# Aevora — progression actuelle

**Mise à jour : 11 décembre 2026.** Cette page suit le jalon courant, sans journaliser chaque passe. Les détails et preuves restent dans [VALIDATION.md](VALIDATION.md); les anciennes versions sont conservées dans l’historique Git.

## Réalisé

- Produit 3.4 (18) intégré à `main`; le dernier code applicatif est au commit `40214f4`.
- Focus conserve le cadran 300° et une action Start dominante; le parcours Mac à 918 × 766 pt et le premier rang Tasks ont une preuve XCUITest.
- Tasks est cadré comme file légère d’intentions de concentration; la préparation d’une tâche ne démarre pas le minuteur.
- History hiérarchise Résumé et Sessions, avec navigation par période et parcours annuel AX5.
- La récupération iCloud est bornée et persistante dans les tests simulés; l’opt-in et le compte/conteneur restent explicites.
- README et site associés ont été actualisés; la navigation publique, Focus, History Year et la FAQ iCloud ont été exercés après le dernier push autorisé.
- Les documents courants ont été raccourcis; deux cahiers historiques sont archivés et un dérivé web sans référence active a été retiré.

## Niveau de preuve

Les contrôles Xcode, SwiftPM et ciblés iCloud répertoriés dans [CURRENT_STATE.md](CURRENT_STATE.md) sont ceux du code `40214f4`. Le tri actuel ne modifie aucun fichier Swift; la suite applicative complète n’a donc pas été relancée. Les validations statiques et documentaires de ce tri seront consignées dans [VALIDATION.md](VALIDATION.md).

Les interactions CloudKit/APNs réelles, les tests physiques d’accessibilité/haptique, la recette manuelle complète Tasks/History et le profilage Release ne sont pas validés. Un essai iCloud rapporté par le propriétaire n’établit pas à lui seul ces scénarios.

## Suite, dans cet ordre

1. Arbitrer l’écart de contrat V1 → V2 entre `ICLOUD_PRODUCTION.md` et l’activation Sync du code.
2. Exécuter la recette Development Mac + iPhone de [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md), avec des données synthétiques, et consigner chaque résultat réel.
3. Fermer les parcours physiques Focus, Tasks, History, clavier, VoiceOver, Dynamic Type, clair/sombre et haptique; signaler l’absence d’iPad physique plutôt que simuler ce résultat.
4. Revalider le site après le dernier changement de navigation sur les largeurs prévues, puis relire les contenus App Store/Support/Privacy.
5. Pour un candidat de distribution autorisé, lancer une validation complète sur le même état du code, une archive Release signée et le profilage convenu.

Aucun modèle ou donnée utilisateur n’a été supprimé ou migré par ce tri. Les travaux futurs non requis pour le jalon de release (Watch, Flow autonome, calendrier avancé, gestionnaire de projets généraliste) ne font pas partie du plan actif.
