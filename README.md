# Online Retail Data Platform

## 1. Project Overview
This project builds an end-to-end ELT data engineering pipeline for an online retail company. Because the transactional source database (`shop` schema on Supabase PostgreSQL) is normalized for daily operations and contains raw data quality issues, analysts cannot query it directly for reliable business intelligence.

Our team extracts the 7 source tables incrementally via Airbyte Cloud, loads raw copies into a dedicated PostgreSQL data warehouse (`retail_dw.staging`), transforms and tests them using dbt into a clean Star Schema (`retail_dw.analytics`), and answers 5 core business questions using SQL.

---

## 2. System Architecture
```text
Source DB (Supabase PostgreSQL — schema: shop) [Read-Only]
       │
       │  Airbyte Cloud (Incremental Sync via updated_at)
       ▼
Warehouse DB (PostgreSQL: retail_dw — schema: staging) [Raw Tables]
       │
       │  dbt Core (Staging cleanup + Marts Star Schema + Data Tests)
       ▼
Warehouse DB (PostgreSQL: retail_dw — schema: analytics) [Star Schema]
       │
       ▼
SQL Business Analysis (sql/analysis_queries.sql — 5 Business Questions)
```

---

## 3. Data Model Design (Star Schema)
- Full Warehouse ERD: See [`docs/warehouse_erd.md`](docs/warehouse_erd.md)
- Fact Table Grain (`fact_order_items`): One row represents a single product line item (`order_item_id`) within a customer order. Choosing the line-item grain enables both product-level analysis and order-level rollups.
- Historical Pricing Decision: `fact_order_items` preserves `unit_price` and `discount_pct` at the time of purchase so historical revenue calculations remain accurate even when catalog prices change in `dim_product`.
- Deduplication & Payment Rollup Decision:Payments are aggregated to one record per `order_id` prior to joining with `order_items` to prevent duplicate line-item rows from multiple payment attempts. Customer dimensions filter to `is_default = true` addresses to prevent fan-out joins.

---

## 4. Team Roles & Execution Plan (5 Members)

| Role | Responsibilities |
| :--- | :--- |
| Member 1 (Team Lead — Infra & Ingestion)| GitHub repo setup, `.gitignore`, `.env.example`, Airbyte Cloud connection (`shop` → `staging`), `dbt_project.yml` & `_sources.yml` |
| Member 2 (Staging — Core Entities) | dbt staging models & tests for `customers`, `addresses`, `categories`, `products` |
| Member 3 (Staging — Transactions) | dbt staging models & tests for `orders`, `order_items`, `payments` |
| Member 4 (Data Modeling — Dimensions)| `docs/warehouse_erd.md`, `dim_customer`, `dim_product`, `dim_date` + dimension tests |
| Member 5 (Data Modeling — Fact & Analysis) | `fact_order_items` + grain/relationship tests, `sql/analysis_queries.sql` (5 business questions) |

---

## 5. Folder Structure
```text
retail-data-platform/
├── README.md
├── .env.example
├── .gitignore
├── requirements.txt
├── docs/
│   └── warehouse_erd.md
├── sql/
│   ├── warehouse_ddl.sql
│   └── analysis_queries.sql
├── dbt_project/
│   ├── dbt_project.yml
│   ├── models/
│   │   ├── staging/
│   │   └── marts/
│   └── tests/
├── airbyte/
└── logs/
```

---

## 6. Setup & How to Run
1. Clone & Create Virtual Environment:
   ```bash
   git clone <https://github.com/ojwangmarceline-star/retail-data-platform.git>
   cd retail-data-platform
   python -m venv .venv
   .venv\Scripts\activate
   pip install -r requirements.txt
   ```
2. Configure Environment: Copy `.env.example` to `.env` and fill in your destination PostgreSQL credentials (`retail_dw`).
3. Sync Raw Data: Run Airbyte Cloud sync to load tables into `retail_dw.staging`.
4. Build & Test dbt Models:
   ```bash
   cd dbt_project
   dbt build
   ```
5. Run Business Queries:Execute `sql/analysis_queries.sql` against `retail_dw.analytics`.
