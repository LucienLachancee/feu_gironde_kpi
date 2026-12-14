-- QR07 (alerter) : deux fiches pour la même commune à la même minute = doublon possible (DQ05).
-- 37 cas connus : le test reste en alerte tant que la règle de survivance (T7) les garde signalés.
{{ config(severity='warn') }}
select "code insee", "date de première alerte", count(*) as n
from {{ version_courante(source('raw', 'bdiff__incendies')) }}
group by all
having count(*) > 1
