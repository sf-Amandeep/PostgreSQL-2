
-- TASK-5: WINDOW FUNCTIONS AND ANALYTICS (PostgreSQL Version)



-- Concept:
 -- Window functions allow calculations across a set of rows related to the current row, 
-- without collapsing results like aggregate functions do.
-- Examples: ROW_NUMBER(), RANK(), DENSE_RANK(), SUM() OVER(), LAG(), LEAD()
-- Aggregate functions (SUM, COUNT) collapse rows; window functions do not.
-- PARTITION BY is used to segment data; ORDER BY defines sequence within partitions.



-- 1. ROW_NUMBER() to rank orders per customer

SELECT 
    o.customer_id,
    c.customer_name,
    o.order_id,
    o.total_amount,
    ROW_NUMBER() OVER(PARTITION BY o.customer_id ORDER BY o.order_date) AS order_rank
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
ORDER BY o.customer_id, order_rank;


-- 2. RANK() to identify top-selling products by total quantity

SELECT 
    oi.product_id,
    p.product_name,
    SUM(oi.quantity) AS total_quantity,
    RANK() OVER(ORDER BY SUM(oi.quantity) DESC) AS product_rank
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
GROUP BY oi.product_id, p.product_name
ORDER BY product_rank;


-- 3. SUM() OVER() to compute running total spend per customer

SELECT 
    o.customer_id,
    c.customer_name,
    o.order_id,
    o.order_date,
    o.total_amount,
    SUM(o.total_amount) OVER(PARTITION BY o.customer_id ORDER BY o.order_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
ORDER BY o.customer_id, o.order_date;


-- 4. Monthly spend per customer and partitioning example

SELECT 
    o.customer_id,
    c.customer_name,
    DATE_TRUNC('month', o.order_date) AS month,
    SUM(o.total_amount) AS monthly_spend,
    RANK() OVER(PARTITION BY DATE_TRUNC('month', o.order_date) 
                ORDER BY SUM(o.total_amount) DESC) AS monthly_rank_in_month
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY o.customer_id, c.customer_name, DATE_TRUNC('month', o.order_date)
ORDER BY month, monthly_rank_in_month;


-- 5. LAG() to calculate change in order count per customer month-to-month

WITH monthly_orders AS (
    SELECT 
        o.customer_id,
        DATE_TRUNC('month', o.order_date) AS month,
        COUNT(o.order_id) AS order_count
    FROM orders o
    GROUP BY o.customer_id, DATE_TRUNC('month', o.order_date)
)
SELECT 
    m.customer_id,
    m.month,
    m.order_count,
    LAG(m.order_count) OVER(PARTITION BY m.customer_id ORDER BY m.month) AS prev_month_count,
    m.order_count - COALESCE(LAG(m.order_count) OVER(PARTITION BY m.customer_id ORDER BY m.month),0) AS change_from_prev_month
FROM monthly_orders m
ORDER BY m.customer_id, m.month;

-- 6. Cumulative revenue per category using SUM() OVER()
SELECT 
    p.category,
    o.order_id,
    SUM(oi.price * oi.quantity) OVER(PARTITION BY p.category ORDER BY o.order_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_category_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN orders o ON oi.order_id = o.order_id
ORDER BY p.category, o.order_date;


-- 7. Rank customers by monthly spend within region

WITH customer_monthly AS (
    SELECT 
        c.customer_id,
        c.customer_name,
        c.region,
        DATE_TRUNC('month', o.order_date) AS month,
        SUM(o.total_amount) AS monthly_spend
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    GROUP BY c.customer_id, c.customer_name, c.region, DATE_TRUNC('month', o.order_date)
)
SELECT 
    cm.customer_id,
    cm.customer_name,
    cm.region,
    cm.month,
    cm.monthly_spend,
    RANK() OVER(PARTITION BY cm.region, cm.month ORDER BY cm.monthly_spend DESC) AS regional_rank
FROM customer_monthly cm
ORDER BY cm.region, cm.month, regional_rank;


-- 8. Flag highest spend order per customer using RANK() (PostgreSQL)

WITH ranked_orders AS (
    SELECT 
        o.customer_id,
        c.customer_name,
        o.order_id,
        o.total_amount,
        RANK() OVER(PARTITION BY o.customer_id ORDER BY o.total_amount DESC) AS order_rank
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
)
SELECT ro.customer_id, ro.customer_name, ro.order_id, ro.total_amount
FROM ranked_orders ro
WHERE ro.order_rank = 1;  -- only highest spend per customer