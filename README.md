# Online Retail Data Platform (Capstone Project)

> Project Note:Originally assigned as a group capstone, this project was engineered, built, and delivered independently after group members became unresponsive. Standard SQL and dbt star-schema modeling templates were referenced as structural inspiration and extensively customized to fit the specific business rules, dirty-data edge cases, and incremental requirements of this retail platform.

---

## 1. Project Overview & Architecture

This project implements an end-to-end Extract, Load, and Transform (ELT)data engineering pipeline for an online retail business. Because the transactional PostgreSQL source database (`shop` schema) is normalized, uncleaned, and actively changing, this platform:

1. Extracts data incrementally from a read-only Supabase PostgreSQL source using Python (`psycopg2` + `pandas`) with watermark tracking, logging, and automatic retries.
2. Loads raw data into a local PostgreSQL data warehouse (`retail_dw`) under the `staging` schema using idempotent `UPSERT` operations.
3. Transforms and cleans the raw data into a tested **Star Schema** (`analytics` schema) using *dbt*, resolving duplicates, inconsistent casing, null attributes, and negative values.
4. Analyzes key business metrics (revenue trends, product profitability, regional performance, customer lifetime value, and payment conversion) using SQL queries against the star schema.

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
Data Warehouse (PostgreSQL: retail_dw - schema: analytics)
       │
       ▼
SQL Business Analysis (sql/analysis_queries.sql)
```

<!-- EMBED YOUR ARCHITECTURE DIAGRAM PNG BELOW -->
![Architecture Diagram](C:\Users\ojwan\retail-data-platform\Retail_data_platform\docs\architecture.png\Screenshot_14-12-2026_212451_localhost.jpeg)

---

## 2. Warehouse Data Model (Star Schema)

* Grain of `fact_sales`:One row per order line item (`order_item_id`).
* Dimensions:`dim_customer`, `dim_product`, `dim_date`
* Facts: `fact_orders`.

### Warehouse ERD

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

*(See full modeling notes and grain documentation in [`docs/warehouse_erd.md`](C:\Users\ojwan\retail-data-platform\Retail_data_platform\docs\warehouse_erd.md)).*

---

## 3. Repository Structure

```text
retail-data-platform/
├── README.md
├── .env.example                 # Template for environment variables
├── .gitignore                   # Excludes .env, .venv/, logs/, and dbt target/
├── requirements.txt             # Python dependencies
├── docs/
│   ├── warehouse_erd.md         # Star schema Mermaid ERD & design decisions
│   └── architecture.png         # Visual pipeline architecture diagram
├── sql/
│   ├── warehouse_ddl.sql        # Staging & analytics DDL table definitions
│   └── analysis_queries.sql     # 5 analytical SQL queries answering business questions
├── src/
│   ├── config.py                # Loads source & warehouse DB credentials from .env
│   ├── db.py                    # PostgreSQL connection helpers & connectivity check
│   ├── logger.py                # Console and file logger (logs/pipeline.log)
│   ├── extract.py               # Incremental extractor with retry logic
│   ├── load.py                  # Watermark manager & PostgreSQL UPSERT loader
│   └── main.py                  # Pipeline orchestrator
├── Retail_data_platform/        # dbt project
│   ├── dbt_project.yml
│   ├── seeds/                   # Reference seed data (e.g., region_mapping)
│   ├── models/
│   │   ├── staging/             # Cleaning & deduplication views (stg_*.sql)
│   │   └── marts/               # Star schema dimensions & facts (dim_*.sql, fact_*.sql)
│   └── tests/                   # Custom singular dbt data quality tests
├── logs/                        # Execution logs (git-ignored)
└── tests/                       # Python unit tests
```

---

## 4. Setup & How to Run

### Prerequisites
* Python 3.10+
* PostgreSQL 15+ (local or cloud instance for the data warehouse)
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
Copy `.env.example` to `.env` and enter your source and warehouse credentials:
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
First run:Loads all records from the 7 source tables into `staging.` and records high-watermarks in `staging._etl_watermarks`.
Subsequent runs: Extracts only records where `updated_at > last_updated_at` and upserts changes without creating duplicates.

### Step 5: Run dbt Seeds, Models & Data Quality Tests
```bash
cd Retail_data_platform
dbt seed
dbt run
dbt test
cd ..
```

### Step 6: Run Business Analysis Queries
Execute the queries in [`sql/analysis_queries.sql`](sql/analysis_queries.sql) against your `retail_dw` PostgreSQL database (via pgAdmin or `psql`) to generate the final business insights.

---

## 5. Key Engineering & Data Cleaning Decisions
Incremental Loading: Implemented a watermark tracking table (`staging._etl_watermarks`) paired with PostgreSQL `ON CONFLICT DO UPDATE` so re-running the pipeline never duplicates records.
Data Quality Remediation in Staging: Handled raw source anomalies in `stg_*.sql` models by deduplicating records via `ROW_NUMBER() OVER (PARTITION BY ... ORDER BY updated_at DESC)`, trimming/standardizing string casing (`INITCAP`, `LOWER`), and clamping invalid negative prices/quantities.
Point-in-Time Revenue Accuracy:Preserved transaction-time `unit_price` and `discount_pct` inside `fact_orders` while separating `recognized_revenue` (valid orders) from cancelled/refunded orders.
