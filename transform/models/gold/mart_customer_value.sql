with revenue as (
    select
        customers.customer_id,
        cast(count(distinct facts.order_id) as bigint) as orders_count,
        cast(sum(facts.net_amount) as decimal(14, 2)) as lifetime_revenue,
        min(facts.order_date) as first_order_date,
        max(facts.order_date) as last_order_date
    from {{ ref('fct_order_items') }} as facts
    inner join {{ ref('dim_customers') }} as customers
        on facts.customer_key = customers.customer_key
    where facts.is_revenue
    group by customers.customer_id
)

select
    customers.customer_id,
    customers.customer_name,
    customers.state,
    customers.segment,
    coalesce(revenue.orders_count, 0) as orders_count,
    cast(coalesce(revenue.lifetime_revenue, 0) as decimal(14, 2)) as lifetime_revenue,
    revenue.first_order_date,
    revenue.last_order_date
from {{ ref('dim_customers') }} as customers
left join revenue
    on customers.customer_id = revenue.customer_id
where customers.is_current
