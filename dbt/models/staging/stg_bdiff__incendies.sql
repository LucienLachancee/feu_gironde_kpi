-- Un feu par ligne (BDIFF). Minimisation (docs/minimisation.md) : heure, cause, nom de commune,
-- composantes de surface, décès et bâtiments ne sont PAS repris (D26).
with source as (
    select * from {{ version_courante(source('raw', 'bdiff__incendies')) }}
)
select
    "année" || '-' || "numéro"                                       as feu_id,
    cast("année" as integer)                                         as annee,
    "numéro"                                                         as numero,
    "département"                                                    as departement_code,
    "code insee"                                                     as commune_code,
    cast(cast("date de première alerte" as timestamp) as date)       as date_alerte,
    cast("surface parcourue (m2)" as double) / 10000.0               as surface_ha,
    coalesce("précision de la donnée" = 'Données partielles ou non valides', false) as donnee_partielle,
    _sha256                                                          as source_sha256
from source
