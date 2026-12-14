# Aevora — état courant

**Mise à jour : 14 décembre 2026.** Les preuves datées et limites restent dans [VALIDATION.md](VALIDATION.md); les décisions de migration sont précisées dans [ICLOUD_PRODUCTION.md](ICLOUD_PRODUCTION.md).

## Candidate source 3.6 (19) — validation locale terminée

Le checkout est sur `codex/aevora-3.5`, base `482fb34f32ee0e086c2cc2bee46575d12a13960e`; `main` et `origin/main` étaient à cette base lors du fetch. Les réglages Xcode locaux préparent 3.6 (19), développement non distribué. Les modifications antérieures du working tree ont été conservées.

**Archive V3** utilise manifeste de commit, shards adressés par contenu, zones privées Control/Data, CKSyncEngine et journaux locaux durables. Le lecteur V1/V2 reste en lecture seule avant cutover; la preuve fige le change tag et ferme la voie historique après validation. Aucun effacement n’est inféré de l’absence.

**Shared Focus V3 est intégré; avant le marqueur atomique validé, V2 demeure l’autorité canonique.** La migration exige la revue déclarée des installations, une preuve, une lease/fence et un snapshot V2 récupéré; les reçus, fins, recommandations, claims Calendrier et identités sont préservés. Si Shared Focus est actif, le cutover d’archive exige aussi son marqueur. Aucun cutover réel n’a été lancé; les appareils hors ligne restent une responsabilité opérateur.

**Validation locale du 14 décembre :** SwiftPM 209/209; plan Xcode My Mac 533 réussis, 0 échec et 3 tests iOS-only non lancés sur macOS; suite iOS 407 réussis, 0 échec, un test iPad-only ignoré; ce test iPad passe séparément. Le test de fenêtre Focus passe deux fois avec une fenêtre neuve de 900 pt et Start → Pause. Le test de captures passe deux fois et la suite iOS complète passe. Builds macOS Release et iOS Simulator et `validate-static.py` réussis. Aucun test CloudKit réel, APNs, ou cutover n’a été exécuté; aucune donnée réelle n’a été modifiée. Détails et limites dans [VALIDATION.md](VALIDATION.md).

La candidate est prête pour l’intégration après la revue finale du diff et la vérification de `origin/main`. Aucun commit ni push n’a encore été réalisé. Aucun tag, TestFlight, App Store, GitHub Release ou déploiement CloudKit Production n’est autorisé par cette étape. Suivre [ROADMAP.md](ROADMAP.md) et [HANDOFF.md](HANDOFF.md).

## Correctifs Build 18–19

Depuis `52b4b3b` sur `main`, le lot Build 18 corrige l’annulation CloudKit, l’espace vide de l’en-tête Tasks iOS, la feuille de session manuelle Mac et les interactions XCUITest. Le build `buildForTesting`, cinq XCUITest ciblés Mac/iPad/iPhone 18 Pro Max, un test de classification CloudKit et les contrôles statiques passent. Le test Focus Mac accepte les largeurs de fenêtre observées 900–918 pt. Les résultats détaillés et leurs limites sont dans [VALIDATION.md](VALIDATION.md).

Le suivi de Build 19 a révélé une assertion fragile : hauteur extérieure de fenêtre fixée à 766 pt alors que l’écran du runner CI limite la fenêtre à 692 pt. Cette contrainte est supprimée; l’interaction Start reste testée de bout en bout. Une réactivation de secours couvre aussi une fenêtre Mac temporairement inactive avant l’accès à la sidebar. Le plan complet sur My Mac (macOS 27.2.1) passe **457/460**, sans échec; les trois tests non exécutés sont spécifiques iPhone/iPad. Le résultat Xcode Cloud après push reste en attente.

La synchronisation CloudKit réelle sur appareil n’a pas été testée; l’opération annulée de la capture correspond au chemin de reprise transitoire corrigé, mais la cause système/compte n’est pas prouvée. Aucun appareil personnel n’a été installé ni modifié.

Le code source Aevora est sous MPL-2.0. La visibilité publique de `MrFlappy0/Aevora` a été confirmée via l’API GitHub.

