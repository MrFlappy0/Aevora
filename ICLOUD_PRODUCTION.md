# Débloquer iCloud sur les installations distribuées

## Cause confirmée le 29 novembre 2026

La capture de l’installation iPhone, avec la même panne signalée sur Mac, indique :

> Cannot create new type PomodoroArchive in production schema

Le serveur Production ne connaît donc pas le type attendu. Un bouton Réessayer, une reconnexion au compte ou un nouveau binaire ne peuvent pas créer ce type en Production. Le dernier test signé en Development lit déjà l’archive existante. Les deux environnements ont des données distinctes.

## Déploiement préparé — pas encore exécuté

| Élément | Valeur à vérifier |
| --- | --- |
| Équipe | C5W2TS5D3V |
| Conteneur | iCloud.com.theonoel.Aevora |
| Type d’enregistrement | PomodoroArchive |
| Champ archive | Asset |
| Champ formatVersion | Int(64) |
| Base utilisée par l’app | Private Database |
| Zone | Zone par défaut |
| Identité de l’archive | pomodoro.organization.v1 |

Le type et les champs ci-dessus correspondent à CloudArchiveTransport.fetch/upload. Les champs système CloudKit restent gérés par Apple. Aucun index de recherche supplémentaire n’est requis : l’app lit directement l’enregistrement par son identité.

1. Se connecter à [CloudKit Console](https://icloud.developer.apple.com/) avec le compte administrateur de cette équipe.
2. Ouvrir **CloudKit Database**, puis le conteneur **iCloud.com.theonoel.Aevora**.
3. Dans **Development → Schema → Record Types**, vérifier **PomodoroArchive** et ses deux champs. Ne pas créer un autre conteneur ni réinitialiser l’environnement.
4. Ouvrir **Deploy Schema Changes**. Examiner les différences proposées : le déploiement peut inclure d’autres changements Development ; ne pas les publier sans les avoir vérifiés.
5. Après autorisation explicite du propriétaire, cliquer **Deploy** pour publier le schéma validé en Production.
6. Dans **Production → Schema**, confirmer la présence du type et des deux champs.

Ce déploiement copie les types, champs et index, **pas les enregistrements Development**. Les données locales restent conservées ; l’application créera son archive privée lors d’une synchronisation réussie. Les types et champs Production ne peuvent pas être supprimés ensuite comme dans Development.

## Recette après déploiement

- Sur chaque installation distribuée, terminer/conserver l’intervalle en cours ou revenir à un état permettant la fusion. Une concentration ou pause suspendue bloque volontairement l’import cloud.
- Dans Réglages → iCloud, utiliser **Réessayer**. Vérifier une date de synchronisation réussie.
- Avec deux installations utilisant le même compte et l’environnement Production, vérifier une tâche/projet de test puis une session, les modifications hors ligne/reconnexion et les conflits explicites. Ne pas assimiler une lecture Development à cette recette.
- Ne supprimer ni les applications, ni les magasins locaux, ni l’archive privée pour contourner l’erreur.

## Accès et autorisation

L’export en lecture seule avec cktool a été retenté : aucun jeton de gestion n’est disponible. Aucun accès administrateur à la console n’a été constaté dans les outils de cette session. Ne pas coller de jeton dans la conversation ; utiliser la connexion Apple ou le trousseau local si un accès CLI est préparé.

AGENTS.md exige : « Aucun déploiement de schéma production, téléversement ni soumission sans nouvelle autorisation explicite. » Le déploiement reste donc en attente d’autorisation et d’un accès administrateur ; il n’a pas été effectué par l’agent.

Référence Apple : [Deploying an iCloud Container’s Schema](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema).
