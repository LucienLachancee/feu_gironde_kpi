-- Dimension territoire historisée (SCD type 2) : une ligne = une VERSION d'une commune de Gironde ou
-- des Landes, valable sur [valid_from, valid_to[ (valid_to exclusive ; NULL = version en vigueur).
--
-- Construite à partir des millésimes du COG (historique code-libellé depuis 1943 + événements), et
-- non par `dbt snapshot` : un snapshot ne capte que les changements survenus entre deux exécutions,
-- il ne peut pas reconstituer les fusions passées (D44).
--
-- Une nouvelle version commence :
--   * à chaque nouvelle période code-libellé (création, changement de nom, nouveau code) ;
--   * à chaque événement qui change le territoire SANS changer le nom : la commune absorbe une
--     voisine (fusion simple, commune nouvelle, fusion-association : MOD 31 à 34) ou en perd une
--     (rétablissement : MOD 21). 15 absorptions de ce type en Gironde et dans les Landes (D44).
-- Les périodes de durée nulle du COG (QT7) sont écartées : aucun fait ne peut s'y rattacher.
with periodes as (
    select commune_code, commune_libelle, date_debut, date_fin
    from {{ ref('stg_insee__cog_communes_historique') }}
    where type_commune = 'COM'
      and substr(commune_code, 1, 2) in ('33', '40')
      and (date_fin is null or date_fin > date_debut)
),
evenements_territoire as (
    -- la commune gagne un territoire (absorbe) …
    select commune_code_apres as commune_code, date_effet,
           'absorbe ' || commune_code_avant as motif
    from {{ ref('stg_insee__cog_mouvements') }}
    where type_evenement in (31, 32, 33, 34)
      and type_commune_apres = 'COM' and type_commune_avant in ('COM', 'COMA', 'COMD')
      and commune_code_avant <> commune_code_apres
    union all
    -- … ou en perd un (rétablissement d'une commune)
    select commune_code_avant, date_effet, 'perd ' || commune_code_apres
    from {{ ref('stg_insee__cog_mouvements') }}
    where type_evenement = 21
      and type_commune_avant = 'COM' and commune_code_avant <> commune_code_apres
),
bornes as (
    -- débuts de version : débuts de période + événements tombant strictement à l'intérieur d'une période
    select p.commune_code, p.date_debut as borne, p.date_debut as periode_debut
    from periodes p
    union
    select p.commune_code, e.date_effet, p.date_debut
    from periodes p
    join evenements_territoire e
      on e.commune_code = p.commune_code
     and e.date_effet > p.date_debut
     and (p.date_fin is null or e.date_effet < p.date_fin)
),
versions as (
    select
        b.commune_code,
        b.borne                                                                     as valid_from,
        coalesce(lead(b.borne) over (partition by b.commune_code, b.periode_debut order by b.borne),
                 p.date_fin)                                                        as valid_to,
        p.commune_libelle,
        p.date_debut                                                                as periode_libelle_debut
    from bornes b
    join periodes p on p.commune_code = b.commune_code and p.date_debut = b.periode_debut
),
motifs as (
    select commune_code, date_effet, string_agg(motif, ', ' order by motif) as motif
    from evenements_territoire group by all
)
select
    md5(v.commune_code || '|' || cast(v.valid_from as varchar))        as territoire_sk,
    v.commune_code,
    v.commune_libelle,
    substr(v.commune_code, 1, 2)                                        as departement_code,
    v.valid_from,
    v.valid_to,
    v.valid_to is null                                                  as est_version_courante,
    case when v.valid_from = date '1943-01-01' then 'état initial du COG'
         when v.valid_from = v.periode_libelle_debut and m.motif is null then 'nouveau libellé ou nouveau code'
         else coalesce(m.motif, 'changement de territoire') end         as motif_debut_version,
    s.commune_code_2026                                                 as commune_code_2026
from versions v
left join motifs m on m.commune_code = v.commune_code and m.date_effet = v.valid_from
left join {{ ref('int_territoire__succession_communes') }} s on s.commune_code_historique = v.commune_code
