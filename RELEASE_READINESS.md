# Aevora — release readiness

## État après intégration source — 11 décembre 2026

Le plan Xcode `Aevora` exécuté sur My Mac passe **459/460, 0 échec, 1 test iPad ignoré**; les **8 tests UI** passent. Le build Xcode générique iOS non signé réussit. CloudSync/Shared Focus passent **73/73**, SwiftPM **168/168**. Les validateurs statiques, catalogue, 31 skills et `git diff --check` passent. La sélection My Mac expose actuellement aussi l’iPhone physique `Théo’s iPhone`, mais aucun iPad physique ni deuxième appareil.

**Intégré à `main`; pas prêt pour distribution.** Le commit `40214f4f56a8c341bbea4fc7b8b3fb86d84b72f5` a été poussé en fast-forward et vérifié sur GitHub. La validation réelle CloudKit/APNs et la convergence sur deux appareils restent ouvertes; l’essai iCloud du propriétaire est rapporté sans scénario précis. VoiceOver/haptique physiques et la décision sur la migration V1→V2 restent à traiter avant publication. Aucun tag, bump de version, archive signée, TestFlight, upload App Store Connect, déploiement du site ou CloudKit Production n’a été effectué.

**État vérifié le 11 décembre 2026.** Le lot d’implémentation `40214f4f56a8c341bbea4fc7b8b3fb86d84b72f5` a été vérifié sur `origin/main` lors de son push. Cette mise à jour rapporte l’état de livraison après cette intégration; elle ne modifie pas les sources exécutées par les tests.

## Mise à jour ciblée iCloud — 11 décembre, 17:56 CET

Après la correction du retry History, **6 tests iCloud ciblés passent 6/6** et la validation statique passe (1 158 clés, Swift 6 strict sur 4 cibles). La suite complète 451/452 citée plus bas est antérieure à cet état exact et n’a pas été relancée. CloudKit réel/APNs restent non testés. Un écart pré-distribution est maintenant explicite : la documentation exige une confirmation de conversion V1→V2, tandis que le code convertit automatiquement après activation de la synchronisation; arbitrer ce contrat avant de considérer la migration conforme. Détails et preuves dans [CLOUDKIT_RELIABILITY_REPORT.md](CLOUDKIT_RELIABILITY_REPORT.md) et [VALIDATION.md](VALIDATION.md).

## Mise à jour après le correctif iCloud — 11 décembre

**Retour postérieur du propriétaire :** il rapporte avoir testé iCloud avec succès. L’appareil et les scénarios exacts ne sont pas précisés, donc la portée reste manuelle et déclarative. L’ancien état iPhone `noAccount` précède son retour; Xcode liste maintenant `My Mac` et l’iPhone physique `Théo’s iPhone`, tandis que le `noAccount` lu ensuite provenait d’un simulateur. La propagation détaillée, le conflit 60/38, APNs et la convergence ne sont pas indépendamment vérifiés.

Le run Xcode complet de 17:56 est historique (**451/452**, 0 échec, 1 test iPad ignoré); il est remplacé par le run final de 21:40 (**459/460**, 0 échec, 1 test iPad ignoré) décrit en tête et dans [VALIDATION.md](VALIDATION.md). Le clic Start à 918 × 766 pt et les tests UI passent dans le dernier run. CloudSync + Shared Focus passent **73/73** et SwiftPM **168/168**. Xcode liste actuellement `My Mac` et l’iPhone physique `Théo’s iPhone`. Le propriétaire rapporte un essai iCloud fonctionnel sans scénarios détaillés; la sonde physique `noAccount` précède son retour et la lecture postérieure concernait un simulateur. Les scénarios réels précis restent à documenter. Voir [VALIDATION.md](VALIDATION.md) et [CLOUDKIT_RELIABILITY_REPORT.md](CLOUDKIT_RELIABILITY_REPORT.md) pour les limites et les preuves.

## Décision

**Pas prêt pour soumission ou distribution.** Les parcours automatisés Mac et iPad sont verts, un flux UI ciblé a passé sur iPhone physique et le site final a été revu dans Chrome local. Le propriétaire rapporte un essai iCloud fonctionnel, sans préciser les scénarios; la recette instrumentée des conflits/convergence reste donc à documenter, avec les gestes physiques manuels, VoiceOver et la revue du texte commercial et des champs éditeur/support. Les preuves de publication demandées ne sont pas réunies.

## État par domaine

