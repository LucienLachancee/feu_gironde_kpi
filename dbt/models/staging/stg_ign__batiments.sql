-- Bâtiments en service de la livraison BD TOPO D033 (marge sur les départements voisins incluse :
-- le filtre Gironde est une règle de consolidation, T7). Centroïde seulement (D27).
with source as (
    select * from {{ version_courante(source('raw', 'ign_bdtopo__batiments')) }}
)
select
    cleabs       as batiment_id,
    usage_1      as usage_principal,
    centroide    as centroide_l93
from source
