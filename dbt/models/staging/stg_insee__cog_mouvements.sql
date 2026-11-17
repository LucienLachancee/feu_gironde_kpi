-- Événements sur les communes (fusion, changement de nom, rétablissement…), avec code avant / après.
with source as (
    select * from {{ version_courante(source('raw', 'insee_cog__mouvements')) }}
)
select
    cast(mod as integer)        as type_evenement,
    cast(date_eff as date)      as date_effet,
    typecom_av                  as type_commune_avant,
    com_av                      as commune_code_avant,
    typecom_ap                  as type_commune_apres,
    com_ap                      as commune_code_apres
from source
