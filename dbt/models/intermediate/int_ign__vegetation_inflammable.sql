-- Polygones de végétation inflammable (seed ref_nature_vegetation) d'au moins
-- `surface_min_massif_ha` hectares : les « massifs » retenus pour l'interface forêt-habitat (DQ11, D35).
-- Approximation : un polygone BD TOPO = un massif (les polygones contigus ne sont pas fusionnés).
{{ config(materialized='table') }}
select
    v.vegetation_id,
    v.nature_vegetation,
    v.surface_ha,
    v.date_modification,
    v.geom_l93
from {{ ref('stg_ign__vegetation') }} v
join {{ ref('ref_nature_vegetation') }} r on r.nature_vegetation = v.nature_vegetation
where r.est_inflammable
  and v.surface_ha >= {{ var('surface_min_massif_ha') }}
