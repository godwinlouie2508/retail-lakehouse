with typed as (
    select
        nullif(trim(order_id), '') as order_id,
        try_cast(line_number as int) as line_number,
        nullif(trim(product_id), '') as product_id,
        try_cast(quantity as int) as quantity,
        try_cast(unit_price as decimal(12, 2)) as unit_price,
        try_cast(discount_pct as decimal(5, 4)) as discount_pct,
        try_cast(updated_at as timestamp) as updated_at,
        _source_file,
        _ingested_at
    from {{ source('bronze', 'order_items') }}
)

select
    *,
    case
        when order_id is null or line_number is null then 'missing_key'
        when quantity is null or quantity <= 0 then 'invalid_quantity'
        when unit_price is null or unit_price < 0 then 'invalid_unit_price'
        when discount_pct is null or discount_pct not between 0 and 1 then 'invalid_discount_pct'
        when updated_at is null then 'invalid_updated_at'
    end as dq_issue
from typed
