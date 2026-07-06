-- Mart: product leaderboard for the BI dashboard.
-- GRAIN: one row per product. Net revenue (excludes cancelled/returned) and
-- units, joined to catalog attributes. Future-dated orders excluded to match
-- mart_revenue_daily's reporting policy.

with order_lines as (

    select * from {{ ref('fct_orders') }}
    where order_item_status not in ('cancelled', 'returned')
      and order_date <= current_date()

),

products as (

    select * from {{ ref('dim_products') }}

),

final as (

    select
        products.product_id,
        products.product_name,
        products.category,
        products.brand,

        round(sum(order_lines.revenue), 2)      as net_revenue,
        round(sum(order_lines.gross_profit), 2) as gross_profit,
        count(*)                                as units_sold

    from order_lines
    inner join products on order_lines.product_id = products.product_id
    group by 1, 2, 3, 4

)

select * from final
order by net_revenue desc
