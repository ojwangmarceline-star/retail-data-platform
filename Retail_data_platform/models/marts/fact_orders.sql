{{
config(
materialized='incremental',
unique_key='order_item_id',
incremental_strategy='delete+insert'
)
}}
with
{% if is_incremental() %}
watermark as (
select coalesce(max(updated_at), '1900-01-01'::timestamptz) as max_updated_at
from {{ this }}
),
{% endif %}
order_items as (
select * from {{ ref('stg_order_items') }}
{% if is_incremental() %}
where updated_at > (select max_updated_at from watermark)
or order_id in (
select order_id
from {{ ref('stg_orders') }}
where updated_at > (select max_updated_at from watermark)
)
{% endif %}
),
orders as (
select * from {{ ref('stg_orders') }}
),
payments_agg as (
select
order_id,
count(payment_id) as payment_attempts,
round(sum(case when payment_status = 'successful' then payment_amount else 0 end)::numeric, 2) as total_paid_amount,
string_agg(distinct payment_method, ', ') filter (where payment_status = 'successful') as payment_methods
from {{ ref('stg_payments') }}
group by order_id
),
addresses as (
select * from {{ ref('stg_addresses') }}
)
select

oi.order_item_id,

md5(cast(o.customer_id as text)) as customer_sk,
md5(cast(oi.product_id as text)) as product_sk,
to_char(o.order_date::date, 'YYYYMMDD')::int as date_sk,

oi.order_id,

coalesce(o.order_status, 'unknown') as order_status,
case
when o.order_status in ('completed', 'shipped', 'pending') then true
else false
end as is_valid_order,
coalesce(a.city, 'Unknown') as shipping_city,
coalesce(a.country, 'Unknown') as shipping_country,

oi.quantity,
oi.unit_price,
oi.discount_pct,
round((oi.quantity * oi.unit_price)::numeric, 2) as gross_line_amount,
round((oi.quantity * oi.unit_price * (oi.discount_pct / 100.0))::numeric, 2) as discount_amount,
round((oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0))::numeric, 2) as net_line_amount,
case
when o.order_status in ('completed', 'shipped', 'pending')
then round((oi.quantity * oi.unit_price * (1 - oi.discount_pct / 100.0))::numeric, 2)
else 0
end as recognized_revenue,

o.total_amount as order_total_amount,
coalesce(p.total_paid_amount, 0) as total_paid_amount,
coalesce(p.payment_attempts, 0) as payment_attempts,
coalesce(p.payment_methods, 'unpaid') as payment_methods,
greatest(oi.updated_at, o.updated_at) as updated_at
from order_items oi
left join orders o
on oi.order_id = o.order_id
left join payments_agg p
on oi.order_id = p.order_id
left join addresses a
on o.shipping_address_id = a.address_id