{#- Versions de communes en vigueur à une date donnée (requête « à date » sur la dimension SCD2). -#}
{% macro territoire_a_date(date_ref) -%}
    (
        select *
        from {{ ref('dim_territoire') }}
        where valid_from <= cast('{{ date_ref }}' as date)
          and (valid_to is null or cast('{{ date_ref }}' as date) < valid_to)
    )
{%- endmacro %}
