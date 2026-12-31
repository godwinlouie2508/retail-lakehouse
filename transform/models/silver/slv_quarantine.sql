{{ config(materialized='table') }}

{% set entities = {
    'customers': "customer_id",
    'products': "product_id",
    'orders': "order_id",
    'order_items': "concat(order_id, '-', cast(line_number as string))",
} %}

{% for entity, key in entities.items() %}
    select
        '{{ entity }}' as entity,
        {{ key }} as record_key,
        dq_issue,
        _source_file,
        _ingested_at
    from {{ ref('stg_' ~ entity) }}
    where dq_issue is not null
    {% if not loop.last %}union all{% endif %}
{% endfor %}
