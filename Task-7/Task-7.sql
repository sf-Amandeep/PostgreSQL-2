
-- TASK-7: VIEWS, MATERIALIZED VIEWS & OPTIMIZATION


-- 1. Create View: Customer Order Summary
--    Summarizes total orders and total spent per customer.
CREATE OR REPLACE VIEW customer_order_summary_vw AS
SELECT 
    c.customer_id,
    c.customer_name,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COALESCE(SUM(oi.quantity * p.price), 0) AS total_spent
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
LEFT JOIN order_items oi ON o.order_id = oi.order_id
LEFT JOIN products p ON oi.product_id = p.product_id
GROUP BY c.customer_id, c.customer_name;

-- Test the customer_order_summary_vw
SELECT * FROM customer_order_summary_vw;


-- 2. Create View: Product Performance
--    Shows total quantity sold & revenue for each product.
CREATE OR REPLACE VIEW product_performance_vw AS
SELECT 
    p.product_id,
    p.product_name,
    COALESCE(SUM(oi.quantity), 0) AS total_quantity_sold,
    COALESCE(SUM(oi.quantity * p.price), 0) AS total_revenue
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY p.product_id, p.product_name;

-- Test the product_performance_vw
SELECT * FROM product_performance_vw;


-- 3. Create Materialized View: Monthly Sales Trends
--    Captures aggregated monthly sales for faster reporting.
DROP MATERIALIZED VIEW IF EXISTS monthly_sales_mv;

CREATE MATERIALIZED VIEW monthly_sales_mv AS
SELECT 
    DATE_TRUNC('month', o.order_date)::DATE AS month,
    COALESCE(SUM(oi.quantity * p.price), 0) AS total_sales
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
GROUP BY DATE_TRUNC('month', o.order_date)
ORDER BY month;

-- Test the monthly_sales_mv
SELECT * FROM monthly_sales_mv;


-- 4. Schedule Refresh for Materialized View
--    First, run a normal refresh since it's initially empty.
REFRESH MATERIALIZED VIEW monthly_sales_mv;

-- After first refresh, we can safely use CONCURRENTLY in the future:
-- REFRESH MATERIALIZED VIEW CONCURRENTLY monthly_sales_mv;


-- 5. Compare Query Performance: Raw Tables vs Materialized Views
-- Example: Total monthly sales from raw tables
EXPLAIN ANALYZE
SELECT 
    DATE_TRUNC('month', o.order_date)::DATE AS month,
    COALESCE(SUM(oi.quantity * p.price), 0) AS total_sales
FROM orders o
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
GROUP BY DATE_TRUNC('month', o.order_date)
ORDER BY month;

-- Example: Total monthly sales from materialized view
EXPLAIN ANALYZE
SELECT * FROM monthly_sales_mv;


-- 6. Optimization: Create Indexes to Improve Performance
-- Index on order_date for faster filtering/grouping by month.
CREATE INDEX IF NOT EXISTS idx_orders_order_date ON orders(order_date);

-- Index on product_id for faster joins in product performance view.
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON order_items(product_id);

-- Index on customer_id for faster customer summary queries.
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON orders(customer_id);


-- 7. View Query Plans Again After Indexing
EXPLAIN ANALYZE
SELECT * FROM monthly_sales_mv;
