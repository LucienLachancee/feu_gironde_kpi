-- Requête à date n° 1 — Combien de communes en Gironde et dans les Landes à trois dates ?
-- Même question, trois réponses : le territoire bouge (fusions). Une analyse 2013 doit utiliser le
-- territoire de 2013.
select '2006-07-01' as date_ref, departement_code, count(*) as nb_communes
from {{ territoire_a_date('2006-07-01') }} group by all
union all
select '2013-07-01', departement_code, count(*) from {{ territoire_a_date('2013-07-01') }} group by all
union all
select '2026-07-01', departement_code, count(*) from {{ territoire_a_date('2026-07-01') }} group by all
order by 1, 2
