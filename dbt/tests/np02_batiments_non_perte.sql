-- NP02 (bloquer) : non-perte bâtiments. Staging = rattachés + rejetés, et chaque bâtiment n'est
-- rattaché qu'à une seule commune.
{{ config(severity='error') }}
with s as (select count(*) n from {{ ref('stg_ign__batiments') }}),
     i as (select count(*) n, count(distinct batiment_id) nd from {{ ref('int_ign__batiments_rapprochement') }}),
     a as (select count(*) n from {{ ref('int_ign__batiments_rapprochement') }} where motif_rejet is null),
     r as (select count(*) n from {{ ref('int_rejets') }} where source = 'bdtopo_batiments')
select s.n, i.n, i.nd, a.n + r.n as reconcilies
from s, i, a, r
where s.n <> i.n or i.n <> i.nd or s.n <> a.n + r.n
