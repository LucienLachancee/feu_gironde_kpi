-- QR06 (alerter, seuil 10) : la somme des composantes de surface ne dépasse pas la surface parcourue.
-- 4 cas connus (double saisie, DQ04). Le test n'échoue (warn) qu'au-delà de 10 cas.
{{ config(severity='warn', warn_if='>10', error_if='>1000000') }}
select "année", "numéro", "code insee"
from {{ version_courante(source('raw', 'bdiff__incendies')) }}
where coalesce(cast("surface forêt (m2)" as double), 0)
    + coalesce(cast("autres surfaces naturelles hors forêt (m2)" as double), 0)
    + coalesce(cast("surfaces agricoles (m2)" as double), 0)
    + coalesce(cast("autres surfaces (m2)" as double), 0)
    + coalesce(cast("surface autres terres boisées (m2)" as double), 0)
    + coalesce(cast("surfaces non boisées (m2)" as double), 0)
    > cast("surface parcourue (m2)" as double) + 1
