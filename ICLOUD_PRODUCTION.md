# Débloquer iCloud sur les installations distribuées

> **Écart de contrat confirmé le 11 décembre 2026 :** la procédure 3.1 ci-dessous décrit une confirmation distincte avant migration V1→V2. Le code actuel migre automatiquement après activation explicite de la synchronisation iCloud; la chaîne « Mettre à niveau l’archive iCloud » n’est plus reliée à une vue SwiftUI. Ne pas traiter la description de confirmation ci-dessous comme le comportement courant. Avant la distribution suivante, confirmer si l’opt-in iCloud suffit ou si la confirmation doit être réintroduite, puis aligner cette procédure et les tests. Voir `CLOUDKIT_RELIABILITY_REPORT.md`.

## 3.1 — vérification locale du contrat Production

Le code 3.1 réutilise la base privée, `PomodoroArchive` (champs `archive` et `formatVersion`, enregistrement `pomodoro.organization.v1`) et `AevoraActiveSession.payload`. La zone privée `AevoraSharedFocus-v2` est une instance de zone créée à l’exécution. Le code V2 adresse les enregistrements par identité et ne requiert aucun type, champ ou index supplémentaire. Les entitlements Release app gardent CloudKit et l’App Group. L’extension conserve son App Group. La présence effective des droits dans un produit signé reste à contrôler.

**Transition d’archive.** La 3.1 attend la confirmation « Mettre à niveau l’archive iCloud » avant de convertir une archive V1 existante. Le choix vaut pour le compte relu au clic. Pendant l’attente, les appareils 3.1 gardent leurs modifications locales et les appareils 3.0 continuent à utiliser V1. La conversion utilise le change tag pour relire et fusionner une dernière écriture 3.0 concurrente. Après conversion, la 3.0 refuse V2 avant fusion et écriture. Un appareil resté hors ligne conserve ses changements et les fusionne après sa mise à jour, avec revue des conflits sur les mêmes éléments.

**Console Safari, 5 décembre 2026.** Development et Production affichent `PomodoroArchive.archive` Asset, `formatVersion` Int(64) Queryable/Sortable, et `AevoraActiveSession.payload` Bytes Queryable/Sortable. Les nombres de champs de ces deux types concordent. Les rôles Production consultés n’accordent aucun droit listé à AevoraActiveSession. Pour PomodoroArchive, les droits historiques consultés couvrent lecture `_world`, création `_icloud` et écriture `_creator` sur la base publique. L’application adresse exclusivement la base privée. Le schéma requis permet la zone privée V2 à la demande. L’existence de cette zone pour un compte et le transport signé doivent encore être vérifiés sur appareils. Consultation seule, aucune écriture CloudKit.

## Cause confirmée le 29 novembre 2026

La capture de l’installation iPhone, avec la même panne signalée sur Mac, indique :

> Cannot create new type PomodoroArchive in production schema

Le serveur Production ne connaît donc pas le type attendu. Un bouton Réessayer, une reconnexion au compte ou un nouveau binaire ne peuvent pas créer ce type en Production. Le dernier test signé en Development lit déjà l’archive existante. Les deux environnements ont des données distinctes.

## Vérification manuelle du propriétaire — 3 décembre 2026

*(Confirmation visuelle humaine dans CloudKit Console ; non vérifiée par appel API serveur depuis le poste local et à ne pas assimiler à une validation du transport entre deux appareils.)*

- **Conteneur :** `iCloud.com.theonoel.Aevora` (équipe `C5W2TS5D3V`).
- **Action effectuée par le propriétaire :** schéma Development initialisé puis déployé manuellement en **Production**.
- **Types confirmés visuellement en Production :**
  - `PomodoroArchive` (permissions et structure préservées).
  - `AevoraActiveSession` : champ `payload` de type `Bytes`, index `Queryable` et `Sortable`, **aucun `GRANT` public** pour les rôles `_world`, `_icloud` et `_creator`.
  - `Users` (permissions et structure préservées).
