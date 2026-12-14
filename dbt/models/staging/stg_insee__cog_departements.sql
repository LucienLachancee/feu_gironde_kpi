with source as (
    select * from {{ version_courante(source('raw', 'insee_cog__departements')) }}
)
select
    dep       as departement_code,
    reg       as region_code,
    libelle   as departement_libelle
from source
