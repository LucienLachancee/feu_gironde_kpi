-- QR23 (alerter) : pour la Gironde, aucun jour manquant entre le premier et le dernier bulletin de
-- chaque saison (le calendrier est le référentiel externe qui révèle les absences).
{{ config(severity='warn') }}
with g as (
    select date_emission from {{ ref('stg_meteo_forets__bulletins') }} where departement_code = '33'
),
bornes as (
    select year(date_emission) as saison, min(date_emission) as d0, max(date_emission) as d1 from g group by 1
),
calendrier as (
    select saison, cast(unnest(generate_series(d0, d1, interval 1 day)) as date) as jour from bornes
)
select c.saison, c.jour
from calendrier c
left join g on g.date_emission = c.jour
where g.date_emission is null
