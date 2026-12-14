-- QR10 (alerter) : la dernière campagne disponible doit être l'année N−1 (la BDIFF publie l'année
-- précédente). Rappelle que 2026 (Saumos) est absent (DQ01) dès qu'on passe en 2027 sans mise à jour.
{{ config(severity='warn') }}
select max(annee) as derniere_campagne
from {{ ref('stg_bdiff__incendies') }}
having max(annee) < year(current_date) - 1
