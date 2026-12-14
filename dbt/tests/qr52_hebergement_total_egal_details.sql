-- QR52 (alerter) : pour les campings, le total tous classements = somme des classements (raw : le
-- détail par classement n'est pas repris en staging). Garantit qu'en ne gardant que '_T' on ne perd rien.
{{ config(severity='warn') }}
with c as (
    select geo, l_stay, unit_loc_ranking, cast(obs_value as double) as v
    from {{ version_courante(source('raw', 'insee_tourisme__capacites')) }}
    where geo_object = 'COM' and substr(geo, 1, 2) in ('33', '40')
      and activity = 'I553' and tour_measure = 'PLACE'
)
select geo, l_stay,
       sum(v) filter (where unit_loc_ranking = '_T') as total,
       sum(v) filter (where unit_loc_ranking <> '_T') as somme_details
from c
group by all
having total <> somme_details
