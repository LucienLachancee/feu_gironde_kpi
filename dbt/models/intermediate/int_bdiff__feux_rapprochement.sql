-- Rapprochement de chaque feu BDIFF avec :
--   1. la version de la commune en vigueur à la date d'alerte (COG historique, jointure sur le code
--      + inclusion de la date dans [date_debut, date_fin[) ;
--   2. la commune du COG 2026 qui lui succède ;
--   3. la maille FWI de cette commune 2026.
-- Toutes les lignes de staging sont présentes ici, avec un motif de rejet éventuel : le modèle
-- consolidé et la table de rejet en sont deux filtres complémentaires (non-perte par construction,
-- vérifiée par test).
with feux as (
    select * from {{ ref('stg_bdiff__incendies') }}
),
versions as (
    select commune_code, date_debut, date_fin
    from {{ ref('stg_insee__cog_communes_historique') }}
    where type_commune = 'COM' and (date_fin is null or date_fin > date_debut)
),
rapproche as (
    select
        f.*,
        v.date_debut                         as commune_version_debut,
        s.commune_code_2026,
        s.est_ambigu,
        m.maille_id
    from feux f
    left join versions v
      on v.commune_code = f.commune_code
     and f.date_alerte >= v.date_debut
     and (v.date_fin is null or f.date_alerte < v.date_fin)
    left join {{ ref('int_territoire__succession_communes') }} s
      on s.commune_code_historique = f.commune_code
    left join {{ ref('int_meteo__correspondance_commune_maille') }} m
      on m.commune_code = s.commune_code_2026
)
select
    *,
    case
        when rang_identique > 1             then 'doublon_probable'          -- survivance : la 1re fiche est gardée
        when commune_version_debut is null  then 'commune_inconnue_a_la_date'
        when commune_code_2026 is null      then 'successeur_2026_introuvable_ou_ambigu'
    end as motif_rejet
from rapproche
