-- Q2 — Calendrier de la saison par département et par année : volume, précocité, concentration.
-- Grain : département × année de campagne.
with f as (
    select departement_code, date_alerte, year(date_alerte) as annee, surface_ha,
           row_number() over (partition by departement_code, year(date_alerte) order by date_alerte) as rang_annee
    from {{ ref('fct_departs_feu') }}
)
select
    departement_code,
    annee,
    count(*)                                                         as nb_departs,
    sum(surface_ha)                                                  as surface_brulee_ha,
    min(date_alerte) filter (where rang_annee = 10)                  as date_10e_depart,
    dayofyear(min(date_alerte) filter (where rang_annee = 10))       as jour_annee_10e_depart,
    count(*) filter (where month(date_alerte) = 6)                   as nb_departs_juin,
    count(*) filter (where month(date_alerte) = 6) * 1.0 / count(*)  as part_departs_juin,
    count(*) filter (where month(date_alerte) in (7, 8)) * 1.0 / count(*) as part_departs_juillet_aout,
    case when annee between 2006 and 2015 then '2006-2015'
         when annee between 2016 and 2025 then '2016-2025' else 'après 2025' end as decennie_comparaison
from f
group by departement_code, annee
