-- COG 2026 : communes au 01/01/2026 (tous types). Libellé officiel unique pour tout le projet.
with source as (
    select * from {{ version_courante(source('raw', 'insee_cog__communes')) }}
)
select
    com        as commune_code,
    typecom    as type_commune,
    dep        as departement_code,
    reg        as region_code,
    libelle    as commune_libelle
from source
