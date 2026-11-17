-- Q2 — Concentration des départs par semaine ISO et par décennie. Grain : département × décennie ×
-- semaine ISO. Mesures additives (départs) et part de la décennie (non additive).
with f as (
    select d.departement_code, dd.decennie_comparaison, dd.semaine_iso, count(*) as nb_departs
    from {{ ref('fct_departs_feu') }} d
    join {{ ref('dim_date') }} dd using (date_id)
    group by all
)
select *,
       nb_departs * 1.0 / sum(nb_departs) over (partition by departement_code, decennie_comparaison) as part_decennie
from f
