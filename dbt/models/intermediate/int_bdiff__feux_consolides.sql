-- Feux consolidés : un feu par ligne, rattaché à sa commune à date, à sa commune 2026 et à sa maille.
-- Règles de survivance (D34) :
--   * fiches strictement identiques (commune + minute + surface) : la première (numéro le plus petit)
--     est gardée, les suivantes vont en rejet (« doublon_probable ») ;
--   * même commune + même minute mais surfaces différentes : toutes gardées, signalées
--     (meme_commune_meme_minute) — départs multiples plausibles, pas de preuve de doublon.
select
    feu_id,
    annee,
    numero,
    departement_code,
    commune_code,
    commune_version_debut,
    commune_code_2026,
    maille_id,
    date_alerte,
    surface_ha,
    surface_ha >= {{ var('seuil_grand_feu_ha') }}  as est_grand_feu,
    donnee_partielle,
    meme_commune_meme_minute,
    source_sha256
from {{ ref('int_bdiff__feux_rapprochement') }}
where motif_rejet is null
