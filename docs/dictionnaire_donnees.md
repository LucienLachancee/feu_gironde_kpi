# Dictionnaire de données

> Généré par `make docs` depuis les artefacts dbt. Grains et additivité : `docs/modele/etoile.md` ; caractère personnel champ par champ : `docs/minimisation.md` ; lineage graphique : `make docs-serve`. Tests : `error` = bloque, `warn` = alerte.

## Marts (étoile et marts Q1-Q4)

### dim_classe_fwi

Classes de danger FWI (seuils EFFIS, non vérifiés).

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : ref_classes_fwi

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `classe_fwi_code` | INTEGER | Code (1-6). | unique (error) |
| `classe_fwi_libelle` | VARCHAR | Libellé. | — |
| `fwi_min` | DOUBLE | Borne basse incluse. | — |
| `fwi_max` | DOUBLE | Borne haute exclue. | — |
| `ordre` | INTEGER | Ordre d'affichage. | — |

### dim_commune

Dimension commune, géographie de décision 2026 (type 1). Gironde et Landes. L'historique des communes est dans dim_territoire (SCD2).

- Propriétaire : équipe projet UE01.A · Source : INSEE COG 2026, IGN ADMIN EXPRESS · Sensibilité : aucune
- Amont : stg_insee__cog_communes, stg_ign__communes_contours, int_meteo__correspondance_commune_maille

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code INSEE (COG 2026). | not_null (error), unique (error) |
| `commune_libelle` | VARCHAR | Libellé officiel (COG 2026). | — |
| `departement_code` | VARCHAR | Département. | relationships (error) |
| `maille_id` | VARCHAR | Maille FWI rattachée (centre le plus proche du centroïde). | relationships (error) |
| `surface_commune_ha` | DOUBLE | Surface du contour généralisé (ha). | — |
| `centroide_lat` | DOUBLE | Latitude du centroïde (WGS84). | — |
| `centroide_lon` | DOUBLE | Longitude du centroïde (WGS84). | — |

### dim_date

Dimension date conforme : un jour du 01/01/2006 au 31/12 de l'année en cours.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : —

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_jour` | DATE | Jour. | not_null (error), unique (error) |
| `date_id` | INTEGER | Clé entière AAAAMMJJ. | unique (error) |
| `annee` | BIGINT | Année civile. | — |
| `mois` | BIGINT | Mois (1-12). | — |
| `semaine_iso` | BIGINT | Semaine ISO (1-53). | — |
| `annee_semaine_iso` | BIGINT | Année et semaine ISO (AAAASS). | — |
| `jour_annee` | BIGINT | Rang du jour dans l'année (1-366). | — |
| `jour_semaine_iso` | BIGINT | Jour de la semaine (1 lundi … 7 dimanche). | — |
| `est_juin` | BOOLEAN | Vrai en juin (KPI part des départs en juin). | — |
| `est_saison_feux` | BOOLEAN | Vrai de juin à septembre (saison de la Météo des forêts). | — |
| `decennie_comparaison` | VARCHAR | 2006-2015, 2016-2025 ou après 2025 (Q2 : « plus tôt qu'il y a dix ans »). | — |

### dim_departement

Dimension département conforme (COG 2026), Gironde, Landes et voisins.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : stg_insee__cog_departements

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Code département. | unique (error) |
| `departement_libelle` | VARCHAR | Libellé officiel. | — |
| `region_code` | VARCHAR | Code région. | — |
| `est_departement_sdis33` | BOOLEAN | Vrai pour la Gironde (territoire de compétence du commanditaire). | — |

### dim_maille_fwi

Dimension maille FWI de 0,25° (mailles portant au moins une commune).

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : int_meteo__correspondance_commune_maille

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `maille_id` | VARCHAR | Identifiant « latitude_longitude ». | unique (error) |
| `latitude` | DOUBLE | Latitude du centre. | — |
| `longitude` | DOUBLE | Longitude du centre. | — |
| `nb_communes_rattachees` | BIGINT | Nombre de communes rattachées. | — |

### dim_niveau_meteo_forets

Niveaux de danger de la Météo des forêts (1-4).

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : ref_niveaux_meteo_forets

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `niveau` | INTEGER | Niveau. | unique (error) |
| `niveau_libelle` | VARCHAR | Libellé. | — |
| `couleur` | VARCHAR | Couleur de la carte publique. | — |

### dim_territoire

Dimension territoire historisée (SCD type 2) : une version de commune de Gironde ou des Landes, valable sur [valid_from, valid_to[. Construite depuis le COG (historique code-libellé + événements), pas par dbt snapshot. Nouvelle version à chaque changement de nom ou de code ET à chaque changement de territoire sans changement de nom (absorption, rétablissement). Chaque fait daté se rattache à la version en vigueur à sa date (D44).

- Propriétaire : équipe projet UE01.A · Source : INSEE COG (historique 1943-2026, mouvements) · Sensibilité : aucune
- Amont : stg_insee__cog_communes_historique, stg_insee__cog_mouvements, int_territoire__succession_communes

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `territoire_sk` | VARCHAR | Clé de substitution de la version (md5 du code et de valid_from). | not_null (error), unique (error) |
| `commune_code` | VARCHAR | Code INSEE de la commune (clé naturelle, non unique : plusieurs versions). | not_null (error) |
| `commune_libelle` | VARCHAR | Libellé valable pendant la version. | — |
| `departement_code` | VARCHAR | Département (deux premiers caractères du code ; emprise 33 et 40). | — |
| `valid_from` | DATE | Premier jour de validité (inclus). | not_null (error) |
| `valid_to` | DATE | Premier jour où la version n'est plus valide (exclu) ; NULL = en vigueur. | — |
| `est_version_courante` | BOOLEAN | Vrai pour la version en vigueur aujourd'hui. | — |
| `motif_debut_version` | VARCHAR | Pourquoi la version commence : état initial du COG, nouveau libellé ou nouveau code, absorbe XXXXX, perd XXXXX. | — |
| `commune_code_2026` | VARCHAR | Commune du COG 2026 qui succède à cette commune (table de succession). | — |

### fct_conditions_commune_jour

Grain : une commune (géographie 2026) un jour donné, du 01/01/2006 à aujourd'hui, y compris les jours sans feu. Feux rattachés à leur commune 2026 ; FWI de la maille de la commune.

- Propriétaire : équipe projet UE01.A · Source : BDIFF, CEMS · Sensibilité : aucune (agrégé commune × jour)
- Amont : dim_commune, dim_date, int_bdiff__feux_consolides, stg_cems__fwi

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_id` | INTEGER | Clé date. | — |
| `date_jour` | DATE | Jour. | — |
| `commune_code` | VARCHAR | Commune (COG 2026). | relationships (error) |
| `departement_code` | VARCHAR | Département. | — |
| `maille_id` | VARCHAR | Maille FWI. | — |
| `nb_departs` | BIGINT | Départs de feu ce jour dans la commune (0 si aucun). Additive. | — |
| `surface_brulee_ha` | DOUBLE | Surface parcourue par les feux partis ce jour (ha). Additive. | — |
| `fwi` | DOUBLE | FWI de la maille ce jour. Non additif. NULL si FWI non chargé. | — |

