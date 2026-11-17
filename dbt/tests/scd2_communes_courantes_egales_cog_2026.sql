-- SCD2 (bloquer) : les versions en vigueur de dim_territoire sont exactement les communes 33 et 40 du
-- COG 2026 (cohérence entre la dimension historisée et la dimension de décision).
{{ config(severity='error') }}
with courantes as (select commune_code from {{ ref('dim_territoire') }} where est_version_courante),
     cog as (select commune_code from {{ ref('dim_commune') }})
select commune_code, 'courante absente du COG 2026' as probleme from courantes except select commune_code, 'courante absente du COG 2026' from cog
union all
select commune_code, 'commune 2026 sans version courante' from cog except select commune_code, 'commune 2026 sans version courante' from courantes
