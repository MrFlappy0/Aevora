> **Référence historique, conservée à son emplacement.** Ce rapport décrit le lot daté ci-dessous ; ses blocages et instructions de livraison ne sont pas l’état actuel. Lire [CURRENT_STATE](../CURRENT_STATE.md) et [LOCAL_DEVELOPMENT](../LOCAL_DEVELOPMENT.md). Aucun livrable historique n’est une preuve de l’archive courante.

# Aevora — candidat bêta 1.0 (1)

L’archive locale corrigée est fournie. **Aevora 1.0 (1) a été téléversée avec succès par l’utilisateur sur TestFlight interne le 29/11/2026 à 16:19 Paris**, depuis Organizer (capture « App upload complete »). Le traitement Apple et l’installation TestFlight restent à confirmer. Ce dossier contient le candidat Development initial, pas un export App Store resigné.

## Livrable

- `Aevora-1.0-1-iOS.xcarchive.zip` : archive historique iPhone/iPad signée Apple Development, CloudKit Development, avec dSYM. Elle reste récupérable dans Git au commit `b64104970b0f7957e79d8c31e72f5fa89d4dab9b`. SHA-256 : `d686e639ea334cce797cd596f5afa909959452d665dfe8bd5bc01a463d1ee6f3`.

Depuis la racine du dépôt, export de récupération vers un emplacement temporaire :

```sh
git show b64104970b0f7957e79d8c31e72f5fa89d4dab9b:Delivery/Aevora-1.0-1-iOS.xcarchive.zip > /tmp/Aevora-1.0-1-iOS.xcarchive.zip
shasum -a 256 /tmp/Aevora-1.0-1-iOS.xcarchive.zip
```
- `Verification.json` : identifiants, profils et expirations, entitlements effectifs, manifestes de confidentialité, UUID binaires/dSYM et empreintes SHA-256 des binaires, des sources modifiées et du ZIP.
- Sources corrigées dans le projet parent ; ouvrir `Aevora.xcodeproj`, scheme `Aevora`.

Le ZIP a été extrait dans `/private/tmp/aevora-beta-zip-verification` puis les deux produits ont passé `codesign --verify --deep --strict`. Conserver l’archive compressée dans iCloud Drive : celui-ci rajoute automatiquement un attribut FinderInfo aux bundles décompressés, ce qui a fait échouer une vérification de signature de la copie. La copie de vérification initiale a été retirée ; aucun magasin personnel touché. Pour ouvrir l’archive, extraire le ZIP dans un dossier local hors iCloud Drive, puis ouvrir `Aevora-Beta-Ready.xcarchive` dans Xcode.

## Vérifications acquises

| Vérification | Résultat |
| --- | --- |
| Tests Xcode finaux | 89/89 sur iPhone 17 simulateur et 89/89 sur iPhone 18 Pro physique |
| Tests Swift Package | 81/81 dans 11 suites |
| Compilation Mac | Réussie, signature désactivée uniquement dans la commande de diagnostic |
| Archive Release iOS | Réussie ; signature stricte app/widget, profils et dSYM concordants |
| Recette UI | iPhone/iPad, clavier et paysage ; interruption, historique, cycle et réconciliation au premier plan |
| Gros historique synthétique | 50 000 sessions, médiane du scénario de calcul 1 114,82 → 534,68 ms sur le même Mac en Debug ; CSV identique en taille et nombre de lignes |
| CloudKit réel | Aller-retour isolé Development sur iPhone réussi lors de l’audit précédent ; jamais assimilé à la recette Production ou à la convergence applicative entre appareils |

Les contrôles UI complémentaires et leurs limites sont consignés dans `../VALIDATION.md`. Les temps de benchmark ne mesurent ni l’énergie, ni les allocations, ni le défilement réel. Instruments reste bloqué par un refus de cache Cocoa 513.

## Corrections de cette livraison

- Saisie d’une tâche : la barre Démarrer ne recouvre plus le champ ; le champ reste visible dès l’ouverture du clavier. Le compteur reste prioritaire dans le layout compact/paysage.
- Synchronisation : aucune fusion pendant un intervalle, avec relecture de l’état après les attentes réseau ; une erreur obsolète ne remplace plus l’état désactivé.
- Polling : aucune réexpédition d’une archive identique, aucune réécriture locale ou de référence inchangée. Six tests de transport contrôlé couvrent les courses et les non-opérations.
- Statistiques : bornes du jour calculées une fois ; totaux en une passe sans tableau intermédiaire. Attribution à la date de départ et règles de fuseau/DST conservées.
- Manifestes PrivacyInfo pour les usages UserDefaults locaux et App Group ; aucun tracking ajouté.

## Reprise de la distribution

1. Dans Xcode → Settings → Apple Accounts, rendre le compte et l’équipe C5W2TS5D3V accessibles à la signature automatique de distribution ; confirmer adhésion et accords. L’essai avec `-allowProvisioningUpdates` échoue actuellement avec `No Accounts` et absence des profils App Store app/widget.
2. Dans App Store Connect, vérifier la fiche `com.theonoel.Aevora`, les métadonnées de bêta, les informations de confidentialité et les accès internes. L’existence de cette fiche n’a pas pu être vérifiée depuis cet environnement.
3. Dans CloudKit Console, inspecter le schéma Development existant avant préparation de Production : record `PomodoroArchive`, champs `archive` Asset et `formatVersion` Int64. Le transport applicatif utilise uniquement la base privée et le record `pomodoro.organization.v1`. Ne pas utiliser les commandes de reset/suppression. `cktool get-teams` est bloqué par l’absence de jeton de gestion ; aucun schéma Production inspecté ou déployé.
4. Avant une bêta annonçant iCloud fonctionnel, terminer la recette applicative entre deux appareils : modifications distinctes, conflit explicite, hors ligne/reconnexion, corbeille, changement de compte et intervalle actif. La sonde isolée ne couvre pas ces scénarios.
5. Réexporter l’archive avec `Configuration/ExportOptions-TestFlight.plist` et la signature automatique. Vérifier alors les produits resignés Production et les profils App Store. La signature Development actuelle ne prouve pas cette étape.
6. Téléverser vers App Store Connect, attendre le traitement, affecter le build au groupe interne, puis installer depuis TestFlight et rejouer les parcours essentiels. Aucun téléversement ni invitation effectués à ce stade.

Les blocages d’authentification ne sont pas corrigés en retirant des droits, en utilisant une signature ad hoc ou en inventant une capacité. La signature Mac reste un chantier distinct et ne conditionne pas la bêta iPhone/iPad.

Complément UI : création projet/tâche, préparation sans départ, correction titre/projet sans changer le total, corbeille puis restauration validées sur simulateur. Sauvegarde/import et profils via interface restent à terminer : agent interrompu par limite d’usage. Les tests unitaires de sauvegarde continuent de passer, sans équivalence avec cette recette UI.


## Mises à jour après le premier envoi

Les blocages historiques de la section « Reprise de la distribution » ne décrivent plus l’envoi via Organizer, désormais réussi. Les limites CloudKit Production, convergence entre appareils et signature Mac restent ouvertes ; voir ../VALIDATION.md.

À chaque mise à jour importante destinée aux testeurs : valider les changements, incrémenter le numéro de build app/widget, créer une nouvelle archive et téléverser le nouveau build sur TestFlight interne. Vérifier ensuite le traitement Apple, l’affectation au groupe et l’installation de la mise à jour sans désinstallation. Procédure de référence : ../LOCAL_DEVELOPMENT.md, section « TestFlight actif — envoi initial et mises à jour ».
