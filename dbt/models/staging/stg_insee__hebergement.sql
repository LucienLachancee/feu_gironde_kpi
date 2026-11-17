-- Capacités d'hébergement touristique, communes de Gironde et des Landes, totaux seulement
-- (UNIT_LOC_RANKING = '_T' : pas de détail par classement, minimisation et anti double compte, DQ13).
with source as (
    select * from {{ version_courante(source('raw', 'insee_tourisme__capacites')) }}
)
select
    geo                                 as commune_code,
    substr(geo, 1, 2)                   as departement_code,
    cast(time_period as integer)        as annee,
    activity                            as activite_code,
    tour_measure                        as mesure_code,
    l_stay                              as duree_sejour_code,
    cast(obs_value as double)           as valeur
from source
where geo_object = 'COM'
  and substr(geo, 1, 2) in ('33', '40')
  and unit_loc_ranking = '_T'
