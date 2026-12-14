-- Requête décisionnelle Q3 (danger) — « À partir de quel niveau de danger un départ devient-il grand ? »
-- Taux de feux de plus de var('seuil_grand_feu_ha') ha (hypothèse : 100 ha) par classe FWI du jour,
-- Gironde + Landes, 2006-2025. Classes FWI EFFIS non vérifiées (D42). FWI = réanalyse (danger observé),
-- donc proxy du danger prévu la veille (DQ08, M2).
-- Règle proposée : demander les renforts la veille quand la classe de danger attendue a un taux de grands
-- feux au moins double du taux moyen ; à croiser avec le nombre de feux simultanés (requête Q3 ci-dessus).
with t as (
    select classe_fwi,
           sum(nb_feux) as nb_feux, sum(nb_grands_feux) as nb_grands_feux,
           sum(nb_feux * surface_moyenne_ha) / sum(nb_feux) as surface_moyenne_ha
    from {{ ref('mart_q3_taux_grands_feux') }}
    group by 1
),
moyenne as (select sum(nb_grands_feux) * 1.0 / sum(nb_feux) as taux_moyen from t)
select
    t.classe_fwi,
    t.nb_feux,
    t.nb_grands_feux,
    round(100.0 * t.nb_grands_feux / t.nb_feux, 2)       as taux_grands_feux_pct,
    round(100.0 * m.taux_moyen, 2)                       as taux_moyen_pct,
    round(t.surface_moyenne_ha, 2)                       as surface_moyenne_ha,
    case when t.classe_fwi is null or t.classe_fwi = 'inconnu' then 'inconnu (FWI absent)'
         when t.nb_grands_feux * 1.0 / t.nb_feux >= 2 * m.taux_moyen then 'renforts la veille'
         else 'moyens propres' end                       as decision_proposee
from t cross join moyenne m
left join {{ ref('ref_classes_fwi') }} c on c.classe_fwi_libelle = t.classe_fwi
order by coalesce(c.ordre, 99)
