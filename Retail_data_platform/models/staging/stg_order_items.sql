with source as (
    select * from {{ source('staging_schema', 'order_items') }}
),

deduplicated as (
    select
        *,
        row_number() over (
            partition by order_item_id
            order by updated_at desc nulls last
        ) as row_number
    from source
    where order_item_id is not null
),

cleaned as (
    select
        order_item_id,
        order_id,
        product_id,
        quantity,
        unit_price,
        coalesce(discount_pct, 0) as discount_pct,
        round(
            quantity * unit_price * (1 - coalesce(discount_pct, 0) / 100.0),
            2
        ) as net_line_total,
        created_at,
        updated_at
    from deduplicated
    where row_number= 1
      and order_id is not null
      and product_id is not null
      and quantity > 0
      and unit_price >= 0
)

select * from cleaned
