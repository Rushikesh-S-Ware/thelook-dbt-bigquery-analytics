-- Staging: 1:1 with source products (product catalog). Rename, cast, trim only.

with source as (

    select * from {{ source('thelook_ecommerce', 'products') }}

),

renamed as (

    select
        -- ids
        id                          as product_id,
        distribution_center_id,

        -- attributes (trimmed; source has stray whitespace in free-text fields)
        trim(name)                  as product_name,
        trim(category)              as category,
        trim(brand)                 as brand,
        trim(department)            as department,
        sku,

        -- measures: numeric for exact currency arithmetic
        cast(cost as numeric)         as cost,
        cast(retail_price as numeric) as retail_price

    from source

)

select * from renamed
