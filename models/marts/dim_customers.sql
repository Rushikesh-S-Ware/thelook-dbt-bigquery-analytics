-- Dimension: one row per customer.
-- Profile attributes from users + behavioral attributes aggregated from orders.

with users as (

    select * from {{ ref('stg_thelook__users') }}

),

orders as (

    select * from {{ ref('stg_thelook__orders') }}

),

customer_orders as (

    select
        user_id,
        min(order_date)  as first_order_date,
        max(order_date)  as most_recent_order_date,
        count(*)         as order_count
    from orders
    group by 1

),

final as (

    select
        -- key
        users.user_id                             as customer_id,

        -- identity
        users.first_name,
        users.last_name,
        concat(users.first_name, ' ', users.last_name) as full_name,
        users.email,

        -- demographics
        users.age,
        users.gender,

        -- location
        users.city,
        users.state,
        users.country,

        -- acquisition
        users.traffic_source,
        users.registered_at,

        -- order behavior
        customer_orders.first_order_date,
        customer_orders.most_recent_order_date,
        coalesce(customer_orders.order_count, 0)  as order_count,

        -- active = ordered within the trailing 90 days
        coalesce(
            customer_orders.most_recent_order_date >= date_sub(current_date(), interval 90 day),
            false
        )                                         as is_active

    from users
    left join customer_orders on users.user_id = customer_orders.user_id

)

select * from final