### fct_danger_prevu_departement_jour

Grain : un département un jour cible couvert par la Météo des forêts (2024 →, saison seulement ; absence = inconnu).

- Propriétaire : équipe projet UE01.A · Source : Météo-France · Sensibilité : aucune
- Amont : int_meteo__danger_prevu_departement_jour

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_id` | INTEGER | Clé date. | relationships (error) |
| `date_jour` | DATE | Jour cible. | — |
| `departement_code` | VARCHAR | Département. | — |
| `niveau_prevu_veille` | INTEGER | Niveau annoncé la veille (1-4). Non additif. | relationships (error) |
| `niveau_prevu_avant_veille` | INTEGER | Niveau annoncé l'avant-veille (1-4). Non additif. | — |

### fct_departs_feu

Grain : un feu de forêt, à sa date de première alerte, dans la version de sa commune en vigueur à cette date. Source : BDIFF (bdiff.agriculture.gouv.fr), campagnes 2006 → N−1 ; Saumos 2026 absent.

- Propriétaire : équipe projet UE01.A · Source : BDIFF, CEMS, Météo-France · Sensibilité : indirecte (commune + date) ; numéro BDIFF non exposé
- Amont : int_bdiff__feux_consolides, stg_cems__fwi, dim_classe_fwi, int_meteo__danger_prevu_departement_jour, dim_territoire

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `feu_sk` | VARCHAR | Clé de substitution (empreinte md5 de l'identifiant BDIFF). | not_null (error), unique (error) |
| `date_id` | INTEGER | Clé date (AAAAMMJJ). | relationships (error) |
| `date_alerte` | DATE | Date de première alerte. | — |
| `territoire_sk` | VARCHAR | Clé de la version de commune (dim_territoire, SCD2) en vigueur à la date du feu. | not_null (error), relationships (error) |
| `commune_code_a_date` | VARCHAR | Code de la commune en vigueur à la date du feu. | — |
| `commune_version_debut` | DATE | Début de validité de la version de commune en vigueur à la date du feu. | — |
| `commune_code_2026` | VARCHAR | Commune 2026 qui succède à la commune du feu. | relationships (error) |
| `departement_code` | VARCHAR | Département. | relationships (error) |
| `maille_id` | VARCHAR | Maille FWI de la commune 2026. | — |
| `nb_feux` | INTEGER | 1 (mesure additive de comptage). | — |
| `surface_ha` | DOUBLE | Surface parcourue (ha). Additive. | — |
| `est_grand_feu` | BOOLEAN | surface_ha ≥ var('seuil_grand_feu_ha'). | — |
| `fwi_jour` | DOUBLE | FWI de la maille le jour de l'alerte (danger observé). Non additif. Réanalyse disponible jusqu'au 31/08/2026 ; NULL si le FWI n'est pas chargé (pipeline sans clé Copernicus). | — |
| `classe_fwi_code` | INTEGER | Classe de danger FWI du jour. | — |
| `niveau_prevu_veille` | INTEGER | Niveau Météo des forêts annoncé la veille pour le département (2024 →). Non additif. | — |
| `niveau_prevu_avant_veille` | INTEGER | Niveau annoncé l'avant-veille. | — |
| `nb_feux_meme_jour_departement` | BIGINT | Nombre de feux du même jour dans le département (contexte, non additif). | — |
| `nb_feux_meme_jour_massif` | BIGINT | Nombre de feux du même jour en Gironde + Landes (contexte, non additif). | — |
| `donnee_partielle` | BOOLEAN | Fiche BDIFF partielle ou non valide. | — |
| `meme_commune_meme_minute` | BOOLEAN | Signalement de doublon possible (D34). | — |

### fct_exposition_commune

Grain : une commune de Gironde (géographie 2026) à la date de référence 01/01/2026 (BD TOPO 2026-09-15, populations légales 2023, hébergement 2026, végétation BD TOPO).

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO, INSEE · Sensibilité : aucune (agrégé commune)
- Amont : dim_commune, int_ign__vegetation_par_commune, ref_nature_vegetation, int_ign__batiments_exposes, stg_insee__population_communes, int_insee__capacite_accueil_communes

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_reference` | DATE | Date de référence de la photographie. | — |
| `date_id` | INTEGER | Clé date de la date de référence. | — |
| `commune_code` | VARCHAR | Commune (COG 2026). | unique (error) |
| `departement_code` | VARCHAR | 33. | — |
| `surface_commune_ha` | DOUBLE | Surface du contour (ha). Additive. | — |
| `surface_vegetation_ha` | DOUBLE | Surface de végétation BD TOPO (ha). Additive. | — |
| `surface_vegetation_inflammable_ha` | DOUBLE | Surface de végétation inflammable (ha, seed ref_nature_vegetation, tous polygones). Additive. KPI « surface de forêt inflammable par commune ». | — |
| `nb_batiments` | BIGINT | Bâtiments en service rattachés. Additive. | — |
| `nb_batiments_exposes` | BIGINT | Bâtiments à moins de 200 m d'un massif inflammable ≥ 100 ha. Additive. | — |
| `nb_batiments_residentiels` | BIGINT | Bâtiments résidentiels. Additive. | — |
| `nb_batiments_residentiels_exposes` | BIGINT | Bâtiments résidentiels exposés. Additive. | — |
| `population_municipale` | INTEGER | Population municipale 2023 (habitants). Semi-additive. | — |
| `annee_recensement` | INTEGER | Millésime de la population. | — |
| `capacite_accueil_personnes` | DOUBLE | Capacité d'hébergement marchand convertie en personnes (hypothèses). Semi-additive. | — |
| `emplacements_camping` | DOUBLE | Emplacements de camping (passage + année). Semi-additive. | — |
| `annee_hebergement` | INTEGER | Millésime de l'hébergement. | — |

