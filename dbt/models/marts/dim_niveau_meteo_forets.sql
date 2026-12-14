select niveau, niveau_libelle, couleur from {{ ref('ref_niveaux_meteo_forets') }}
