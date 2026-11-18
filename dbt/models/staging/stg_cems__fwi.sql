-- FWI journalier par maille 0,25° (réanalyse : danger observé a posteriori, pas une prévision, D19).
with source as (
    select * from {{ version_courante(source('raw', 'cems__fwi')) }}
)
select
    valid_date                                                as date_jour,
    printf('%.2f_%.2f', latitude + 0.0, longitude + 0.0)     as maille_id,  -- + 0.0 : pas de « -0.00 » (O11)
    latitude,
    longitude,
    fwinx                                                     as fwi,
    _source_id                                                as source_id
from source
