
-- TASK-4: INDEXING, PERFORMANCE, AND PRICE ADJUSTMENT PROCEDURE

-- 1. Create Indexes on Frequently Filtered Columns

-- Index for filtering orders by customer_id
CREATE INDEX IF NOT EXISTS idx_orders_customer ON orders(customer_id);

-- Index for filtering order_items by product_id
CREATE INDEX IF NOT EXISTS idx_order_items_product ON order_items(product_id);

-- Index for filtering products by category
CREATE INDEX IF NOT EXISTS idx_products_category ON products(category);

-- Index for filtering customers by region
CREATE INDEX IF NOT EXISTS idx_customers_region ON customers(region);

-- Index for logging queries (optional)
CREATE INDEX IF NOT EXISTS idx_price_adjustment_product ON price_adjustment_log(product_id);


-- 2. Compare Query Performance Using EXPLAIN ANALYZE

-- Example 1: Fetch all orders for a specific customer
EXPLAIN ANALYZE
SELECT * FROM orders
WHERE customer_id = 1;

-- Example 2: Fetch all order_items for a specific product
EXPLAIN ANALYZE
SELECT * FROM order_items
WHERE product_id = 1;

-- Example 3: Fetch products in a category
EXPLAIN ANALYZE
SELECT * FROM products
WHERE category = 'Electronics';

-- Example 4: Fetch customers in a region
EXPLAIN ANALYZE
SELECT * FROM customers
WHERE region = 'Central';


-- 3. Procedure: run_price_adjustment
DROP PROCEDURE IF EXISTS run_price_adjustment;

CREATE PROCEDURE run_price_adjustment()
LANGUAGE plpgsql
AS $$
DECLARE
    v_today DATE := CURRENT_DATE;
    v_already_run INT;
BEGIN
    -- Check if procedure already ran today
    SELECT COUNT(*) INTO v_already_run
    FROM price_adjustment_log
    WHERE adjustment_date = v_today;

    IF v_already_run > 0 THEN
        RAISE NOTICE 'Price adjustment already executed today. Exiting.';
        RETURN;
    END IF;

    -- Begin transactional block
    BEGIN
        -- Reduce prices by 5% for unsold products
        INSERT INTO price_adjustment_log(product_id, old_price, new_price, adjustment_date)
        SELECT p.product_id, p.price, p.price * 0.95, v_today
        FROM products p
        LEFT JOIN order_items oi ON p.product_id = oi.product_id
        WHERE oi.product_id IS NULL; -- unsold products

        -- Apply price reduction
        UPDATE products
        SET price = price * 0.95,
            last_updated = CURRENT_TIMESTAMP
        WHERE product_id IN (
            SELECT p.product_id
            FROM products p
            LEFT JOIN order_items oi ON p.product_id = oi.product_id
            WHERE oi.product_id IS NULL
        );

        -- Log DML
        INSERT INTO dml_logs(operation_type, target_table, after_data)
        SELECT 'UPDATE', 'products', row_to_json(p)::text
        FROM products p
        WHERE product_id IN (
            SELECT product_id
            FROM price_adjustment_log
            WHERE adjustment_date = v_today
        );

        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN
            ROLLBACK;
            RAISE;
    END;
END;
$$;

--4. Testing Procedure run_price_adjustment

-- Run procedure once
CALL run_price_adjustment();

-- Attempt to run again on same day (should exit)
CALL run_price_adjustment();

-- Check updated product prices
SELECT product_id, product_name, price, last_updated
FROM products
ORDER BY product_id;

-- Check price adjustment log
SELECT * FROM price_adjustment_log
ORDER BY adjustment_id;

-- Check DML logs
SELECT * FROM dml_logs
WHERE target_table = 'products'
ORDER BY log_id;

-- 5. Summary Queries / Observations

-- Unsold products (price adjusted)
SELECT p.product_id, p.product_name, p.price
FROM products p
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.product_id IS NULL;

-- Sold products (should remain unchanged)
SELECT p.product_id, p.product_name, p.price
FROM products p
JOIN order_items oi ON p.product_id = oi.product_id;