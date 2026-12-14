-- Dimension département (COG 2026), restreinte à l'emprise et aux voisins utiles. Dimension conforme.
select departement_code, departement_libelle, region_code,
       departement_code = '33' as est_departement_sdis33
from {{ ref('stg_insee__cog_departements') }}
where departement_code in ('33', '40', '16', '17', '24', '47')
