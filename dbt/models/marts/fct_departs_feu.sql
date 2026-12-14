-- Grain : un feu de forêt, à sa date de première alerte, dans la version de sa commune en vigueur à
-- cette date. Contexte du jour (FWI, prévision, feux simultanés) porté en mesures non additives.
with f as (
    select * from {{ ref('int_bdiff__feux_consolides') }}
),
fwi as (
    select date_jour, maille_id, fwi from {{ ref('stg_cems__fwi') }}
),
simultanes as (
    select date_alerte,
           count(*) filter (where departement_code = '33') as nb_33,
           count(*) filter (where departement_code = '40') as nb_40,
           count(*)                                       as nb_massif
    from f group by 1
)
select
    -- clé de substitution stable (le numéro BDIFF n'est pas exposé dans les marts, minimisation)
    md5(f.feu_id)                                        as feu_sk,
    cast(strftime(f.date_alerte, '%Y%m%d') as integer)   as date_id,
    f.date_alerte,
    t.territoire_sk,                                     -- version de la commune en vigueur à la date (SCD2)
    f.commune_code                                       as commune_code_a_date,
    f.commune_version_debut,
    f.commune_code_2026,
    f.departement_code,
    f.maille_id,
    1                                                    as nb_feux,
    f.surface_ha,
    f.est_grand_feu,
    fwi.fwi                                              as fwi_jour,
    cf.classe_fwi_code,
    p.niveau_prevu_veille,
    p.niveau_prevu_avant_veille,
    case f.departement_code when '33' then s.nb_33 else s.nb_40 end as nb_feux_meme_jour_departement,
    s.nb_massif                                          as nb_feux_meme_jour_massif,
    f.donnee_partielle,
    f.meme_commune_meme_minute
from f
left join fwi on fwi.date_jour = f.date_alerte and fwi.maille_id = f.maille_id
left join {{ ref('dim_classe_fwi') }} cf on fwi.fwi >= cf.fwi_min and fwi.fwi < cf.fwi_max
left join {{ ref('int_meteo__danger_prevu_departement_jour') }} p
       on p.departement_code = f.departement_code and p.date_jour = f.date_alerte
left join simultanes s on s.date_alerte = f.date_alerte
left join {{ ref('dim_territoire') }} t
       on t.commune_code = f.commune_code
      and f.date_alerte >= t.valid_from
      and (t.valid_to is null or f.date_alerte < t.valid_to)
