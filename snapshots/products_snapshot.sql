-- SCD Type-2 snapshot of the product catalog.
--
-- strategy='check' on (retail_price, cost): each dbt snapshot run compares
-- these columns against the current version of each product. If either
-- changed, the existing row is closed out (dbt_valid_to is set) and a new
-- row is inserted (dbt_valid_from = now, dbt_valid_to = NULL). Run on a
-- schedule, this accumulates full price/cost history, enabling questions
-- like "what price was this product on the day it was ordered?" — which the
-- source table (current state only) cannot answer.

{% snapshot products_snapshot %}

{{
    config(
        unique_key='product_id',
        strategy='check',
        check_cols=['retail_price', 'cost']
    )
}}

select
    product_id,
    product_name,
    category,
    brand,
    department,
    sku,
    cost,
    retail_price
from {{ ref('stg_thelook__products') }}

{% endsnapshot %}
