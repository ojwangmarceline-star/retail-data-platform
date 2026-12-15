{{ config(materialized='table') }}

with products as (
    select * from {{ ref('stg_products') }}
),

categories as (
    select * from {{ ref('stg_categories') }}
)

select
    -- Surrogate Key
    md5(cast(p.product_id as text)) as product_sk,

    -- Natural Key & Attributes
    p.product_id,
    p.sku,
    p.product_name,
    coalesce(c.category_name, 'Uncategorized') as category_name,
    p.unit_price as current_unit_price,
    p.cost_price,
    round((p.unit_price - coalesce(p.cost_price, 0))::numeric, 2) as unit_margin,
    p.is_active,
    p.updated_at
from products p
left join categories c
    on p.category_id = c.category_id
