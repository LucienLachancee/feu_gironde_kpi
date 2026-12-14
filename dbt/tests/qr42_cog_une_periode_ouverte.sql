-- QR42 (bloquer) : au plus une période en vigueur (date_fin vide) par code et type.
{{ config(severity='error') }}
select commune_code, type_commune, count(*) as n
from {{ ref('stg_insee__cog_communes_historique') }}
where date_fin is null
group by all
having count(*) > 1
