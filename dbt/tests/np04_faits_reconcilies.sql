-- NP04 (bloquer) : non-perte entre la consolidation et l'étoile. Les feux et hectares des faits
-- fct_departs_feu et fct_conditions_commune_jour sont exactement ceux des feux consolidés.
{{ config(severity='error') }}
with c as (select count(*) n, round(sum(surface_ha), 6) ha from {{ ref('int_bdiff__feux_consolides') }}),
     d as (select sum(nb_feux) n, round(sum(surface_ha), 6) ha from {{ ref('fct_departs_feu') }}),
     j as (select sum(nb_departs) n, round(sum(surface_brulee_ha), 6) ha from {{ ref('fct_conditions_commune_jour') }})
select c.n, d.n, j.n, c.ha, d.ha, j.ha
from c, d, j
where c.n <> d.n or c.n <> j.n or abs(c.ha - d.ha) > 0.001 or abs(c.ha - j.ha) > 0.001
