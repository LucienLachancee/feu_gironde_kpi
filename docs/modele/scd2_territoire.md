# Dimension territoire historisée (SCD type 2)

## Pourquoi

Entre 2006 et 2026, la Gironde passe de 542 à 534 communes et les Landes de 331 à 327 (requête à
date n° 1, `requetes_resultats.md`). Un feu de 2013 à Marcillac se compte sur Marcillac de 2013, pas
sur Val-de-Livenne (commune nouvelle de 2019) : sinon on répond à une autre question (cadrage du
module, étape 9).

## Construction (`dbt/models/marts/dim_territoire.sql`)

| Élément | Règle |
|---|---|
| Source | millésimes du COG de l'INSEE (historique code-libellé depuis 1943 et événements). Pas `dbt snapshot` : il ne capte que les changements entre deux exécutions et ne reconstitue pas les fusions de 2016 ou 2019 (D44). |
| Grain | une version de commune, valable sur `[valid_from, valid_to[` (fin exclusive ; `NULL` = version en vigueur). Clé `territoire_sk` = md5(code, valid_from). |
| Découpage | nouvelle version à chaque période code-libellé (création, changement de nom ou de code) et à chaque changement de territoire sans changement de nom (absorption, MOD 31-34 ; rétablissement, MOD 21). Sans ce second critère, 15 absorptions en Gironde et dans les Landes passeraient inaperçues (ex. Porte-de-Benauge absorbe Saint-Genis-du-Bois le 01/01/2025). |
| Résultat | 961 versions pour 889 codes ; 861 versions en vigueur = les 861 communes 33 et 40 du COG 2026. |

## Rattachement à date

`fct_departs_feu.territoire_sk` = la version telle que `valid_from ≤ date_alerte < valid_to`.
Tous les feux ont une version (test `not_null` + relation).

| Rôle | Colonne / dimension | Question |
|---|---|---|
| Territoire à date | `territoire_sk` → `dim_territoire` | Où le feu a-t-il eu lieu, dans le découpage de l'époque ? (historique) |
| Territoire de décision 2026 | `commune_code_2026` → `dim_commune` | Quelle commune d'aujourd'hui protéger ou surveiller ? (Q1, Q4) |

## Tests

| Test | Action | Garantie |
|---|---|---|
| `scd2_territoire_sans_chevauchement` | bloquer | deux versions d'un même code ne sont jamais valides le même jour |
| `scd2_territoire_periodes_valides` | bloquer | durée > 0 ; une seule version courante par code |
| `scd2_territoire_continuite` | alerter | pas de trou entre deux versions successives d'un code |
| `scd2_communes_courantes_egales_cog_2026` | bloquer | versions courantes = COG 2026 (cohérence avec `dim_commune`) |
| `unique` / `not_null` sur `territoire_sk` ; `not_null` + `relationships` sur `fct_departs_feu.territoire_sk` | bloquer | chaque feu pointe vers exactement une version existante |

## Requêtes à date

- Macro `territoire_a_date('AAAA-MM-JJ')` : versions en vigueur à une date.
- `dbt/analyses/a1_territoire_a_date.sql` : nombre de communes à trois dates.
- `dbt/analyses/a2_feux_territoire_a_date_vs_2026.sql` : feux comptés sur la commune à date et sur la
  commune 2026 (ex. Marcillac : 9 feux avant 2019, rattachés aujourd'hui à Val-de-Livenne).
