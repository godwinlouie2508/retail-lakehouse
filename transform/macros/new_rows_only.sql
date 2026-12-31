{# Incremental filter: only rows that bronze received since the last run. #}
{% macro new_rows_only() %}
    {% if is_incremental() %}
        and _ingested_at > (
            select coalesce(max(_ingested_at), cast('1900-01-01' as timestamp)) from {{ this }}
        )
    {% endif %}
{% endmacro %}
