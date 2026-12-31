with typed as (
    select
        nullif(trim(customer_id), '') as customer_id,
        trim(first_name) as first_name,
        trim(last_name) as last_name,
        case
            when trim(email) like '%_@_%._%' then lower(trim(email))
        end as email,
        trim(city) as city,
        upper(trim(state)) as state,
        lower(trim(segment)) as segment,
        try_cast(created_at as timestamp) as created_at,
        try_cast(updated_at as timestamp) as updated_at,
        _source_file,
        _ingested_at
    from {{ source('bronze', 'customers') }}
)

select
    *,
    case
        when customer_id is null then 'missing_customer_id'
        when updated_at is null then 'invalid_updated_at'
    end as dq_issue
from typed
