-- Q1 — Profil de danger historique par commune et par semaine ISO, pour classer les communes d'un
-- département la veille d'une journée donnée (le niveau J+1 départemental vient de
-- fct_danger_prevu_departement_jour). Grain : commune 2026 × semaine ISO.
-- Fenêtre : les 15 dernières campagnes complètes (« historique d'environ 15 ans », analyse de la commande).
{% set fin = modules.datetime.date.today().year - 1 %}
{% set debut = fin - 14 %}
with c as (
    select f.commune_code, f.departement_code, d.semaine_iso, d.annee, f.nb_departs, f.surface_brulee_ha, f.fwi
    from {{ ref('fct_conditions_commune_jour') }} f
    join {{ ref('dim_date') }} d using (date_id)
    where d.annee between {{ debut }} and {{ fin }}
),
agg as (
    select
        commune_code, departement_code, semaine_iso,
        sum(nb_departs)                                   as nb_departs_15_ans,
        count(distinct annee) filter (where nb_departs > 0) as nb_annees_avec_depart,
        sum(surface_brulee_ha)                            as surface_brulee_15_ans_ha,
        avg(fwi)                                          as fwi_moyen,
        quantile_cont(fwi, 0.9)                           as fwi_p90
    from c group by all
),
lisse as (
    -- lissage : semaine cible ± 1 (peu d'événements par commune et par semaine, D45)
    select a.*,
           sum(a.nb_departs_15_ans) over (
               partition by a.commune_code order by a.semaine_iso rows between 1 preceding and 1 following
           ) as nb_departs_15_ans_3_semaines
    from agg a
)
select
    l.*,
    {{ debut }} as annee_debut_fenetre,
    {{ fin }}   as annee_fin_fenetre,
    rank() over (partition by departement_code, semaine_iso
                 order by nb_departs_15_ans_3_semaines desc, nb_departs_15_ans desc, coalesce(fwi_p90, 0) desc) as rang_departement
from lisse l
