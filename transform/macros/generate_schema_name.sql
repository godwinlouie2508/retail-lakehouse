{# Shared targets use the plain layer name (silver, gold).
   Personal and CI targets put everything in one disposable schema. #}
{% macro generate_schema_name(custom_schema_name, node) -%}
    {%- if target.name in ('dev', 'prod') and custom_schema_name -%}
        {{ custom_schema_name | trim }}
    {%- else -%}
        {{ target.schema }}
    {%- endif -%}
{%- endmacro %}
