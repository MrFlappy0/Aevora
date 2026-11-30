# Aevora — Design System cible

**Quiet Sophistication. Minimaliste en surface. Sophistiquée en profondeur.**

Cahier des charges du 30/11/2026, **à implémenter progressivement**, pas description du produit livré. Tâches DS-001/002/003 et domaines dans [ROADMAP](ROADMAP.md) ; architecture : [PROJECT_CONTEXT](PROJECT_CONTEXT.md). Aucun asset, Swift ou paramètre modifié par ce document. Les valeurs ci-dessous sont des spécifications initiales à vérifier sur rendu réel, pas des résultats de contraste ou de performance.

## Identité et principes

Conserver nom, icône actuelle, anneau circulaire interrompu signature, accent bleu, calme, composants Apple et absence de gamification imposée. L’anneau représente le temps ; il n’est pas un score. La sophistication vient de la précision des états, de l’accès immédiat aux commandes et de la continuité des surfaces. Aucune nouvelle police, illustration, bibliothèque d’icônes ou dépendance nécessaire.

Inspirations interprétées : Clock pour la primauté du temps, Fitness pour la lisibilité des arcs (sans anneaux de récompense), Calendar pour la densité desktop et les périodes, Reminders pour sélection/édition contextuelle, Control Center pour contrôle compact, Things 3 pour rythme et dévoilement progressif. Ne reprendre ni compositions propriétaires ni motifs décoratifs.

Un écran propose une action principale correspondant à son état. Une tâche liée est distinguée d’un titre libre par un libellé discret « Tâche liée » et une action Détacher ; choisir prépare, démarrer engage. Les fonctions avancées sont proches de leur contexte et non étalées sur l’accueil. Ne pas masquer une erreur de sauvegarde derrière une animation de réussite.

## Tokens sémantiques et surfaces

| Rôle cible | Clair | Sombre | Règle |
| --- | --- | --- | --- |
| canvas | Fond système de fenêtre/groupé | Fond système sombre | Ne pas figer un blanc/noir universel ; contenu stable |
| surface / elevated | Background système, niveau distinct au besoin | Surface légèrement élevée du système | Différencier par niveau, espacement et séparateur avant ombre |
| textPrimary / secondary | Couleurs label système | Couleurs label système | Secondary seulement pour informations non critiques |
| accentIdentity | Bleu asset existant proche #007AFF | Bleu adapté au contraste du contexte | Icône préservée ; accent d’identité ≠ garantie de contraste |
| actionPrimary | Bleu sémantique assez sombre pour libellé clair | Variante mesurée pour libellé/contexte sombre | Candidat clair #0060D6 à mesurer ; ne pas imposer blanc sur #007AFF aux petits textes |
| focus / recovery | Bleu / vert système adapté | Variantes dynamiques | Toujours texte et symbole ; jamais état porté seulement par la couleur |
| suspended / attention | Ambre/orange sémantique | Variante dynamique lisible | Texte principal neutre si orange insuffisant sur fond |
| error / destructive | Rouge système adapté | Variante dynamique | Error = problème ; destructive = conséquence d’une action, pas toute sortie |
| success / saved | Vert sémantique ponctuel | Variante dynamique | Présent seulement après sauvegarde acquittée |
| separator / focusRing | Séparateurs et focus système | Idem | Focus clavier net même sans couleur d’accent |

Contrastes à mesurer sur pixels finaux : texte courant ≥4,5:1 ; grand texte ≥3:1 ; composants/indices essentiels ≥3:1. Vérifier clair/sombre/contraste augmenté, fonds réels et états sélectionné/désactivé. Le ratio audit ≈4,02:1 du blanc sur bleu existant n’est pas suffisant pour du petit texte courant. Aucune valeur hex candidate n’est une certification.

Hiérarchie : **L0** canvas ; **L1** contenu stable (liste, cadran, graphique, formulaire) ; **L2** regroupement utile (préparation/détail) ; **L3** contrôles et navigation ; **L4** popover/sheet/confirmation système. Éviter carte dans carte pour chaque information. Ombre réservée aux surfaces réellement flottantes, très légère ; aucun halo permanent autour du cadran actif.

