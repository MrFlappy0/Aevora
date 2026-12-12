# Aevora — état courant

**Mise à jour : 12 décembre 2026.** Ce fichier est l’instantané opérationnel; les anciennes captures d’état se retrouvent dans l’historique Git. Les preuves datées restent dans [VALIDATION.md](VALIDATION.md).

## Correctifs Build 18–19

Depuis `52b4b3b` sur `main`, le lot Build 18 corrige l’annulation CloudKit, l’espace vide de l’en-tête Tasks iOS, la feuille de session manuelle Mac et les interactions XCUITest. Le build `buildForTesting`, cinq XCUITest ciblés Mac/iPad/iPhone 18 Pro Max, un test de classification CloudKit et les contrôles statiques passent. Le test Focus Mac accepte les largeurs de fenêtre observées 900–918 pt. Les résultats détaillés et leurs limites sont dans [VALIDATION.md](VALIDATION.md).

Le suivi de Build 19 a révélé une assertion fragile : hauteur extérieure de fenêtre fixée à 766 pt alors que l’écran du runner CI limite la fenêtre à 692 pt. Cette contrainte est supprimée; l’interaction Start reste testée de bout en bout. Une réactivation de secours couvre aussi une fenêtre Mac temporairement inactive avant l’accès à la sidebar. Le plan complet sur My Mac (macOS 27.2.1) passe **457/460**, sans échec; les trois tests non exécutés sont spécifiques iPhone/iPad. Le résultat Xcode Cloud après push reste en attente.

La synchronisation CloudKit réelle sur appareil n’a pas été testée; l’opération annulée de la capture correspond au chemin de reprise transitoire corrigé, mais la cause système/compte n’est pas prouvée. Aucun appareil personnel n’a été installé ni modifié.

Le code source Aevora est maintenant sous MPL-2.0. Le dépôt GitHub reste privé; l’ajout de la licence ne change pas sa visibilité.

## Dépôt et produit

Au début du tri, `main` et `origin/main` pointaient sur `4622054` (`docs: align website navigation across pages`). Les derniers changements Swift applicatifs précédents sont les correctifs Build 18 du commit `b890ca0`; les changements suivants incluent la licence, la documentation et le correctif du test de fenêtre Build 19.

Aevora 3.4 (18) est une application Swift 6 / SwiftUI pour Mac, iPhone et iPad. Focus est l’expérience centrale. Tasks est une file légère d’intentions qui prépare Focus; History présente les sessions et les rythmes. iCloud demeure facultatif et les données locales restent la référence de disponibilité.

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

1. **Décision de contrat iCloud V1 → V2.** `ICLOUD_PRODUCTION.md` exige une confirmation de conversion; le code migre automatiquement après activation explicite de Sync. Décider et aligner la documentation ou le comportement avant distribution.
2. **Recette CloudKit Development Mac + iPhone.** Le propriétaire rapporte un essai iCloud fonctionnel sans scénarios détaillés. Le conflit 60/38, mode hors ligne puis reprise, relance pendant la sync, changement de compte, commandes répétées/désordonnées, APNs et `retryAfter` réel ne sont pas prouvés séparément. Utiliser uniquement le conteneur Development.
3. **Recette physique et accessibilité.** Rejouer Tasks et History manuellement sur Mac/iPhone; vérifier clavier, redimensionnement, VoiceOver, Dynamic Type, clair/sombre et haptique. Aucun iPad physique n’est disponible dans la dernière inventaire Xcode.
4. **Préparation de release.** Refaire la matrice web et les contrôles d’accessibilité; obtenir la revue propriétaire des textes et métadonnées; exécuter une build Release signée, puis mesures mémoire/énergie et contrôle de fuites sur la build exacte.

## Sources actives

- Prochaines actions : [ROADMAP.md](ROADMAP.md) et [HANDOFF.md](HANDOFF.md).
- Preuves et résultats historiques : [VALIDATION.md](VALIDATION.md).
- Risques iCloud : [CLOUDKIT_RELIABILITY_REPORT.md](CLOUDKIT_RELIABILITY_REPORT.md) et [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md).
- Revue de conception : [DESIGN_AUDIT.md](DESIGN_AUDIT.md).
- Contrats d’architecture et de données : [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md), [ACTIVE_SESSION_PROTOCOL.md](ACTIVE_SESSION_PROTOCOL.md) et [ICLOUD_PRODUCTION.md](ICLOUD_PRODUCTION.md).

Aucun tag, bump de version, Xcode Cloud manuel, TestFlight, upload App Store Connect ou déploiement CloudKit Production n’a été réalisé pendant le tri.
