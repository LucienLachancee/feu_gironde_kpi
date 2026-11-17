{#- Échoue pour chaque ligne dont la valeur sort de [min_value, max_value] (bornes incluses ou non). -#}
{% test valeur_entre(model, column_name, min_value=none, max_value=none, strict_min=false) %}
select {{ column_name }}
from {{ model }}
where {{ column_name }} is not null
  and (
    {% if min_value is not none %}{{ column_name }} {{ '<=' if strict_min else '<' }} {{ min_value }}{% else %}false{% endif %}
    {% if max_value is not none %}or {{ column_name }} > {{ max_value }}{% endif %}
  )
{% endtest %}
