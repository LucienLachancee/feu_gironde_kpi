-- Requête décisionnelle Q2 (complément) — « La saison commence-t-elle plus tôt qu'il y a dix ans ? »
-- Gironde, décennie 2006-2015 contre 2016-2025. ATTENTION : la date du 10e départ recule
-- mécaniquement quand le nombre de feux baisse ; à lire avec la part des départs en juin. Règle proposée : si le 10e départ arrive en moyenne
-- au moins 14 jours plus tôt OU si la part des départs en juin augmente d'au moins 5 points →
-- recrutement des saisonniers dès juin ; sinon calendrier juillet-août. 2024 (QR08) est signalée.
with d as (
    select decennie_comparaison,
           count(*) as nb_annees,
           round(avg(jour_annee_10e_depart), 1) as jour_moyen_10e_depart,
           round(median(jour_annee_10e_depart), 1) as jour_median_10e_depart,
           round(100 * sum(nb_departs_juin) * 1.0 / sum(nb_departs), 1) as part_juin_pct,
           sum(nb_departs) as nb_departs
    from {{ ref('mart_q2_saison_annee') }}
    where departement_code = '33' and decennie_comparaison in ('2006-2015', '2016-2025')
    group by 1
)
select d.*,
       case when decennie_comparaison = '2016-2025' then
           case when jour_moyen_10e_depart <= (select jour_moyen_10e_depart from d where decennie_comparaison = '2006-2015') - 14
                  or part_juin_pct >= (select part_juin_pct from d where decennie_comparaison = '2006-2015') + 5
                then 'recrutement dès juin' else 'calendrier juillet-août' end
       end as decision_proposee
from d
order by decennie_comparaison