Liquid Glass : système pour navigation/toolbar/tab bar et contrôles pertinents ; custom glass seulement si avantage concret. Contenu, chiffres et graphiques restent stables. Pas de seconde capsule glass dans `tabViewBottomAccessory` déjà fournie par iOS ; respecter sa géométrie système. Mini et barre Mac ont un fallback opaque si Reduce Transparency. Limiter nombre de surfaces et conteneurs ; utiliser les conteneurs système lorsque plusieurs effets doivent réellement se combiner. Ces choix suivent [Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views), consulté via DocumentationSearch le 30/11 : Apple demande notamment de limiter les effets simultanés pour le rendu. Disponibilité exacte à recontrôler au moment du code.

## Typographie, rythme et formes

| Élément | Spécification cible |
| --- | --- |
| Texte | SF système ; styles sémantiques body/headline/subheadline/caption ; pas d’information indispensable en caption2 |
| Temps principal | Chiffres tabulaires SF, graisse light/regular, base indicative 64–80 pt iPhone/88–112 Mac large ; métrique relative et reflow, jamais clamp écrasant les commandes à AX5 |
| Temps discret | Base indicative 32–38 pt menu/Mini, relative à la taille/contraste ; contraintes propres aux surfaces système traitées séparément |
| Titres | title2/title3 selon domaine ; pas de titre marketing géant au-dessus du cadran ; titre long reflué, détails privés non répétés inutilement |
| Rythme | Unité 4 pt ; espaces 4/8/12/16/24/32/48 ; 8 intra-groupe, 16 entre éléments, 24–32 entre sections |
| Marges | iPhone 16–20 ; iPad 24 ; Mac 20–28 ; menu 16 ; géométrie système prioritaire |
| Rayons | 8 petits champs, 12 groupes compacts, 16–20 contenu important ; capsule pour commande/badge court ; pas de rayon propre par écran |
| Séparateurs | Système, alignés avec texte ; préférer espace au contour décoratif |
| SF Symbols | timer/circle, pause.fill, play.fill, leaf, checkmark.circle, exclamationmark.triangle, folder, magnifyingglass ; poids cohérent au texte |
| Commandes | Principal natif prominent ; secondaire bordered/plain selon contexte ; destructif dans confirmation, jamais adjacent comme action dominante à Démarrer |
| Cibles | App iOS/iPadOS ≥44×44 pt ; Mac contrôle compact possible mais cible aisée et clavier ; surfaces système selon contraintes réelles avec alternative dans l’app |

Au grand texte, réduire d’abord décoration/espace, puis placer actions et métadonnées verticalement ; si nécessaire remplacer anneau géant par temps lisible + progression compacte. Ne pas réduire le texte courant pour faire tenir une composition. Les labels ne dépendent pas du nombre de caractères ; 1–180 minutes, titres allemands et emoji doivent tenir sans ambiguïté.

## Composants et interactions

- **SessionDial** : arc restant et piste discrète, repère de début constant, graduations majeures hiérarchisées sans bruit. Au repos glissement + saisie directe + flèches + ajustement VoiceOver ; actif lecture seule ; suspendu ajustement du restant selon moteur. Jamais de deuxième calcul du temps concentré dans le composant.
- **SessionHeader** : état texte/symbole, titre ou « À ton rythme », contexte lié facultatif, heure de fin seulement quand pertinente. Publication/réception distante dans les détails, pas mélangées à l’heure de fin locale.
- **PrimarySessionAction** : Démarrer/Suspendre/Reprendre/Commencer la pause/Réessayer, disponibilité dérivée des commandes métier. Aucune bascule locale optimiste donnant une fausse réussite.
- **PreparationPanel** : durée puis contexte facultatif ; profils/préféré et récents/épinglés réutilisent les modèles existants. Présenter les objets tâches et les titres épinglés comme deux concepts distincts. Édition d’un profil ne change pas l’intervalle engagé.
- **TaskRow** : titre, projet, réalisé/estimé en sessions, Préparer et menu ; à AX5 métadonnées et actions sous le titre. Toute action de swipe/drag a une alternative visible/menu/clavier.
- **PeriodSelector / InsightChart** : période clairement attachée aux valeurs, axes/unités lisibles, comparaison neutre ; alternative tabulaire, pas de jugement de performance personnelle.
- **ServiceStatus** : local, consultation en cours, confirmé à date, conflit, indisponible, refus, erreur, attente minuteur distincts. Une capacité configurée n’est pas un service connecté.
- **OperationFeedback** : message dans le contexte, retry et brouillon conservé ; erreur technique détaillée à la demande, sans UUID au premier plan ni titre privé dans diagnostics.

