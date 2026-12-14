-- Grain : un département un jour cible (jours couverts par un bulletin Météo des forêts seulement ;
-- hors saison, aucune ligne = inconnu, D22).
select
    cast(strftime(date_jour, '%Y%m%d') as integer) as date_id,
    date_jour,
    departement_code,
    niveau_prevu_veille,
    niveau_prevu_avant_veille
from {{ ref('int_meteo__danger_prevu_departement_jour') }}
