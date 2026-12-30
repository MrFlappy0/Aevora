# Aevora 2 : spécification des fonctionnalités

Complète la [refonte](2026-12-27-aevora-refonte-design.md) et le [plan](../plans/2026-12-27-aevora-plan-complet.md). Partage gratuit / Plus : validé le 2026-12-27. Statut technique : **E** existe dans le code, **A** à adapter, **N** nouveau. « E » ne veut pas dire validé sur appareils.

## 1. Plateformes

| Capacité | macOS | iOS | iPadOS | watchOS (2.2) |
| --- | --- | --- | --- | --- |
| Minuteur, pauses, cycles | Oui | Oui | Oui | Oui |
| Accès rapide | Barre des menus, ⌥⌘A, ⌘K | Widget, Action Button via App Intents | ⌘K, widget | Complication |
| Vie hors de l'app | Temps dans la barre des menus, notification | Live Activity, Dynamic Island, notification | Live Activity, notification | Notification |
| Plan | Jour et semaine, glisser-déposer | Jour, semaine en liste | Jour et semaine | Non |
| Statistiques | Complètes | Complètes | Complètes | Jour |
| Historique | Table, édition, export | Liste, édition, export | Table | Jour |
| Filtres de blocage | Non (mode Concentration macOS) | Oui, après autorisation Apple | Oui, idem | Non |
| Clavier | Tous les raccourcis | Clavier externe | Tous les raccourcis | Non |

## 2. Fonctionnalités

### 2.1 Session (A)
- États : prête, en cours, en pause, terminée. Un seul moteur ; l'échéance fait autorité.
- Durées : 1 à 180 min ; pause courte 1 à 30 ; longue 1 à 60.
- Actions : démarrer (⌘↩), pause (Espace), +5 min, interruption (I, N), note (N), terminer (⌘.), abandonner (confirmation).
- Fin : sauvegarde immédiate, puis questions facultatives (terminé ?, ressenti, reprise). Fermer l'écran ne perd rien.
- App fermée à l'échéance : notification, réconciliation à la réouverture, une seule session enregistrée.
- **Accepté quand :** une session complète au clavier sur Mac ; forcer l'arrêt puis relancer après l'échéance donne exactement un enregistrement.

### 2.2 Intentions et projets (A, N)
- Intention (`FocusTask`) : titre, projet, sessions estimées, faite ou non.
- Projet : nom, couleur système (bleu, violet, turquoise, rose, vert, indigo ; jamais orange), archivage. Illimités, gratuits.
- Supprimer un projet l'archive ; les sessions passées gardent son nom.
- Budget (Plus, N) : minutes par semaine ou mois ; repère « attendu à ce jour » réparti sur les jours où l'utilisateur travaille habituellement.

### 2.3 Plan (N)
- Bloc : intention ou titre libre, début, durée. Démarrer un bloc préremplit la session.
- Un bloc non fait n'est pas reporté seul : il revient dans « Waiting ».
- Calendrier (facultatif) : réunions affichées en gris, jamais modifiées. Sans permission, le plan fonctionne.
- Rituel (Plus) : revoir hier, choisir jusqu'à trois intentions, les placer. Chaque étape peut être passée.
- Remplir les créneaux (Plus) : propose, n'enregistre qu'après validation.
- **Accepté quand :** créneaux libres corrects avec réunion à cheval sur minuit, journée entière et changement d'heure.

### 2.4 Statistiques (A, N)
| Indicateur | Définition |
| --- | --- |
| Temps concentré | Somme des durées, attribuées au jour local de départ, corbeille exclue |
| Terminée comme prévu | Ni abandonnée ni raccourcie |
| Interruptions | Total divisé par les sessions enregistrées avec ce compteur |
| Série | Jours consécutifs avec au moins une session |
| Meilleur créneau | Fenêtre de 2 h avec le plus de minutes, à partir de 20 sessions |
| Comparaison | Période précédente de même longueur écoulée |

Gratuit : jour, semaine, objectif, série. Plus : mois, année, rythme, projets, bilan. Sans assez de données, l'écran le dit au lieu d'afficher un conseil.

### 2.5 Filtres (N, Plus au-delà d'un)
Profil : apps et catégories choisies par le sélecteur d'Apple, activation avec la session, levée à la fin ou à l'abandon. Un refus ou une autorisation retirée n'arrête jamais le minuteur. Étude de faisabilité avant développement.

### 2.6 Surfaces (E, A)
Barre des menus, Live Activity, widgets, App Intents, Siri, Spotlight, Focus Filter d'Apple. Publication aux transitions seulement ; aucun second minuteur.

## 3. Historique complet (A)

