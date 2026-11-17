-- Q3 — Chaque feu avec son contexte du jour, pour estimer à partir de quel danger et de combien de
-- feux simultanés un départ devient un grand feu (seuil var('seuil_grand_feu_ha'), hypothèse M7).
-- Grain : un feu.
select
    f.feu_sk,
    f.date_alerte,
    f.departement_code,
    f.commune_code_2026,
    f.surface_ha,
    f.est_grand_feu,
    f.fwi_jour,
    coalesce(cf.classe_fwi_libelle, 'inconnu')                   as classe_fwi,
    f.niveau_prevu_veille,
    coalesce(n.niveau_libelle, 'inconnu')                        as niveau_prevu_veille_libelle,
    f.nb_feux_meme_jour_departement,
    f.nb_feux_meme_jour_massif,
    case when f.nb_feux_meme_jour_massif = 1 then '1'
         when f.nb_feux_meme_jour_massif <= 3 then '2-3'
         when f.nb_feux_meme_jour_massif <= 9 then '4-9'
         else '10+' end                                          as tranche_feux_simultanes,
    {{ var('seuil_grand_feu_ha') }}                              as seuil_grand_feu_ha
from {{ ref('fct_departs_feu') }} f
left join {{ ref('dim_classe_fwi') }} cf using (classe_fwi_code)
left join {{ ref('dim_niveau_meteo_forets') }} n on n.niveau = f.niveau_prevu_veille
