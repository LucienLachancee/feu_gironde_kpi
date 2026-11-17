-- Table de correspondance : commune (COG 2026) → maille FWI de 0,25° la plus proche de son centroïde.
-- Une commune = une maille (rapprochement au plus proche centre de maille, pas de pondération par
-- surface : approximation documentée, D33). Les mailles sont calculées à partir de la définition de la
-- grille (variable fwi_grille), indépendamment du chargement effectif du FWI.
{% set g = var('fwi_grille') %}
with c as (
    select commune_code, departement_code, centroide_lat, centroide_lon
    from {{ ref('stg_ign__communes_contours') }}
)
select
    commune_code,
    departement_code,
    round(centroide_lat / {{ g.pas }}) * {{ g.pas }}                         as maille_latitude,
    round(centroide_lon / {{ g.pas }}) * {{ g.pas }}                         as maille_longitude,
    printf('%.2f_%.2f', round(centroide_lat / {{ g.pas }}) * {{ g.pas }},
                        round(centroide_lon / {{ g.pas }}) * {{ g.pas }})   as maille_id,
    -- distance du centroïde au centre de la maille, en degrés (contrôle : ≤ demi-diagonale ≈ 0,18°)
    sqrt(power(centroide_lat - round(centroide_lat / {{ g.pas }}) * {{ g.pas }}, 2)
       + power(centroide_lon - round(centroide_lon / {{ g.pas }}) * {{ g.pas }}, 2)) as ecart_degres,
    round(centroide_lat / {{ g.pas }}) * {{ g.pas }} between {{ g.sud }} and {{ g.nord }}
      and round(centroide_lon / {{ g.pas }}) * {{ g.pas }} between {{ g.ouest }} and {{ g.est }} as dans_la_grille
from c
