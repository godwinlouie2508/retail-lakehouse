select
    entity,
    dq_issue,
    cast(_ingested_at as date) as ingested_date,
    cast(count(*) as bigint) as rejected_rows
from {{ ref('slv_quarantine') }}
group by entity, dq_issue, cast(_ingested_at as date)