États de contrôle : normal, hover (Mac/pointeur seulement), pressed, focus clavier, sélectionné, désactivé avec explication si non évidente, loading sans double envoi. Ne pas utiliser un tooltip comme seule source de sens ; libellé VoiceOver à toute commande iconique. Les actions interdites par une fin en attente restent réellement interdites à l’exécution, même si une autre fenêtre change l’état entre affichage et clic.

## Mouvement et feedback

Transitions fonctionnelles brèves, 150–220 ms comme plage initiale, interruptibles ; redimensionnement et rotation sans effet de célébration. Arc et chiffres peuvent accompagner une transition mais ne déclenchent aucune commande. Aucun réseau/persist par frame. Pas de rebond décoratif, confettis, respiration ou halo animé en continu.

Reduce Motion : changement direct ou fondu bref, pas de morph ni déplacement ; désactiver transitions numériques si gênantes. Reduce Transparency : surface opaque équivalente, mêmes contrastes et hiérarchie. Le tactile accompagne un choix/fin si la préférence le permet ; clarifier cadran vs retour de fin (IOS-003), pas de répétition au tick. Sons et permissions système restent facultatifs.

## États de session — contrat visuel cible

| État | Hiérarchie et identité | Principal / secondaire | Risque à éviter |
| --- | --- | --- | --- |
| Prêt | Anneau bleu discret, durée réglable, contexte facultatif | Démarrer / profils, tâche, durée | Départ implicite lors d’un choix |
| Concentration | Temps restant bleu dominant, titre, fin prévue | Suspendre / +5, terminer, immersion | Faire varier le titre ou l’attribution active |
| Concentration suspendue | Temps figé, pause symbolique orange, texte « Concentration suspendue » | Reprendre / ajuster, +5, terminer | Confondre suspension et récupération |
| Pause prête | Récap sauvegardé et durée de récupération disponible | Commencer la pause / préparer prochaine concentration | Masquer une fin encore en attente |
| Pause de récupération | Feuille/vert, temps restant, contexte de cycle | Suspendre / finir la pause selon commandes | Enregistrer la pause comme concentration |
| Pause suspendue | Feuille + suspension et temps figé | Reprendre / sortie explicite | Changer le temps concentré passé |
| Session terminée sauvegardée | Minutes effectivement conservées, check discret | Pause ou prochaine préparation selon contexte | Afficher réussite avant save |
| Enregistrement en attente | Message prioritaire stable, identité conservée, temps non accru | Réessayer / détail erreur | Nouveau départ, abandon ou perte silencieuse |
| Erreur facultative | Bannière locale non bloquante, texte lisible | Réessayer le service / continuer focus | Mettre tout le minuteur en erreur pour EventKit |
| Session distante | Appareil, phase, estimation et « Lecture seule » | Ouvrir détails / masquer selon UX validée | Apparence de session locale contrôlable |
| Projection incertaine | Estimation atténuée, avertissement texte/symbole et date | Détails / réessai lecture si pertinent | Déclarer une fin ou reprendre propriété à zéro |

## Composition par plateforme

Mac : compact initial à tester 480×440, standard autour de 900×700, étendu dès que deux zones utiles tiennent. Ces repères ne sont pas des conditions fixes : la largeur du contenu, le texte et la sidebar décident. Sidebar navigation, toolbar commandes de domaine, inspecteur uniquement avec sélection. Exploiter la largeur sans étirer paragraphes/champs à l’infini. Focus actif peut rester centré avec contexte latéral facultatif.

iPhone : quatre onglets natifs, retour au Focus depuis accessoire hors onglet Focus ; action principale dans safe area, ne recouvre pas champ/clavier. Contenu défilant si hauteur faible. Prioriser grand texte sur forme du cadran. iPad : colonnes à la largeur disponible, préparation et détail facultatifs ; sous faible largeur, revenir à un parcours lisible sans perdre sélection ni brouillon. Ne déduire aucun layout du modèle matériel seul.

Wireframes indicatifs, non maquettes pixel :

