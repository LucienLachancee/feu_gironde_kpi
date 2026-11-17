-- QR05 (alerter) : la surface en forêt ne dépasse pas la surface parcourue (contrôle sur le raw :
-- la surface forêt n'est pas reprise en staging, minimisation).
{{ config(severity='warn') }}
select "année", "numéro", "surface forêt (m2)", "surface parcourue (m2)"
from {{ version_courante(source('raw', 'bdiff__incendies')) }}
where cast("surface forêt (m2)" as double) > cast("surface parcourue (m2)" as double)
