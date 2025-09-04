
-- TASK-10: Retention & Revenue Growth Insights(Mini-Project) 

-- This script:
--   A) Creates a reusable reporting view via layered CTEs (joins + enrichments)
--   B) Answers business questions:
--        1) Top 10 customers by spend
--        2) Retention trend (new vs repeat customers, monthly)
--        3) Revenue breakdown by category
--        4) Drop-off: customers inactive for 90+ days
--        5) Best-selling product categories by month (ranked)


-- Safety: drop the reporting view if it exists
DROP VIEW IF EXISTS reporting_orders_enriched_vw CASCADE;


-- A) Reusable reporting view (layered CTE pipeline)
--    - Stage 1: base order lines
--    - Stage 2: customer first-order facts
--    - Stage 3: enriched lines with new/repeat flags & discount info

CREATE VIEW reporting_orders_enriched_vw AS
WITH
-- Stage 1: join orders → order_items → customers → products (+discounts)
base_lines AS (
    SELECT
        o.order_id,
        o.order_date,
        DATE_TRUNC('month', o.order_date) AS order_month,
        o.customer_id,
        c.customer_name,
        c.region,
        oi.order_item_id,
        oi.product_id,
        p.product_name,
        p.category,
        oi.quantity,
        oi.price AS unit_price,
        (oi.quantity * oi.price) AS line_revenue,
        COALESCE(d.discounted_amount, 0) AS order_discount_amount
    FROM orders o
    JOIN customers c       ON c.customer_id = o.customer_id
    JOIN order_items oi    ON oi.order_id    = o.order_id
    JOIN products p        ON p.product_id   = oi.product_id
    LEFT JOIN discount_log d ON d.order_id   = o.order_id
),

-- Stage 2: first order date per customer (for retention logic)
first_order AS (
    SELECT
        o.customer_id,
        MIN(o.order_date) AS first_order_date,
        DATE_TRUNC('month', MIN(o.order_date)) AS first_order_month
    FROM orders o
    GROUP BY o.customer_id
),

-- Stage 3: enrich lines with new vs repeat flags
enriched AS (
    SELECT
        bl.*,
        fo.first_order_date,
        fo.first_order_month,
        CASE WHEN bl.order_month = fo.first_order_month THEN TRUE ELSE FALSE END AS is_new_in_month,
        CASE WHEN bl.order_month >  fo.first_order_month THEN TRUE ELSE FALSE END AS is_repeat_in_month
    FROM base_lines bl
    JOIN first_order fo ON fo.customer_id = bl.customer_id
)
SELECT * FROM enriched;

-- Quick peek (optional):
-- SELECT * FROM reporting_orders_enriched_vw ORDER BY order_date, order_id, order_item_id LIMIT 50;



-- B1) Top 10 customers by spend (using line_revenue for accuracy)
-- ============================================================================
WITH cust_spend AS (
    SELECT
        customer_id,
        customer_name,
        SUM(line_revenue) AS total_spend,
        COUNT(DISTINCT order_id) AS orders_count,
        MIN(order_date) AS first_order_date,
        MAX(order_date) AS last_order_date
    FROM reporting_orders_enriched_vw
    GROUP BY customer_id, customer_name
)
SELECT *
FROM cust_spend
ORDER BY total_spend DESC, orders_count DESC, customer_name
LIMIT 10;



-- B2) Retention trend (new vs repeat customers per month)
--   - Count distinct customers per month who are "new-in-month" vs "repeat-in-month"

WITH monthly_flags AS (
    SELECT DISTINCT customer_id, order_month, first_order_month
    FROM reporting_orders_enriched_vw
)
SELECT
    mf.order_month AS month,
    SUM(CASE WHEN mf.order_month = mf.first_order_month THEN 1 ELSE 0 END) AS new_customers,
    SUM(CASE WHEN mf.order_month >  mf.first_order_month THEN 1 ELSE 0 END) AS repeat_customers
FROM monthly_flags mf
GROUP BY mf.order_month
ORDER BY mf.order_month;



-- B3) Revenue breakdown by category (monthly)

SELECT
    DATE_TRUNC('month', order_date) AS month,
    category,
    SUM(line_revenue) AS revenue
FROM reporting_orders_enriched_vw
GROUP BY DATE_TRUNC('month', order_date), category
ORDER BY month, revenue DESC;



-- B4) Drop-off: customers inactive for 90+ days
--   - Relative to the latest order date in the dataset
--   - Includes customers with no orders at all

WITH last_order_per_customer AS (
    SELECT
        c.customer_id,
        c.customer_name,
        c.region,
        MAX(o.order_date) AS last_order_date
    FROM customers c
    LEFT JOIN orders o ON o.customer_id = c.customer_id
    GROUP BY c.customer_id, c.customer_name, c.region
),
max_date AS (
    SELECT MAX(order_date) AS max_order_date FROM orders
)
SELECT
    l.customer_id,
    l.customer_name,
    l.region,
    l.last_order_date,
    (SELECT max_order_date FROM max_date) AS data_last_date
FROM last_order_per_customer l
CROSS JOIN max_date m
WHERE l.last_order_date IS NULL
   OR l.last_order_date <= (m.max_order_date - INTERVAL '90 days')
ORDER BY l.last_order_date NULLS FIRST, l.customer_name;



-- B5) Best-selling product categories by month (ranked)
--   - Rank categories by monthly revenue (line_revenue)

WITH category_month AS (
    SELECT
        DATE_TRUNC('month', order_date) AS month,
        category,
        SUM(line_revenue) AS revenue
    FROM reporting_orders_enriched_vw
    GROUP BY DATE_TRUNC('month', order_date), category
),
ranked AS (
    SELECT
        month,
        category,
        revenue,
        RANK() OVER (PARTITION BY month ORDER BY revenue DESC) AS category_rank
    FROM category_month
)
SELECT
    month,
    category,
    revenue,
    category_rank
FROM ranked
WHERE category_rank = 1
ORDER BY month, category;


-- End of Mini-Project