```text
Mac standard                         iPhone prêt
┌Sidebar──┬────Toolbar────────────┐   ┌──Titre / contexte────┐
│Focus    │ État / tâche          │   │       Cadran         │
│Tasks    │   Cadran   Préparation│   │     Durée rapide     │
│History  │   Temps    Contexte   │   │ Préparation repliable│
│         │ Principal / secondaires│ │      Démarrer        │
└─────────┴───────────────────────┘   └──Tab bar native──────┘

Menu prêt / actif
┌──Aevora · état──────────┐
│ Durée ou temps restant │
│ Contexte / profil      │
│ Principal              │
│ Actions contextuelles  │
│ Bilan du jour discret  │
│ Mini / Fenêtre         │
└────────────────────────┘
```

## Spécifications par écran

Les règles tokens, motion, safe areas, clavier, sept langues et VoiceOver précédentes s’appliquent à **chaque ligne**. La colonne interactions précise l’animation utile ; à Reduce Motion, appliquer le remplacement défini ci-dessus. États chargement/vide/erreur et contenu long doivent être conçus dès le lot, pas ajoutés après la refonte.

| Interface | Hiérarchie et structure | Interactions / animation | Adaptation et états | Accessibilité particulière |
| --- | --- | --- | --- | --- |
| Accueil Focus macOS | Sidebar/toolbar ; état/titre ; cadran ; principal ; préparation latérale si utile ; objectif discret | Saisie durée, profils/tâches sans départ ; ⌘Retour conservé selon contexte ; transition préparation→actif courte | Compact vertical, standard deux zones, large contexte facultatif ; prêt/pause prête/erreur | Ordre titre→temps→préparation→action ; flèches et saisie sans geste circulaire |
| Accueil Focus iOS | Titre court, cadran, presets, contexte repliable, Démarrer en safe area | Toucher presets, champ et sélecteur natif ; haptique de sélection selon préférence | Petit écran/paysage : cadran réduit avant texte ; clavier fait défiler le champ | Labels durée et unité ; cibles 44 ; AX5 actions verticales |
| Focus actif | État et titre ; temps au centre de l’anneau ; fin ; Suspendre ; +5/Terminer secondaires | Suspendre instantanément via commande ; chiffres non sautillants ; immersion disponible | Même logique menu/Mini/app ; pas d’édition préparation active ; fin en attente prend priorité | Temps annoncé avec unités, aucune annonce automatique par seconde |
| Focus suspendu | Même placement du temps figé ; texte explicite de suspension ; restant ajustable | Reprendre principal ; saisie restant ne modifie pas le temps acquis ; confirmation de fin | Reflow des commandes sans déplacer brutalement le principal | État distinct de pause de récupération ; VoiceOver ajustable avec valeur |
| Pause | Feuille/vert, durée restante, cycle si configuré ; Suspendre/Reprendre selon état | Départ explicite sauf auto-start choisi ; sortie décrite sans enregistrer focus | Pause prête vs active vs suspendue ; anneau restauré stable | Mot « récupération » dans label, couleur non suffisante |
| Fin de session | Succès après save seulement, minutes conservées et tâche ; prochaine étape | Commencer pause ou préparer selon configuration ; prochaine tâche accessible ; check discret sans confettis | Save échoué remplace réussite par retry ; pas deux principaux concurrents | Annonce de résultat une fois, focus sur nouvelle action après confirmation |
| Immersion | Temps/cadran et principal ; titre discret ; sortir immersion accessible | Entrer/sortir par commande explicite ; contrôle masqué seulement si immédiatement retrouvable | Petite hauteur : temps + commandes ; respecte mode existant ; plein écran Mac distinct | Échapper/sortir au clavier, aucun piège de focus ; VO retrouve action |
| Tâches macOS | Toolbar recherche/ajout ; filtres ; liste/table sélection ; détail/inspecteur | Préparer, édition, réordre clavier/drag ; menu contextuel ; multisélection sûre | À faible largeur détail dans navigation ; AX5 ligne verticale ; vide/terminé/filtré distincts | Nom, projet, sessions réalisées/prévues ; sélection exposée ; alternatives au drag |
| Tâches iOS | Recherche, filtre projet/statut, liste, ajout ; détail mobile | Swipe Préparer/Terminer avec alternatives ; édition sheet ; animation de déplacement brève | AX5 titre en pleine largeur ; terminées repliables ; estimations saisissables | Pas d’action cachée uniquement dans swipe ; menu nommé par tâche |
| Historique macOS | Choix Bilan/Sessions ; période/recherche en toolbar ; Bilan graphiques et objectifs ; Sessions table | Sélection jour/période, détail, correction, corbeille/CSV ; inspecteur pertinent | Large : graphe+répartition ; compact pile ; export reste complet | Table clavier, tri annoncé, tableau de données alternatif ; heatmap sélection accessible |
| Historique iOS | Bilan/Sessions visible tôt ; résumé jour indépendant ; période ; graphiques/sessions défilants | Filtres sheet récapitulés, recherche et drill-down ; transitions sans perdre période | Pas de longue liste avant commandes ; année navigable ; vide filtré distingue zéro donnée | Graphiques annotés, unités/dénominateurs explicites, accès liste des jours |
| Réglages macOS | Scène Settings native, catégories latérales/toolbar et détail formulaire | ⌘, ; recherche ; commandes permissions ouvrent bon réglage système ; pas d’animation décorative | Toutes préférences actuelles ; fenêtre étroite défilante ; statut service lisible | Navigation catégories/clavier, valeur et aide associées, erreur inline |
| Réglages iOS | Navigation liste de catégories/recherche, détails natifs ; résumé capacités secondaire | Toggles directs, durée avec saisie et validation, permissions seulement au besoin | Refus/indisponible/en attente explicites ; toutes préférences et données conservées | Labels explicites ; pas de texte explicatif minuscule indispensable ; erreurs VO |
| Barre des menus | Popover indicatif 320–360 pt adapté ; état/temps ; préparation ou actions ; bilan ; sorties | Recherche inline, presets/profil/préféré/récents/épingles ; conserver/abandon confirmé ; prochaine tâche ; transition interne courte | Hauteur plafonnée à l’espace écran avec scroll ; prêt/actif/pause/save pending ; aucune timeline au repos | Tout au clavier, recherche focus seulement à la demande, Esc ferme ; labels complets |
| Mini-minuteur | Compact : temps + principal ; développé facultatif : titre/progression/secondaires | Déplacer fenêtre depuis zone non interactive ; retour Focus ; fermer ne termine pas ; expansion sans saut | Flottant opt-in, écrans/Spaces et position hors écran récupérables ; fond opaque si requis | Commandes nommées, temps relatif lisible, clavier/VoiceOver, cible fermer suffisante |
| Dynamic Island compacte | Symbole état et temps tabulaire ; minimale symbole signifiant | Ouvrir Focus ; pas de contrôle caché miniature ; actualisation par rendu système | Focus/pause/suspension/stale distincts ; aucun titre privé par défaut | Label état + restant ; symbole minimal nommé ; pas de promesse de scaling comme écran app |
| Dynamic Island développée | État, temps dominant, titre autorisé ; principal et +5 si valide | Intent explicite suspendre/reprendre ; pause seulement après identité sûre ; retour app pour erreur complexe | Largeurs selon temps/locale ; échéance atteinte atténuée avec confirmation requise | Commandes compréhensibles, valeurs lisibles et non uniquement icônes ; contraintes système recettées |
| Live Activity verrouillée | État, temps, progrès, titre autorisé ; commandes au second niveau | Même contrat que l’Island ; état synchronisé aux transitions ; ouverture app pour réconciliation | Refus système/expiration/fin attendue ; aucune activité au repos ; pas de fausse réussite de save | Contrastes sur fond hébergé, ordre logique et labels des commandes, pas d’annonce à chaque tick |
| Widgets | Small : état/temps ou départ profil ; Medium : contexte autorisé et commandes utiles | Config profil/durée, départ explicite, lien ou Intent selon plateforme ; pas d’animation custom permanente | App Group absent, profil supprimé, snapshot périmé et masquage titre explicites | Double consentement titre ; contenu compréhensible sans couleur ; labels de toutes actions |
| Control Center | Contrôle système bref : état + commande supportée | Réutilise commandes idempotentes, retour système ; Action Button via intégration supportée | Capacité/OS et cold start vérifiés ; aucune parité Mac inventée ; repli vers app | Label cohérent Siri/Intent ; résultat attendu distinct de l’action toggle répétée |
| Interfaces iPadOS | Sidebar et domaine ; détail facultatif, Focus + préparation ; History à deux zones | Clavier/pointeur, sélection/détail, réordre et panneaux ; transition de colonnes sans perte d’état | Multitâche/fenêtre redimensionnée : une à trois zones selon place, pas selon appareil | Focus clavier conservé, texte AX5 peut imposer une colonne ; toucher et pointeur équivalents |
| Carte distante | Appareil + « Lecture seule », phase et temps estimé ; fraîcheur courte ; détails datés | Développer détails et retry ; aucun bouton de commande locale sous carte distante | Incertitude/plusieurs propriétaires/offline/zéro publié ; pas de moteur ni historique lecteur | Identifiant technique retiré de l’annonce principale ; dates/limites en lecture structurée |
| États vides | Symbole simple, titre factuel, explication courte et une action utile | Ajouter tâche, démarrer focus ou effacer filtre selon cause | Distinguer aucune donnée, aucun résultat et service inaccessible ; pas d’image générée nécessaire | Texte et action accessibles ; ne pas faire du symbole un élément VO séparé inutile |
| Erreurs | Contexte conservé, message lisible, réessai et détail facultatif | Retry explicite, pas de dismiss qui perd le brouillon ou la fin | Erreur stockage bloquante récupérable ; erreur service facultative non bloquante | Annonce unique, focus message puis action ; codes techniques secondaires |
| Confirmations | Titre conséquence, durée conservable si pertinent ; conserver/abandonner/continuer | Pause avant choix selon contrat existant ; Continuer reprend seulement si précédemment actif | Sheet/dialog natif par plateforme ; abandon jamais défaut ; fin pending interdit sortie destructive | Ordre et rôles système, intitulé précis, aucun bouton ambigu « OK » |
| Onboarding | Premier Focus utilisable immédiatement ; aide courte ignorable et rejouable | Expliquer une fonction au premier usage ; demander permission au contexte d’activation | Aucune obligation de compte, notification ou calendrier ; migration ne rejoue pas les choix | Parcours intégral VO et sept langues ; ne pas détourner focus avant Démarrer |

