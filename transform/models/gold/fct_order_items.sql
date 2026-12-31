with items as (
    select
        *,
        cast(quantity * unit_price as decimal(12, 2)) as gross_amount,
        cast(quantity * unit_price * (1 - discount_pct) as decimal(12, 2)) as net_amount
    from {{ ref('slv_order_items') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['items.order_id', 'items.line_number']) }}
        as order_item_key,
    items.order_id,
    items.line_number,
    coalesce(customers.customer_key, 'unknown') as customer_key,
    coalesce(products.product_key, 'unknown') as product_key,
    cast(orders.order_ts as date) as order_date,
    orders.order_ts,
    orders.status as order_status,
    orders.channel,
    orders.status in ('completed', 'shipped') as is_revenue,
    items.quantity,
    items.unit_price,
    items.discount_pct,
    items.gross_amount,
    items.net_amount,
    -- Uses current product cost; null when the product is unknown.
    cast(items.net_amount - items.quantity * products.unit_cost as decimal(12, 2)) as margin_amount
from items
-- Items whose order is missing or quarantined are excluded; a warning test reports them.
inner join {{ ref('slv_orders') }} as orders
    on items.order_id = orders.order_id
left join {{ ref('dim_customers') }} as customers
    on
        orders.customer_id = customers.customer_id
        and orders.order_ts >= customers.valid_from
        and orders.order_ts < customers.valid_to
left join {{ ref('dim_products') }} as products
    on items.product_id = products.product_id
