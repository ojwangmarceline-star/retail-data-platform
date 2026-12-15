# Data Quality & Testing Report

## 1. Raw Source Data Remediation (`staging` Layer)
Profiling the raw `shop` tables revealed duplicate records, inconsistent text casing, missing attributes, and invalid numbers. These were cleaned inside `Retail_data_platform/models/staging/stg_*.sql`:

| Anomaly Type | Affected Tables | Cleaning Rule Applied |
| :--- | :--- | :--- |
| **Duplicate Records** | `customers`, `orders`, `order_items`, `payments` | Deduplicated via `ROW_NUMBER() OVER (PARTITION BY <pk> ORDER BY updated_at DESC) = 1` |
| **Inconsistent Casing & Whitespace** | `customers`, `addresses`, `products`, `orders` | Standardized with `TRIM()`, `LOWER()`, `UPPER()`, and `INITCAP()` |
| **Missing (`NULL`) Values** | `addresses`, `products`, `orders` | Replaced with explicit defaults (`COALESCE(..., 'Unknown')`, `'Uncategorized'`) |
| **Invalid Numbers & Ranges** | `products`, `order_items`, `orders` | Clamped negative prices (`GREATEST(price, 0)`), negative quantities (`ABS(quantity)`), and discount percentages (`0–100%`) |

---

## 2. Automated dbt Test Suite (`49 / 49 Passing`)

* **Models & Assets Tested:** 11 dbt models, 1 seed (`region_mapping`), and 7 raw sources
* **Execution Summary:** **`PASS=49 | WARN=0 | ERROR=0 | SKIP=0 | TOTAL=49`**

### Test Coverage Breakdown
1. **Uniqueness & Completeness (`unique`, `not_null` — 39 tests):** Verified zero null values and zero duplicate keys across all staging models, dimension surrogate keys (`customer_sk`, `product_sk`, `date_sk`), and `fact_orders` (`order_item_id`, `order_id`, `recognized_revenue`, `updated_at`).
2. **Referential Integrity (`relationships` — 3 tests):** Verified 100% foreign key alignment between `fact_orders` and `dim_customer`, `dim_product`, and `dim_date` (zero orphan records).
3. **Accepted Values (`accepted_values` — 4 tests):** Confirmed valid categorical states for `order_status` (`completed`, `shipped`, `pending`, `cancelled`, `refunded`, `unknown`), `is_valid_order` (`True`, `False`), and `payment_status` (`successful`, `pending`, `failed`, `unknown`).
4. **Custom Financial & Business-Rule Tests (2 singular SQL tests):**
   * `assert_fact_sales_financial_integrity`: Confirmed `0` rows with non-positive quantities, negative prices, out-of-range discounts, or `net_line_amount > gross_line_amount`.
   * `assert_recognized_revenue_matches_status`: Confirmed `0` rows where cancelled/refunded orders recognized revenue or valid orders diverged from `net_line_amount`.
