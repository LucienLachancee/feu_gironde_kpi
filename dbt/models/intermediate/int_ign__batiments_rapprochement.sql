-- Rattachement spatial de chaque bâtiment (centroïde) à une commune de Gironde (contours 2026).
--   1. contenu dans un contour de commune de Gironde → rattaché ('contenu') ;
--   2. contenu dans le contour d'un département voisin (16, 17, 24, 40, 47) → rejet 'hors_gironde'
--      (marge de livraison BD TOPO, DQ10) ;
--   3. dans aucun département (perdu par la généralisation des contours : côte, estuaire) et à moins
--      de `distance_rattachement_batiment_m` (100 m) d'une commune de Gironde → rattaché à la plus
--      proche ('plus_proche') ;
--   4. sinon → rejet 'hors_contours'.
-- Seuil et ordre des règles (D33) : une première version sans l'étape 2 rattachait 1 592 bâtiments
-- par proximité, dont 1 301 situés en réalité dans un département voisin (faux positifs). L'étape 2
-- supprime ces faux positifs ; le seuil de 100 m ne sert plus qu'aux bâtiments hors de tout contour,
-- où un faux positif est impossible (aucun autre département ne les revendique).
{{ config(materialized='table') }}
with b as (
    select batiment_id, usage_principal, centroide_l93 from {{ ref('stg_ign__batiments') }}
),
c as (
    select commune_code, geom_l93 from {{ ref('stg_ign__communes_contours') }} where departement_code = '33'
),
contenus as (
    select b.batiment_id, c.commune_code
    from b join c on st_contains(c.geom_l93, b.centroide_l93)
),
voisins as (
    select departement_code, geom_l93 from {{ ref('stg_ign__departements_contours') }} where departement_code <> '33'
),
dans_voisin as (
    select b.batiment_id, min(v.departement_code) as departement_voisin
    from b join voisins v on st_contains(v.geom_l93, b.centroide_l93)
    group by 1
),
restants as (
    select b.* from b anti join contenus using (batiment_id) anti join dans_voisin using (batiment_id)
),
proches as (
    select r.batiment_id, c.commune_code, st_distance(c.geom_l93, r.centroide_l93) as distance_m
    from restants r
    join c on st_dwithin(c.geom_l93, r.centroide_l93, {{ var('distance_rattachement_batiment_m') }})
    qualify row_number() over (partition by r.batiment_id order by st_distance(c.geom_l93, r.centroide_l93), c.commune_code) = 1
)
select
    b.batiment_id,
    b.usage_principal,
    b.centroide_l93,
    coalesce(ct.commune_code, p.commune_code)                       as commune_code,
    case when ct.commune_code is not null then 'contenu'
         when p.commune_code is not null then 'plus_proche' end     as methode_rattachement,
    p.distance_m                                                    as distance_rattachement_m,
    case when ct.commune_code is not null or p.commune_code is not null then null
         when dv.batiment_id is not null then 'hors_gironde'
         else 'hors_contours' end                                    as motif_rejet,
    dv.departement_voisin
from b
left join contenus ct using (batiment_id)
left join dans_voisin dv using (batiment_id)
left join proches p using (batiment_id)
