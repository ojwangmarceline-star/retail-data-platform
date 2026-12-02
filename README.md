# Online Retail Data Platform

## 1. Project Overview
This project builds an end-to-end ELT data engineering pipeline for an online retail company. Because the transactional source database (`shop` schema on Supabase PostgreSQL) is normalized for daily operations and contains raw data quality issues, analysts cannot query it directly for reliable business intelligence.

Our team extracts the 7 source tables incrementally via Airbyte Cloud, loads raw copies into a dedicated PostgreSQL data warehouse (`retail_dw.staging`), transforms and tests them using dbt into a clean Star Schema (`retail_dw.analytics`), and answers 5 core business questions using SQL.

---

## 2. Project Setup & Virtual Environment Initialization
- [x] Repository & Branch Initialization: Created the `retail-data-platform` Git repository on the `main` branch and connected it to GitHub.
- [x] Team Collaboration & Access: Sent GitHub collaborator invitations to all 4 team members so the group can coordinate work via branches and pull requests.
- [x] Scalable Project Folder Structure: Created dedicated directories for documentation (`docs/`), SQL scripts (`sql/`), Airbyte configurations (`airbyte/`), and runtime logs (`logs/`).
- [x] Security & Environment Templates: Configured `.gitignore` to protect local credentials (`.env`), Python virtual environments (`.venv/`), and dbt build artifacts, and created `.env.example` 
- [x] Dependency Specification: Created `requirements.txt` specifying `dbt-postgres`, `python-dotenv`, and `psycopg2-binary` for reproducible local environments.
- [x] Virtual Environment & dbt Installation: Created and activated the local Python virtual environment (`.venv`) and verified `dbt-core` and `dbt-postgres` installation (`dbt --version`).

### Commands Executed For set up and initialization 
####  Git Bash (Windows / Mac/linux)
```bash
# 1. Initialize project folder and Git repository
mkdir retail-data-platform
cd retail-data-platform
git init -b main

# 2. Create project folder structure and starter files
mkdir -p docs sql airbyte logs
touch README.md .env .env.example .gitignore requirements.txt docs/warehouse_erd.md sql/analysis_queries.sql sql/warehouse_ddl.sql

# 3. Stage, commit, and push initial setup to GitHub
- `git add .` — Stages all new and modified files (excluding items listed in `.gitignore`) for commit.
- `git commit -m "chore: initial repo structure and kickoff report"` — Saves a snapshot of the staged files to local Git history with a descriptive message.
- `git remote add origin <your-repo-url>` — Links your local repository to your remote GitHub repository.
- `git push -u origin main` — Uploads your local `main` branch and commits to GitHub so teammates can access them.

#### 4. Set Up Python Virtual Environment & Install dbt (Git Bash)
- `python -m venv .venv` — Creates an isolated Python virtual environment inside a `.venv` folder so project packages stay separate from global system packages. (On Mac/Linux, use `python3 -m venv .venv`.)
- `source .venv/Scripts/activate` — Activates the virtual environment in Git Bash on Windows so all `python` and `pip` commands run inside `.venv`. (On Mac/Linux, use `source .venv/bin/activate`.)
- `pip install -r requirements.txt` — Installs `dbt-postgres`, `python-dotenv`, and `psycopg2-binary` listed in `requirements.txt`.
- `dbt --version` — Verifies that `dbt-core` and the PostgreSQL adapter (`dbt-postgres`) installed properly.


---

## 3. System Architecture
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

## 4. Data Model Design (Star Schema)
- Full Warehouse ERD: See [`docs/warehouse_erd.md`](docs/warehouse_erd.md)
- Fact Table Grain (`fact_order_items`): One row represents a single product line item (`order_item_id`) within a customer order. Choosing the line-item grain enables both product-level analysis and order-level rollups.
- Historical Pricing Decision: `fact_order_items` preserves `unit_price` and `discount_pct` at the time of purchase so historical revenue calculations remain accurate even when catalog prices change in `dim_product`.
- Deduplication & Payment Rollup Decision:Payments are aggregated to one record per `order_id` prior to joining with `order_items` to prevent duplicate line-item rows from multiple payment attempts. Customer dimensions filter to `is_default = true` addresses to prevent fan-out joins.

---

## 5. Team Roles & Execution Plan (5 Members)

| Role | Responsibilities |
| :--- | :--- |
| Member 1 (Team Lead — Infra & Ingestion)| GitHub repo setup, `.gitignore`, `.env.example`, Airbyte Cloud connection (`shop` → `staging`), `dbt_project.yml` & `_sources.yml` |
| Member 2 (Staging — Core Entities) | dbt staging models & tests for `customers`, `addresses`, `categories`, `products` |
| Member 3 (Staging — Transactions) | dbt staging models & tests for `orders`, `order_items`, `payments` |
| Member 4 (Data Modeling — Dimensions)| `docs/warehouse_erd.md`, `dim_customer`, `dim_product`, `dim_date` + dimension tests |
| Member 5 (Data Modeling — Fact & Analysis) | `fact_order_items` + grain/relationship tests, `sql/analysis_queries.sql` (5 business questions) |

---

## 6. Folder Structure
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
   git clone <https://github.com/ojwangmarceline-star/retail-data-platform.git>(your_repo-url)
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
