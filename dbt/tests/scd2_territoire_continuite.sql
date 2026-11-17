-- SCD2 (alerter) : à l'intérieur de la vie d'un code, les versions se suivent sans trou (la fin de
-- l'une est le début de la suivante). Un trou est possible si un code disparaît puis est réattribué.
{{ config(severity='warn') }}
select commune_code, valid_to as fin, debut_suivant
from (
    select commune_code, valid_to,
           lead(valid_from) over (partition by commune_code order by valid_from) as debut_suivant
    from {{ ref('dim_territoire') }}
)
where debut_suivant is not null and valid_to <> debut_suivant
