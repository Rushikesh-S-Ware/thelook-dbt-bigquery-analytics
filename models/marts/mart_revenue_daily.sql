-- Mart: daily revenue by product category — the table behind the BI dashboard.
-- GRAIN: one row per (order_date, category).
--
-- Revenue policy: cancelled and returned line items are EXCLUDED, so figures
-- approximate net merchandise revenue. AOV caveat: at this grain AOV is
-- revenue / distinct orders touching that category that day; an order spanning
-- two categories counts once in each (correct per-category, do not sum AOV
-- across categories).

with order_lines as (

    select * from {{ ref('fct_orders') }}
    where order_item_status not in ('cancelled', 'returned')
      -- theLook pre-generates future-dated orders; don't report revenue for
      -- sales that haven't happened yet.
      and order_date <= current_date()

),

products as (

    select * from {{ ref('dim_products') }}

),

final as (

    select
        order_lines.order_date,
        products.category,

        sum(order_lines.revenue)                    as revenue,
        sum(order_lines.gross_profit)               as gross_profit,
        count(distinct order_lines.order_id)        as order_count,
        count(*)                                    as units_sold,
        round(
            safe_divide(sum(order_lines.revenue), count(distinct order_lines.order_id)),
            2
        )                                           as avg_order_value

    from order_lines
    inner join products on order_lines.product_id = products.product_id
    group by 1, 2

)

select * from final
