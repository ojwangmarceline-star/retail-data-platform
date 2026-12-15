with source as (
    select * from {{ source('staging_schema', 'categories') }}
),

deduplicated as (
    select
        *,
        row_number() over (
            partition by category_id
            order by updated_at desc nulls last
        ) as row_num
    from source
    where category_id is not null
),

cleaned as (
    select
        category_id,
        initcap(trim(category_name)) as category_name,
        nullif(trim(description), '') as description,
        created_at,
        updated_at
    from deduplicated
    where row_num = 1
      and trim(category_name) is not null
)

select * from cleaned
