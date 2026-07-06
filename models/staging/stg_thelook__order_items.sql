-- Staging: 1:1 with source order_items (line-item grain). Rename, cast, standardize casing only.

with source as (

    select * from {{ source('thelook_ecommerce', 'order_items') }}

),

renamed as (

    select
        -- ids
        id                        as order_item_id,
        order_id,
        user_id,
        product_id,
        inventory_item_id,

        -- status standardized to lowercase
        lower(status)             as order_item_status,

        -- measures: cast float -> numeric for exact currency arithmetic downstream
        cast(sale_price as numeric) as sale_price,

        -- timestamps
        created_at                as ordered_at,
        shipped_at,
        delivered_at,
        returned_at,

        date(created_at)          as order_date

    from source

)

select * from renamed
