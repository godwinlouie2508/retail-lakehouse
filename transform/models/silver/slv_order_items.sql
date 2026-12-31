{{ config(unique_key=['order_id', 'line_number']) }}

select
    order_id,
    line_number,
    product_id,
    quantity,
    unit_price,
    discount_pct,
    updated_at,
    _source_file,
    _ingested_at
from {{ ref('stg_order_items') }}
where
    dq_issue is null
    {{ new_rows_only() }}
qualify row_number() over (
    partition by order_id, line_number order by updated_at desc, _ingested_at desc
) = 1
