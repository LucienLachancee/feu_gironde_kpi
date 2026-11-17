-- QR09 : feux non rattachés à une commune à leur date. Alerte dès 1 rejet de ce motif,
-- bloque au-delà de 1 % des feux (55 feux).
{{ config(severity='error', warn_if='>0', error_if='>55') }}
select cle, motif, detail
from {{ ref('int_rejets') }}
where source = 'bdiff' and motif <> 'doublon_probable'
