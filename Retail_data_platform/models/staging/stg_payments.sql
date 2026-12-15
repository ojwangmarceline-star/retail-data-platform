with source as (
select * from {{ source('staging_schema', 'payments') }}),
deduplicated as (
select
*,
row_number() over (partition by payment_id order by updated_at desc nulls last) as row_number
from source
where payment_id is not null),
cleaned as (
select
-- Primary & Foreign Keys
payment_id,
order_id,
-- Standardized Payment Method & Status
coalesce(nullif(lower(trim(payment_method)), ''), 'unknown') as payment_method,
case
    when lower(trim(payment_status)) in ('successful', 'success', 'completed', 'paid') then 'successful'
    when lower(trim(payment_status)) in ('pending', 'processing') then 'pending'
    when lower(trim(payment_status)) in ('failed', 'declined', 'error') then 'failed'
    else 'unknown'
end as payment_status,

-- Amounts & Reference
round(coalesce(amount, 0)::numeric, 2) as payment_amount,
nullif(trim(transaction_ref), '') as transaction_ref,

-- Timestamps
paid_at::timestamptz as paid_at,
created_at::timestamptz as created_at,
greatest(created_at, coalesce(updated_at, created_at))::timestamptz as updated_at
from deduplicated
where row_number = 1
and order_id is not null
and coalesce(amount, 0) >= 0
)
select * from cleaned