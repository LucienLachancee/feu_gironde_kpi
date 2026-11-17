-- QR03 (bloquer) : code commune au format 33xxx ou 40xxx, cohérent avec le département.
{{ config(severity='error') }}
select feu_id, departement_code, commune_code
from {{ ref('stg_bdiff__incendies') }}
where not regexp_matches(commune_code, '^(33|40)[0-9]{3}$')
   or substr(commune_code, 1, 2) <> departement_code
