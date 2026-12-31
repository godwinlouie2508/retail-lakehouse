with days as (
    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2025-01-01' as date)",
        end_date="cast('2031-01-01' as date)"
    ) }}
)

select
    cast(date_day as date) as date_day,
    cast(extract(year from date_day) as int) as year_number,
    cast(extract(quarter from date_day) as int) as quarter_number,
    cast(extract(month from date_day) as int) as month_number,
    cast(date_trunc('month', date_day) as date) as month_start_date
from days
