-- Business questions answered from the marts.
-- These are compiled by `dbt compile` but NOT materialized (the analyses/ path
-- is for reusable exploratory SQL). Each query targets the star schema / marts.
-- Numbers reported in the README were captured 2026-07-06; theLook regenerates
-- continuously, so re-running will shift them.

-- ---------------------------------------------------------------------------
-- Q1. Which product categories drive the most net revenue? (top 10)
-- ---------------------------------------------------------------------------
select
    category,
    round(sum(revenue), 2)       as net_revenue,
    sum(units_sold)              as units_sold,
    sum(order_count)             as orders
from {{ ref('mart_revenue_daily') }}
group by category
order by net_revenue desc
limit 10;


-- ---------------------------------------------------------------------------
-- Q2. What are the top 10 products by net revenue?
-- ---------------------------------------------------------------------------
select
    p.product_name,
    p.category,
    p.brand,
    round(sum(f.revenue), 2)     as net_revenue,
    count(*)                     as units_sold
from {{ ref('fct_orders') }} as f
inner join {{ ref('dim_products') }} as p on f.product_id = p.product_id
where f.order_item_status not in ('cancelled', 'returned')
group by p.product_name, p.category, p.brand
order by net_revenue desc
limit 10;


-- ---------------------------------------------------------------------------
-- Q3. How has net revenue trended by month? (last 12 completed months)
-- ---------------------------------------------------------------------------
select
    format_date('%Y-%m', order_date) as year_month,
    round(sum(revenue), 2)           as net_revenue,
    sum(order_count)                 as orders
from {{ ref('mart_revenue_daily') }}
where order_date < date_trunc(current_date(), month)
group by year_month
order by year_month desc
limit 12;


-- ---------------------------------------------------------------------------
-- Q4. Customer base: how many customers, how many active, and overall AOV?
-- ---------------------------------------------------------------------------
select
    count(*)                                             as total_customers,
    countif(order_count > 0)                             as customers_with_orders,
    countif(is_active)                                   as active_last_90d,
    round(avg(order_count), 2)                           as avg_orders_per_customer
from {{ ref('dim_customers') }};
