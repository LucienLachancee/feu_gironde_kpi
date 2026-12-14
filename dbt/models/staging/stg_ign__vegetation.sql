-- Zones de végétation BD TOPO D033 (Lambert 93).
with source as (
    select * from {{ version_courante(source('raw', 'ign_bdtopo__vegetation')) }}
)
select
    cleabs                                            as vegetation_id,
    nature                                            as nature_vegetation,
    cast(nullif(date_modification, '') as timestamp)  as date_modification,
    geom                                              as geom_l93,
    st_area(geom) / 10000.0                           as surface_ha
from source
