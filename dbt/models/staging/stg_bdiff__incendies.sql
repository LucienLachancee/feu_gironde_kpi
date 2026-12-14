-- Un feu par ligne (BDIFF). Minimisation (docs/minimisation.md) : heure, cause, nom de commune,
-- composantes de surface, décès et bâtiments ne sont PAS repris (D26). L'heure brute sert seulement
-- à calculer deux indicateurs de doublon (règle de survivance, T7), puis disparaît.
with source as (
    select * from {{ version_courante(source('raw', 'bdiff__incendies')) }}
),
types as (
    select
        "année" || '-' || "numéro"                                   as feu_id,
        cast("année" as integer)                                     as annee,
        "numéro"                                                     as numero,
        "département"                                                as departement_code,
        "code insee"                                                 as commune_code,
        cast("date de première alerte" as timestamp)                 as horodatage_alerte,
        cast("surface parcourue (m2)" as double) / 10000.0           as surface_ha,
        coalesce("précision de la donnée" = 'Données partielles ou non valides', false) as donnee_partielle,
        _sha256                                                      as source_sha256
    from source
)
select
    feu_id,
    annee,
    numero,
    departement_code,
    commune_code,
    cast(horodatage_alerte as date)                                  as date_alerte,
    surface_ha,
    donnee_partielle,
    -- même commune et même minute d'alerte qu'une autre fiche (37 couples, DQ05)
    count(*) over (partition by commune_code, horodatage_alerte) > 1  as meme_commune_meme_minute,
    -- rang parmi les fiches identiques sur commune + minute + surface (rang > 1 = doublon probable)
    row_number() over (
        partition by commune_code, horodatage_alerte, surface_ha
        order by annee, cast(numero as integer)
    )                                                                 as rang_identique,
    source_sha256
from types
