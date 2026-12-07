# Warehouse Data Model (Star Schema)

## Star Schema ERD

```mermaid
erDiagram
    DIM_CUSTOMERS ||--o{ FACT_ORDER_ITEMS : "places"
    DIM_PRODUCTS ||--o{ FACT_ORDER_ITEMS : "sold in"
    DIM_DATES ||--o{ FACT_ORDER_ITEMS : "ordered on"

    DIM_CUSTOMERS {
        text customer_sk PK
        bigint customer_id NK
        text full_name
        text email
        text phone
        text city
        text state
        text country
        date signup_date
        boolean is_active
    }

    DIM_PRODUCTS {
        text product_sk PK
        bigint product_id NK
        text sku
        text product_name
        text category_name
        numeric current_unit_price
        numeric current_cost_price
        boolean is_active
    }

    DIM_DATES {
        int date_sk PK
        date full_date
        int year
        int quarter
        int month
        text month_name
        int day_of_week
        text day_name
        boolean is_weekend
    }

    FACT_ORDER_ITEMS {
        text order_item_sk PK
        bigint order_item_id NK
        bigint order_id
        text customer_sk FK
        text product_sk FK
        int date_sk FK
        text order_status
        text payment_method
        text payment_status
        int quantity
        numeric unit_price
        numeric discount_pct
        numeric gross_amount
        numeric net_amount
        numeric cost_amount
        numeric profit_amount
        timestamptz order_date
    }
```

## Grain Statement
* **Grain of `fact_order_items`:** **One row per line item (`order_item_id`) within a customer order.**
* Why this grain: `order_items` is the most granular transactional table in the source system. Modeling at the order-item grain preserves full detail (exact product sold, quantity, item-level discount, unit price, and cost) while allowing analysts to roll up metrics cleanly to the order, customer, product, category, or date level.

## Key Design Decisions
1. **Surrogate Keys (`_sk`) vs. Natural Keys (`_id`):** Every dimension uses a deterministic surrogate key generated via `dbt_utils.generate_surrogate_key` (or MD5 hash) alongside the source natural key (`customer_id`, `product_id`). This decouples the warehouse from source system IDs and prepares the dimensions for historical tracking.
2. **Denormalizing Dimensions (`categories` into `dim_products`, `addresses` into `dim_customers`):** Instead of creating a snowflake schema, product categories are joined directly into `dim_products`, and each customer's default/primary shipping location (`city`, `state`, `country`) is joined into `dim_customers`. This reduces joins for analysts and speeds up BI queries.
3. **Preserving Transaction-Time Prices in the Fact Table:** Product prices change over time. `fact_order_items` stores the `unit_price` and `discount_pct` captured at the moment of the order rather than relying on `dim_products.current_unit_price`, ensuring historical revenue and profit calculations remain accurate.
