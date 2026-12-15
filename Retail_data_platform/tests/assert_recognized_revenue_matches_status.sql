SELECT
    order_item_id,
    order_status,
    is_valid_order,
    net_line_amount,
    recognized_revenue
FROM {{ ref('fact_orders') }}
WHERE (is_valid_order = TRUE AND recognized_revenue != net_line_amount)
   OR (is_valid_order = FALSE AND recognized_revenue != 0)
