-- Requête décisionnelle Q4 — « Quelles communes cumulent végétation inflammable et présence humaine ? »
-- Communes de Gironde en double enjeu, classées par bâtiments exposés.
-- Règle proposée : double enjeu → moyens de protection des points sensibles pré-affectés dans le plan
-- de lutte ; sinon → stratégie d'attaque du feu.
select
    commune_code,
    commune_libelle,
    round(surface_vegetation_inflammable_ha)             as vegetation_inflammable_ha,
    round(100 * part_surface_inflammable, 1)             as part_surface_inflammable_pct,
    nb_batiments_exposes,
    round(100 * part_batiments_exposes, 1)               as part_batiments_exposes_pct,
    round(population_residente_exposee_estimee)          as population_residente_exposee_estimee,
    capacite_accueil_personnes,
    emplacements_camping,
    case when double_enjeu then 'protection pré-affectée' else 'attaque du feu' end as decision_proposee
from {{ ref('mart_q4_exposition_communes') }}
where double_enjeu
order by rang_batiments_exposes
limit 20
