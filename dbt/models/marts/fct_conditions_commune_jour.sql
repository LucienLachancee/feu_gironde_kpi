-- Grain : une commune (géographie 2026) un jour donné, du 01/01/2006 à aujourd'hui, y compris les
-- jours sans feu (un zéro est une information : la commune n'a pas brûlé ce jour-là).
-- Les feux sont rattachés à leur commune 2026 (table de succession) : réponse à « où prépositionner
-- aujourd'hui », sur le territoire actuel.
{{ config(materialized='table') }}
with communes as (
    select commune_code, departement_code, maille_id from {{ ref('dim_commune') }}
),
jours as (
    select date_jour, date_id from {{ ref('dim_date') }} where date_jour <= current_date
),
feux as (
    select commune_code_2026, date_alerte, count(*) as nb_departs, sum(surface_ha) as surface_ha
    from {{ ref('int_bdiff__feux_consolides') }}
    group by all
)
select
    j.date_id,
    j.date_jour,
    c.commune_code,
    c.departement_code,
    c.maille_id,
    coalesce(f.nb_departs, 0)                  as nb_departs,
    coalesce(f.surface_ha, 0)                  as surface_brulee_ha,
    w.fwi
from communes c
cross join jours j
left join feux f on f.commune_code_2026 = c.commune_code and f.date_alerte = j.date_jour
left join {{ ref('stg_cems__fwi') }} w on w.maille_id = c.maille_id and w.date_jour = j.date_jour
