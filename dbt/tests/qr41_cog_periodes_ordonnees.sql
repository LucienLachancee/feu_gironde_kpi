-- QR41 (bloquer) : date_fin n'est jamais antérieure à date_debut.
-- Une période de durée nulle (date_fin = date_debut) existe dans le COG : 2 communes hors emprise
-- (44225 Freigné, 50649 Pont-Farcy) ont changé de département et fusionné le même jour (01/01/2018).
-- Ce n'est pas une erreur de la source : tolérée ici (QT7), exclue de la dimension territoire (T9),
-- puisqu'aucun fait ne peut s'y rattacher.
{{ config(severity='error') }}
select * from {{ ref('stg_insee__cog_communes_historique') }}
where date_fin is not null and date_fin < date_debut