## Données, graphiques et préférences

Graphiques : bleu pour durée, séries secondaires différenciées aussi par marque/label ; axes simples, unités explicites et mêmes bornes pour comparaisons. Heatmap garde 365/366 jours et cinq intensités mais propose une sélection de jour accessible ; ne pas agrandir les cibles superposées de 11 à 44 pt. L’alternative liste/calendrier possède de vraies cibles et le trait sélectionné. Les objectifs sont personnels, repos sans pénalité, aucune « productivité » inventée à partir du nombre de sessions.

Historique : tout le temps reste attribué à startedAt local ; aucun segment historique reconstruit. Estimé vs réalisé = sessions, jamais minutes déduites d’une estimation. Le résumé d’aujourd’hui ne change pas avec les filtres d’exploration ; l’afficher comme un périmètre indépendant.

Réglages : inventorier toutes les clés existantes avant recomposition. Catégories cibles : Minuteur/cycles, Profils/préparation, Apparence/immersion/langue, Objectifs/historique, Notifications/sons/tactile, Calendrier, Surfaces/Raccourcis/Spotlight, iCloud (archive et projection séparées), Sauvegardes/export, Aide/diagnostics/À propos. Aucun réglage existant ne disparaît parce qu’il n’est pas répété dans cette liste.

## Grille de validation visuelle

