# Online Retail Data Platform (Capstone Project)

> **Project Note:** Originally assigned as a group capstone, this project was **engineered, built, and delivered independently** after group members became unresponsive. Standard SQL and dbt star-schema modeling templates were referenced as structural inspiration and customized to fit the specific business rules, dirty-data anomalies, and incremental loading requirements of this retail platform.

---

## 1. Project Overview & Architecture

This project implements an end-to-end **Extract, Load, and Transform (ELT)** data engineering pipeline for an online retail company. Because the transactional PostgreSQL source database (`shop` schema on Supabase) is normalized, uncleaned, and actively changing every day, this platform:

1. **Extracts** data incrementally from the read-only Supabase PostgreSQL source using Python (`psycopg2` + `pandas`) with watermark tracking, console/file logging, and automatic retries.
2. **Loads** raw copies into a local PostgreSQL data warehouse (`retail_dw`) under the `staging` schema using idempotent `UPSERT` (`ON CONFLICT DO UPDATE`) logic.
3. **Transforms** and cleans the raw data into a tested **Star Schema** (`staging_schema_analytics` / `analytics` schema) using **dbt**, handling duplicate rows, inconsistent casing, null attributes, and invalid numbers.
4. **Analyzes** key retail business questions (geographic demand vs. revenue, product portfolio optimization, seasonal trends, payment method performance, and customer lifetime value) via SQL queries.

### System Architecture

```text
Source DB (Supabase PostgreSQL - schema: shop) [Read-Only]
       │
       │  Python EL Pipeline (src/extract.py -> src/load.py)
       │  • Incremental watermarks (updated_at)
       │  • Exponential backoff retries & file/console logging
       ▼
Data Warehouse (PostgreSQL: retail_dw - schema: staging)
       │
       │  dbt Transformations (Retail_data_platform/models/)
       │  • Staging views: deduplication, trimming, null/range cleaning
       │  • Marts tables: surrogate keys, Star Schema dimensions & facts
       ▼
Data Warehouse (PostgreSQL: retail_dw - Star Schema)
       │
       ▼
SQL Business Analysis (sql/analysis_queries.sql)
```

<!-- SAVE YOUR ARCHITECTURE DIAGRAM IMAGE AS docs/architecture.png -->
![Architecture Diagram](docs/architecture.png)

---

## 2. Warehouse Data Model (Star Schema)

* **Grain of `fact_orders`:** **One row per order line item (`order_item_id`) within a customer order.** Modeling at the line-item level preserves product-level quantity, pricing, and discount granularity while allowing metrics to roll up cleanly to orders, customers, products, and dates.
* **Dimensions:** `dim_customer`, `dim_product`, `dim_date`, `dim_payment_method`.
* **Facts:** `fact_orders`, `facts_payment`.

### Warehouse Star Schema ERD

```mermaid
erDiagram
    dim_customer ||--o{ fact_orders : "customer_sk"
    dim_product ||--o{ fact_orders : "product_sk"
    dim_date ||--o{ fact_orders : "date_sk"

    dim_customer {
        varchar customer_sk PK
        bigint customer_id
        varchar first_name
        varchar last_name
        varchar full_name
        date signup_date
        boolean is_active
        varchar city
        varchar region
        varchar country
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

    fact_orders {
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
```

*(See full modeling notes and grain explanation in [`docs/warehouse_erd.md`](docs/warehouse_erd.md)).*

---

## 3. Repository Structure

```text
retail-data-platform/
├── README.md
├── .env.example                 # Environment variable template (credentials excluded)
├── .gitignore                   # Excludes .env, .venv/, logs/, and dbt target/
├── requirements.txt             # Python dependencies
├── docs/
│   ├── warehouse_erd.md         # Star schema Mermaid ERD, grain & design decisions
│   └── architecture.png         # Pipeline architecture diagram
├── sql/
│   ├── warehouse_ddl.sql        # Staging & Star Schema DDL definitions
│   └── analysis_queries.sql     # 5 SQL queries answering core business questions
├── src/
│   ├── config.py                # Loads source & warehouse DB credentials from .env
│   ├── db.py                    # PostgreSQL connection helpers & connectivity check
│   ├── logger.py                # Console and file logger (logs/pipeline.log)
│   ├── extract.py               # Incremental source extractor with retry logic
│   ├── load.py                  # Watermark manager & PostgreSQL UPSERT loader
│   └── main.py                  # Pipeline orchestrator
├── Retail_data_platform/        # dbt project
│   ├── dbt_project.yml
│   ├── seeds/                   # Reference seed data (region_mapping)
│   ├── models/
│   │   ├── staging/             # Cleaning & deduplication views (stg_*.sql)
│   │   └── marts/               # Star schema dimensions & facts (dim_*.sql, fact_*.sql)
│   └── tests/                   # Custom singular dbt data quality tests
├── logs/                        # Pipeline execution logs (git-ignored)
└── tests/                       # Python unit tests
```

