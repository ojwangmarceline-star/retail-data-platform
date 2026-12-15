cat << 'EOF' > sql/warehouse_ddl.sql
-- =============================================================================
-- WAREHOUSE DDL: STAGING & ANALYTICS (STAR SCHEMA)
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS staging_analytics;

-- -----------------------------------------------------------------------------
-- 1. STAGING LAYER (Raw copies loaded incrementally via Python EL pipeline)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS staging._etl_watermarks (
    table_name TEXT PRIMARY KEY,
    last_updated_at TIMESTAMPTZ,
    rows_loaded INT,
    synced_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS staging.categories (
    category_id BIGINT PRIMARY KEY,
    category_name TEXT,
    description TEXT,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staging.customers (
    customer_id BIGINT PRIMARY KEY,
    first_name TEXT,
    last_name TEXT,
    email TEXT,
    phone TEXT,
    signup_date DATE,
    is_active BOOLEAN,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staging.addresses (
    address_id BIGINT PRIMARY KEY,
    customer_id BIGINT,
    address_type TEXT,
    address_line TEXT,
    city TEXT,
    state TEXT,
    country TEXT,
    postal_code TEXT,
    is_default BOOLEAN,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staging.products (
    product_id BIGINT PRIMARY KEY,
    category_id BIGINT,
    sku TEXT,
    product_name TEXT,
    unit_price NUMERIC,
    cost_price NUMERIC,
    is_active BOOLEAN,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staging.orders (
    order_id BIGINT PRIMARY KEY,
    customer_id BIGINT,
    shipping_address_id BIGINT,
    order_date TIMESTAMPTZ,
    status TEXT,
    total_amount NUMERIC,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staging.order_items (
    order_item_id BIGINT PRIMARY KEY,
    order_id BIGINT,
    product_id BIGINT,
    quantity BIGINT,
    unit_price NUMERIC,
    discount_pct NUMERIC,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staging.payments (
    payment_id BIGINT PRIMARY KEY,
    order_id BIGINT,
    payment_method TEXT,
    payment_status TEXT,
    amount NUMERIC,
    transaction_ref TEXT,
    paid_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ
);

-- -----------------------------------------------------------------------------
-- 2. ANALYTICS LAYER (Star Schema built & managed via dbt)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS analytics.dim_customer (
    customer_sk TEXT PRIMARY KEY,
    customer_id BIGINT UNIQUE NOT NULL,
    first_name TEXT,
    last_name TEXT,
    full_name TEXT,
    signup_date DATE,
    is_active BOOLEAN,
    city TEXT,
    state TEXT,
    region TEXT,
    country TEXT,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS analytics.dim_product (
    product_sk TEXT PRIMARY KEY,
    product_id BIGINT UNIQUE NOT NULL,
    sku TEXT,
    product_name TEXT,
    category_name TEXT,
    current_unit_price NUMERIC(10, 2),
    cost_price NUMERIC(10, 2),
    unit_margin NUMERIC(10, 2),
    is_active BOOLEAN,
    updated_at TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS analytics.dim_date (
    date_sk INT PRIMARY KEY,
    full_date DATE UNIQUE NOT NULL,
    year INT,
    quarter INT,
    quarter_name TEXT,
    month INT,
    month_name TEXT,
    month_short TEXT,
    year_month TEXT,
    week_of_year INT,
    day_of_month INT,
    day_of_week INT,
    day_name TEXT,
    day_short TEXT,
    is_weekend BOOLEAN
);

CREATE TABLE IF NOT EXISTS analytics.dim_payment_method (
    payment_method_sk TEXT PRIMARY KEY,
    payment_method TEXT UNIQUE NOT NULL
);

CREATE TABLE IF NOT EXISTS analytics.fact_sales (
    order_item_id BIGINT PRIMARY KEY,
    customer_sk TEXT REFERENCES analytics.dim_customer(customer_sk),
    product_sk TEXT REFERENCES analytics.dim_product(product_sk),
    date_sk INT REFERENCES analytics.dim_date(date_sk),
    order_id BIGINT NOT NULL,
    order_status TEXT,
    is_valid_order BOOLEAN,
    shipping_city TEXT,
    shipping_country TEXT,
    quantity INT,
    unit_price NUMERIC(10, 2),
    discount_pct NUMERIC(5, 2),
    gross_line_amount NUMERIC(12, 2),
    discount_amount NUMERIC(12, 2),
    net_line_amount NUMERIC(12, 2),
    recognized_revenue NUMERIC(12, 2),
    order_total_amount NUMERIC(12, 2),
    total_paid_amount NUMERIC(12, 2),
    payment_attempts INT,
    payment_methods TEXT,
    updated_at TIMESTAMPTZ
);
