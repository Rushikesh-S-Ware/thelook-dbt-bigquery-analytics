-- Mart: daily order KPIs at ORDER grain (not split by category).
-- GRAIN: one row per order_date.
--
-- Why this exists separately from mart_revenue_daily: AOV = revenue / distinct
-- orders, and neither mart_revenue_daily nor a naive daily distinct count gets
-- this right:
--   * mart_revenue_daily counts orders per (date, category), so multi-category
--     orders are counted once per category.
--   * In theLook, one order's line items can carry DIFFERENT created_at dates,
--     so COUNT(DISTINCT order_id) per day summed over days double-counts
--     multi-date orders.
-- Fix: first roll lines up to order grain, pinning each order to its first line
-- date, THEN aggregate to daily. Now each order maps to exactly one date, so
-- revenue and order_count are both additive and SUM(revenue)/SUM(order_count)
-- returns the true blended AOV at any time grain.

with order_lines as (

    select * from {{ ref('fct_orders') }}
    where order_item_status not in ('cancelled', 'returned')
      and order_date <= current_date()

),

orders as (

    -- one row per order; order pinned to the date of its first line
    select
        order_id,
        min(order_date)      as order_date,
        sum(revenue)         as order_revenue,
        sum(gross_profit)    as order_gross_profit,
        count(*)             as units
    from order_lines
    group by order_id

),

final as (

    select
        order_date,
        round(sum(order_revenue), 2)        as revenue,
        round(sum(order_gross_profit), 2)   as gross_profit,
        count(*)                            as order_count,
        sum(units)                          as units_sold,
        round(safe_divide(sum(order_revenue), count(*)), 2) as avg_order_value

    from orders
    group by order_date

)

select * from final
