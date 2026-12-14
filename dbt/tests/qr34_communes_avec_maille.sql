-- QR34 (bloquer) : toute commune de Gironde et des Landes (COG 2026) a une maille FWI dans la grille.
{{ config(severity='error') }}
select c.commune_code
from {{ ref('stg_insee__cog_communes') }} c
left join {{ ref('int_meteo__correspondance_commune_maille') }} m using (commune_code)
where c.type_commune = 'COM' and c.departement_code in ('33', '40')
  and (m.commune_code is null or not m.dans_la_grille)
