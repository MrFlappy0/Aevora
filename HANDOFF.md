# Handoff — 7 décembre 2026

## Clôture Aevora 3.3 (17)

Recettes visuelles et matérielles confirmées par le propriétaire et consignées dans `VALIDATION.md`. Version finale configurée **3.3 (17)** ; release source taguée `3.3`. Aucun lancement Xcode Cloud, déploiement CloudKit Production ou distribution TestFlight/App Store. Compteurs automatisés précédents conservés sans extrapolation.


## Passe 3.3 — état de reprise

Skills `aevora-apple-design` et `aevora-app-showcase-web` enrichis depuis les quatre kits présents dans `/tmp/aevora-skills`.

Site : aperçu statistique interactif, accès à la FAQ et trois SVG sur mesure. Vérifications statiques : JS valide, SVG 3/3, références locales 29/29, `git diff --check` propre. Aucun rendu navigateur obtenu. Audit app : pas d’alerte iCloud/confirmation d’état ; notes Mac inline. Zone mobile compact/paysage réservée en hauteur fixe ; le contenu long défile dans cette zone. Vérification visuelle et Dynamic Type restent à faire. Aucune modification Swift ni suite Swift relancée pendant cette passe.

Compteurs précédents conservés : suite Mac complète rapportée 273/273 ; build iOS générique réussi. iPad, Dynamic Type min/défaut/max, rendu visuel, langues machine et recettes réelles CloudKit/EventKit restent à vérifier. Version **3.2 (16)** ; aucun bump, tag, commit, push, CloudKit Production ou Xcode Cloud.

Prochaine action exacte : vérifier le rendu app/site sur Mac, iPhone et iPad ; mesurer les transitions du statut Focus et corriger le layout mobile seulement avec validation visuelle ; poursuivre les recettes matérielles décrites dans `VALIDATION.md`.
