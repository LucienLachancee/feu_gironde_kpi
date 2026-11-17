-- NP05 (bloquer) : les bâtiments et la population de fct_exposition_commune redonnent les totaux de
-- Gironde (bâtiments rattachés ; population municipale départementale INSEE).
{{ config(severity='error') }}
with e as (select sum(nb_batiments) b, sum(population_municipale) p from {{ ref('fct_exposition_commune') }}),
     b as (select count(*) b from {{ ref('int_ign__batiments_rapprochement') }} where motif_rejet is null),
     p as (select population_municipale p from {{ ref('stg_insee__population_departements') }} where departement_code = '33')
select e.b, b.b, e.p, p.p from e, b, p where e.b <> b.b or e.p <> p.p
