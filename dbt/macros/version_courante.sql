{#-
  Ne garde que la version courante (dernier fichier chargé) de chaque source_id d'une table raw.
  Les versions antérieures restent en raw (historique, traçabilité) ; le staging n'en voit qu'une,
  ce qui évite tout doublon quand un producteur republie un fichier (règle de survivance « la
  dernière version publiée l'emporte », D28).
-#}
{% macro version_courante(relation) -%}
    (
        select r.*
        from {{ relation }} as r
        join (
            select source_id, sha256
            from {{ source('raw', 'ingestion_registry') }}
            qualify row_number() over (partition by source_id order by loaded_at desc) = 1
        ) as v
          on v.source_id = r._source_id
         and v.sha256 = r._sha256
    )
{%- endmacro %}
