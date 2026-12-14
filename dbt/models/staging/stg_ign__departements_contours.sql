-- Contours généralisés des départements de Gironde et voisins (ADMIN EXPRESS COG CARTO 2026).
with source as (
    select * from {{ version_courante(source('raw', 'ign_admin_express__departements')) }}
)
select
    code_insee   as departement_code,
    geom         as geom_l93
from source
