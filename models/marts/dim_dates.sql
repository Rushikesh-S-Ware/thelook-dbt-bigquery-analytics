-- Dimension: calendar date spine covering the full order history.
-- Start is the dataset's first order year (verified 2019-01-09 min order date);
-- end extends 30 days past today because theLook pre-generates near-future orders.

with date_spine as (

    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2019-01-01' as date)",
        end_date="date_add(current_date(), interval 30 day)"
    ) }}

),

final as (

    select
        cast(date_day as date)                  as date_day,
        extract(year from date_day)             as year,
        extract(quarter from date_day)          as quarter,
        extract(month from date_day)            as month,
        format_date('%B', date_day)             as month_name,
        format_date('%Y-%m', date_day)          as year_month,
        extract(dayofweek from date_day)        as day_of_week,
        format_date('%A', date_day)             as day_name,
        extract(dayofweek from date_day) in (1, 7) as is_weekend

    from date_spine

)

select * from final
