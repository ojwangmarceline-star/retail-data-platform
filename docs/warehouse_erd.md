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
* Grain of `fact_order_items`:One row equals one product line item inside a customer order.
* Why: Keeping data at the line-item level lets us see the exact products, quantities, and discounts for every purchase, while still letting us roll numbers up to total orders, customers, or dates.

## Key Design Decisions
1. Surrogate Keys (`_sk`) vs. Natural Keys (`_id`): We created our own warehouse IDs (`customer_sk`, `product_sk`, `date_sk`) instead of relying only on the source database IDs. This keeps our warehouse organized and protects it if the source system ever resets or changes its IDs.
2. Combining Related Tables (Denormalization):We merged `categories` directly into `dim_products`, and merged each customer's main `addresses` info (city and country) directly into `dim_customers`. This means analysts need fewer joins when writing reports.
3. Saving the Price at Purchase Time: Product prices can change over time. By storing the exact `unit_price` and `discount_pct` inside `fact_order_items` at the time the order happened, past sales reports stay accurate even when a product's current price changes later.