- **Portée et limite :** la présence du schéma Production débloque l’accès serveur des builds distribuées (`Production`), mais **ne prouve pas** la convergence ni la projection distante entre deux appareils (`R1` / `TEST-003` reste ouverte dans [VALIDATION.md](VALIDATION.md)).

## Spécification de référence du déploiement Production

| Élément | Valeur à vérifier |
| --- | --- |
| Équipe | C5W2TS5D3V |
| Conteneur | iCloud.com.theonoel.Aevora |
| Type d’enregistrement (archive) | PomodoroArchive |
| Champ archive | Asset |
| Champ formatVersion | Int(64) |
| Base utilisée par l’app | Private Database |
| Zone (archive) | Zone par défaut |
| Identité de l’archive | pomodoro.organization.v1 |
| Type d’enregistrement (projection) | AevoraActiveSession |
| Zone (projection) | AevoraActiveSessions-v1 |
| Champ projection | `payload` (`Bytes`, index `Queryable` et `Sortable`, aucun GRANT public `_world`/`_icloud`/`_creator`) |

Le type et les champs d’archive ci-dessus correspondent à `CloudArchiveTransport.fetch`/`upload` et la projection correspond à `ActiveSessionSync` (`ACTIVE_SESSION_PROTOCOL.md`). Les champs système CloudKit restent gérés par Apple.

Rappel de procédure si une évolution future du schéma devient nécessaire :

1. Se connecter à [CloudKit Console](https://icloud.developer.apple.com/) avec le compte administrateur de cette équipe.
2. Ouvrir **CloudKit Database**, puis le conteneur **iCloud.com.theonoel.Aevora**.
3. Dans **Development → Schema → Record Types**, vérifier les types et champs attendus. Ne pas créer un autre conteneur ni réinitialiser l’environnement.
4. Ouvrir **Deploy Schema Changes** et examiner attentivement les différences proposées.
5. Uniquement après autorisation explicite du propriétaire, cliquer **Deploy** pour publier le schéma validé en Production.
6. Dans **Production → Schema**, confirmer la présence des types et champs.

Ce déploiement copie les types, champs et index, **pas les enregistrements Development**. Les données locales restent conservées ; l’application créera son archive privée lors d’une synchronisation réussie. Les types et champs Production ne peuvent pas être supprimés ensuite comme dans Development.

## Recette après déploiement (`R1` / `TEST-003` — ouverte)

- Sur chaque installation distribuée, terminer/conserver l’intervalle en cours ou revenir à un état permettant la fusion. Une concentration ou pause suspendue bloque volontairement l’import cloud.
- Dans Réglages → iCloud, utiliser **Réessayer**. Vérifier une date de synchronisation réussie.
- Avec deux installations utilisant le même compte et l’environnement Production, vérifier une tâche/projet de test puis une session, les modifications hors ligne/reconnexion et les conflits explicites. Ne pas assimiler une lecture Development ou la seule présence du schéma Production à cette recette.
- Ne supprimer ni les applications, ni les magasins locaux, ni l’archive privée pour contourner l’erreur.

## Accès et autorisation

L’export en lecture seule avec `cktool` avait échoué localement (aucun jeton de gestion disponible dans le trousseau/session CLI). Aucun déploiement CloudKit n’a été effectué par l’agent : le déploiement initial en Production a été réalisé manuellement et confirmé visuellement par le propriétaire le **3 décembre 2026**. Tout futur déploiement de schéma Production reste soumis à une autorisation explicite conformément à `AGENTS.md`.

Référence Apple : [Deploying an iCloud Container’s Schema](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema).

## Distinction CI macOS / CloudKit Production — 3 décembre 2026

Le hotfix `CI-003` concerne le lancement des produits de tests macOS signés ad hoc dans Xcode Cloud, pas le schéma ni les données serveur. Les trois droits iCloud sont absents seulement de la sélection Debug de cette action Cloud ; les droits normaux macOS/iOS et les archives Release restent configurés comme auparavant. Les transports injectés sont testés ; les validations isolées Debug ne créent pas de transport réel. Aucun déploiement, accès de validation au transport Production ni modification serveur n’a été réalisé. Preuves et limites : [VALIDATION.md](VALIDATION.md), `CI-003`.
