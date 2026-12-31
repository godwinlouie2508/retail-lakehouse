select
    {{ dbt_utils.generate_surrogate_key(['product_id']) }} as product_key,
    product_id,
    product_name,
    category,
    unit_cost,
    list_price
from {{ ref('slv_products') }}

union all

select
    'unknown' as product_key,
    'unknown' as product_id,
    'Unknown' as product_name,
    'Unknown' as category,
    cast(null as decimal(12, 2)) as unit_cost,
    cast(null as decimal(12, 2)) as list_price
