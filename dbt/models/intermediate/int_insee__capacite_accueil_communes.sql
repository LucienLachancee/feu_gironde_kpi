-- Capacité d'hébergement marchand par commune (proxy de la population saisonnière, M4) et sa
-- conversion en personnes avec les coefficients hypothétiques du seed ref_coefficients_hebergement.
-- Grain : commune × millésime. Mesures additives entre communes pour un même millésime.
with h as (
    select * from {{ ref('stg_insee__hebergement') }}
),
capacites as (
    select
        commune_code,
        annee,
        sum(valeur) filter (where activite_code = 'I551' and mesure_code = 'PLACE')                               as chambres_hotel,
        sum(valeur) filter (where activite_code = 'I552' and mesure_code = 'BEDPLACE')                            as lits_hebergement_collectif,
        sum(valeur) filter (where activite_code = 'I553' and mesure_code = 'PLACE' and duree_sejour_code = 'SHORT') as emplacements_camping_passage,
        sum(valeur) filter (where activite_code = 'I553' and mesure_code = 'PLACE' and duree_sejour_code = 'LONG')  as emplacements_camping_annee,
        sum(valeur) filter (where activite_code = 'I553' and mesure_code = 'UNIT_LOC')                            as nb_campings
    from h
    group by all
),
personnes as (
    select h.commune_code, h.annee, sum(h.valeur * k.personnes_par_unite) as capacite_accueil_personnes
    from h
    join {{ ref('ref_coefficients_hebergement') }} k
      on k.activite_code = h.activite_code and k.mesure_code = h.mesure_code
     and k.duree_sejour_code = h.duree_sejour_code
    group by all
)
select p.*, coalesce(pe.capacite_accueil_personnes, 0) as capacite_accueil_personnes
from capacites p
left join personnes pe using (commune_code, annee)
