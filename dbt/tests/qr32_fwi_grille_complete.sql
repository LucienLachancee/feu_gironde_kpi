-- QR32 (alerter) : chaque jour chargé a ses 99 mailles (11 latitudes × 9 longitudes).
{{ config(severity='warn') }}
select date_jour, count(*) as nb_mailles
from {{ ref('stg_cems__fwi') }}
group by 1
having count(*) <> 99
