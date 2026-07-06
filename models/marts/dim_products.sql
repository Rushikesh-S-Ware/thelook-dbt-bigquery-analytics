-- Dimension: one row per product in the catalog, with unit economics.

with products as (

    select * from {{ ref('stg_thelook__products') }}

),

final as (

    select
        -- key
        product_id,

        -- attributes
        product_name,
        category,
        brand,
        department,
        sku,
        distribution_center_id,

        -- unit economics
        cost,
        retail_price,
        retail_price - cost as margin,
        safe_divide(retail_price - cost, retail_price) as margin_pct

    from products

)

select * from final
