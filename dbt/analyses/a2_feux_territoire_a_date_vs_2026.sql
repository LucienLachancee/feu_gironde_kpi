-- Requête à date n° 2 — Feux des communes ayant fusionné depuis 2006 : version à date ou commune 2026
-- Les feux sont comptés sur la commune telle qu'elle existait le jour du feu (version SCD2) et sur la
-- commune de 2026 qui lui succède. Les deux sont justes mais répondent à deux questions différentes :
-- « où le feu a-t-il eu lieu à l'époque ? » et « quelle commune d'aujourd'hui est concernée ? ».
select
    t.commune_code                         as commune_a_date,
    t.commune_libelle                      as libelle_a_date,
    t.valid_from, t.valid_to,
    c.commune_code                         as commune_2026,
    c.commune_libelle                      as libelle_2026,
    count(*)                               as nb_feux,
    round(sum(f.surface_ha), 2)            as surface_ha
from {{ ref('fct_departs_feu') }} f
join {{ ref('dim_territoire') }} t using (territoire_sk)
join {{ ref('dim_commune') }} c on c.commune_code = f.commune_code_2026
where t.commune_code <> c.commune_code
   or (t.motif_debut_version like 'absorbe%' and t.valid_from >= date '2006-01-01')
group by all
order by libelle_2026, valid_from
