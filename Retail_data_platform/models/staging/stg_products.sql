with source as (
    select * from {{ source('staging_schema', 'products') }}
),

deduplicated as (
    select
        *,
        row_number() over (
            partition by product_id
            order by updated_at desc nulls last
        ) as row_num
    from source
    where product_id is not null
),

cleaned as (
    select
        product_id,
        category_id,
        upper(trim(sku)) as sku,
        trim(product_name) as product_name,
        round(coalesce(unit_price, 0)::numeric, 2) as unit_price,
        round(coalesce(cost_price, 0)::numeric, 2) as cost_price,
        is_active,
        created_at,
        updated_at
    from deduplicated
    where row_num = 1
      and coalesce(unit_price, 0) >= 0
      and coalesce(cost_price, 0) >= 0
)

select * from cleaned
