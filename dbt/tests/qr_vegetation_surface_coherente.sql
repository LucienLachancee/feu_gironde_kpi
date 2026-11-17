-- (alerter) : la végétation rattachée à une commune ne dépasse pas la surface de la commune (+1 %,
-- tolérance de généralisation des contours). Révélerait des polygones qui se recouvrent.
{{ config(severity='warn') }}
with v as (select commune_code, sum(surface_ha) ha from {{ ref('int_ign__vegetation_par_commune') }} group by 1)
select v.commune_code, v.ha, c.surface_ha
from v join {{ ref('stg_ign__communes_contours') }} c using (commune_code)
where v.ha > c.surface_ha * 1.01
