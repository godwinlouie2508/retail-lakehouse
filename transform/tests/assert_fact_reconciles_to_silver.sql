-- Joins to the dimensions must neither drop nor duplicate order lines.
with expected as (
    select
        count(*) as row_count,
        sum(items.quantity) as units
    from {{ ref('slv_order_items') }} as items
    inner join {{ ref('slv_orders') }} as orders
        on items.order_id = orders.order_id
),

actual as (
    select
        count(*) as row_count,
        sum(quantity) as units
    from {{ ref('fct_order_items') }}
)

select
    expected.row_count as expected_rows,
    actual.row_count as actual_rows
from expected
cross join actual
where
    expected.row_count != actual.row_count
    or coalesce(expected.units, 0) != coalesce(actual.units, 0)
