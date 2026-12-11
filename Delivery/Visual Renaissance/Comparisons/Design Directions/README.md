# Design Lab — directions Focus

## Conditions de rendu

Les trois candidats réutilisent les fixtures et composants de `Aevora/DesignLab/DesignLabDirections.swift` : état prêt, durée de 25 minutes, tâche liée et profil synthétiques. Les previews Xcode ont été rendues sur iPhone 18 Pro / iOS 27.2, en anglais et en apparence claire. Ce sont des rendus SwiftUI de prototypes du Design Lab, pas des captures de l’application exécutée ni des visuels destinés au Store ou au site.

## Candidats

### A — Pure Precision

![Direction A — Pure Precision](direction-a-pure-precision-light.png)

Le cadran et la tâche dominent; les éléments secondaires restent très sobres. La lecture est précise et durable, avec moins de contexte sur le cycle et la journée.

### B — Quiet Intelligence

![Direction B — Quiet Intelligence](direction-b-quiet-intelligence-light.png)

Le cadran reste central, tandis que le cycle, le profil et la préparation apparaissent dans leurs zones dédiées. Cette direction ajoute du contexte utile sans habillage décoratif supplémentaire.

### C — Refined Atmosphere

![Direction C — Refined Atmosphere](direction-c-refined-atmosphere-light.png)

Le halo bleu et les surfaces superposées donnent plus de présence visuelle. Ils ajoutent aussi des couches autour de l’action principale et du cadran.

## Comparaison

Évaluation visuelle comparative, à partir de ces rendus statiques. Les critères d’accessibilité ci-dessous portent seulement sur la lisibilité apparente; ils ne remplacent ni un audit VoiceOver, ni une mesure Dynamic Type, ni un essai utilisateur.

| Critère | A — Pure Precision | B — Quiet Intelligence | C — Refined Atmosphere |
| --- | --- | --- | --- |
| Impact visuel immédiat | Fort | Fort | Très fort |
| Précision | Très forte | Très forte | Bonne |
| Modernité | Bonne | Très bonne | Bonne |
| Originalité | Modérée | Bonne | Très bonne |
| Lisibilité | Très bonne | Très bonne | Bonne |
| Ergonomie | Bonne | Très bonne | Bonne |
| Cohérence native | Très bonne | Très bonne | Bonne |
| Accessibilité visuelle | Bonne | Bonne | À confirmer avec le halo et les couches |
| Durabilité | Très bonne | Très bonne | Modérée, davantage liée à l’effet visuel |

## Direction retenue

**B — Quiet Intelligence** offre le meilleur équilibre entre précision du cadran, contexte immédiatement utile, simplicité native et sobriété durable. Cette sélection guide la refonte intégrée, sans reprendre littéralement le prototype : l’écran Focus final met l’action et le cadran 300° au premier plan, garde la préparation facultative et ne montre les états de synchronisation qu’en cas d’attente ou d’action requise. Les captures authentiques finales se trouvent sous `Delivery/Visual Renaissance/Original Captures/`.

## Fichiers et empreintes

| Fichier | Dimensions | SHA-256 |
| --- | ---: | --- |
| `direction-a-pure-precision-light.png` | 689 × 1500 | `604f487a1bb05f6ee139bc1744f172adcd73620213bc05066e3412a6c22803fc` |
| `direction-b-quiet-intelligence-light.png` | 689 × 1500 | `395ba7d3f35c3c6b0c8fc2c3f150fdea0c31f8bd2d7662e8cdcfe8dc60d4cfc5` |
| `direction-c-refined-atmosphere-light.png` | 689 × 1500 | `a24510e9f259544cf9efdc586f52ce42e9c7d724b8a6f7b9e64c37d42fe9c0fb` |

Ces prototypes restent dans le dossier Comparisons et ne font pas partie de `assets.json`, qui décrit les captures authentiques de l’application exécutée.
