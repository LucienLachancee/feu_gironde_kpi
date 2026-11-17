-- Requête décisionnelle Q1 — « Demain, où prépositionner ? »
-- Date cible : var('date_cible', '2026-07-21'), un jour où la Météo des forêts annonçait la veille un
-- danger « élevé » pour la Gironde. Règle de décision proposée (à valider par le SDIS) :
--   niveau J+1 ≥ 3 (élevé) → prépositionner un groupe d'intervention feux de forêt (GIFF) sur les
--   communes du top 10 ; niveau 2 → patrouilles sur le top 10 ; niveau 1 ou inconnu → moyens en caserne.
{% set date_cible = var('date_cible', '2026-07-21') %}
with prevision as (
    select niveau_prevu_veille
    from {{ ref('fct_danger_prevu_departement_jour') }}
    where departement_code = '33' and date_jour = date '{{ date_cible }}'
),
semaine as (select weekofyear(date '{{ date_cible }}') as s),
top as (
    select q.commune_code, c.commune_libelle, q.nb_departs_15_ans_3_semaines, q.nb_departs_15_ans, q.nb_annees_avec_depart, q.fwi_p90,
           q.rang_departement, q.annee_debut_fenetre, q.annee_fin_fenetre
    from {{ ref('mart_q1_danger_communes_semaine') }} q
    join {{ ref('dim_commune') }} c using (commune_code)
    where q.departement_code = '33' and q.semaine_iso = (select s from semaine)
    qualify row_number() over (order by q.rang_departement, q.commune_code) <= 10
)
select
    date '{{ date_cible }}'                                       as date_cible,
    (select s from semaine)                                        as semaine_iso,
    coalesce(cast((select niveau_prevu_veille from prevision) as varchar), 'inconnu') as niveau_j1_gironde,
    t.*,
    case when (select niveau_prevu_veille from prevision) >= 3 then 'prépositionner un GIFF'
         when (select niveau_prevu_veille from prevision) = 2  then 'patrouille'
         else 'moyens en caserne' end                              as decision_proposee
from top t
order by t.rang_departement, t.commune_code
