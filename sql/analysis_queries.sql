
-- Q1: States with High Order Counts and Low Revenue
SELECT
    c.state,
    COUNT(DISTINCT f.order_id) AS total_orders,
    ROUND(SUM(f.recognized_revenue), 2) AS total_revenue
FROM staging_schema_analytics.fact_orders f
JOIN staging_schema_analytics.dim_customer c
    ON f.customer_sk = c.customer_sk
WHERE f.is_valid_order = TRUE
GROUP BY c.state
ORDER BY total_orders DESC, total_revenue ASC;

    ----------------------------------------------------------------------------
    ------------------------------------------------------------------------

-- Q2: Product Portfolio Optimization (Protect, Promote, or Discontinue)
---How should we optimize our product portfolio—identifying which top performers to protect, which profitable slow-movers to promote through bundles/marketing, and which zero-sale or loss-making items to discontinue?"


WITH product_performance AS (
    SELECT
        p.category_name,
        p.product_name,
        COALESCE(SUM(f.quantity), 0) AS units_sold,
        ROUND(COALESCE(SUM(f.recognized_revenue), 0), 2) AS total_revenue,
        ROUND(COALESCE(SUM(f.recognized_revenue - (f.quantity * COALESCE(p.cost_price, 0))), 0), 2) AS total_profit
    FROM staging_schema_analytics.dim_product p
    LEFT JOIN staging_schema_analytics.fact_orders f
        ON p.product_sk = f.product_sk
        AND f.is_valid_order = TRUE
    GROUP BY p.category_name, p.product_name
),
ranked_products AS (
    SELECT
        category_name,
        product_name,
        units_sold,
        total_revenue,
        total_profit,
        NTILE(3) OVER (ORDER BY total_revenue DESC) AS revenue_tier
    FROM product_performance
)
SELECT
    category_name,
    product_name,
    units_sold,
    total_revenue,
    total_profit,
    CASE
        WHEN units_sold = 0 OR total_profit < 0 THEN 'Discontinue / Clear Stock'
        WHEN revenue_tier = 1 THEN 'Core Winner (Protect Stock)'
        WHEN revenue_tier = 2 THEN 'Growth Opportunity (Run Ads)'
        ELSE 'Niche Earner (Bundle with Top Items)'
    END AS action_plan
FROM ranked_products
ORDER BY total_revenue DESC;

  --------------------------------------------------------------------------------
  ----------------------------------------------------------------------------
  -- Q3: Peak Sales Periods & Top Products in High Seasons
  ---Which quarters and months generate peak seasonal revenue, which flagship products drive those surges, and how should inventory and marketing budgets be timed across the year?"

WITH seasonal_sales AS (
    SELECT
        d.year,
        d.quarter_name,
        d.month,
        d.month_name,
        p.category_name,
        p.product_name,
        SUM(f.quantity) AS units_sold,
        ROUND(SUM(f.recognized_revenue), 2) AS total_revenue,
        RANK() OVER (
            PARTITION BY d.year, d.month
            ORDER BY SUM(f.recognized_revenue) DESC
        ) AS product_rank
    FROM staging_schema_analytics.fact_orders f
    INNER JOIN staging_schema_analytics.dim_date d
        ON f.date_sk = d.date_sk
    INNER JOIN staging_schema_analytics.dim_product p
        ON f.product_sk = p.product_sk
    WHERE f.is_valid_order = TRUE
    GROUP BY
        d.year,
        d.quarter_name,
        d.month,
        d.month_name,
        p.category_name,
        p.product_name
)
SELECT
    year,
    quarter_name,
    month_name,
    category_name,
    product_name,
    units_sold,
    total_revenue
FROM seasonal_sales
WHERE product_rank <= 3
ORDER BY
    total_revenue DESC,
    year ASC,
    month ASC;
--------------------------------------------------------------------------------------
-------------------------------------------------------------------------------------
-- Q4: Payment Method Popularity, Revenue Share & Payment Success Rate
--How are customer orders and recognized revenue distributed across payment methods, and what share of orders remain unpaid at checkout?
WITH payment_summary AS (
    SELECT
        payment_methods,
        COUNT(DISTINCT order_id) AS total_orders,
        SUM(payment_attempts) AS total_attempts,
        ROUND(SUM(recognized_revenue), 2) AS total_revenue,
        ROUND(SUM(total_paid_amount), 2) AS total_collected
    FROM staging_schema_analytics.fact_orders
    GROUP BY payment_methods
)
SELECT
    payment_methods,
    total_orders,
    ROUND(100.0 * total_orders / NULLIF(SUM(total_orders) OVER (), 0), 2) AS order_share_pct,
    total_revenue,
    ROUND(100.0 * total_revenue / NULLIF(SUM(total_revenue) OVER (), 0), 2) AS revenue_share_pct,
    ROUND(total_revenue / NULLIF(total_orders, 0), 2) AS avg_order_value
FROM payment_summary
ORDER BY total_orders DESC;
-------------------------------------------------------------------------------
----------------------------------------------------------------------------------

-- Q5: Top 10 Highest-Value Customers (Customer Lifetime Value & Order Frequency)
--Who are our top 10 highest-value customers by lifetime recognized revenue, how frequently do they reorder, and how geographically distributed is our VIP customer base?

SELECT
    c.customer_id,
    c.full_name,
    c.city,
    c.region,
    c.signup_date,
    COUNT(DISTINCT f.order_id) AS total_orders,
    SUM(f.quantity) AS total_items_purchased,
    ROUND(SUM(f.recognized_revenue), 2) AS lifetime_revenue,
    ROUND(SUM(f.recognized_revenue) / NULLIF(COUNT(DISTINCT f.order_id), 0), 2) AS avg_order_value
FROM staging_schema_analytics.fact_orders f
INNER JOIN staging_schema_analytics.dim_customer c
    ON f.customer_sk = c.customer_sk
WHERE f.is_valid_order = TRUE
GROUP BY
    c.customer_id,
    c.full_name,
    c.city,
    c.region,
    c.signup_date
ORDER BY lifetime_revenue DESC
LIMIT 10;

