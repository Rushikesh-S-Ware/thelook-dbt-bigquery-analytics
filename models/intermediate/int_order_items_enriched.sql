-- Intermediate: enriched order line items.
-- Grain: one row per order item (= one physical unit in theLook; sale_price is per unit
-- and multi-unit orders appear as multiple rows, so line revenue = sale_price directly).
-- Joins line items to the order header, product catalog, and customer so every
-- downstream mart reads from one consistent, pre-joined grain.

with order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

orders as (

    select * from {{ ref('stg_thelook__orders') }}

),

products as (

    select * from {{ ref('stg_thelook__products') }}

),

users as (

    select * from {{ ref('stg_thelook__users') }}

),

enriched as (

    select
        -- keys
        order_items.order_item_id,
        order_items.order_id,
        order_items.user_id,
        order_items.product_id,
        order_items.inventory_item_id,

        -- statuses (line-level drives revenue logic; header kept for context)
        order_items.order_item_status,
        orders.order_status,

        -- dates
        order_items.order_date,
        order_items.ordered_at,

        -- product attributes
        products.product_name,
        products.category,
        products.brand,
        products.department,

        -- customer attributes
        users.country       as customer_country,
        users.traffic_source,

        -- measures: one unit per row, so revenue = sale_price
        order_items.sale_price      as revenue,
        products.cost               as product_cost,
        order_items.sale_price - products.cost as gross_profit

    from order_items
    left join orders   on order_items.order_id   = orders.order_id
    left join products on order_items.product_id = products.product_id
    left join users    on order_items.user_id    = users.user_id

)

select * from enriched
