-- NP01 (bloquer) : non-perte BDIFF. Nombre de feux et surface totale de staging
-- = consolidés + rejetés. Aucune ligne ne disparaît entre staging et intermédiaire.
{{ config(severity='error') }}
with s as (select count(*) n, round(sum(surface_ha), 6) ha from {{ ref('stg_bdiff__incendies') }}),
     c as (select count(*) n, round(sum(surface_ha), 6) ha from {{ ref('int_bdiff__feux_consolides') }}),
     r as (select count(*) n, coalesce(round(sum(mesure), 6), 0) ha from {{ ref('int_rejets') }} where source = 'bdiff')
select s.n as staging, c.n as consolides, r.n as rejetes, s.ha, c.ha + r.ha as ha_reconcilies
from s, c, r
where s.n <> c.n + r.n or abs(s.ha - (c.ha + r.ha)) > 0.001
