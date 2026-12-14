-- Dimension commune, géographie de décision 2026 (type 1 : état au 01/01/2026). Pour l'historique
-- des communes (fusions), voir dim_territoire (SCD2, T9).
select
    c.commune_code,
    c.commune_libelle,
    c.departement_code,
    m.maille_id,
    ct.surface_ha                                as surface_commune_ha,
    ct.centroide_lat,
    ct.centroide_lon
from {{ ref('stg_insee__cog_communes') }} c
join {{ ref('stg_ign__communes_contours') }} ct using (commune_code)
join {{ ref('int_meteo__correspondance_commune_maille') }} m using (commune_code)
where c.type_commune = 'COM' and c.departement_code in ('33', '40')
