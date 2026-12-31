{% macro drop_ci_schema() %}
    {% if target.name != 'ci' or not target.schema.startswith('ci_pr_') %}
        {{ exceptions.raise_compiler_error('drop_ci_schema only runs against the ci target') }}
    {% endif %}
    {% do run_query('drop schema if exists ' ~ target.database ~ '.' ~ target.schema ~ ' cascade') %}
    {{ log('Dropped ' ~ target.database ~ '.' ~ target.schema, info=true) }}
{% endmacro %}
