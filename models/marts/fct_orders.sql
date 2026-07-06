-- Fact: order line items. GRAIN: one row per order item (one unit sold).
-- Chosen over order-header grain because revenue and the product FK live at
-- line level; header grain would force pre-aggregation and lose the product dim.
--
-- Incremental: on each run only rows in a 3-day lookback window are reprocessed
-- and MERGEd on order_item_id (idempotent — late-arriving or updated rows are
-- overwritten, not duplicated).
--
-- Watermark note: theLook pre-generates orders dated a few days in the FUTURE.
-- A naive max(order_date) watermark would sit in the future and skip new data,
-- so the watermark is capped at current_date().

{{ config(
    materialized='incremental',
    incremental_strategy='merge',
    unique_key='order_item_id',
    partition_by={'field': 'order_date', 'data_type': 'date'}
) }}

with enriched as (

    select * from {{ ref('int_order_items_enriched') }}

    {% if is_incremental() %}
    where order_date >= (
        select date_sub(least(max(order_date), current_date()), interval 3 day)
        from {{ this }}
    )
    {% endif %}

),

final as (

    select
        -- primary key
        order_item_id,

        -- degenerate dimension (order header attributes kept on the fact)
        order_id,
        order_status,

        -- foreign keys to dimensions
        user_id          as customer_id,
        product_id,
        order_date,

        -- line attributes
        order_item_status,
        ordered_at,

        -- measures (one unit per row)
        revenue,
        product_cost,
        gross_profit

    from enriched

)

select * from final
