-- QR02 (bloquer) : l'année de campagne est l'année de la date d'alerte.
{{ config(severity='error') }}
select feu_id, annee, date_alerte
from {{ ref('stg_bdiff__incendies') }}
where annee <> year(date_alerte)
