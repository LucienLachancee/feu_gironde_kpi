-- QR71 (alerter) : bâtiments perdus (hors de tout contour, à plus de 100 m d'une commune de Gironde)
-- ≤ 0,1 % des bâtiments en Gironde (≈ 1 300). 69 au 17/11/2026.
{{ config(severity='warn', warn_if='>1300') }}
select cle from {{ ref('int_rejets') }}
where source = 'bdtopo_batiments' and motif = 'hors_contours'
