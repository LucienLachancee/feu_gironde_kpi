# Requêtes à date et décisionnelles — résultats

> Généré par `make requetes` depuis `dbt/analyses/*.sql`. Ne pas modifier à la main.

## Requête à date n° 1 — Combien de communes en Gironde et dans les Landes à trois dates ?

`dbt/analyses/a1_territoire_a_date.sql`

> Même question, trois réponses : le territoire bouge (fusions). Une analyse 2013 doit utiliser le
> territoire de 2013.

| date_ref | departement_code | nb_communes |
|---|---|---|
| 2006-07-01 | 33 | 542 |
| 2006-07-01 | 40 | 331 |
| 2013-07-01 | 33 | 542 |
| 2013-07-01 | 40 | 331 |
| 2026-07-01 | 33 | 534 |
| 2026-07-01 | 40 | 327 |

## Requête à date n° 2 — Feux des communes ayant fusionné depuis 2006 : version à date ou commune 2026

`dbt/analyses/a2_feux_territoire_a_date_vs_2026.sql`

> Les feux sont comptés sur la commune telle qu'elle existait le jour du feu (version SCD2) et sur la
> commune de 2026 qui lui succède. Les deux sont justes mais répondent à deux questions différentes :
> « où le feu a-t-il eu lieu à l'époque ? » et « quelle commune d'aujourd'hui est concernée ? ».

| commune_a_date | libelle_a_date | valid_from | valid_to | commune_2026 | libelle_2026 | nb_feux | surface_ha |
|---|---|---|---|---|---|---|---|
| 33338 | Prignac-en-Médoc | 1943-01-01 | 2019-01-01 | 33055 | Blaignan-Prignac | 3 | 3.01 |
| 33091 | Cantenac | 1943-01-01 | 2017-01-01 | 33268 | Margaux-Cantenac | 4 | 0.52 |
| 33268 | Margaux-Cantenac | 2017-01-01 | — | 33268 | Margaux-Cantenac | 3 | 0.42 |
| 40302 | Sindères | 1943-01-01 | 2019-01-01 | 40197 | Morcenx-la-Nouvelle | 3 | 1.07 |
| 40009 | Arjuzanx | 1943-01-01 | 2019-01-01 | 40197 | Morcenx-la-Nouvelle | 6 | 4.60 |
| 40107 | Garrosse | 1943-01-01 | 2019-01-01 | 40197 | Morcenx-la-Nouvelle | 3 | 133.03 |
| 40197 | Morcenx-la-Nouvelle | 2019-01-01 | — | 40197 | Morcenx-la-Nouvelle | 8 | 3.35 |
| 33409 | Saint-Genis-du-Bois | 1943-01-01 | 2025-01-01 | 33008 | Porte-de-Benauge | 1 | 1.00 |
| 33092 | Cantois | 1943-01-01 | 2019-01-01 | 33008 | Porte-de-Benauge | 1 | 0.15 |
| 33008 | Porte-de-Benauge | 2019-01-01 | 2025-01-01 | 33008 | Porte-de-Benauge | 1 | 0.50 |
| 40048 | Boos | 1943-01-01 | 2017-01-01 | 40243 | Rion-des-Landes | 1 | 0.02 |
| 40243 | Rion-des-Landes | 2017-01-01 | — | 40243 | Rion-des-Landes | 10 | 15.75 |
| 33495 | Salignac | 1943-01-01 | 2016-01-01 | 33018 | Val de Virvée | 2 | 0.78 |
| 33018 | Val de Virvée | 2016-01-01 | — | 33018 | Val de Virvée | 1 | 0.20 |
| 33267 | Marcillac | 1943-01-01 | 2019-01-01 | 33380 | Val-de-Livenne | 9 | 10.38 |
| 33380 | Val-de-Livenne | 2019-01-01 | — | 33380 | Val-de-Livenne | 27 | 33.37 |

## Requête décisionnelle Q1 — « Demain, où prépositionner ? »

`dbt/analyses/d1_q1_prepositionnement_demain.sql`

> Date cible : var('date_cible', '2026-07-21'), un jour où la Météo des forêts annonçait la veille un
> danger « élevé » pour la Gironde. Règle de décision proposée (à valider par le SDIS) :
>   niveau J+1 ≥ 3 (élevé) → prépositionner un groupe d'intervention feux de forêt (GIFF) sur les
>   communes du top 10 ; niveau 2 → patrouilles sur le top 10 ; niveau 1 ou inconnu → moyens en caserne.

