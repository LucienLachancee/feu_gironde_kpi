-- QR50, QR60, QR72 (bloquer) : chaque commune 33/40 du COG 2026 a un contour (ADMIN EXPRESS), une
-- population légale et une ligne de capacité d'hébergement ; et inversement aucune source n'apporte
-- de commune inconnue du COG 2026. Complétude territoriale par référentiel externe (étape 4).
{{ config(severity='error') }}
with cog as (
    select commune_code from {{ ref('stg_insee__cog_communes') }}
    where type_commune = 'COM' and departement_code in ('33', '40')
),
sources as (
    select 'contours' as source, commune_code from {{ ref('stg_ign__communes_contours') }}
    union all select 'population', commune_code from {{ ref('stg_insee__population_communes') }}
    union all select distinct 'hebergement', commune_code from {{ ref('stg_insee__hebergement') }}
),
attendu as (
    select s.source, c.commune_code from cog c cross join (select distinct source from sources) s
)
select a.source, a.commune_code, 'absente de la source' as probleme
from attendu a left join sources s using (source, commune_code)
where s.commune_code is null
union all
select s.source, s.commune_code, 'inconnue du COG 2026'
from sources s left join cog c using (commune_code)
where c.commune_code is null