### mart_q1_danger_communes_semaine

Q1 (prépositionnement) : profil historique (15 dernières campagnes) des départs et du FWI par commune 2026 et semaine ISO, avec le rang de la commune dans son département. À croiser avec le niveau J+1 départemental (fct_danger_prevu_departement_jour).

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : fct_conditions_commune_jour, dim_date

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Commune (COG 2026). | — |
| `departement_code` | VARCHAR | Département. | — |
| `semaine_iso` | BIGINT | Semaine ISO. | — |
| `nb_departs_15_ans` | HUGEINT | Départs cette semaine-là sur les 15 dernières campagnes. Additive. | — |
| `nb_annees_avec_depart` | BIGINT | Nombre d'années (sur 15) avec au moins un départ cette semaine. | — |
| `surface_brulee_15_ans_ha` | DOUBLE | Surface brûlée cette semaine-là sur 15 ans (ha). | — |
| `fwi_moyen` | DOUBLE | FWI moyen de la maille cette semaine-là sur 15 ans (non additif). | — |
| `fwi_p90` | DOUBLE | 90e centile du FWI (non additif). | — |
| `nb_departs_15_ans_3_semaines` | HUGEINT | Départs sur 15 ans pendant la semaine et ses deux voisines (lissage, D45). Critère principal du rang. | — |
| `annee_debut_fenetre` | INTEGER | Première campagne de la fenêtre. | — |
| `annee_fin_fenetre` | INTEGER | Dernière campagne de la fenêtre. | — |
| `rang_departement` | BIGINT | Rang de la commune dans son département pour la semaine (1 = plus exposée). | — |

### mart_q2_departs_semaine

Q2 : concentration des départs par semaine ISO, par département et décennie.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : fct_departs_feu, dim_date

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Département. | — |
| `decennie_comparaison` | VARCHAR | Décennie. | — |
| `semaine_iso` | BIGINT | Semaine ISO. | — |
| `nb_departs` | BIGINT | Départs. Additive. | — |
| `part_decennie` | DOUBLE | Part des départs de la décennie tombant cette semaine (non additive). | — |

### mart_q2_saison_annee

Q2 (saisonniers) : par département et année, volume des départs, date et jour du 10e départ, part des départs en juin et en juillet-août.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : fct_departs_feu

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Département. | — |
| `annee` | BIGINT | Année de campagne. | — |
| `nb_departs` | BIGINT | Nombre de départs. Additive. | — |
| `surface_brulee_ha` | DOUBLE | Surface brûlée (ha). Additive. | — |
| `date_10e_depart` | DATE | Date du 10e départ de l'année (KPI, non additif). | — |
| `jour_annee_10e_depart` | BIGINT | Rang dans l'année du 10e départ (comparable entre années). | — |
| `nb_departs_juin` | BIGINT | Départs en juin. Additive. | — |
| `part_departs_juin` | DOUBLE | Part des départs en juin (KPI, non additif). | — |
| `part_departs_juillet_aout` | DOUBLE | Part des départs en juillet-août (non additif). | — |
| `decennie_comparaison` | VARCHAR | Décennie de comparaison. | — |

### mart_q3_grands_feux_contexte

Q3 (renforts) : chaque feu avec son contexte du jour (FWI, prévision de la veille, feux simultanés) et l'indicateur grand feu.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : indirecte (commune + date)
- Amont : fct_departs_feu, dim_classe_fwi, dim_niveau_meteo_forets

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `feu_sk` | VARCHAR | Clé du feu. | unique (error) |
| `date_alerte` | DATE | Date d'alerte. | — |
| `departement_code` | VARCHAR | Département. | — |
| `commune_code_2026` | VARCHAR | Commune 2026. | — |
| `surface_ha` | DOUBLE | Surface (ha). | — |
| `est_grand_feu` | BOOLEAN | Grand feu selon le seuil. | — |
| `fwi_jour` | DOUBLE | FWI du jour. | — |
| `classe_fwi` | VARCHAR | Classe FWI ou « inconnu ». | — |
| `niveau_prevu_veille` | INTEGER | Niveau Météo des forêts annoncé la veille. | — |
| `niveau_prevu_veille_libelle` | VARCHAR | Libellé ou « inconnu » (hors saison ou avant juin 2024). | — |
| `nb_feux_meme_jour_departement` | BIGINT | Feux du jour dans le département. | — |
| `nb_feux_meme_jour_massif` | BIGINT | Feux du jour en Gironde + Landes. | — |
| `tranche_feux_simultanes` | VARCHAR | 1, 2-3, 4-9, 10+. | — |
| `seuil_grand_feu_ha` | INTEGER | Seuil utilisé (variable dbt). | — |

### mart_q3_taux_grands_feux

Q3 : taux de grands feux par classe FWI et tranche de feux simultanés (KPI « taux de feux de plus de 100 ha par classe de danger », « surface moyenne par feu »). Numérateur et dénominateur gardés.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : mart_q3_grands_feux_contexte

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `classe_fwi` | VARCHAR | Classe FWI. | — |
| `tranche_feux_simultanes` | VARCHAR | Tranche. | — |
| `nb_feux` | BIGINT | Feux (dénominateur). | — |
| `nb_grands_feux` | BIGINT | Grands feux (numérateur). | — |
| `taux_grands_feux` | DOUBLE | nb_grands_feux / nb_feux (non additif). | — |
| `surface_moyenne_ha` | DOUBLE | Surface moyenne par feu (non additive). | — |
| `seuil_grand_feu_ha` | INTEGER | Seuil utilisé. | — |

### mart_q4_exposition_communes

