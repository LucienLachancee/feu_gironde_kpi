-- QR35 (bloquer) : toute maille rattachée à une commune existe dans la grille FWI chargée.
-- Ajouté en T10 après le défaut O11 (« -0.00 » ≠ « 0.00 ») : 168 feux sans FWI sans qu'aucun test ne
-- le signale. Ne renvoie rien tant que le FWI n'est pas chargé (pipeline sans clé Copernicus).
{{ config(severity='error') }}
select m.commune_code, m.maille_id
from {{ ref('int_meteo__correspondance_commune_maille') }} m
where m.dans_la_grille
  and exists (select 1 from {{ ref('stg_cems__fwi') }})
  and m.maille_id not in (select distinct maille_id from {{ ref('stg_cems__fwi') }})
