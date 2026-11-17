-- Q4 — Communes de Gironde combinant végétation inflammable et forte présence humaine.
-- Grain : une commune (géographie 2026) à la date de référence. Première version des indicateurs ;
-- seuils du « double enjeu » (quartile supérieur sur les deux axes) à calibrer en UE01.B.
with e as (
    select
        f.*,
        d.commune_libelle,
        f.surface_vegetation_inflammable_ha / nullif(f.surface_commune_ha, 0)   as part_surface_inflammable,
        f.nb_batiments_exposes * 1.0 / nullif(f.nb_batiments, 0)                as part_batiments_exposes,
        -- population résidente exposée estimée : population × part des bâtiments résidentiels exposés
        f.population_municipale * f.nb_batiments_residentiels_exposes * 1.0
            / nullif(f.nb_batiments_residentiels, 0)                            as population_residente_exposee_estimee
    from {{ ref('fct_exposition_commune') }} f
    join {{ ref('dim_commune') }} d using (commune_code)
),
seuils as (
    select quantile_cont(surface_vegetation_inflammable_ha, 0.75) as q75_inflammable,
           quantile_cont(coalesce(population_residente_exposee_estimee, 0) + capacite_accueil_personnes, 0.75) as q75_presence
    from e
)
select
    e.*,
    coalesce(e.population_residente_exposee_estimee, 0) + e.capacite_accueil_personnes as presence_humaine_exposee_estimee,
    e.surface_vegetation_inflammable_ha >= s.q75_inflammable                            as enjeu_vegetation,
    coalesce(e.population_residente_exposee_estimee, 0) + e.capacite_accueil_personnes >= s.q75_presence as enjeu_humain,
    e.surface_vegetation_inflammable_ha >= s.q75_inflammable
      and coalesce(e.population_residente_exposee_estimee, 0) + e.capacite_accueil_personnes >= s.q75_presence as double_enjeu,
    rank() over (order by e.nb_batiments_exposes desc)                                  as rang_batiments_exposes
from e cross join seuils s
