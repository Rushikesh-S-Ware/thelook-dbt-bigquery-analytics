-- Staging: 1:1 with source inventory_items (one row per physical unit). Rename/cast only.
-- Denormalized product_* columns are dropped: product attributes belong to stg_thelook__products.

with source as (

    select * from {{ source('thelook_ecommerce', 'inventory_items') }}

),

renamed as (

    select
        -- ids
        id                        as inventory_item_id,
        product_id,

        -- measures
        cast(cost as numeric)     as cost,

        -- timestamps
        created_at                as received_at,
        sold_at

    from source

)

select * from renamed