| Domaine | État | Preuve / limite |
| --- | --- | --- |
| SwiftPM `AevoraCore` | **Validé** | 168 tests / 21 suites au 10/12, 22:29, sur le dernier code app partagé. La sortie inclut des avertissements d’accès au cache SwiftPM utilisateur, sans échec de compilation ou de test. |
| App et UI Mac | **Validé sur runtime Xcode** | Plan final 451/452 le 11/12, 0 échec; le test iPad est ignoré sur My Mac. `testMacFocusStartRemainsClickableAt918x766WithInspector` passe sur la fenêtre 918 × 766 pt et `testCaptureVisualKitWorkspaceScreens` passe. Le test ciblé précédent a aussi confirmé Pause après Start. Ce n’est pas un build Release signé. |
| App et UI iPad | **Validé sur simulateur Xcode, tests Mac exclus** | iPad Air 13-inch (M4), 438/442, 0 échec, 4 tests macOS `No result` le 10/12 à 22:54. AX5 et parcours iPad inclus. |
| App et UI iPhone | **Validé sur simulateur Xcode, tests Mac et iPad exclus** | iPhone 18 Pro, 437/442, 0 échec, 4 tests macOS `No result` et 1 test iPad ignoré le 10/12 à 22:49. La suite complète post-fallback AX `label`/`value` est bien rejouée. |
| iPhone physique | **Partiellement validé** | iPhone 18 Pro / iOS 27.2.1 : un XCUITest ciblé passe (1/1), couvrant préparation/démarrage/pause/reprise/fin puis History, corbeille et restauration, sur données synthétiques isolées. Le test Tasks/captures/AX5 a été interrompu sans résultat; les manipulations manuelles, VoiceOver et haptique restent ouvertes. |
| Produit Focus / Tasks / History | **Partiellement validé** | Parcours XCUITest sur Mac, iPhone et iPad; le clic Start Mac et le premier rang Tasks ont été exercés. La validation à la main des interactions clavier, VoiceOver et appareils reste ouverte. |
| CloudKit, Shared Focus et APNs | **Essai utilisateur rapporté fonctionnel; portée limitée** | Six tests ciblés couvrent opt-in, compte/conteneur, attribution, reprise et `retryAfter`. Le propriétaire dit que son essai iCloud fonctionne, sans préciser les scénarios. Aucune transaction CloudKit/APNs instrumentée ni convergence interappareils documentée dans cette reprise. |
| Accessibilité | **Partiellement validé** | Tests automatisés de contraste, description/structure et rendu AX5 sur simulateurs. VoiceOver avec lecteur actif, Dynamic Type sur appareil et navigation clavier réelle restent à faire. |
| Website et actifs médias | **Partiellement validé** | Chrome local a vérifié Accueil, Support et Privacy à 320/390/768/1280 px sans débordement horizontal ni message de console; interactions principales, liens, FAQ clavier et échantillons de contraste vérifiés. Rendu `file://`, audit clavier/lecteur d’écran incomplet, quatre avertissements DevTools non attribués, aucun déploiement. |
| App Store / Press Kit | **Préparé, non approuvé** | Neuf compositions locales contrôlées : iPhone 1206 × 2622, iPad 2048 × 2732, Mac 2560 × 1600 px. L’aperçu utilise maintenant les sources courantes; texte, identité éditeur, support, URLs publiques et présentation finale nécessitent revue. Aucun upload. |
| Performance, mémoire, fuite, énergie | **Non validé dans cette passe** | Aucune trace exploitable ou mesure isolée de l’app n’est produite ici. Les précédents résultats synthétiques sont historiques et ne remplacent pas un profilage de la build exacte. |
| Build Release, signature et recette physique complète | **Non validé** | Pas d’archive signée. Un scénario XCTest limité a passé sur l’iPhone physique; l’essai Tasks/captures a été interrompu sans résultat. Les gestes manuels et l’accessibilité avec lecteur restent ouverts. |

## Preuves Xcode et limites d’exécution

Les runs sont des exécutions du plan Xcode MCP `Aevora` sur chaque destination. Les totaux ne sont pas directement comparables : quatre tests Mac apparaissent `No result` sur iPhone/iPad; un test iPad est ignoré sur iPhone. Les trois runs finaux rapportent zéro assertion échouée. Le run Mac vérifie le clic Start réel à 918 × 766 pt.