Pour chaque domaine livré : capture réelle datée avec build/destination, petit et grand format, état principal et erreur, clair/sombre, allemand/chinois, AX5 là où applicable ; pointer ce qui est preview seulement. Revoir temps dominant, action unique identifiable, espace utile, calme et cohérence intersurfaces. Tester Reduce Motion/Transparency, contraste augmenté, VoiceOver vocal et clavier sur matériel pour les parcours concernés.

Critères qualitatifs vérifiables : démarrage sans préparation en une action ; préparation avancée trouvable sans masquer Démarrer ; menu autonome pour une journée ; aucune commande essentielle coupée à petite taille ; aucune couleur seule pour l’état ; aucune transition qui perd sélection, brouillon, attribution ou fin ; pas de scintillement de chiffres ; pas d’effet qui nécessite des réveils au repos. Les budgets numériques de fluidité/énergie viennent de PERF-001, pas d’une promesse esthétique. Une validation de design n’est acquise qu’après comparaison au cahier des charges et recette, pas par compilation.

## Jalon de conception haute fidélité — DS-004

**Obligatoire avant toute généralisation des nouvelles interfaces.** La conformité SwiftUI, un build vert ou une grille de tokens ne prouvent pas l’excellence graphique. La cible doit être immédiatement perceptible : proportions plus justes, hiérarchie du temps plus nette, densité réellement native et anneau distinctif, avec une sobriété qui conserve la richesse des fonctions. Une simple recoloration de l’existant ne satisfait pas ce jalon.

