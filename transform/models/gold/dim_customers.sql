with versions as (
    select
        *,
        row_number() over (partition by customer_id order by dbt_valid_from) as version_number
    from {{ ref('customers_snapshot') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'dbt_valid_from']) }} as customer_key,
    customer_id,
    concat(first_name, ' ', last_name) as customer_name,
    city,
    state,
    segment,
    -- The first known version also covers orders placed before it was recorded.
    case
        when version_number = 1 then cast('1900-01-01' as timestamp) else dbt_valid_from
    end as valid_from,
    dbt_valid_to as valid_to,
    dbt_valid_to = cast('9999-12-31' as timestamp) as is_current
from versions

union all

select
    'unknown' as customer_key,
    'unknown' as customer_id,
    'Unknown' as customer_name,
    'Unknown' as city,
    'Unknown' as state,
    'unknown' as segment,
    cast('1900-01-01' as timestamp) as valid_from,
    cast('9999-12-31' as timestamp) as valid_to,
    true as is_current
