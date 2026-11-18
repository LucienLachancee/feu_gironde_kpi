-- Requête décisionnelle Q3 — « À partir de combien de feux simultanés un départ devient-il grand ? »
-- Seuil var('seuil_grand_feu_ha') = 100 ha (hypothèse). Gironde + Landes, 2006-2025.
-- Règle proposée : demander des renforts extra-départementaux la veille quand on attend une journée
-- dont la tranche de feux simultanés a un taux de grands feux au moins double du taux moyen.
-- Limite : 26 grands feux en 20 ans. Le niveau de danger est traité dans la requête Q3 (danger) qui suit.
with t as (
    select tranche_feux_simultanes,
           sum(nb_feux) as nb_feux, sum(nb_grands_feux) as nb_grands_feux,
           sum(nb_feux * surface_moyenne_ha) / sum(nb_feux) as surface_moyenne_ha
    from {{ ref('mart_q3_taux_grands_feux') }}
    group by 1
),
moyenne as (select sum(nb_grands_feux) * 1.0 / sum(nb_feux) as taux_moyen from t)
select
    t.tranche_feux_simultanes,
    t.nb_feux,
    t.nb_grands_feux,
    round(100.0 * t.nb_grands_feux / t.nb_feux, 2)       as taux_grands_feux_pct,
    round(100.0 * m.taux_moyen, 2)                       as taux_moyen_pct,
    round(t.surface_moyenne_ha, 2)                       as surface_moyenne_ha,
    case when t.nb_grands_feux * 1.0 / t.nb_feux >= 2 * m.taux_moyen then 'renforts la veille'
         else 'moyens propres' end                       as decision_proposee
from t cross join moyenne m
order by case t.tranche_feux_simultanes when '1' then 1 when '2-3' then 2 when '4-9' then 3 else 4 end