---

## 4. Setup & How to Run

### Prerequisites
* Python 3.10+
* PostgreSQL 15+ (local warehouse database `retail_dw`)
* Git

### Step 1: Clone & Activate Virtual Environment
```bash
git clone <your-repo-url>
cd retail-data-platform
python -m venv .venv
source .venv/Scripts/activate        # Windows (Git Bash)
# source .venv/bin/activate          # macOS / Linux
pip install -r requirements.txt
```

### Step 2: Configure Environment Variables
Copy `.env.example` to `.env` and fill in your source and warehouse credentials:
```bash
cp .env.example .env
```

### Step 3: Verify Database Connections
```bash
python -m src.db
```

### Step 4: Run the Incremental Extract & Load Pipeline
```bash
python -m src.main
```
 **Initial run:** Extracts all rows from the 7 `shop` source tables into `staging.*` and records watermarks in `staging._etl_watermarks`.
 **Subsequent runs:** Pulls only records where `updated_at > last_updated_at` and upserts changes without creating duplicates.

### Step 5: Run dbt Seeds, Models & Tests
```bash
cd Retail_data_platform
dbt seed
dbt run
dbt test
cd ..
```

### Step 6: Run Business Analysis Queries
Execute [`sql/analysis_queries.sql`](sql/analysis_queries.sql) against your PostgreSQL warehouse to view the analytical results.

---

## 5. Key Engineering & Data Cleaning Decisions
**Surrogate Keys (`_sk`) vs. Natural Keys (`_id`):** Dimensions use deterministic MD5 surrogate keys (`customer_sk`, `product_sk`) and integer date keys (`date_sk` in `YYYYMMDD` format) to decouple warehouse joins from source system identifiers.
 **Denormalizing Dimensions:** Product categories are merged into `dim_product`, and default customer addresses plus regional mappings are merged into `dim_customer` to simplify downstream BI joins.
**Transaction-Time Pricing & Revenue Recognition:** `fact_orders` captures `unit_price` and `discount_pct` at the moment of purchase and separates `recognized_revenue` (valid orders) from cancelled/refunded orders so historical financials remain accurate.
**Incremental Fact Loading (`delete+insert`):** `fact_orders` updates incrementally using `order_item_id` as the unique key and `greatest(oi.updated_at, o.updated_at)` as the watermark.

---

### 6. Key Business Questions & Analysis Findings

1## 6. Key Business Questions & Analysis Findings

1. **Q1 — What is the monthly revenue, and how does it compare with the previous month?**
    **Finding:** Monthly recognized revenue grew steadily from **285,475.00** in January to an annual peak of **8,460,025.00** in **October 2026** (**+24.25% MoM** over September's **6,808,675.00**), with major growth surges in **February (+958.24% MoM)** and **April (+112.94% MoM)**. Q3 sustained over **6.0M/month** before tapering by **-32.04%** in November (**5,749,185.00**), while December (**169,615.00**) reflects partial-month data.

2. **Q2 — What are the top 5 products by revenue within each category?**
    **Finding:** **Smart Watch** (`SKU-0016`, Electronics) is the top overall revenue earner (**3,410,750.00**, 103 units), followed by Home & Kitchen anchors **Dinner Set** (**2,996,400.00**, 142 units) and **Blender** (**2,973,600.00**, 111 units). Across all 8 categories, high-ticket electronics and home appliances drive peak revenue while high-turnover items like **Football** (`SKU-0038`, **154 units**) lead unit volume.

3. **Q3 — What is each customer's lifetime value, and which tier (Gold, Silver, Bronze) are they in?**
    **Finding:** Segmenting all 310 customers into equal tiers (`NTILE(3)`) shows **Gold-tier** customers spending between **210,480.00** and **590,450.00**—led by **Halima Salami** (**590,450.00**, 9 orders), **Amina Ibekwe** (**533,025.00**, 7 orders), and **Segun Adeyemi** (**525,765.00**, 10 orders). **Silver-tier** customers range up to **208,325.00**, while **Bronze-tier** customers represent newer 1–2 order shoppers ideal for retention campaigns.

4. **Q4 — What is the payment success rate by payment method?**
    **Finding:** Payment success rates are consistent across all 5 channels (**75.26%–79.55%**), led by **`pay_on_delivery` (79.55%)** and **`bank_transfer` (79.37%)**, with **`bank_transfer`** generating the highest collected revenue (**13,860,660.00**). Roughly **20%–25%** of attempts across channels remain unsuccessful or pending, highlighting an opportunity for automated payment retry prompts.

5. **Q5 — How many customers are new versus returning each month?**
   **Finding:** The store transitioned from pure customer acquisition in Q1 (**0.00%–13.89%** returning share) to strong repeat loyalty by **May 2026** (**53.42%** returning), reaching **75.00%–81.90%** returning buyers between August and November (peaking in **October** with **86 returning** vs. **19 new** active customers).
