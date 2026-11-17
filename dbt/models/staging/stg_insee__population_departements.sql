-- Totaux départementaux publiés par l'INSEE : référence du test de non-perte (QR61).
with source as (
    select * from {{ version_courante(source('raw', 'insee_population__departements')) }}
)
select
    dep                          as departement_code,
    cast(pmun as integer)        as population_municipale,
    cast(ptot as integer)        as population_totale
from source
where dep in ('33', '40')
