# Recette réelle — Aevora 3.3

À exécuter sur des données synthétiques, avec deux appareils connectés au même compte iCloud de test. Noter la version, le build, l’OS, l’appareil, le compte/environnement iCloud, l’autorisation Calendrier et l’heure locale. Réinitialiser uniquement les données de test dédiées entre scénarios ; ne pas effacer de données personnelles.

Résultat par ligne : `☐ À faire` · `✓ Réussi` · `✗ Échec` · `— Non applicable`. Pour chaque échec, joindre étapes, attendu/observé, capture et journaux sans notes privées.

## Synchronisation et sessions

| # | Appareils | Étapes | Résultat attendu | État / notes |
|---|---|---|---|---|
| S1 | Mac + iPhone ; répéter avec iPad | Démarrer une concentration, attendre quelques secondes, puis modifier une note partagée sur l’autre appareil pendant l’intervalle. | La note converge sans attendre la fin ; aucune bannière « Waiting for interval end ». L’échéance et l’état canonique du minuteur restent cohérents. | ☐ |
| S2 | Mac + iPhone + iPad | Mettre l’appareil B hors ligne, éditer et enregistrer une note partagée sur A ; fermer/relancer A hors ligne ; reconnecter B et synchroniser ; relancer A. | Le brouillon local persiste ; une seule modification est confirmée, sans doublon ni perte. Vérifier le résultat sur chaque appareil. | ☐ |
| S3 | Deux appareils | Simuler une réponse réseau perdue après acceptation serveur d’une note, puis réessayer après relance. | Le reçu/révision confirme une seule mutation ; note conservée. | ☐ |
| S4 | Mac + iPhone | Préparer une nouvelle session (titre, activité, note), ouvrir l’éditeur, puis recevoir une modification distante pendant que la concentration ou la pause est active. | Préparation et éditeur restent intacts ; l’intervalle actif, les métadonnées Calendrier et les préférences capturées au départ ne sont pas remplacés par la préparation distante. | ☐ |
| S5 | Mac + iPhone + iPad | Pendant une session locale active, changer de compte iCloud ou simuler l’état de compte indisponible, puis rétablir le compte. | Les requêtes/réponses de l’ancien compte sont rejetées ; les données locales et l’unique moteur persistent ; aucun ancien consentement ne se réactive sans action explicite. | ☐ |
| S6 | Mac + iPhone | Comparer widgets, Live Activity/écran verrouillé et export CSV à une session dont la note contient une chaîne repérable. | La note privée n’apparaît ni dans les widgets/Live Activity/écran verrouillé ni dans le CSV ; l’export contient les champs autorisés. | ☐ |
| S7 | Chaque appareil | Avec iCloud activé, lancer une sync avant et pendant concentration puis pause ; répéter avec suspension/reprise et une seconde sync rapprochée. | Les changements additifs arrivent pendant l’intervalle ; pas de remplacement d’un état actif ; le minuteur partagé reste canonique et unique. | ☐ |

## Sessions manuelles et Calendrier réel

| # | Appareils | Étapes | Résultat attendu | État / notes |
|---|---|---|---|---|
| M1 | Mac, iPhone, iPad | Dans Historique, ajouter une session terminée avec date/heure, durée, titre, projet et note ; recommencer sans projet. | Une ligne par identité ; valeurs et attribution exactes ; totaux et objectif du jour augmentent de la durée ; note consultable dans les détails. Minuteur actif et cycles inchangés. | ☐ |
| M2 | Chaque appareil | Tenter une date future, une fin postérieure à maintenant, un titre vide et une durée invalide ; puis enregistrer une session valide. | Les saisies invalides sont refusées sans ligne partielle ; la session terminée est conservée après fermeture/relance. | ☐ |
| M3 | Chaque appareil | Ajouter une session manuelle puis partager/exporter l’historique CSV et lancer la synchronisation iCloud. | Session présente dans les totaux, l’export autorisé et l’archive/sync ; note absente du CSV. | ☐ |
| M4 | Chaque appareil | Autoriser Calendrier, choisir explicitement un calendrier et ajouter l’événement depuis le panneau de la session manuelle. Réessayer l’action. | Un événement unique avec titre, dates et note attendus ; la session locale reste unique. | ☐ |
| M5 | Chaque appareil | Refuser l’accès Calendrier, puis refaire avec autorisation refusée ou calendrier non modifiable. | La session locale reste enregistrée et consultable ; l’échec est indiqué sans rollback ni blocage de l’Historique. | ☐ |
| C1 | Mac, iPhone, iPad | Avec accès complet, créer un événement via Aevora, vérifier puis modifier titre, début/fin et note dans Historique ; recommencer après un échec EventKit simulé/induit. | Recherche par marqueur UUID en première ligne exacte ; ancienne ligne exacte `Pomodoro session <UUID>` reconnue. Sauvegarde met à jour le même événement et ses champs ensemble ; retry ne duplique pas. | ☐ |
| C2 | Calendrier réel | Créer un événement sans marqueur dont le titre/notes contiennent seulement l’UUID ailleurs, puis vérifier une session correspondante. | Aucun faux rapprochement, aucune adoption ou écriture rétroactive. | ☐ |
| C3 | Calendrier réel | Modifier plusieurs sessions historiques, puis comparer les événements qui n’ont pas été explicitement édités. | Seul l’événement de la session choisie change ; anciennes notes privées ne sont jamais diffusées implicitement. | ☐ |

## Interface, accessibilité et langues

| # | Plateforme | Étapes | Résultat attendu | État / notes |
|---|---|---|---|---|
| U1 | Mac | Ouvrir/masquer/restaurer la sidebar, sélectionner chaque section, ouvrir Historique puis le panneau d’ajout manuel. Tester clavier et trackpad. | Navigation, panneau et fermeture utilisables ; Historique reste stable et sélection graphique/clic ne dépend pas du survol. | ☐ |
| U2 | iPhone | Ouvrir Focus, la préparation, l’éditeur de note, l’ajout manuel et Historique ; afficher le clavier puis changer d’onglet. | Formulaires accessibles, brouillons conservés, commandes non masquées par clavier/safe area, retour sans état perdu. | ☐ |
| U3 | iPad | Tester en portrait/paysage et largeur multi-fenêtre ; ouvrir préparation, panneau latéral et Historique. | Panneau adapté à la largeur, contenu scrollable, commandes accessibles et aucune disposition tronquée. | ☐ |
| U4 | Mac, iPhone, iPad | Régler Dynamic Type / taille de texte système au minimum, défaut et maximum ; vérifier Focus, préparation, Historique et Calendrier. | Titres et erreurs lisibles, boutons utilisables, pas de chevauchement ni action inaccessible. | ☐ |
| U5 | Mac, iPhone, iPad | Répéter U1–U4 dans chaque langue : français (`fr`), anglais (`en`), allemand (`de`), espagnol (`es`), néerlandais (`nl`), vietnamien (`vi`), chinois simplifié (`zh-Hans`). | Libellés, erreurs, états de sync et Calendrier traduits ; pas de clé brute, troncature critique ou mélange de langues. | ☐ |

## Relevé par appareil

| Appareil / modèle | OS | Build Aevora | Compte iCloud de test | Calendrier / autorisation | S1–S7 | M1–M5 | C1–C3 | U1–U5 |
|---|---|---|---|---|---|---|---|---|
| Mac : | | | | | | | | |
| iPhone : | | | | | | | | |
| iPad : | | | | | | | | |

**Conclusion / défauts ouverts :**

**Captures et journaux expurgés :**
