-- TASK-3: STORED PROCEDURES & FUNCTION

---Drop existing procedures and functions (if any)
DROP PROCEDURE IF EXISTS apply_discount;
DROP PROCEDURE IF EXISTS update_customer_region;
DROP FUNCTION IF EXISTS get_customer_summary;


-- 1. Procedure: apply_discount
CREATE PROCEDURE apply_discount(
    p_category VARCHAR,
    p_discount_percent NUMERIC(5,2)
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Log price changes in price_adjustment_log
    INSERT INTO price_adjustment_log (product_id, old_price, new_price, adjustment_date)
    SELECT product_id, price, price * (1 - p_discount_percent/100), CURRENT_DATE
    FROM products
    WHERE category = p_category;

    -- Apply discount to products
    UPDATE products
    SET price = price * (1 - p_discount_percent/100),
        last_updated = CURRENT_TIMESTAMP
    WHERE category = p_category;

    -- Log update to DML table
    INSERT INTO dml_logs (operation_type, target_table, after_data)
    SELECT 'UPDATE', 'products', row_to_json(p)::text
    FROM products p
    WHERE category = p_category;
END;
$$;


-- 2. Procedure: update_customer_region
CREATE PROCEDURE update_customer_region(
    p_old_region VARCHAR,
    p_new_region VARCHAR
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Log BEFORE update
    INSERT INTO dml_logs (operation_type, target_table, before_data)
    SELECT 'UPDATE', 'customers', row_to_json(c)::text
    FROM customers c
    WHERE region = p_old_region;

    -- Update region
    UPDATE customers
    SET region = p_new_region
    WHERE region = p_old_region;

    -- Log AFTER update
    INSERT INTO dml_logs (operation_type, target_table, after_data)
    SELECT 'UPDATE', 'customers', row_to_json(c)::text
    FROM customers c
    WHERE region = p_new_region;
END;
$$;


-- 3. Function: get_customer_summary
CREATE FUNCTION get_customer_summary(p_customer_id INT)
RETURNS TABLE(
    customer_name VARCHAR,
    total_orders BIGINT,
    total_amount NUMERIC(10,2),
    total_discount NUMERIC(10,2)
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        c.customer_name,
        COUNT(o.order_id) AS total_orders,  -- bigint matches return type
        COALESCE(SUM(o.total_amount),0) AS total_amount,
        COALESCE(SUM(d.discounted_amount),0) AS total_discount
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    LEFT JOIN discount_log d ON o.order_id = d.order_id
    WHERE c.customer_id = p_customer_id
    GROUP BY c.customer_name;
END;
$$;


-- 4. Testing Procedures and Function

-- A) Apply 10% discount to Electronics
CALL apply_discount('Electronics', 10);

-- B) Apply 5% discount to Furniture
CALL apply_discount('Furniture', 5);

-- C) Update customer region from 'North' → 'Central'
CALL update_customer_region('North', 'Central');

-- D) Update customer region from 'East' → 'Central'
CALL update_customer_region('East', 'Central');

-- E) Get summary for customer_id = 1
SELECT * FROM get_customer_summary(1);

-- F) Get summary for customer_id = 3
SELECT * FROM get_customer_summary(3);


-- 5. Verification Queries

-- Check updated product prices
SELECT product_id, product_name, category, price, last_updated
FROM products
ORDER BY product_id;

-- Check updated customer regions
SELECT customer_id, customer_name, region
FROM customers
ORDER BY customer_id;

-- Check DML logs
SELECT * FROM dml_logs ORDER BY log_id;

-- Check price adjustment log
SELECT * FROM price_adjustment_log ORDER BY adjustment_id;