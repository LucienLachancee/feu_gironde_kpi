-- SCD2 (bloquer) : test de non-chevauchement des périodes de dim_territoire. Pour un même code, deux
-- versions ne sont jamais valides le même jour (la fin exclusive de l'une ≤ le début de l'autre).
{{ config(severity='error') }}
select a.commune_code, a.valid_from, a.valid_to, b.valid_from as autre_debut, b.valid_to as autre_fin
from {{ ref('dim_territoire') }} a
join {{ ref('dim_territoire') }} b
  on a.commune_code = b.commune_code
 and a.territoire_sk <> b.territoire_sk
 and a.valid_from < coalesce(b.valid_to, date '9999-12-31')
 and b.valid_from < coalesce(a.valid_to, date '9999-12-31')
