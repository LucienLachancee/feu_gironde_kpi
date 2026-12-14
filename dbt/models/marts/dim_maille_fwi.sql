-- Dimension maille FWI (0,25°) : mailles auxquelles au moins une commune est rattachée.
select maille_id, any_value(maille_latitude) as latitude, any_value(maille_longitude) as longitude,
       count(*) as nb_communes_rattachees
from {{ ref('int_meteo__correspondance_commune_maille') }}
group by maille_id
