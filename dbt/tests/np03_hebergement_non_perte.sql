-- NP03 (bloquer) : non-perte hébergement. Les capacités consolidées par commune redonnent les totaux
-- du staging (emplacements de camping, chambres d'hôtel, lits collectifs).
{{ config(severity='error') }}
with s as (
    select
        sum(valeur) filter (where activite_code = 'I553' and mesure_code = 'PLACE' and duree_sejour_code in ('SHORT', 'LONG')) camping,
        sum(valeur) filter (where activite_code = 'I551' and mesure_code = 'PLACE') hotel,
        sum(valeur) filter (where activite_code = 'I552' and mesure_code = 'BEDPLACE') lits
    from {{ ref('stg_insee__hebergement') }}
),
c as (
    select sum(emplacements_camping_passage + emplacements_camping_annee) camping,
           sum(chambres_hotel) hotel, sum(lits_hebergement_collectif) lits
    from {{ ref('int_insee__capacite_accueil_communes') }}
)
select * from s, c
where s.camping <> c.camping or s.hotel <> c.hotel or s.lits <> c.lits
