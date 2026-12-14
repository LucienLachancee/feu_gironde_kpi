-- QR33 (alerter) : la dernière date FWI date de moins de 30 jours. En alerte depuis l'arrêt des
-- mises à jour CEMS du 16/11/2026 (O06), ou si aucune clé Copernicus n'est disponible.
{{ config(severity='warn') }}
select max(date_jour) as derniere_date
from {{ ref('stg_cems__fwi') }}
having max(date_jour) is null or max(date_jour) < current_date - 30
