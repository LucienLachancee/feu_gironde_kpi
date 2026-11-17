-- Couples code-libellé de commune et leur période de validité [date_debut, date_fin[ (date_fin exclusive).
with source as (
    select * from {{ version_courante(source('raw', 'insee_cog__communes_historique')) }}
)
select
    com                               as commune_code,
    typecom                           as type_commune,
    libelle                           as commune_libelle,
    cast(date_debut as date)          as date_debut,
    cast(nullif(date_fin, '') as date) as date_fin
from source
