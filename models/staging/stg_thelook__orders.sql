-- Staging: 1:1 with source orders. Rename, cast, standardize casing. No joins, no business logic.

with source as (

    select * from {{ source('thelook_ecommerce', 'orders') }}

),

renamed as (

    select
        -- ids
        order_id,
        user_id,

        -- status standardized to lowercase so downstream tests/filters are case-safe
        lower(status)             as order_status,

        -- attributes
        num_of_item               as item_count,

        -- timestamps
        created_at                as ordered_at,
        shipped_at,
        delivered_at,
        returned_at,

        -- date grain used by facts and the date spine
        date(created_at)          as order_date

    from source

)

select * from renamed
