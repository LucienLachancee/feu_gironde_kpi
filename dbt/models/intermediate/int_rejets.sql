-- Table de rejet unifiée : toute ligne qui ne se rapproche pas d'un référentiel, avec sa source, sa
-- clé, son motif et un détail. Rien n'est supprimé silencieusement (règle du projet : rejets tracés).
select 'bdiff' as source, feu_id as cle, motif_rejet as motif,
       'commune ' || commune_code || ', ' || cast(date_alerte as varchar) || ', ' || cast(round(surface_ha, 4) as varchar) || ' ha' as detail,
       surface_ha as mesure
from {{ ref('int_bdiff__feux_rapprochement') }}
where motif_rejet is not null

union all

select 'bdtopo_batiments', batiment_id, motif_rejet,
       'usage ' || coalesce(usage_principal, '?') || coalesce(', département ' || departement_voisin, ''), 1
from {{ ref('int_ign__batiments_rapprochement') }}
where motif_rejet is not null

union all

select 'meteo_forets', departement_code || ' ' || cast(date_emission as varchar), 'departement_inconnu', null, null
from {{ ref('stg_meteo_forets__bulletins') }}
where departement_code not in (select departement_code from {{ ref('stg_insee__cog_departements') }})

union all

select 'hebergement', commune_code, 'commune_absente_cog_2026', activite_code || '/' || mesure_code, valeur
from {{ ref('stg_insee__hebergement') }}
where commune_code not in (select commune_code from {{ ref('stg_insee__cog_communes') }} where type_commune = 'COM')

union all

select 'population', commune_code, 'commune_absente_cog_2026', null, population_municipale
from {{ ref('stg_insee__population_communes') }}
where commune_code not in (select commune_code from {{ ref('stg_insee__cog_communes') }} where type_commune = 'COM')

union all

select 'correspondance_maille', commune_code, 'maille_hors_grille', maille_id, null
from {{ ref('int_meteo__correspondance_commune_maille') }}
where not dans_la_grille
