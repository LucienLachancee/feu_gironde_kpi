-- Populations légales 2023 (en vigueur au 01/01/2026), communes de Gironde et des Landes.
with source as (
    select * from {{ version_courante(source('raw', 'insee_population__communes')) }}
)
select
    com                          as commune_code,
    dep                          as departement_code,
    2023                         as annee_recensement,
    cast(pmun as integer)        as population_municipale,
    cast(ptot as integer)        as population_totale
from source
where dep in ('33', '40')