Q4 (points sensibles) : par commune de Gironde, végétation inflammable, bâti exposé, population résidente exposée estimée, capacité d'accueil, et indicateur de double enjeu (quartile supérieur sur les deux axes ; seuils à calibrer en UE01.B).

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune (agrégé commune)
- Amont : fct_exposition_commune, dim_commune

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_reference` | DATE | Date de référence de la photographie (millésime des sources). | — |
| `date_id` | INTEGER | Clé date de la date de référence. | — |
| `commune_code` | VARCHAR | Commune (COG 2026). | unique (error) |
| `departement_code` | VARCHAR | Département (33). | — |
| `surface_commune_ha` | DOUBLE | Surface du contour (ha). Additive. | — |
| `surface_vegetation_ha` | DOUBLE | Surface de végétation BD TOPO (ha). Additive. | — |
| `surface_vegetation_inflammable_ha` | DOUBLE | Surface de végétation inflammable (ha). Additive. KPI « surface de forêt inflammable par commune ». | — |
| `nb_batiments` | BIGINT | Bâtiments en service rattachés à la commune. Additive. | — |
| `nb_batiments_exposes` | BIGINT | Bâtiments à moins de 200 m d'un massif inflammable ≥ 100 ha. Additive. | — |
| `nb_batiments_residentiels` | BIGINT | Bâtiments résidentiels. Additive. | — |
| `nb_batiments_residentiels_exposes` | BIGINT | Bâtiments résidentiels exposés. Additive. | — |
| `population_municipale` | INTEGER | Population municipale (habitants). Semi-additive (entre communes, pas dans le temps). | — |
| `annee_recensement` | INTEGER | Millésime de la population. | — |
| `capacite_accueil_personnes` | DOUBLE | Capacité d'hébergement marchand convertie en personnes (hypothèses D36). Semi-additive. | — |
| `emplacements_camping` | DOUBLE | Emplacements de camping (passage + année). Semi-additive. | — |
| `annee_hebergement` | INTEGER | Millésime de l'hébergement touristique. | — |
| `commune_libelle` | VARCHAR | Libellé. | — |
| `part_surface_inflammable` | DOUBLE | Surface inflammable / surface de la commune (non additive). | — |
| `part_batiments_exposes` | DOUBLE | Bâtiments exposés / bâtiments (non additive). | — |
| `population_residente_exposee_estimee` | DOUBLE | Population municipale × part des bâtiments résidentiels exposés (estimation, hypothèse de répartition uniforme des habitants entre bâtiments résidentiels). | — |
| `presence_humaine_exposee_estimee` | DOUBLE | Population résidente exposée estimée + capacité d'accueil marchande (KPI « population exposée », semi-additif). | — |
| `enjeu_vegetation` | BOOLEAN | Surface inflammable dans le quartile supérieur des communes de Gironde. | — |
| `enjeu_humain` | BOOLEAN | Présence humaine exposée dans le quartile supérieur. | — |
| `double_enjeu` | BOOLEAN | Les deux à la fois → candidate à des moyens de protection pré-affectés. | — |
| `rang_batiments_exposes` | BIGINT | Rang par nombre de bâtiments exposés (1 = plus exposée). | — |

## Intermédiaire (consolidation)

### int_bdiff__feux_consolides

Un feu par ligne, après survivance (D34) : doublons stricts (commune + minute + surface) réduits à la première fiche ; feux rattachés à la commune à date, à la commune 2026 et à la maille FWI. Source : BDIFF (bdiff.agriculture.gouv.fr), campagnes 2006 → N−1 (Saumos 2026 absent).

- Propriétaire : équipe projet UE01.A · Source : BDIFF + INSEE COG + IGN · Sensibilité : indirecte (commune + date)
- Amont : int_bdiff__feux_rapprochement

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `feu_id` | VARCHAR | Identifiant BDIFF (année-numéro). | not_null (error), unique (error) |
| `annee` | INTEGER | Année de campagne. | — |
| `numero` | VARCHAR | Numéro BDIFF dans la campagne. | — |
| `departement_code` | VARCHAR | Département (33 ou 40). | — |
| `commune_code` | VARCHAR | Code commune en vigueur à la date du feu. | — |
| `commune_version_debut` | DATE | Début de la version de commune en vigueur à la date du feu. | not_null (error) |
| `commune_code_2026` | VARCHAR | Commune du COG 2026 qui succède à la commune du feu. | not_null (error) |
| `maille_id` | VARCHAR | Maille FWI de la commune 2026. | not_null (error) |
| `date_alerte` | DATE | Date de première alerte. | — |
| `surface_ha` | DOUBLE | Surface parcourue (ha). Additive. | — |
| `est_grand_feu` | BOOLEAN | Vrai si surface_ha ≥ var('seuil_grand_feu_ha') (100 ha par défaut, hypothèse M7). | — |
| `donnee_partielle` | BOOLEAN | Fiche « données partielles ou non valides » selon la BDIFF. | — |
| `meme_commune_meme_minute` | BOOLEAN | Autre fiche même commune, même minute, surface différente : gardée et signalée. | — |
| `source_sha256` | VARCHAR | Empreinte du fichier source. | — |

### int_bdiff__feux_rapprochement

Tous les feux de staging, rapprochés de la version de commune en vigueur à leur date, de leur commune 2026 et de leur maille, avec un motif de rejet éventuel. Base commune des feux consolidés et de la table de rejet (non-perte par construction).

- Propriétaire : équipe projet UE01.A · Source : BDIFF + INSEE COG · Sensibilité : indirecte (commune + date)
- Amont : stg_bdiff__incendies, stg_insee__cog_communes_historique, int_territoire__succession_communes, int_meteo__correspondance_commune_maille

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `feu_id` | VARCHAR | Identifiant BDIFF du feu. | unique (error) |
| `annee` | INTEGER | Année de campagne. | — |
| `numero` | VARCHAR | Numéro BDIFF dans la campagne. | — |
| `departement_code` | VARCHAR | Département (33 ou 40). | — |
| `commune_code` | VARCHAR | Code commune tel que saisi dans la BDIFF (en vigueur à la date du feu). | — |
| `date_alerte` | DATE | Date de première alerte. | — |
| `surface_ha` | DOUBLE | Surface parcourue (ha). Additive. | — |
| `donnee_partielle` | BOOLEAN | Fiche « données partielles ou non valides » selon la BDIFF. | — |
| `meme_commune_meme_minute` | BOOLEAN | Autre fiche même commune, même minute, surface différente : gardée et signalée. | — |
| `rang_identique` | BIGINT | Rang de la fiche parmi les fiches strictement identiques (commune + minute + surface) ; 1 = fiche gardée, > 1 = doublon probable (survivance D34). | — |
| `source_sha256` | VARCHAR | Empreinte du fichier source (provenance). | — |
| `commune_version_debut` | DATE | Début de validité de la version de commune en vigueur à la date du feu (avec commune_code, clé de la version). | — |
| `commune_code_2026` | VARCHAR | Commune du COG 2026 qui succède à la commune du feu ; NULL si introuvable ou ambiguë. | — |
| `est_ambigu` | BOOLEAN | Vrai si plusieurs communes 2026 succèdent à la commune du feu (feu non rattaché, envoyé en rejet). | — |
| `maille_id` | VARCHAR | Maille FWI de la commune 2026. | — |
| `motif_rejet` | VARCHAR | NULL si consolidé ; sinon doublon_probable, commune_inconnue_a_la_date, successeur_2026_introuvable_ou_ambigu. | — |

### int_ign__batiments_exposes

Bâtiments rattachés à la Gironde, avec l'indicateur d'exposition : à moins de var('distance_interface_m') m (200 m) d'un massif inflammable. Grain : un bâtiment. Jamais publié à ce grain (D27).

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO · Sensibilité : indirecte — intermédiaire seulement
- Amont : int_ign__batiments_rapprochement, int_ign__vegetation_inflammable

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `batiment_id` | VARCHAR | Identifiant IGN. | unique (error) |
| `commune_code` | VARCHAR | Commune de Gironde (COG 2026). | — |
| `usage_principal` | VARCHAR | Usage principal. | — |
| `est_expose` | BOOLEAN | Vrai si le centroïde est à moins de 200 m d'un massif inflammable. | — |

### int_ign__batiments_rapprochement

Chaque bâtiment de la livraison BD TOPO D033 rattaché à une commune de Gironde (contenu, ou au plus proche à moins de 100 m s'il n'est dans aucun département), ou rejeté (hors_gironde : situé dans un département voisin ; hors_contours). Règle et seuil : D33.

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO + ADMIN EXPRESS · Sensibilité : indirecte (un point = un foyer) — intermédiaire seulement
- Amont : stg_ign__batiments, stg_ign__communes_contours, stg_ign__departements_contours

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `batiment_id` | VARCHAR | Identifiant IGN. | unique (error) |
| `usage_principal` | VARCHAR | Usage principal BD TOPO. | — |
| `centroide_l93` | GEOMETRY | Centroïde (EPSG:2154). | — |
| `commune_code` | VARCHAR | Commune de Gironde (COG 2026) ; NULL si rejeté. | — |
| `methode_rattachement` | VARCHAR | contenu / plus_proche / NULL. | — |
| `distance_rattachement_m` | DOUBLE | Distance au contour de la commune (m) pour un rattachement au plus proche. | — |
| `motif_rejet` | VARCHAR | hors_gironde / hors_contours / NULL. | — |
| `departement_voisin` | VARCHAR | Département voisin contenant le bâtiment (rejet hors_gironde). | — |

### int_ign__vegetation_inflammable

Polygones de végétation inflammable (seed ref_nature_vegetation) d'au moins var('surface_min_massif_ha') ha : les massifs pris en compte pour l'interface forêt-habitat (D35). Approximation : un polygone BD TOPO = un massif.

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO · Sensibilité : aucune
- Amont : stg_ign__vegetation, ref_nature_vegetation

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `vegetation_id` | VARCHAR | Identifiant IGN. | unique (error) |
| `nature_vegetation` | VARCHAR | Nature (inflammable selon le seed). | — |
| `surface_ha` | DOUBLE | Surface du polygone (ha). | — |
| `date_modification` | TIMESTAMP | Dernière modification IGN (souvent vide, QT3). | — |
| `geom_l93` | GEOMETRY | Polygone (EPSG:2154). | — |

### int_ign__vegetation_par_commune

Surface de végétation par commune de Gironde (COG 2026) et par nature, par intersection des polygones avec les contours généralisés. Grain : commune × nature. Mesure additive (ha).

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO + ADMIN EXPRESS · Sensibilité : aucune
- Amont : stg_ign__communes_contours, stg_ign__vegetation

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Commune (COG 2026). | — |
| `nature_vegetation` | VARCHAR | Nature de végétation BD TOPO. | relationships (error) |
| `surface_ha` | DOUBLE | Surface de végétation dans la commune (ha). | — |

### int_insee__capacite_accueil_communes

Capacités d'hébergement marchand par commune et millésime, et leur conversion en personnes (coefficients hypothétiques du seed ref_coefficients_hebergement). Proxy partiel de la population saisonnière (M4) : sans résidences secondaires.

- Propriétaire : équipe projet UE01.A · Source : INSEE DS_TOUR_CAP · Sensibilité : faible
- Amont : stg_insee__hebergement, ref_coefficients_hebergement

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Commune (géographie 2026). | — |
| `annee` | INTEGER | Millésime. | — |
| `chambres_hotel` | DOUBLE | Chambres d'hôtel. | — |
| `lits_hebergement_collectif` | DOUBLE | Lits en hébergement collectif (villages vacances, résidences de tourisme, auberges). | — |
| `emplacements_camping_passage` | DOUBLE | Emplacements de camping offerts à la clientèle de passage. | — |
| `emplacements_camping_annee` | DOUBLE | Emplacements de camping loués à l'année. | — |
| `nb_campings` | DOUBLE | Nombre de terrains de camping. | — |
| `capacite_accueil_personnes` | DOUBLE | Capacité d'accueil marchande en personnes (hypothèses : 2 par chambre, 3 par emplacement, 1 par lit). Additive entre communes à millésime fixé. | — |

### int_meteo__correspondance_commune_maille

Table de correspondance : commune (COG 2026, 33 et 40) → maille FWI de 0,25° dont le centre est le plus proche du centroïde de la commune (D33). Calculée depuis la définition de la grille.

- Propriétaire : équipe projet UE01.A · Source : IGN ADMIN EXPRESS + grille CEMS · Sensibilité : aucune
- Amont : stg_ign__communes_contours

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code commune (COG 2026). | unique (error) |
| `departement_code` | VARCHAR | Code département. | — |
| `maille_latitude` | DOUBLE | Latitude du centre de la maille (degrés). | — |
| `maille_longitude` | DOUBLE | Longitude du centre de la maille (degrés). | — |
| `maille_id` | VARCHAR | Identifiant de maille, même format que stg_cems__fwi.maille_id. | — |
| `ecart_degres` | DOUBLE | Distance centroïde → centre de maille (degrés) ; ≤ 0,177 par construction. | valeur_entre (error) |
| `dans_la_grille` | BOOLEAN | Vrai si la maille appartient à la grille téléchargée. | — |

### int_meteo__danger_prevu_departement_jour

Niveau de danger Météo des forêts prévu pour un jour, annoncé la veille (J+1) et l'avant-veille (J+2). Grain : département × jour cible. Absence de ligne = inconnu (D22).

- Propriétaire : équipe projet UE01.A · Source : Météo-France · Sensibilité : aucune
- Amont : stg_meteo_forets__bulletins

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Code département. | — |
| `date_jour` | DATE | Jour auquel s'applique la prévision. | — |
| `niveau_prevu_veille` | INTEGER | Niveau annoncé la veille (1 à 4) ; NULL si pas de bulletin la veille. | — |
| `niveau_prevu_avant_veille` | INTEGER | Niveau annoncé l'avant-veille (1 à 4). | — |

### int_rejets

Table de rejet unifiée : toute ligne qui ne se rapproche pas d'un référentiel (source, clé, motif, détail, mesure). Sert aux tests de non-perte (NP01, NP02) et au rapport de qualité.

- Propriétaire : équipe projet UE01.A · Source : toutes · Sensibilité : indirecte (identifiants de bâtiments et de feux)
- Amont : int_bdiff__feux_rapprochement, int_ign__batiments_rapprochement, stg_meteo_forets__bulletins, stg_insee__cog_departements, stg_insee__hebergement, stg_insee__cog_communes, stg_insee__population_communes, int_meteo__correspondance_commune_maille

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `source` | VARCHAR | Source de la ligne rejetée. | — |
| `cle` | VARCHAR | Clé naturelle de la ligne rejetée. | — |
| `motif` | VARCHAR | Motif de rejet. | accepted_values (error) |
| `detail` | VARCHAR | Contexte lisible du rejet. | — |
| `mesure` | DOUBLE | Mesure portée par la ligne rejetée (surface en ha pour un feu, 1 pour un bâtiment…), pour la réconciliation des totaux. | — |

### int_territoire__succession_communes

Table de correspondance : code commune historique (Gironde, Landes, depuis 1943) → commune du COG 2026 qui lui succède, en suivant les événements de fusion et de recodage du COG. Un code qui aboutirait à plusieurs communes (scission) est marqué ambigu et n'est pas rattaché.

- Propriétaire : équipe projet UE01.A · Source : INSEE COG (historique, mouvements) · Sensibilité : aucune
- Amont : stg_insee__cog_communes_historique, stg_insee__cog_communes, stg_insee__cog_mouvements

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code_historique` | VARCHAR | Code commune ayant existé (type COM). | unique (error) |
| `commune_code_2026` | VARCHAR | Commune du COG 2026 qui lui succède (lui-même s'il existe encore). | not_null (error), relationships (error) |
| `nb_etapes` | INTEGER | Nombre d'événements traversés (0 = code toujours en vigueur). | — |
| `est_ambigu` | BOOLEAN | Vrai si plusieurs communes 2026 sont atteignables (non rattaché). | — |

## Staging (une table source, sans jointure)

### stg_bdiff__incendies

Un feu de forêt par ligne (BDIFF, Gironde et Landes, campagnes 2006 → N−1). Version courante de l'export uniquement. Minimisé : sans heure, sans cause, sans libellé de commune, sans composantes de surface ni victimes (D26). Source : BDIFF, bdiff.agriculture.gouv.fr.

- Propriétaire : équipe projet UE01.A · Source : BDIFF (MASA/IGN) · Sensibilité : indirecte (commune + date)
- Amont : bdiff__incendies, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `feu_id` | VARCHAR | Identifiant du feu dans la BDIFF : année-numéro. Clé naturelle (QR01). | not_null (error), unique (error) |
| `annee` | INTEGER | Année de la campagne BDIFF. | — |
| `numero` | VARCHAR | Numéro du feu dans la campagne (non unique seul). | — |
| `departement_code` | VARCHAR | Code département (33 ou 40). | accepted_values (error) |
| `commune_code` | VARCHAR | Code INSEE de la commune de départ, **en vigueur à la date du feu** (pas forcément au COG 2026, DQ03). | not_null (error) |
| `date_alerte` | DATE | Date de première alerte au CODIS (heure retirée, D26). Fuseau : non précisé par la source (`non vérifié`). | not_null (error) |
| `surface_ha` | DOUBLE | Surface totale parcourue par le feu, en hectares (m² source / 10 000). Mesure additive entre feux. | valeur_entre (error) |
| `donnee_partielle` | BOOLEAN | Vrai si la BDIFF qualifie la fiche de « données partielles ou non valides ». | — |
| `meme_commune_meme_minute` | BOOLEAN | Vrai si une autre fiche a la même commune et la même minute d'alerte (doublon possible, DQ05). Calculé depuis l'heure brute, qui n'est pas conservée. | — |
| `rang_identique` | BIGINT | Rang de la fiche parmi celles identiques sur commune + minute + surface (1 = fiche gardée ; > 1 = doublon probable, rejeté en T7). | — |
| `source_sha256` | VARCHAR | Empreinte du fichier BDIFF dont vient la ligne (traçabilité). | — |

### stg_cems__fwi

Indice forêt météo (FWI, méthode canadienne) journalier par maille de 0,25°, réanalyse ERA5 du CEMS. Danger observé a posteriori, pas une prévision (D19). Vide si la clé Copernicus est absente (O06). Source : Copernicus CEMS, CC-BY 4.0.

- Propriétaire : équipe projet UE01.A · Source : Copernicus CEMS · Sensibilité : aucune
- Amont : cems__fwi, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_jour` | DATE | Jour (UTC) de validité de l'indice. | — |
| `maille_id` | VARCHAR | Identifiant de maille « latitude_longitude » (centre de la maille, 2 décimales). | — |
| `latitude` | DOUBLE | Latitude du centre de la maille (degrés, WGS84). | — |
| `longitude` | DOUBLE | Longitude du centre de la maille (degrés, WGS84). | — |
| `fwi` | DOUBLE | Fire Weather Index (sans unité, ≥ 0). Mesure non additive. | valeur_entre (error) |
| `source_id` | VARCHAR | Source d'origine (une par année : cems_fwi_AAAA). | — |

### stg_ign__batiments

Bâtiments en service de la livraison BD TOPO D033 (édition 2026-09-15), réduits à leur centroïde (D27). Contient la marge de livraison sur les départements voisins (filtrée en T7, DQ10). Source : IGN.

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO 3.5 · Sensibilité : indirecte (un point = un foyer) — jamais publié à ce grain
- Amont : ign_bdtopo__batiments, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `batiment_id` | VARCHAR | Identifiant IGN (cleabs). | unique (error) |
| `usage_principal` | VARCHAR | Usage principal (Résidentiel, Indifférencié, Annexe, Commercial et services, Industriel, Agricole…). | — |
| `centroide_l93` | GEOMETRY | Centroïde du bâtiment (EPSG:2154). | — |

### stg_ign__communes_contours

Contours généralisés (ADMIN EXPRESS COG CARTO 2026) des communes de Gironde et des Landes, Lambert 93, et centroïde en WGS84. Source : IGN.

- Propriétaire : équipe projet UE01.A · Source : IGN ADMIN EXPRESS COG CARTO 2026 · Sensibilité : aucune
- Amont : ign_admin_express__communes, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code INSEE (géographie 2026). | not_null (error), unique (error) |
| `departement_code` | VARCHAR | Code département. | — |
| `geom_l93` | GEOMETRY | Contour généralisé (EPSG:2154). | — |
| `surface_ha` | DOUBLE | Surface du contour généralisé (ha) ; approchée (≈ −0,8 % sur la Gironde). | — |
| `centroide_lon` | DOUBLE | Longitude du centroïde (WGS84). | — |
| `centroide_lat` | DOUBLE | Latitude du centroïde (WGS84). | — |

### stg_ign__departements_contours

Contours généralisés (ADMIN EXPRESS COG CARTO 2026) de la Gironde et des départements voisins (16, 17, 24, 40, 47). Sert à exclure du rattachement par proximité les bâtiments situés dans un autre département (D33). Source : IGN.

- Propriétaire : équipe projet UE01.A · Source : IGN ADMIN EXPRESS COG CARTO 2026 · Sensibilité : aucune
- Amont : ign_admin_express__departements, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Code département. | unique (error) |
| `geom_l93` | GEOMETRY | Contour généralisé (EPSG:2154). | — |

### stg_ign__vegetation

Zones de végétation de la BD TOPO D033 (édition 2026-09-15). Source : IGN.

- Propriétaire : équipe projet UE01.A · Source : IGN BD TOPO 3.5 · Sensibilité : aucune
- Amont : ign_bdtopo__vegetation, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `vegetation_id` | VARCHAR | Identifiant IGN (cleabs). | unique (error) |
| `nature_vegetation` | VARCHAR | Nature (Forêt fermée de conifères, de feuillus, mixte, Forêt ouverte, Lande ligneuse, Bois, Haie, Vigne, Verger, Peupleraie, Lande herbacée). | not_null (error) |
| `date_modification` | TIMESTAMP | Dernière modification de l'objet par l'IGN ; vide pour 76 % des objets (QT3). | — |
| `geom_l93` | GEOMETRY | Polygone (EPSG:2154). | — |
| `surface_ha` | DOUBLE | Surface du polygone (ha). | — |

### stg_insee__cog_communes

COG 2026 : communes et assimilées (COM, COMA, COMD, ARM) au 01/01/2026. Source : INSEE.

- Propriétaire : équipe projet UE01.A · Source : INSEE COG 2026 · Sensibilité : aucune
- Amont : insee_cog__communes, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code INSEE (5 caractères). | — |
| `type_commune` | VARCHAR | COM commune, COMA associée, COMD déléguée, ARM arrondissement municipal. | — |
| `departement_code` | VARCHAR | Code département. | — |
| `region_code` | VARCHAR | Code région. | — |
| `commune_libelle` | VARCHAR | Libellé officiel avec article. | — |

### stg_insee__cog_communes_historique

Couples code-libellé de commune depuis 1943, valides sur [date_debut, date_fin[ (date_fin exclue, vide = en vigueur). Source : INSEE.

- Propriétaire : équipe projet UE01.A · Source : INSEE COG · Sensibilité : aucune
- Amont : insee_cog__communes_historique, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code INSEE. | — |
| `type_commune` | VARCHAR | COM ou ARM. | — |
| `commune_libelle` | VARCHAR | Libellé valable sur la période. | — |
| `date_debut` | DATE | Premier jour de validité. | not_null (error) |
| `date_fin` | DATE | Premier jour où le couple n'est plus valide (exclusif) ; NULL si en vigueur. | — |

### stg_insee__cog_departements

COG 2026 : départements. Source : INSEE.

- Propriétaire : équipe projet UE01.A · Source : INSEE COG 2026 · Sensibilité : aucune
- Amont : insee_cog__departements, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Code département. | unique (error) |
| `region_code` | VARCHAR | Code région. | — |
| `departement_libelle` | VARCHAR | Libellé officiel. | — |

### stg_insee__cog_mouvements

Événements sur les communes depuis 1943 (type, date d'effet, code avant, code après). Sert à rattacher un code disparu à son successeur. Source : INSEE.

- Propriétaire : équipe projet UE01.A · Source : INSEE COG · Sensibilité : aucune
- Amont : insee_cog__mouvements, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `type_evenement` | INTEGER | Code MOD de l'INSEE (10 changement de nom, 21 rétablissement, 31 fusion simple, 32 création de commune nouvelle, 33 fusion-association, 34 transformation de fusion-association en fusion simple, 35 suppression de commune déléguée, 41 changement de code dû à un changement de département, 50 changement de code dû à un transfert de chef-lieu, 70 transformation de commune associée en commune déléguée…). | — |
| `date_effet` | DATE | Date d'effet de l'événement. | — |
| `type_commune_avant` | VARCHAR | Type de la commune avant l'événement. | — |
| `commune_code_avant` | VARCHAR | Code avant l'événement. | — |
| `type_commune_apres` | VARCHAR | Type de la commune après l'événement. | — |
| `commune_code_apres` | VARCHAR | Code après l'événement. | — |

### stg_insee__hebergement

Capacités d'hébergement touristique 2026 des communes de Gironde et des Landes (géographie 2026), totaux tous classements confondus. Proxy partiel de la population saisonnière (M4). Source : INSEE.

- Propriétaire : équipe projet UE01.A · Source : INSEE DS_TOUR_CAP 2026 · Sensibilité : faible
- Amont : insee_tourisme__capacites, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code INSEE (géographie 2026). | — |
| `departement_code` | VARCHAR | Code département. | — |
| `annee` | INTEGER | Millésime (situation au 1er janvier). | — |
| `activite_code` | VARCHAR | I551 hôtels ; I552 hébergements collectifs (I552A villages vacances, I552B résidences de tourisme, I552C auberges de jeunesse) ; I553 campings. | — |
| `mesure_code` | VARCHAR | UNIT_LOC établissements ; PLACE chambres (hôtels) ou emplacements (campings) ; BEDPLACE lits. | — |
| `duree_sejour_code` | VARCHAR | Campings : SHORT de passage, LONG loué à l'année, _T total. | — |
| `valeur` | DOUBLE | Valeur (nombre). Additive entre communes pour une même activité et mesure. | valeur_entre (error) |

### stg_insee__population_communes

Populations légales 2023 (en vigueur au 01/01/2026) des communes de Gironde et des Landes. Source : INSEE.

- Propriétaire : équipe projet UE01.A · Source : INSEE populations légales 2023 · Sensibilité : aucune
- Amont : insee_population__communes, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `commune_code` | VARCHAR | Code INSEE. | unique (error) |
| `departement_code` | VARCHAR | Code département. | — |
| `annee_recensement` | INTEGER | Millésime du recensement (2023). | — |
| `population_municipale` | INTEGER | Population municipale (habitants). Semi-additive : additive entre communes à une date, pas dans le temps. | — |
| `population_totale` | INTEGER | Population totale = municipale + comptée à part (habitants). Semi-additive. | — |

### stg_insee__population_departements

Totaux départementaux publiés par l'INSEE (référence du test de non-perte QR61).

- Propriétaire : équipe projet UE01.A · Source : INSEE populations légales 2023 · Sensibilité : aucune
- Amont : insee_population__departements, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `departement_code` | VARCHAR | Code département. | — |
| `population_municipale` | INTEGER | Population municipale publiée (habitants). | — |
| `population_totale` | INTEGER | Population totale publiée (habitants). | — |

### stg_meteo_forets__bulletins

Bulletins Météo des forêts : niveau de danger prévu par département pour J+1 et J+2, saisons 2024 →. Hors saison, aucune ligne : l'absence signifie « inconnu », jamais « faible » (D22). Source : Météo-France.

- Propriétaire : équipe projet UE01.A · Source : Météo-France · Sensibilité : aucune
- Amont : meteo_forets__bulletins, ingestion_registry

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `date_emission` | DATE | Date d'émission du bulletin (vers 17 h, heure de Paris). | — |
| `date_cible_j1` | DATE | Date à laquelle s'applique niveau_j1 (lendemain de l'émission). | — |
| `date_cible_j2` | DATE | Date à laquelle s'applique niveau_j2 (surlendemain). | — |
| `departement_code` | VARCHAR | Code département normalisé sur 2 caractères (DQ07). | relationships (error) |
| `niveau_j1` | INTEGER | Niveau de danger prévu à J+1 : 1 faible, 2 modéré, 3 élevé, 4 très élevé. Ordinal, non additif. | accepted_values (error) |
| `niveau_j2` | INTEGER | Niveau de danger prévu à J+2 (même échelle). | accepted_values (error) |
| `source_id` | VARCHAR | Saison d'origine (meteo_forets_AAAA). | — |

## Seeds (correspondances)

### ref_classes_fwi

Classes de danger du FWI (6 classes, seuils EFFIS). Seuils **non vérifiés** dans un document ouvert pendant le projet : à confirmer (EFFIS inaccessible, O07). Intervalle [fwi_min, fwi_max[.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : —

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `classe_fwi_code` | INTEGER | Code de classe (1 à 6). | unique (error) |
| `classe_fwi_libelle` | VARCHAR | Libellé de la classe. | — |
| `fwi_min` | DOUBLE | Borne basse incluse. | — |
| `fwi_max` | DOUBLE | Borne haute exclue. | — |
| `ordre` | INTEGER | Ordre d'affichage. | — |
| `justification` | VARCHAR | Origine du seuil et statut de vérification. | — |

### ref_coefficients_hebergement

Hypothèses de conversion des capacités d'hébergement marchand en personnes (proxy de la population saisonnière, M4). Paramétrables ; non vérifiées dans un document INSEE.

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : —

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `activite_code` | VARCHAR | Code d'activité INSEE (I551 hôtels, I552 hébergements collectifs, I553 campings). | — |
| `mesure_code` | VARCHAR | Mesure utilisée (PLACE ou BEDPLACE). | — |
| `duree_sejour_code` | VARCHAR | Durée de séjour (campings : SHORT, LONG ; autres : _T). | — |
| `personnes_par_unite` | INTEGER | Nombre de personnes par unité (hypothèse). | — |
| `justification` | VARCHAR | Raison et statut de vérification. | — |

### ref_nature_vegetation

Table de correspondance maintenue à la main : nature de végétation BD TOPO → végétation inflammable pour l'interface forêt-habitat (Q4). Choix de modélisation DQ11 / D35, à faire valider par le SDIS. Clé : nature_vegetation (libellé exact de la BD TOPO, jointure sur ce code-libellé contrôlé par un test de relation).

- Propriétaire : équipe projet UE01.A (à valider SDIS 33) · Source : — · Sensibilité : aucune
- Amont : —

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `nature_vegetation` | VARCHAR | Nature de la zone de végétation, libellé exact BD TOPO 3.5. | unique (error) |
| `est_inflammable` | BOOLEAN | Vrai si la nature compte comme végétation inflammable (Q4). | — |
| `famille` | VARCHAR | Regroupement lisible. | — |
| `justification` | VARCHAR | Raison du classement. | — |

### ref_niveaux_meteo_forets

Échelle des niveaux de danger de la Météo des forêts (PDF Météo-France).

- Propriétaire : équipe projet UE01.A · Source : — · Sensibilité : aucune
- Amont : —

| Colonne | Type | Description | Tests |
|---|---|---|---|
| `niveau` | INTEGER | Niveau (1 à 4). | unique (error) |
| `niveau_libelle` | VARCHAR | Faible, modéré, élevé, très élevé. | — |
| `couleur` | VARCHAR | Couleur de la carte publique. | — |
| `justification` | VARCHAR | Source de l'échelle. | — |
