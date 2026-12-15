{{ config(materialized='table') }}
with date_spine as (
select generate_series(
'2020-01-01'::date,
'2030-12-31'::date,
'1 day'::interval
)::date as full_date
)
select
-- Surrogate Key
to_char(full_date, 'YYYYMMDD')::int as date_sk,
-- Full Date & Standard Calendar Attributes
full_date,
extract(year from full_date)::int as year,
extract(quarter from full_date)::int as quarter,
'Q' || extract(quarter from full_date)::text as quarter_name,
extract(month from full_date)::int as month,
trim(to_char(full_date, 'Month')) as month_name,
to_char(full_date, 'Mon') as month_short,
to_char(full_date, 'YYYY-MM') as year_month,
-- Week & Day Attributes
extract(week from full_date)::int as week_of_year,
extract(day from full_date)::int as day_of_month,
extract(isodow from full_date)::int as day_of_week,
trim(to_char(full_date, 'Day')) as day_name,
to_char(full_date, 'Dy') as day_short,
-- Business Flags
case
when extract(isodow from full_date) in (6, 7) then true
else false
end as is_weekend
from date_spine