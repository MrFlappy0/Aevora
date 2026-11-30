# Transformation Aevora — point de reprise

Mise à jour : **30/11/2026**. Phase actuelle : **00 consolidée**, phase 01 prochaine. **Aucun développement de transformation commencé.** La roadmap décrit le futur ; les fonctions déjà existantes sont recensées dans CURRENT_STATE.

- Terminée : DOC-001, consolidation documentaire, après vérification des liens/IDs/dépendances et empreintes ; preuve dans VALIDATION, entrée « Consolidation documentaire ».
- En cours : aucune tâche de développement.
- Prochaines : TEST-001 baseline du checkout, puis TEST-002 références visuelles et TEST-003 capacités signées/convergence. Première correction ciblée ensuite : CORE-001 ; première fondation à risque : CORE-002 avant ARCH-001 et le menu.
- Décisions : noyau/moteur/runtime conservés ; séparation logique avant déplacement physique ; Design System partagé, présentations natives différenciées ; menu Mac priorité majeure ; aucune nouvelle target/package d’architecture ; sept langues ; sujets Flow/Watch/distant/transfert hors chemin critique.
- Fichiers de consolidation : AGENTS, CURRENT_STATE, PROJECT_CONTEXT, ROADMAP, LOCAL_DEVELOPMENT, VALIDATION, bannières AUDIT_PROGRESS/Delivery README ; nouveaux DESIGN_SYSTEM, ce suivi, CONSOLIDATION_REPORT, archive des anciennes ROADMAP/CURRENT_STATE/LOCAL_DEVELOPMENT. Aucun déplacement des documents référencés par Xcode.
- Tests : aucun build/test applicatif relancé (documentation seule). Référence historique audit 30/11 : 145 Mac, 145 simulateur iOS, 97 SwiftPM ; builds Mac/iOS et parité réussis à cette date. Ne pas les attribuer à cette mission.
- Blocages/limites : recette physique de projection active et schéma non validés, convergence historique complète non prouvée malgré témoignage utilisateur positif ; accès/autorisation de schéma distincts. Outils Instruments historiquement bloqués Cocoa 513 à réexaminer. Pas de validation actuelle des previews/macOS/VoiceOver vocal.
- Matériel restant : Mac+iPhone signés même compte/environnement, EventKit permissions/reprise, notifications/sons/haptique, widgets/Controls/Live Activities verrouillées/Siri, Handoff/filtre Concentration ; iPad multitâche/clavier ; Spaces/multi-écrans et endurance.

## Reprendre sans recharger tout l’audit

1. Lire AGENTS → CURRENT_STATE → ce fichier → tâche ROADMAP et dépendances ; DESIGN_SYSTEM pour UI ; PROJECT_CONTEXT pour propriétaires et fichiers.
2. Inspecter Git **avant toute modification**. État initial de cette mission : project.pbxproj et ICLOUD_PRODUCTION modifiés ; audit ajouté/indexé. Ne jamais rétablir ces fichiers depuis HEAD ni inclure ces changements dans un lot sans instruction.
3. Consulter CONSOLIDATION_REPORT pour preuves/tri, puis seulement l’entrée B/U/V/W/T concernée et les documents spécialisés. Les copies Archives et anciens IDs avec tiret sont historiques.
4. Cadrer un lot, relire symboles/tests, vérifier dépendances et passer son statut à En cours. À la fin distinguer Implémenté de Validé ; consigner cas réellement exécutés, destination, résultat, limites et prochaine action dans VALIDATION puis actualiser ce suivi.
5. Mandat préparatoire : pas de Swift ni livraison ; le complément workflow autorise désormais commits/push ordinaires contrôlés. Lire RELEASE_WORKFLOW avant opération Git et vérifier les triggers serveur. Une future mission doit autoriser son périmètre de code ; TestFlight attend un jalon explicitement autorisé.

Complément Xcode du 30/11 : références des trois nouveaux documents racines ajoutées, groupe Archives pour copie historique et README Delivery, sans déplacement physique ni target membership. XcodeGlob confirme 15 Markdown visibles ; seuls les objets de référencement de project.pbxproj changent sur autorisation complémentaire. AGENTS contient la règle pour les prochains documents. Preuve : dernière entrée VALIDATION ; les interdictions de code/livraison restent applicables ; l’interdiction Git ordinaire a ensuite été remplacée par le complément workflow.

## Complément workflow — 30/11

RELEASE_WORKFLOW créé et référencé à la racine Xcode ; AGENTS et renvois alignés sur autorisation Git permanente. Branches/tags/remote/hooks/scripts/scheme/signature/version inspectés, GitHub connecté et refs distantes lus. Aucun script/hook/numéro modifié. GIT-001/CI-001/CI-002/VERSION-001/TESTFLIGHT-001 ajoutés ; validation distante du workflow reste ouverte. Vérification manuelle demandée des triggers avant push ; commit documentaire contrôlé avec auto-push neutralisé. Le SHA et le résultat effectif de synchronisation sont à relever après exécution, sans les confondre avec une livraison. Travail utilisateur ICLOUD_PRODUCTION et audit indexé exclus du commit ; références Xcode utilisateur conservées séparément si index partiel.

Sauvegarde documentaire créée : `5cb00bb6ecd7aff5d2adfd65cb9c9a8e628ac28c` (`docs: consolidate Aevora roadmap, design system and release workflow`). Push en attente de confirmation des triggers serveur Apple ; ne pas déduire tag-only du manifeste ou du statut GitHub vide. Un commit de suivi conserve ce relevé. Restent hors commit les trois changements utilisateur initiaux : audit indexé, référence Xcode de cet audit et ICLOUD_PRODUCTION. Reprise Git : lire les deux derniers commits, vérifier remote/main et confirmer absence de distribution sur push de branche, puis pousser sans tag et relever le SHA serveur. Ne pas refaire la consolidation ni lancer la transformation avant son mandat.
