with source as (

    select * from {{ source('staging_schema', 'orders') }}

),

deduplicated as (

    select
        *,
        row_number() over (partition by order_id order by updated_at desc nulls last) as row_number
    from source
    where order_id is not null

),

cleaned as (

    select
        order_id,
        customer_id,
        case
            when lower(trim(status)) in ('completed', 'cancelled', 'pending', 'refunded', 'shipped')
                then lower(trim(status))
            else 'unknown'
        end as order_status,
        shipping_address_id,
        order_date::date as order_date,
        round(coalesce(total_amount, 0)::numeric, 2) as total_amount,
        created_at::timestamptz as created_at,
        greatest(created_at, coalesce(updated_at, created_at))::timestamptz as updated_at
    from deduplicated
    where row_number = 1
      and customer_id is not null
      and coalesce(total_amount, 0) >= 0

)

select * from cleaned
