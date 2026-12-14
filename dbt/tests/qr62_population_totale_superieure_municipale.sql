-- QR62 (bloquer) : population totale ≥ population municipale.
{{ config(severity='error') }}
select * from {{ ref('stg_insee__population_communes') }}
where population_totale < population_municipale
