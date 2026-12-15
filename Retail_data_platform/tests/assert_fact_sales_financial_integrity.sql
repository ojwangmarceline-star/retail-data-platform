SELECT
    order_item_id,
    quantity,
    unit_price,
    discount_pct,
    gross_line_amount,
    net_line_amount
FROM {{ ref('fact_orders') }}
WHERE quantity <= 0
   OR unit_price < 0
   OR discount_pct < 0
   OR discount_pct > 100
   OR net_line_amount < 0
   OR net_line_amount > gross_line_amount
