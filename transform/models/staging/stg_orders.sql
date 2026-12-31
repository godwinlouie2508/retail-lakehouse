with typed as (
    select
        nullif(trim(order_id), '') as order_id,
        nullif(trim(customer_id), '') as customer_id,
        try_cast(order_ts as timestamp) as order_ts,
        lower(trim(status)) as status,
        lower(trim(channel)) as channel,
        try_cast(updated_at as timestamp) as updated_at,
        _source_file,
        _ingested_at
    from {{ source('bronze', 'orders') }}
)

select
    *,
    case
        when order_id is null then 'missing_order_id'
        when order_ts is null then 'invalid_order_ts'
        when updated_at is null then 'invalid_updated_at'
    end as dq_issue
from typed
