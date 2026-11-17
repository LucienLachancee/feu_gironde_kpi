-- QR40 (bloquer) : deux périodes d'un même code commune ne se chevauchent pas.
{{ config(severity='error') }}
select a.commune_code, a.date_debut, a.date_fin, b.date_debut as debut_suivant
from {{ ref('stg_insee__cog_communes_historique') }} a
join {{ ref('stg_insee__cog_communes_historique') }} b
  on a.commune_code = b.commune_code
 and a.type_commune = b.type_commune
 and a.date_debut < b.date_debut
 and coalesce(a.date_fin, date '9999-12-31') > b.date_debut
