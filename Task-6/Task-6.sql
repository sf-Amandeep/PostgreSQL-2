
-- TASK-6: LAYERED CTEs AND REPEAT BUYER FLAG


-- 1. Layered CTEs example: 5-table query broken into stages

WITH 
-- Stage 1: Join orders, customers, order_items, products, discount_log
stage1 AS (
    SELECT 
        o.order_id,
        o.customer_id,
        c.customer_name,
        c.region,
        oi.product_id,
        p.product_name,
        p.category,
        oi.quantity,
        oi.price,
        d.discounted_amount
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    JOIN products p ON oi.product_id = p.product_id
    LEFT JOIN discount_log d ON o.order_id = d.order_id
),

---Stage 2: Clean and rename columns for readability
stage2 AS (
    SELECT
        order_id,
        customer_id,
        customer_name,
        region,
        product_id,
        product_name,
        category,
        quantity,
        price,
        COALESCE(discounted_amount, 0) AS discount_amount,
        (price * quantity - COALESCE(discounted_amount,0)) AS net_amount
    FROM stage1
),

-- Stage 3: Aggregate per customer per category
stage3 AS (
    SELECT
        customer_id,
        customer_name,
        region,
        category,
        SUM(quantity) AS total_quantity,
        SUM(net_amount) AS total_spent
    FROM stage2
    GROUP BY customer_id, customer_name, region, category
)

-- Final SELECT for layered CTE
SELECT *
FROM stage3
ORDER BY customer_id, category;


-- 2. Flag repeat buyers using CTE

WITH customer_orders AS (
    SELECT 
        customer_id,
        COUNT(DISTINCT order_id) AS order_count
    FROM orders
    GROUP BY customer_id
)
SELECT 
    c.customer_id,
    c.customer_name,
    co.order_count,
    CASE WHEN co.order_count > 1 THEN TRUE ELSE FALSE END AS repeat_buyer
FROM customers c
JOIN customer_orders co ON c.customer_id = co.customer_id
ORDER BY c.customer_id;


-- 3. BONUS: Recursive CTE for month-wise cumulative spend

WITH RECURSIVE monthly_spend AS (
    -- Base case: earliest month
    SELECT 
        DATE_TRUNC('month', order_date) AS month,
        customer_id,
        SUM(total_amount) AS monthly_total
    FROM orders
    GROUP BY DATE_TRUNC('month', order_date), customer_id

    UNION ALL

    -- Recursive case: add next month
    SELECT 
        ms_next.month,
        ms_next.customer_id,
        ms_next.monthly_total + ms_prev.monthly_total AS cumulative_total
    FROM (
        SELECT 
            DATE_TRUNC('month', o.order_date) AS month,
            o.customer_id,
            SUM(o.total_amount) AS monthly_total
        FROM orders o
        GROUP BY DATE_TRUNC('month', o.order_date), o.customer_id
    ) ms_next
    JOIN monthly_spend ms_prev 
        ON ms_next.customer_id = ms_prev.customer_id
        AND ms_next.month > ms_prev.month
)
SELECT *
FROM monthly_spend
ORDER BY customer_id, month;
