-- Bulletins Météo des forêts. Normalisation : code département sur 2 caractères ('1' -> '01', DQ07).
-- Les trois saisons ont des schémas différents (nom_dep / dep_nom, séparateur) : réglé au chargement.
with source as (
    select * from {{ version_courante(source('raw', 'meteo_forets__bulletins')) }}
)
select
    cast(cast("date" as timestamptz) as date)            as date_emission,
    cast(cast("date" as timestamptz) as date) + 1        as date_cible_j1,
    cast(cast("date" as timestamptz) as date) + 2        as date_cible_j2,
    lpad(trim(num_dep), 2, '0')                          as departement_code,
    cast(niveau_j1 as integer)                           as niveau_j1,
    cast(niveau_j2 as integer)                           as niveau_j2,
    _source_id                                           as source_id
from source
