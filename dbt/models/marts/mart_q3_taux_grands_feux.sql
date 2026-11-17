-- Q3 — Taux de grands feux par classe de danger FWI et par nombre de feux simultanés (massif).
-- Grain : classe FWI × tranche de feux simultanés. Le taux est non additif : on garde numérateur et
-- dénominateur pour le recalculer à tout niveau d'agrégation.
select
    classe_fwi,
    tranche_feux_simultanes,
    count(*)                                   as nb_feux,
    count(*) filter (where est_grand_feu)      as nb_grands_feux,
    count(*) filter (where est_grand_feu) * 1.0 / count(*) as taux_grands_feux,
    avg(surface_ha)                            as surface_moyenne_ha,
    any_value(seuil_grand_feu_ha)              as seuil_grand_feu_ha
from {{ ref('mart_q3_grands_feux_contexte') }}
group by all
