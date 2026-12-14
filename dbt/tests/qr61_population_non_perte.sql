-- QR61 (bloquer) : non-perte population. Somme des communes = total départemental publié par l'INSEE.
{{ config(severity='error') }}
with c as (
    select departement_code, sum(population_municipale) pmun, sum(population_totale) ptot
    from {{ ref('stg_insee__population_communes') }} group by 1
)
select d.departement_code, d.population_municipale, c.pmun, d.population_totale, c.ptot
from {{ ref('stg_insee__population_departements') }} d
join c using (departement_code)
where d.population_municipale <> c.pmun or d.population_totale <> c.ptot