## Dépôt et produit

Au début du tri, `main` et `origin/main` pointaient sur `4622054` (`docs: align website navigation across pages`). Les derniers changements Swift applicatifs précédents sont les correctifs Build 18 du commit `b890ca0`; les changements suivants incluent la licence, la documentation et le correctif du test de fenêtre Build 19.

La candidate source Aevora 3.6 (19) est une application Swift 6 / SwiftUI pour Mac, iPhone et iPad. Focus est l’expérience centrale. Tasks est une file légère d’intentions qui prépare Focus; History présente les sessions et les rythmes. iCloud demeure facultatif et les données locales restent la référence de disponibilité.

Le dépôt associé `MrFlappy0/Aevora-site:main` est à `847566ba29a42de44fb62a37b0f7624d1ed4d541`. L’accueil, Support et Privacy ont été rechargés sur le domaine public après la mise à jour. La dernière vérification visuelle de cette passe était à 721 × 854 pt; une matrice complète après le dernier changement de navigation reste à refaire avant un prochain jalon de release.

## Validation du code

Les résultats complets Xcode/SwiftPM ci-dessous constituent la baseline du commit `40214f4`. Les validations ciblées du code Swift plus récent (`b890ca0`) et du changement de licence sont consignées en tête de [VALIDATION.md](VALIDATION.md).

| Contrôle | Résultat observé | Limite |
| --- | --- | --- |
| Plan Xcode `Aevora` sur My Mac | 459/460, 0 échec, 1 test iPad ignoré; 8 tests UI réussis | Le test iPad est hors destination Mac. |
| Build générique iOS | Réussi | Build non signé, pas une archive distribuable. |
| SwiftPM `AevoraCore` | 168/168, 21 suites | Tests locaux; ne prouvent pas CloudKit réel. |
| CloudSync + Shared Focus | 73/73 | Transport et reprise simulés. |
| iPhone physique | Un XCUITest Focus → History → corbeille/restauration réussi | Le test Tasks/capture n’a pas rendu de résultat; pas de preuve Tasks manuelle. |
| Site public | Navigation et interactions principales exercées; pages secondaires alignées | La dernière inspection visuelle post-correctif couvre un viewport, pas la recette responsive/accessibilité complète. |

Les sorties exactes, dates, appareils et limites sont dans [VALIDATION.md](VALIDATION.md).

## Points encore ouverts

1. **Valider les migrations sur données synthétiques isolées**, y compris interruption/reprise, écritures concurrentes, résultat de commit perdu et journal illisible; l’interface de revue est codée mais aucun cutover n’a été lancé.
2. **Prouver la convergence sur CloudKit Development** avec deux appareils de test signés après validation synthétique : commandes différées, hors ligne/reprise, changement de compte, conflits et arrêt forcé.
3. **Mesurer mémoire et latence réelle.** Le décodage par lots réduit les buffers simultanés; un profil Instruments et p50/p95/p99 restent nécessaires avant toute affirmation de performance.
4. **Après clôture iCloud V3 seulement :** reprendre les autres évolutions produit et la préparation de release. La distribution et le schéma Production restent hors de ce jalon.

## Sources actives

- Prochaines actions : [ROADMAP.md](ROADMAP.md) et [HANDOFF.md](HANDOFF.md).
- Preuves et résultats historiques : [VALIDATION.md](VALIDATION.md).
- Risques iCloud : [CLOUDKIT_RELIABILITY_REPORT.md](CLOUDKIT_RELIABILITY_REPORT.md) et [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md).
- Revue de conception : [DESIGN_AUDIT.md](DESIGN_AUDIT.md).
- Contrats d’architecture et de données : [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md), [ACTIVE_SESSION_PROTOCOL.md](ACTIVE_SESSION_PROTOCOL.md) et [ICLOUD_PRODUCTION.md](ICLOUD_PRODUCTION.md).

Aucun tag, bump de version, Xcode Cloud manuel, TestFlight, upload App Store Connect ou déploiement CloudKit Production n’a été réalisé pendant le tri.
