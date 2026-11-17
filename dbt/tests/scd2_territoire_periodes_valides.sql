-- SCD2 (bloquer) : chaque version a une durée strictement positive, et un code a au plus une version
-- en vigueur.
{{ config(severity='error') }}
select commune_code, valid_from, valid_to, 'durée nulle ou négative' as probleme
from {{ ref('dim_territoire') }}
where valid_to is not null and valid_to <= valid_from
union all
select commune_code, min(valid_from), null, 'plusieurs versions courantes'
from {{ ref('dim_territoire') }}
where valid_to is null
group by commune_code
having count(*) > 1
