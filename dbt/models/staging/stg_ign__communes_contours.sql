-- Contours généralisés des communes 33 et 40 (ADMIN EXPRESS COG CARTO 2026), Lambert 93,
-- avec le centroïde en WGS84 pour le rattachement à la grille FWI (T7).
with source as (
    select * from {{ version_courante(source('raw', 'ign_admin_express__communes')) }}
)
select
    code_insee                                       as commune_code,
    code_insee_du_departement                        as departement_code,
    geom                                             as geom_l93,
    st_area(geom) / 10000.0                          as surface_ha,
    st_x(st_transform(st_centroid(geom), 'EPSG:2154', 'EPSG:4326', always_xy := true)) as centroide_lon,
    st_y(st_transform(st_centroid(geom), 'EPSG:2154', 'EPSG:4326', always_xy := true)) as centroide_lat
from source
