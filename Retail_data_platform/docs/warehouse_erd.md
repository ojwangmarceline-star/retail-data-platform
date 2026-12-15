# Warehouse Star Schema ERD

```mermaid
erDiagram
    fact_order_items }o--|| dim_customer : "customer_sk"
    fact_order_items }o--|| dim_product : "product_sk"
    fact_order_items }o--|| dim_date : "date_sk"

    fact_order_items {
        bigint order_item_id PK
        varchar customer_sk FK
        varchar product_sk FK
        int date_sk FK
        bigint order_id
        varchar order_status
        boolean is_valid_order
        varchar shipping_city
        varchar shipping_country
        int quantity
        numeric unit_price
        numeric discount_pct
        numeric gross_line_amount
        numeric discount_amount
        numeric net_line_amount
        numeric recognized_revenue
        numeric order_total_amount
        numeric total_paid_amount
        int payment_attempts
        varchar payment_methods
        timestamptz updated_at
    }

    dim_customer {
        varchar customer_sk PK
        bigint customer_id
        varchar first_name
        varchar last_name
        varchar full_name
        date signup_date
        boolean is_active
        varchar city
        varchar country
        varchar region
        timestamptz updated_at
    }

    dim_product {
        varchar product_sk PK
        bigint product_id
        varchar sku
        varchar product_name
        varchar category_name
        numeric current_unit_price
        numeric cost_price
        numeric unit_margin
        boolean is_active
        timestamptz updated_at
    }

    dim_date {
        int date_sk PK
        date full_date
        int year
        int quarter
        varchar quarter_name
        int month
        varchar month_name
        varchar month_short
        varchar year_month
        int week_of_year
        int day_of_month
        int day_of_week
        varchar day_name
        varchar day_short
        boolean is_weekend
    }
```

## Fact Table Grain & Design Decision
* Grain:One row in `fact_order_items` represents one line item (`order_item_id`) within a customer order.
* **Design Decision: Order-level status (`order_status`, `is_valid_order`), shipping location (`shipping_city`, `shipping_country`), and aggregated payment metrics (`total_paid_amount`, `payment_attempts`, `payment_methods`) are denormalized directly onto `fact_order_items`. This avoids multi-fact fan-out joins during BI analysis while preserving clean star-schema joins to `dim_customer`, `dim_product`, and `dim_date`.