Preuves du 10/12 : Mac — résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/78F65683-8DB0-4784-BC1D-42BE7B9CEF24.txt`, console `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/test-console-log-2026-12-10T22-59-09+01-00.txt`; iPad — résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/E6550825-EF76-4897-8C0E-98E56E57AD39.txt`, console `.../test-console-log-2026-12-10T22-54-30+01-00.txt`; iPhone — résumé `/var/folders/nn/d8b6264x38l1tx7x8bnghnhr0000gn/T/ActionArtifacts/default/RunAllTests/F0E87EBD-F85B-4DE7-A99E-3CD4AC99597E.txt`, console `.../test-console-log-2026-12-10T22-49-30+01-00.txt`. Les bundles `.xcresult` sont dans le même dossier avec le timestamp correspondant.

Deux tentatives `xcodebuild test` CLI ont échoué avant l’exécution des tests sur une réponse invalide de `PreviewsMacros.Common`; elles ne prouvent ni échec ni réussite des assertions et ne remplacent pas les runs Xcode MCP retenus ici.

## Visuels et cohérence commerciale

Les images sources authentiques restent sous `Delivery/Visual Renaissance/Original Captures/`. Les neuf compositions App Store et leurs chemins, tailles, états d’upload et SHA-256 se trouvent dans [compositions.json](Delivery/Visual%20Renaissance/App%20Store%20Kit/compositions.json). Les 11 images du précédent kit local App Store ont été déplacées sans altération sous `Delivery/App Store 3/Archive/Legacy Visuals 2026-12-10/` et sont décrites dans leur manifeste. L’aperçu courant montre les compositions vérifiées, pas ces anciens visuels.

Le texte préparé dans `Delivery/App Store 3/01 — Listing copy.txt` reflète désormais Focus, la file légère d’intentions et les périodes History. Les pages Support/Privacy de ce kit gardent des champs à compléter; ce sont des brouillons, pas des URLs publiques vérifiées. Voir aussi [ASSET_INVENTORY.md](Delivery/Visual%20Renaissance/ASSET_INVENTORY.md).

## Conditions de sortie

Avant toute demande de publication :

1. Après toute modification de source, rejouer les destinations affectées; avant distribution, conserver un run final sur Mac, iPhone et iPad du même état du code.
2. Suivre [MANUAL_DEVICE_VALIDATION.md](MANUAL_DEVICE_VALIDATION.md) sur un iPhone/iPad et un Mac de test dédiés; effectuer les gestes, l’accessibilité et l’affichage clair/sombre.
3. Exécuter la recette privée CloudKit Development à deux appareils, documenter les valeurs concrètes des conflits et tester la reprise hors ligne; garder APNs distinct d’un simple polling.
4. Faire valider les textes, captures, pages publiques, éditeur, confidentialité, âge, disponibilité, prix, droits et conformité export contre le build final.
5. Relancer tests, contrôles statiques, empreintes et aperçu des médias après la dernière modification.

Aucun commit, push, tag, bump de version, upload App Store Connect, TestFlight, déploiement du site ou déploiement CloudKit Production n’a été effectué dans cette reprise.

## Revue et relais

Compétences réellement consultées/appliquées pendant la passe : `aevora-codebase-map`, `aevora-architecture`, `aevora-design`, `aevora-continuity`, `aevora-quality`, `aevora-release`, `aevora-web-design`, `swift-concurrency-pro`, `swiftui-accessibility-auditor`, `swift-testing-pro`, `swiftui-patterns`, `frontend-testing-debugging` et `playwright`. Aucun skill additionnel n’a été installé.

Agents réellement utilisés : `architect_review` (garde distincte compte-changé/opt-out), `cloudkit_review` (retry persistant borné et absence de preuve CloudKit réelle), `design_product_review` (recommande la file légère Tasks et note la densité de l’inspecteur Focus Mac), `qa_release_review` puis `final_qa_review` (premiers constats de capture/dimensions/Histoire repris et corrigés). Les constats visuels v5 iPhone History et les dimensions précédentes sont remplacés par les compositions recalculées et vérifiées ce 10/12. Aucun agent séparé de marketing n’a été disponible; la revue éditoriale du propriétaire reste nécessaire.

Sous-agents de cette reprise : `physical_qa` a relié la recette XCUITest Mac/iPhone aux limites manuelles; `cloudkit_live` a confirmé le statut de compte requis avant toute écriture et proposé un protocole Development additif; `website_qa` a inspecté les trois pages à quatre largeurs et leurs interactions; `independent_release_qa` a relevé les statuts documentaires à corriger. Aucune modification du site n’a été nécessaire.