| date_cible | semaine_iso | niveau_j1_gironde | commune_code | commune_libelle | nb_departs_15_ans_3_semaines | nb_departs_15_ans | nb_annees_avec_depart | fwi_p90 | rang_departement | annee_debut_fenetre | annee_fin_fenetre | decision_proposee |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2026-07-21 | 30 | 3 | 33514 | Soulac-sur-Mer | 14 | 4 | 1 | 33.55 | 1 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33122 | Cestas | 10 | 1 | 1 | 29.74 | 2 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33422 | Saint-Jean-d'Illac | 9 | 4 | 3 | 29.74 | 3 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33540 | Vendays-Montalivet | 9 | 3 | 2 | 29.40 | 4 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33449 | Saint-Médard-en-Jalles | 9 | 1 | 1 | 28.33 | 5 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33529 | La Teste-de-Buch | 7 | 4 | 4 | 20.49 | 6 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33095 | Captieux | 7 | 2 | 2 | 29.69 | 7 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33214 | Lacanau | 7 | 2 | 2 | 22.49 | 8 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33097 | Carcans | 7 | 1 | 1 | 22.49 | 9 | 2011 | 2025 | prépositionner un GIFF |
| 2026-07-21 | 30 | 3 | 33229 | Lanton | 6 | 2 | 1 | 24.36 | 10 | 2011 | 2025 | prépositionner un GIFF |

## Requête décisionnelle Q3 — « À partir de combien de feux simultanés un départ devient-il grand ? »

`dbt/analyses/d2_q3_seuil_renforts.sql`

> Seuil var('seuil_grand_feu_ha') = 100 ha (hypothèse). Gironde + Landes, 2006-2025.
> Règle proposée : demander des renforts extra-départementaux la veille quand on attend une journée
> dont la tranche de feux simultanés a un taux de grands feux au moins double du taux moyen.
> Limite : 26 grands feux en 20 ans. Le niveau de danger est traité dans la requête Q3 (danger) qui suit.

| tranche_feux_simultanes | nb_feux | nb_grands_feux | taux_grands_feux_pct | taux_moyen_pct | surface_moyenne_ha | decision_proposee |
|---|---|---|---|---|---|---|
| 1 | 1086 | 3 | 0.28 | 0.48 | 1.50 | moyens propres |
| 2-3 | 1815 | 8 | 0.44 | 0.48 | 11.63 | moyens propres |
| 4-9 | 2034 | 14 | 0.69 | 0.48 | 4.99 | moyens propres |
| 10+ | 518 | 1 | 0.19 | 0.48 | 13.77 | moyens propres |

## Requête décisionnelle Q4 — « Quelles communes cumulent végétation inflammable et présence humaine ? »

`dbt/analyses/d3_q4_points_sensibles.sql`

> Communes de Gironde en double enjeu, classées par bâtiments exposés.
> Règle proposée : double enjeu → moyens de protection des points sensibles pré-affectés dans le plan
> de lutte ; sinon → stratégie d'attaque du feu.

