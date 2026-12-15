
{{config(materialized='view')}}

with source as(
    
    select * from {{ source( 'staging_schema', 'customers') }}
),

deduplicated AS (
    select * ,
    ROW_NUMBER ()  OVER (PARTITION BY (customer_id) ORDER BY (updated_at) DESC nulls last) AS row_number
from source
where customer_id is not null
),

cleaned as (
    select
        customer_id,
        initcap(trim(first_name)) as first_name,
        initcap(trim(last_name)) as last_name,
        lower(trim(email)) as email,
        nullif(trim(phone), '') as phone,
        coalesce(is_active, false) as is_active,
        signup_date::date as signup_date,
        created_at,
        updated_at
    from deduplicated)

select * from cleaned

