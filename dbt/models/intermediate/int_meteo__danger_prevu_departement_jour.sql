-- Danger prévu par département pour un jour donné : ce que la Météo des forêts annonçait la veille
-- (J+1) et l'avant-veille (J+2). Grain : département × jour cible. Seuls les jours couverts par un
-- bulletin existent : l'absence de ligne signifie « inconnu », jamais « faible » (D22).
with b as (
    select departement_code, date_emission, date_cible_j1, date_cible_j2, niveau_j1, niveau_j2
    from {{ ref('stg_meteo_forets__bulletins') }}
),
veille as (
    select departement_code, date_cible_j1 as date_jour, niveau_j1 as niveau_prevu_veille from b
),
avant_veille as (
    select departement_code, date_cible_j2 as date_jour, niveau_j2 as niveau_prevu_avant_veille from b
)
select
    coalesce(v.departement_code, a.departement_code) as departement_code,
    coalesce(v.date_jour, a.date_jour)               as date_jour,
    v.niveau_prevu_veille,
    a.niveau_prevu_avant_veille
from veille v
full outer join avant_veille a
  on a.departement_code = v.departement_code and a.date_jour = v.date_jour
