-- QR08 (alerter) : une campagne avec moins de 50 % de la médiane des 10 campagnes précédentes
-- est suspecte (saisie incomplète ?). Révèle 2024 (DQ02).
{{ config(severity='warn') }}
with par_an as (
    select departement_code, annee, count(*) as nb_feux
    from {{ ref('stg_bdiff__incendies') }}
    group by all
),
ref as (
    select a.departement_code, a.annee, a.nb_feux, median(b.nb_feux) as mediane_10_ans
    from par_an a
    join par_an b
      on b.departement_code = a.departement_code
     and b.annee between a.annee - 10 and a.annee - 1
    group by all
    having count(*) >= 5
)
select * from ref where nb_feux < 0.5 * mediane_10_ans
