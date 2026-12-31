{{ config(unique_key='customer_id') }}

select
    customer_id,
    first_name,
    last_name,
    email,
    city,
    state,
    segment,
    created_at,
    updated_at,
    _source_file,
    _ingested_at
from {{ ref('stg_customers') }}
where
    dq_issue is null
    {{ new_rows_only() }}
qualify row_number() over (
    partition by customer_id order by updated_at desc, _ingested_at desc
) = 1
