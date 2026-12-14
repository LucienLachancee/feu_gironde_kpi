# Modèle dimensionnel : grains, étoile, matrice en bus

Démarche Kimball : processus → grain → dimensions → mesures, au service de Q1-Q4.

## 1. Grain des faits

| Fait | Processus | Grain (une ligne = …) | Question |
|---|---|---|---|
| `fct_departs_feu` | Départ de feu enregistré dans la BDIFF | un feu de forêt, à sa date de première alerte, dans la version de sa commune en vigueur à cette date | Q2, Q3 |
| `fct_conditions_commune_jour` | Conditions quotidiennes de danger et d'activité feu | une commune (géographie 2026) un jour donné, de 2006 à aujourd'hui, jours sans feu compris | Q1, Q2 |
| `fct_danger_prevu_departement_jour` | Prévision publique du danger (Météo des forêts) | un département un jour cible, avec le niveau annoncé la veille et l'avant-veille ; aucun jour hors saison | Q1, Q3 |
| `fct_exposition_commune` | Inventaire des enjeux exposés (photographie) | une commune de Gironde (géographie 2026) à une date de référence (millésime des sources) | Q4 |

## 2. Mesures et additivité

| Fait | Mesure | Unité | Additivité | Remarque |
|---|---|---|---|---|
| fct_departs_feu | `nb_feux` (= 1) | feux | additive | |
| | `surface_ha` | ha | additive | surface moyenne = somme / nombre (non additive) |
| | `est_grand_feu` | booléen | non additive (indicateur) | seuil `seuil_grand_feu_ha` |
| | `fwi_jour` | indice | non additive | contexte du jour (maille de la commune) |
| | `niveau_prevu_veille` | niveau 1-4 | non additive (ordinale) | Météo des forêts, 2024 → |
| | `nb_feux_meme_jour_departement`, `nb_feux_meme_jour_massif` | feux | non additive (contexte répété sur chaque feu du jour) | massif = Gironde + Landes |
| fct_conditions_commune_jour | `nb_departs`, `surface_brulee_ha` | feux, ha | additives (communes, jours) | 0 quand aucun feu : les zéros sont des faits |
| | `fwi` | indice | non additive | moyenne, maximum, quantiles seulement |
| fct_danger_prevu_departement_jour | `niveau_prevu_veille`, `niveau_prevu_avant_veille` | niveau | non additives (ordinales) | |
| fct_exposition_commune | `surface_vegetation_inflammable_ha`, `surface_vegetation_ha`, `surface_commune_ha` | ha | additives entre communes | |
| | `nb_batiments`, `nb_batiments_exposes`, `nb_batiments_residentiels_exposes` | bâtiments | additives entre communes | |
| | `population_municipale`, `capacite_accueil_personnes` | habitants, personnes | semi-additives : entre communes à une date, pas dans le temps | |
| | `part_batiments_exposes`, `part_surface_inflammable` | % | non additives | recalculer à partir des sommes |

## 3. Dimensions

| Dimension | Grain | Type | Remarque |
|---|---|---|---|
| `dim_date` | un jour (2006-01-01 → 31/12 de l'année en cours) | statique | année, mois, semaine ISO, jour de l'année, saison, indicateurs juin / été |
| `dim_territoire` | une version de commune (code + période de validité) | SCD2 | construite depuis le COG historique, pas par `dbt snapshot` |
| `dim_commune` | une commune du COG 2026 | type 1 (état actuel) | géographie de décision 2026 ; département, maille FWI |
| `dim_departement` | un département | statique | dimension conforme partagée par tous les faits |
| `dim_maille_fwi` | une maille 0,25° | statique | centre, communes rattachées |
| `dim_classe_fwi` | une classe de danger FWI | statique | seuils EFFIS (non vérifiés : documentation EFFIS inaccessible, O07, D42) |
| `dim_niveau_meteo_forets` | un niveau 1-4 | statique | |

## 4. Schéma en étoile

Fait central (`fct_departs_feu`) :

```
            dim_date     dim_classe_fwi     dim_niveau_meteo_forets
                  \            |            /
 dim_territoire ── fct_departs_feu ── dim_commune (2026)
   (SCD2)         /            \
       dim_maille_fwi       dim_departement
```

Les quatre faits partagent deux dimensions conformes : `dim_date` et le territoire
(`dim_commune` / `dim_departement`, `dim_territoire` pour la version à date). Exemple : croiser le
danger prévu d'un département avec les feux du même jour.

## 5. Matrice en bus

| Fait ↓ / Dimension → | date | territoire à date (SCD2) | commune 2026 | département | maille FWI | classe FWI | niveau MdF |
|---|---|---|---|---|---|---|---|
| Départs de feu (`fct_departs_feu`) | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ | ✔ |
| Conditions commune × jour | ✔ | | ✔ | ✔ | ✔ | ✔ | |
| Danger prévu département × jour | ✔ | | | ✔ | | | ✔ |
| Exposition des communes | ✔ (date de référence) | | ✔ | ✔ | | | |
| *Interventions SDIS (futur, M5)* | *✔* | *✔* | *✔* | *✔* | | | *✔* |

Un fait « intervention » (manque M5) se brancherait sans recréer de dimension.

## 6. Marts

| Mart | Grain | Question | KPI candidats calculables |
|---|---|---|---|
| `mart_q1_danger_communes_semaine` | commune 2026 × semaine ISO | Q1 | départs historiques, FWI moyen de la semaine, rang dans le département |
| `mart_q2_saison_annee` | département × année | Q2 | nombre de départs, date du 10ᵉ départ, part des départs en juin, première semaine active |
| `mart_q3_grands_feux_contexte` | un feu, avec contexte | Q3 | taux de feux ≥ seuil par classe FWI, par nombre de feux simultanés, surface moyenne |
| `mart_q4_exposition_communes` | commune de Gironde | Q4 | surface inflammable, bâtiments exposés, population exposée, double enjeu |
