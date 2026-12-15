{{ config(materialized='table') }}

with customers as (
    select
        customer_id,
        first_name,
        last_name,
        signup_date,
        is_active,
        updated_at
    from {{ ref('stg_customers') }}
),

default_addresses as (
    select distinct on (customer_id)
        customer_id,
        city,
        state,
        country
    from {{ ref('stg_addresses') }}
    where customer_id is not null
    order by
        customer_id,
        is_default desc nulls last,
        updated_at desc nulls last
),

region_mapping as (
    select distinct on (lower(trim(state)))
        initcap(trim(state)) as state_key,
        initcap(trim(city)) as city,
        trim(region) as region
    from {{ ref('region_mapping') }}
    where state is not null
)

select
    
    md5(cast(c.customer_id as text)) as customer_sk,
    c.customer_id,
    c.first_name,
    c.last_name,
    nullif(trim(coalesce(c.first_name, '') || ' ' || coalesce(c.last_name, '')), '') as full_name,
    c.signup_date,
    c.is_active,

    
    coalesce(a.city, 'Unknown') as city,
    coalesce(a.state, 'Unknown') as state,
    coalesce(r.region, 'Other / Unknown') as region,
    coalesce(a.country, 'Unknown') as country,

    
    c.updated_at

from customers c
left join default_addresses a
    on c.customer_id = a.customer_id
left join region_mapping r
    on lower(trim(a.state)) = r.state_key