- **Contenu :** toutes les sessions depuis la première, avec date, heure, titre, projet, durée, interruptions, ressenti, note, appareil d'origine (N, inconnu pour les anciennes).
- **Navigation :** groupé par jour avec totaux ; saut par mois et année ; recherche (titre, note, projet) ; filtres projet, appareil, période.
- **Édition :** corriger titre, projet, note ; ajouter une session oubliée, marquée « ajoutée à la main » (N). Durée et date d'une session enregistrée conservées, comme aujourd'hui.
- **Corbeille :** restauration ; suppression définitive sur confirmation explicite ; hors totaux et exports.
- **Export :** CSV et archive complète, gratuits. Import : validation avant écriture, fusion additive.
- **Limites :** aucune purge automatique, aucune restriction payante sur la consultation.
- **Accepté quand :** 100 000 sessions synthétiques défilent et se filtrent sans blocage perceptible ; export puis import sur une base vide redonne les mêmes totaux.

## 4. Synchronisation

### 4.1 Ce qui est promis
1. **Rien n'est perdu :** écriture locale d'abord, envoi ensuite, réessai jusqu'à confirmation.
2. **Rien n'est dupliqué :** identité stable par objet ; rejouer un envoi est sans effet.
3. **Rien n'est effacé par absence.**
4. **L'écran dit la vérité :** « à jour » seulement après confirmation d'iCloud.

Aucun délai instantané n'est promis : iOS et macOS peuvent retarder le travail en arrière-plan. Objectifs de recette : p95 ≤ 5 s avec notification, ≤ 20 s app active sans, ≤ 70 s au repos.

### 4.2 Mécanisme (E, non validé sur CloudKit réel)
Base privée, un `CKSyncEngine`, journal local durable (checkpoint, outbox, inbox) par compte, archive V3 en fragments et manifeste, conflits de manifeste relus puis rebasés. Catégories actuelles : sessions, tâches, projets, organisation, catégories, activités, détails, préférences. **À ajouter (N) :** budgets, blocs, ressentis.

### 4.3 États affichés
| État | Message | Action |
| --- | --- | --- |
| À jour | « Up to date, confirmé à 14:04 » | Synchroniser |
| En attente | « 3 changes waiting » | Détail |
| Hors ligne | « Offline. Saved on this Mac » | Aucune |
| Compte absent ou changé | « Sign in to iCloud » ; réactivation demandée | Réglages |
| Espace plein | « iCloud storage is full » | Gérer |
| Conflit | « One thing to check » | Comparer |
| Version trop ancienne | « Update Aevora on your iPad » | App Store |

### 4.4 Conflits
Objets différents : fusion silencieuse. Même champ modifié des deux côtés : revue côte à côte, « garder A », « garder B », « garder les deux », « plus tard ». Les deux versions restent tant que rien n'est choisi.

### 4.5 Copie de secours (N)
Copie locale avant toute fusion entrante importante et au plus une par jour, conservée 30 jours, restauration après confirmation. La liste des appareils et le journal d'activité sont aussi nouveaux.

### 4.6 Scénarios à réussir avant publication
Hors ligne 24 h sur deux appareils ; même session modifiée des deux côtés ; arrêt forcé pendant l'envoi ; réponse perdue ; changement de compte ; espace plein ; ancienne version présente ; réinstallation sur un appareil vide ; horloge décalée d'une heure ; 100 000 sessions au premier téléchargement.

## 5. Continuité

| Situation | Comportement | Statut |
| --- | --- | --- |
| Session lancée sur iPhone, ouverte sur Mac | Affichée avec l'heure de dernière confirmation | E (Focus partagé) |
| Pause, +5 min, fin depuis l'autre appareil | Commande avec révision attendue ; si périmée, relecture et nouveau choix | E |
| Hors ligne en mode partagé | La commande reste en attente ; aucune seconde fin enregistrée | E |
| Fin de session | Un seul enregistrement, un seul événement Calendrier | E |
| Préparation commencée, reprise ailleurs | Handoff : écran et réglages, jamais la propriété du minuteur | E |
| Deux départs hors ligne | Deux sessions distinctes, signalées, jamais fusionnées seules | E |
| Widgets et Watch | Lisent l'état du moteur, ne le possèdent pas | A, N |

Activation explicite sur chaque appareil. Le texte « confirmed » indique toujours l'âge de l'information. **Accepté quand :** la matrice départ, pause, reprise, ajustement, fin est passée dans les deux sens sur iPhone et Mac signés.

## 6. Qualité

- VoiceOver, clavier complet, tailles AX5, contraste AA, réduction des animations.
- Dix langues. Clair et sombre sur tous les écrans.
- Aucune donnée envoyée à un serveur tiers.

## 7. Ouvert

- Faisabilité et autorisation Apple des filtres.
- `resumeNote` existe-t-elle déjà dans `SessionDetail` ?
- Durée réelle de la synchro V3 sur appareils : jamais mesurée.
