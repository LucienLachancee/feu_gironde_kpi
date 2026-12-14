-- Bâtiments de Gironde situés à moins de `distance_interface_m` (200 m) d'un massif inflammable.
-- Grain : un bâtiment rattaché. Reste en intermédiaire (un point = un foyer, D27) ; les marts
-- n'en publient que des agrégats communaux.
{{ config(materialized='table') }}
with b as (
    select batiment_id, usage_principal, commune_code, centroide_l93
    from {{ ref('int_ign__batiments_rapprochement') }}
    where motif_rejet is null
)
select
    b.batiment_id,
    b.commune_code,
    b.usage_principal,
    exists (
        select 1 from {{ ref('int_ign__vegetation_inflammable') }} f
        where st_dwithin(f.geom_l93, b.centroide_l93, {{ var('distance_interface_m') }})
    ) as est_expose
from b
