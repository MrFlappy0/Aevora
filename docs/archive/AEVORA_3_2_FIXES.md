# Aevora 3.2 — Cahier de correctifs

> **Archive historique — 11 décembre 2026.** Ce document conserve les signalements et attentes d’un ancien jalon. Il ne décrit pas l’état actuel de l’application ni une autorisation de changer les préférences iCloud. Consulter les documents courants à la racine du dépôt.

Retours du 6 décembre 2026 sur la branche produit 3.1. Les captures fournies illustrent les symptômes. Le build exact et les causes restent à confirmer. Ce document fixe le travail à réaliser et les critères de recette.

## 1. Historique — la date change au trackpad

**Signalement.** Sur Mac, un mouvement au trackpad dans Historique peut faire revenir la date au jour courant sans clic.

**Attendu.** Conserver la date et les filtres choisis pendant le survol, le défilement, l’inertie et les mises à jour de la vue. Un changement de jour sélectionné doit correspondre à une action explicite au clic, au clavier ou via l’accessibilité. Vérifier séparément la position du calendrier annuel et la sélection du jour.

**Recette.** Choisir une journée passée, déplacer le pointeur et défiler au trackpad dans la chronologie puis dans le graphique. La sélection reste stable. Sélectionner « Aujourd’hui » volontairement, puis rejouer le scénario après changement d’onglet et retour au premier plan.

## 2. Réglages et icônes — refonte de la navigation

**Signalement.** Sur Mac, Réglages apparaît décalé par rapport à Focus, Tasks et History. La liste de réglages montre des intitulés tronqués et un contraste faible sur l’état iCloud sélectionné. Les icônes n’ont pas bénéficié de la revue attendue.

**Attendu.** Revoir la sidebar principale, la sidebar Réglages et le contenu. Aligner marges, tailles de symboles, lignes et états sélectionnés. Revoir la famille d’icônes de navigation, de réglages et d’état, ses versions sélectionnées et son contraste. Les captures concernent les icônes d’interface. Tout changement d’icône de l’app fera l’objet d’une décision distincte. Organiser les réglages autour des actions utilisateur, avec les détails avancés à la demande. Donner à iCloud une section claire avec l’état, la dernière réussite et l’action utile.

**Recette.** Comparer les quatre destinations et les sections des réglages sur une petite et une grande fenêtre Mac, en clair et sombre, au clavier et avec VoiceOver. Vérifier aussi iPhone et iPad, y compris Dynamic Type et les libellés longs. Revue visuelle explicite avant généralisation.

## 3. iCloud — synchronisation par défaut et continuité immédiate

**Demande.** Activer d’office la synchronisation iCloud et le pilotage partagé sur les appareils compatibles. Faire apparaître et rendre contrôlable une session sur l’autre appareil dès que le réseau et iCloud ont confirmé son état, sans imposer l’activation d’un deuxième interrupteur sur chaque installation.

**Délai signalé.** La synchronisation entre appareils est perceptiblement différée. Le code confirme deux cadences distinctes. Shared Focus attend cinq secondes entre deux lectures, auxquelles s’ajoute la durée de la requête. Pour l’archive, l’envoi planifié après une modification attend 1,5 s et la vérification périodique espace les tentatives de 60 s au minimum, jusqu’à 300 s avec le report des réessais. Ces valeurs décrivent le code, sans mesure sur appareils.

**Correctif à valider.** Étudier un signal de changement CloudKit pour déclencher une lecture anticipée sur l’autre appareil, en conservant une vérification de secours. Mesurer séparément la confirmation de la commande et son apparition sur l’autre appareil, ainsi que l’arrivée de l’historique. Tester au premier plan, après reconnexion et avec signal absent. Conserver l’autorité canonique et les protections de fusion et de compte.

**Transition à concevoir.** Distinguer une première installation, une préférence explicite existante et un changement de compte. Montrer les conditions et le périmètre des données avant la première transmission, avec une commande de désactivation et un comportement local clair en absence de compte ou de réseau. Préserver les refus existants, le contrôle du compte, la confirmation V1 → V2, les garde-fous de confidentialité des notes et l’arbitrage des commandes concurrentes. L’affichage distant doit distinguer état en attente, confirmé, hors ligne et périmé. Garder la compatibilité des anciens appareils lisible et à l’écart du parcours courant.

**Recette.** Même compte sur Mac et iPhone, puis iPad si disponible. Démarrer, suspendre, reprendre, ajuster et conserver depuis deux appareils. Mesurer la propagation de chaque transition et relever les états pendant coupure, reconnexion, relance et changement de compte. Vérifier une seule session sauvegardée et l’absence d’écriture vers un nouveau compte sans réconciliation. La disponibilité après fermeture forcée exige une recette distincte.

## 4. iCloud — erreur d’archive et conflit de préférence

**Observé sur Mac.** `Sync error` et `Backup Rejected: Invalid organization data`. Avertissement de changement de compte visible dans la section des anciens appareils.

**Observé sur iPhone.** Le conflit affiche `Preference : focusMinutes`, avec des résumés génériques sans les deux durées à comparer. `Try Again` apparaît désactivé pendant ce conflit.

**Attendu.** Reproduire sur copie ou jeu de données isolé et identifier la validation précise qui refuse l’archive. Vérifier les UUID, attributs et liens d’organisation, l’origine du changement de compte et les versions concurrentes. Présenter un nom compréhensible et des valeurs concrètes, par exemple « Focus duration — 20 min on this device / 25 min in iCloud ». Indiquer pourquoi un réessai est indisponible et mettre en avant la résolution du conflit. Le chemin de récupération doit préserver la copie locale et l’archive de référence.

**Recette bloquante.** Test de fusion et de réessai avec données simulées, puis recette sur deux appareils et un compte de test. Vérifier les sessions, la corbeille, les relations d’organisation et les préférences après récupération. Une cause non reproduite reste ouverte. Aucune réinitialisation de données réelles dans cette recette.

## 5. Calendrier — statut visible dans Historique

**Signalement.** Le statut `Needs Detail` impose d’ouvrir le détail puis de vérifier pour savoir si une session est déjà dans Calendrier.

**Attendu.** Afficher dans la ligne ou le panneau d’historique un statut lisible et l’action disponible. Distinguer session présente, absente, accès indisponible et vérification en cours. Effectuer une lecture EventKit ciblée quand elle est nécessaire, en respectant l’autorisation. Rendre l’ajout ou la modification accessible selon le statut confirmé. Toute réinsertion doit être explicite et protégée contre le doublon. Une correction de titre dans Aevora garde son contrat actuel tant qu’une action Calendrier distincte n’est pas demandée.

**Recette.** Couvrir un événement existant, un événement supprimé, un calendrier inaccessible et un refus d’autorisation, avec EventKit réel sur appareil. Vérifier le nombre d’événements après réessai.

## Ordre de réalisation

1. Reproduire l’erreur d’archive et sécuriser la récupération.
2. Corriger la sélection Historique et rendre le statut Calendrier visible.
3. Définir et tester la migration vers iCloud activé par défaut et le pilotage partagé.
4. Valider la refonte des réglages et la revue d’icônes sur les plateformes cibles.
5. Rafraîchir les captures de l’app à partir du candidat 3.2 une fois validé.

Les visuels publics peuvent évoluer indépendamment. Les pages du site et de l’App Store décrivent les fonctions du build effectivement présenté.
