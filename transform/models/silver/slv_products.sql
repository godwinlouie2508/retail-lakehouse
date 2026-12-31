{{ config(unique_key='product_id') }}

select
    product_id,
    product_name,
    category,
    unit_cost,
    list_price,
    updated_at,
    _source_file,
    _ingested_at
from {{ ref('stg_products') }}
where
    dq_issue is null
    {{ new_rows_only() }}
qualify row_number() over (
    partition by product_id order by updated_at desc, _ingested_at desc
) = 1
