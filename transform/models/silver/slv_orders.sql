{{ config(unique_key='order_id') }}

select
    order_id,
    customer_id,
    order_ts,
    status,
    channel,
    updated_at,
    _source_file,
    _ingested_at
from {{ ref('stg_orders') }}
where
    dq_issue is null
    {{ new_rows_only() }}
qualify row_number() over (
    partition by order_id order by updated_at desc, _ingested_at desc
) = 1
