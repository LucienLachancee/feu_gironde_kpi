-- Surface de végétation par commune de Gironde et par nature (intersection des polygones BD TOPO
-- avec les contours 2026). Grain : commune × nature de végétation. Mesure additive (ha).
{{ config(materialized='table') }}
with c as (
    select commune_code, geom_l93 from {{ ref('stg_ign__communes_contours') }} where departement_code = '33'
),
v as (
    select vegetation_id, nature_vegetation, geom_l93 from {{ ref('stg_ign__vegetation') }}
)
select
    c.commune_code,
    v.nature_vegetation,
    sum(st_area(st_intersection(c.geom_l93, v.geom_l93))) / 10000.0 as surface_ha
from v
join c on st_intersects(c.geom_l93, v.geom_l93)
group by all
