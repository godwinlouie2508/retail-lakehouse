with typed as (
    select
        nullif(trim(product_id), '') as product_id,
        trim(product_name) as product_name,
        trim(category) as category,
        try_cast(unit_cost as decimal(12, 2)) as unit_cost,
        try_cast(list_price as decimal(12, 2)) as list_price,
        try_cast(updated_at as timestamp) as updated_at,
        _source_file,
        _ingested_at
    from {{ source('bronze', 'products') }}
)

select
    *,
    case
        when product_id is null then 'missing_product_id'
        when unit_cost is null or unit_cost < 0 then 'invalid_unit_cost'
        when list_price is null or list_price < 0 then 'invalid_list_price'
        when updated_at is null then 'invalid_updated_at'
    end as dq_issue
from typed
