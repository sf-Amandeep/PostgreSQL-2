
-- TASK-2: DML Operations, Logging & Testing

-- STEP 1: Create DML Logs Table

DROP TABLE IF EXISTS dml_logs;

CREATE TABLE dml_logs (
    log_id SERIAL PRIMARY KEY,
    operation_type VARCHAR(10) NOT NULL,   -- UPDATE / DELETE
    target_table VARCHAR(50) NOT NULL,
    before_data TEXT,
    after_data TEXT
);


-- STEP 2: UPDATE QUERIES

-- (A) FIX ORDER TOTALS USING ORDER_ITEMS


-- Log BEFORE order totals update
INSERT INTO dml_logs (operation_type, target_table, before_data)
SELECT 'UPDATE', 'orders', row_to_json(o)::text
FROM orders o;

-- Update total_amount based on order_items
UPDATE orders o
SET total_amount = (
    SELECT COALESCE(SUM(oi.price * oi.quantity), 0)
    FROM order_items oi
    WHERE oi.order_id = o.order_id
);

-- Log AFTER order totals update
INSERT INTO dml_logs (operation_type, target_table, after_data)
SELECT 'UPDATE', 'orders', row_to_json(o)::text
FROM orders o;


-- (B) CHANGE EMAIL DOMAINS (@example.com → @newdomain.com)


-- Log BEFORE email update
INSERT INTO dml_logs (operation_type, target_table, before_data)
SELECT 'UPDATE', 'customers', row_to_json(c)::text
FROM customers c;

-- Update customer email domain
UPDATE customers
SET email = REGEXP_REPLACE(email, '@example\\.com$', '@newdomain.com');

-- Log AFTER email update
INSERT INTO dml_logs (operation_type, target_table, after_data)
SELECT 'UPDATE', 'customers', row_to_json(c)::text
FROM customers c;


-- STEP 3: DELETE CUSTOMERS WITH NO ORDERS

-- Log BEFORE deleting customers without orders
INSERT INTO dml_logs (operation_type, target_table, before_data)
SELECT 'DELETE', 'customers', row_to_json(c)::text
FROM customers c
WHERE customer_id NOT IN (SELECT DISTINCT customer_id FROM orders);

-- Delete customers without any orders
DELETE FROM customers
WHERE customer_id NOT IN (SELECT DISTINCT customer_id FROM orders);


-- STEP 4: ADD last_updated COLUMN TO PRODUCTS

-- Add column only if it does not exist
ALTER TABLE products
ADD COLUMN IF NOT EXISTS last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP;

-- Update last_updated for all products
UPDATE products
SET last_updated = CURRENT_TIMESTAMP;

-- Log AFTER products update
INSERT INTO dml_logs (operation_type, target_table, after_data)
SELECT 'UPDATE', 'products', row_to_json(p)::text
FROM products p;


-- STEP 5: TEST IMPACT ON RELATED TABLES

-- A) Verify updated order totals
SELECT order_id, total_amount
FROM orders
ORDER BY order_id;

-- B) Verify updated customer emails
SELECT customer_id, customer_name, email
FROM customers
ORDER BY customer_id;

-- C) Check deleted customers
SELECT * FROM customers;

-- D) Verify products with last_updated column
SELECT product_id, product_name, price, last_updated
FROM products
ORDER BY product_id;

-- E) Check DML logs
SELECT * FROM dml_logs ORDER BY log_id;