| commune_code | commune_libelle | vegetation_inflammable_ha | part_surface_inflammable_pct | nb_batiments_exposes | part_batiments_exposes_pct | population_residente_exposee_estimee | capacite_accueil_personnes | emplacements_camping | decision_proposee |
|---|---|---|---|---|---|---|---|---|---|
| 33236 | Lège-Cap-Ferret | 7 890.00 | 82.40 | 13337 | 59.40 | 4 687.00 | 11 263.00 | 3 154.00 | protection pré-affectée |
| 33214 | Lacanau | 17 331.00 | 79.50 | 10350 | 71.00 | 4 213.00 | 10 809.00 | 2 941.00 | protection pré-affectée |
| 33097 | Carcans | 13 948.00 | 69.40 | 6845 | 97.50 | 2 375.00 | 10 216.00 | 2 177.00 | protection pré-affectée |
| 33529 | La Teste-de-Buch | 11 875.00 | 66.40 | 6322 | 19.80 | 5 302.00 | 7 553.00 | 1 923.00 | protection pré-affectée |
| 33540 | Vendays-Montalivet | 6 873.00 | 68.50 | 5927 | 61.00 | 1 467.00 | 17 939.00 | 5 766.00 | protection pré-affectée |
| 33333 | Le Porge | 13 294.00 | 89.30 | 4888 | 80.90 | 2 849.00 | 4 464.00 | 1 474.00 | protection pré-affectée |
| 33498 | Salles | 11 368.00 | 82.30 | 4378 | 49.70 | 3 776.00 | 1 356.00 | 250.00 | protection pré-affectée |
| 33203 | Hourtin | 15 088.00 | 68.10 | 3987 | 54.00 | 2 311.00 | 7 716.00 | 2 228.00 | protection pré-affectée |
| 33284 | Mios | 10 480.00 | 76.40 | 3505 | 36.10 | 3 688.00 | 453.00 | 99.00 | protection pré-affectée |
| 33029 | Le Barp | 7 706.00 | 71.80 | 3337 | 58.50 | 3 068.00 | 34.00 | 0.00 | protection pré-affectée |
| 33042 | Belin-Béliet | 12 973.00 | 83.20 | 3097 | 46.50 | 2 776.00 | 42.00 | 0.00 | protection pré-affectée |
| 33051 | Biganos | 3 444.00 | 66.80 | 2738 | 24.50 | 3 018.00 | 291.00 | 97.00 | protection pré-affectée |
| 33422 | Saint-Jean-d'Illac | 9 631.00 | 79.70 | 2594 | 36.60 | 3 408.00 | 814.00 | 0.00 | protection pré-affectée |
| 33122 | Cestas | 5 790.00 | 58.20 | 2323 | 12.50 | 1 919.00 | 284.00 | 0.00 | protection pré-affectée |
| 33019 | Audenge | 5 694.00 | 69.70 | 2169 | 26.30 | 2 674.00 | 600.00 | 200.00 | protection pré-affectée |
| 33193 | Grayan-et-l'Hôpital | 2 478.00 | 54.90 | 2161 | 43.80 | 741.00 | 8 982.00 | 2 994.00 | protection pré-affectée |
| 33555 | Marcheprime | 2 076.00 | 84.20 | 1954 | 52.30 | 3 148.00 | 0.00 | 0.00 | protection pré-affectée |
| 33484 | Saint-Symphorien | 8 009.00 | 75.30 | 1867 | 71.20 | 1 348.00 | 279.00 | 93.00 | protection pré-affectée |
| 33229 | Lanton | 11 348.00 | 82.50 | 1820 | 17.50 | 1 304.00 | 2 166.00 | 704.00 | protection pré-affectée |
| 33300 | Naujac-sur-Mer | 7 914.00 | 80.90 | 1691 | 81.80 | 911.00 | 2 292.00 | 764.00 | protection pré-affectée |

## Requête décisionnelle Q2 (complément) — « La saison commence-t-elle plus tôt qu'il y a dix ans ? »

`dbt/analyses/d4_q2_calendrier_saisonniers.sql`

> Gironde, décennie 2006-2015 contre 2016-2025. ATTENTION : la date du 10e départ recule
> mécaniquement quand le nombre de feux baisse ; à lire avec la part des départs en juin. Règle proposée : si le 10e départ arrive en moyenne
> au moins 14 jours plus tôt OU si la part des départs en juin augmente d'au moins 5 points →
> recrutement des saisonniers dès juin ; sinon calendrier juillet-août. 2024 (QR08) est signalée.

| decennie_comparaison | nb_annees | jour_moyen_10e_depart | jour_median_10e_depart | part_juin_pct | nb_departs | decision_proposee |
|---|---|---|---|---|---|---|
| 2006-2015 | 10 | 74.60 | 71.50 | 9.90 | 2169 | — |
| 2016-2025 | 10 | 101.20 | 96.00 | 7.90 | 1379 | calendrier juillet-août |

## Requête décisionnelle Q3 (danger) — « À partir de quel niveau de danger un départ devient-il grand ? »

`dbt/analyses/d5_q3_seuil_danger_fwi.sql`

> Taux de feux de plus de var('seuil_grand_feu_ha') ha (hypothèse : 100 ha) par classe FWI du jour,
> Gironde + Landes, 2006-2025. Classes FWI EFFIS non vérifiées (D42). FWI = réanalyse (danger observé),
> donc proxy du danger prévu la veille (DQ08, M2).
> Règle proposée : demander les renforts la veille quand la classe de danger attendue a un taux de grands
> feux au moins double du taux moyen ; à croiser avec le nombre de feux simultanés (requête Q3 ci-dessus).

| classe_fwi | nb_feux | nb_grands_feux | taux_grands_feux_pct | taux_moyen_pct | surface_moyenne_ha | decision_proposee |
|---|---|---|---|---|---|---|
| très faible | 1211 | 1 | 0.08 | 0.48 | 0.94 | moyens propres |
| faible | 1059 | 3 | 0.28 | 0.48 | 1.60 | moyens propres |
| modéré | 1555 | 6 | 0.39 | 0.48 | 7.15 | moyens propres |
| élevé | 1409 | 13 | 0.92 | 0.48 | 12.93 | moyens propres |
| très élevé | 180 | 1 | 0.56 | 0.48 | 3.01 | moyens propres |
| extrême | 39 | 2 | 5.13 | 0.48 | 186.90 | renforts la veille |
