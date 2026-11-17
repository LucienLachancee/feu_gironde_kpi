-- Grain : une commune de Gironde (géographie 2026) à une date de référence (millésimes : BD TOPO
-- 2026-09-15, populations légales 2023 en vigueur au 01/01/2026, hébergement 2026).
with c as (
    select commune_code, departement_code, surface_commune_ha from {{ ref('dim_commune') }}
    where departement_code = '33'
),
veg as (
    select v.commune_code,
           sum(v.surface_ha)                                    as surface_vegetation_ha,
           sum(v.surface_ha) filter (where r.est_inflammable)   as surface_vegetation_inflammable_ha
    from {{ ref('int_ign__vegetation_par_commune') }} v
    join {{ ref('ref_nature_vegetation') }} r using (nature_vegetation)
    group by 1
),
bati as (
    select commune_code,
           count(*)                                                            as nb_batiments,
           count(*) filter (where est_expose)                                  as nb_batiments_exposes,
           count(*) filter (where usage_principal = 'Résidentiel')             as nb_batiments_residentiels,
           count(*) filter (where est_expose and usage_principal = 'Résidentiel') as nb_batiments_residentiels_exposes
    from {{ ref('int_ign__batiments_exposes') }}
    group by 1
)
select
    date '2026-01-01'                                        as date_reference,
    20260101                                                 as date_id,
    c.commune_code,
    c.departement_code,
    c.surface_commune_ha,
    coalesce(veg.surface_vegetation_ha, 0)                   as surface_vegetation_ha,
    coalesce(veg.surface_vegetation_inflammable_ha, 0)       as surface_vegetation_inflammable_ha,
    coalesce(b.nb_batiments, 0)                              as nb_batiments,
    coalesce(b.nb_batiments_exposes, 0)                      as nb_batiments_exposes,
    coalesce(b.nb_batiments_residentiels, 0)                 as nb_batiments_residentiels,
    coalesce(b.nb_batiments_residentiels_exposes, 0)         as nb_batiments_residentiels_exposes,
    p.population_municipale,
    p.annee_recensement,
    coalesce(h.capacite_accueil_personnes, 0)                as capacite_accueil_personnes,
    coalesce(h.emplacements_camping_passage, 0) + coalesce(h.emplacements_camping_annee, 0) as emplacements_camping,
    h.annee                                                  as annee_hebergement
from c
left join veg using (commune_code)
left join bati b using (commune_code)
left join {{ ref('stg_insee__population_communes') }} p using (commune_code)
left join {{ ref('int_insee__capacite_accueil_communes') }} h using (commune_code)
