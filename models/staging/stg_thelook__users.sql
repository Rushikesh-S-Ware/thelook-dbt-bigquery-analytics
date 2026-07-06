-- Staging: 1:1 with source users (customers). Rename, trim, standardize casing only.
-- PII note: this is fully synthetic data, so names/emails are safe to model.

with source as (

    select * from {{ source('thelook_ecommerce', 'users') }}

),

renamed as (

    select
        -- ids
        id                        as user_id,

        -- identity
        trim(first_name)          as first_name,
        trim(last_name)           as last_name,
        lower(trim(email))        as email,

        -- demographics
        age,
        lower(gender)             as gender,

        -- location
        trim(city)                as city,
        trim(state)               as state,
        trim(country)             as country,
        postal_code,

        -- acquisition
        lower(traffic_source)     as traffic_source,

        -- timestamps
        created_at                as registered_at

    from source

)

select * from renamed
