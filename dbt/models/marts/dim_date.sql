-- Dimension date : un jour, du 01/01/2006 au 31/12 de l'année en cours. Dimension conforme.
with jours as (
    select cast(unnest(generate_series(date '2006-01-01',
                                       cast(make_date(year(current_date), 12, 31) as date),
                                       interval 1 day)) as date) as date_jour
)
select
    date_jour,
    cast(strftime(date_jour, '%Y%m%d') as integer)            as date_id,
    year(date_jour)                                            as annee,
    month(date_jour)                                           as mois,
    weekofyear(date_jour)                                      as semaine_iso,
    yearweek(date_jour)                                        as annee_semaine_iso,
    dayofyear(date_jour)                                       as jour_annee,
    isodow(date_jour)                                          as jour_semaine_iso,
    month(date_jour) = 6                                       as est_juin,
    month(date_jour) between 6 and 9                           as est_saison_feux,
    case when year(date_jour) between 2006 and 2015 then '2006-2015'
         when year(date_jour) between 2016 and 2025 then '2016-2025'
         else 'après 2025' end                                 as decennie_comparaison
from jours
