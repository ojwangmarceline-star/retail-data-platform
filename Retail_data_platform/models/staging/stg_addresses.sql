with source as (
    select * from {{ source('staging_schema', 'addresses') }}
),

deduplicated as (
    select
        *,
        row_number() over (
            partition by address_id
            order by updated_at desc nulls last
        ) as row_number
    from source
    where address_id is not null
),

cleaned as (
    select
        address_id,
        customer_id,
        initcap(trim(address_type)) as address_type,
        nullif(initcap(trim(regexp_replace(address_line, '\s+', ' ', 'g'))), '') as address_line,
        initcap(trim(city)) as city,
        initcap(trim(state)) as state,
        initcap(trim(country)) as country,
        trim(postal_code) as postal_code,
        coalesce(is_default, false) as is_default,
        created_at,
        updated_at
    from deduplicated
    where row_number = 1
      and customer_id is not null
      and address_id is not null
)

select * from cleaned