Créer dans un futur lot DS-004 des previews SwiftUI isolées, composées avec données fictives déterministes et actions sans effets. Aucune lecture des magasins personnels, accès CloudKit/EventKit/notifications, runtime partagé ou tick réseau ; SwiftData mémoire explicitement local si indispensable. Les variantes sont des compositions exécutables, pas du code de production inaccessible à la revue. Privilégier un petit jeu de fixtures réutilisable plutôt qu’une architecture parallèle. Préviews et fixtures restent en compilation de développement ; aucun point d’entrée utilisateur fictif ajouté.

| Planche haute fidélité | Variantes à présenter côte à côte |
| --- | --- |
| Focus macOS | Compact 480×440, standard 900×700, étendu avec contexte utile ; prêt, actif, suspendu et pause de récupération |
| Tasks macOS | File peu/fortement remplie, recherche, sélection/détail ; titres longs et AX5 reflué |
| History Overview | Bilan jour/période, rythme, objectif, heatmap et répartition projet ; données identiques aux Sessions |
| History Sessions | Table/liste, filtres, recherche, détail/correction et corbeille ; vide filtré distinct |
| Réglages macOS | Scène native, catégories et détail ; états permission refusée, sync indisponible et sauvegarde |
| Menu Bar Command Center | Préparation complète, actif/suspendu, récupération, fin sauvegardée, save en attente, bilan/objectif ; popover compact crédible |
| Mini Player | Compact et développé facultatif, actif/suspendu/récupération/erreur ; contrôles lisibles sur fond opaque alternatif |
| Focus iPhone | Petit/grand iPhone, prêt/actif/suspendu/pause/fin, clavier et immersion ; safe areas et accessoire |
| Tasks iPhone | Recherche, filtres, détail/édition et grands textes ; toucher prioritaire |
| History iPhone | Overview et Sessions, période, graphiques et alternatives accessibles |
| Réglages iPhone | Catégories/détail, préférences avancées accessibles et guide facultatif |
| iPad adaptatif | Étroit/moyen/large, colonnes et panneau contextuel ; redimensionnement préservant sélection et hiérarchie |
| Dynamic Island | Compacte/minimale/développée ; concentration, suspension, récupération, stale/expiration |
| Live Activities | Verrouillage, titre masqué/autorisé, temps dominant et commandes par état |
| Widgets | Small/Medium, prêt/actif/suspendu/expiré/profil supprimé/App Group absent ; confidentialité |
| Apparences transversales | Clair/sombre sur toutes planches ; contrastes augmentés, Reduce Transparency/Reduce Motion sur composants concernés |

Chaque planche doit rendre évaluables composition, proportions, marges/alignements, niveaux de surfaces, matériaux, typographie, précision des commandes et différenciation Mac/iPhone/iPad. Présenter au minimum un contenu court et long, puis allemand/chinois et AX5 sur les parcours à risque. Les limites des surfaces système ne sont pas un prétexte pour réduire les écrans ordinaires aux mêmes contraintes.

**Point de validation artistique du propriétaire** : dossier de captures/rendus identifiés par variante et SHA, comparaison avec baseline TEST-002, démonstration des transitions brèves et liste des arbitrages. Évaluer explicitement « immédiatement différent », « distinctif Aevora », « calme », « Apple natif par plateforme » et « finition premium ». Chaque critère reçoit une observation concrète, pas un score arbitraire. Corriger la direction avant propagation si les compositions ne convainquent pas.

Statuts DS-004 : Implémenté quand les previews et leur matrice sont réellement rendues ; Validé seulement après revue graphique explicite du propriétaire et contrôles d’accessibilité applicables. Aucune approbation artistique n’est déduite d’un timeout, d’une compilation ou du silence. DS-001 et la propagation des composants/écrans dépendent de ce point de validation. Les corrections métier/AX ciblées restent indépendantes.
