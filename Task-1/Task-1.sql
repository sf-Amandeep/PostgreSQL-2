DROP TABLE IF EXISTS price_adjustment_log CASCADE;
DROP TABLE IF EXISTS discount_log CASCADE;
DROP TABLE IF EXISTS order_items CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS customers CASCADE;

-- 1. Customers Table
CREATE TABLE customers (
    customer_id SERIAL PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    region VARCHAR(50) NOT NULL
);

-- 2. Products Table
CREATE TABLE products (
    product_id SERIAL PRIMARY KEY,
    product_name VARCHAR(100) NOT NULL,
    category VARCHAR(50) NOT NULL,
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0)
);

-- 3. Orders Table
CREATE TABLE orders (
    order_id SERIAL PRIMARY KEY,
    customer_id INT NOT NULL,
    order_date DATE NOT NULL,
    total_amount NUMERIC(10,2) DEFAULT 0 CHECK (total_amount >= 0),
    CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
        ON DELETE CASCADE
);

-- 4. Order Items Table
CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    CONSTRAINT fk_order FOREIGN KEY (order_id)
        REFERENCES orders(order_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_product FOREIGN KEY (product_id)
        REFERENCES products(product_id)
        ON DELETE RESTRICT
);

-- 5. Discount Log Table
CREATE TABLE discount_log (
    discount_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL,
    discount_percent NUMERIC(5,2) NOT NULL CHECK (discount_percent BETWEEN 0 AND 100),
    discounted_amount NUMERIC(10,2) NOT NULL CHECK (discounted_amount >= 0),
    CONSTRAINT fk_discount_order FOREIGN KEY (order_id)
        REFERENCES orders(order_id)
        ON DELETE CASCADE
);

-- 6. Price Adjustment Log Table
CREATE TABLE price_adjustment_log (
    adjustment_id SERIAL PRIMARY KEY,
    product_id INT NOT NULL,
    old_price NUMERIC(10,2) NOT NULL CHECK (old_price >= 0),
    new_price NUMERIC(10,2) NOT NULL CHECK (new_price >= 0),
    adjustment_date DATE DEFAULT CURRENT_DATE,
    CONSTRAINT fk_price_product FOREIGN KEY (product_id)
        REFERENCES products(product_id)
        ON DELETE CASCADE
);

-- -------------------------------------------------------------
-- STEP 3: Insert Sample Data
-- -------------------------------------------------------------

-- Insert 10 Customers
INSERT INTO customers (customer_name, email, region) VALUES
('Aman Gupta', 'aman@example.com', 'North'),
('Ravi Kumar', 'ravi@example.com', 'South'),
('Priya Sharma', 'priya@example.com', 'East'),
('Neha Verma', 'neha@example.com', 'West'),
('Karan Singh', 'karan@example.com', 'North'),
('Meena Yadav', 'meena@example.com', 'East'),
('Rohit Jain', 'rohit@example.com', 'South'),
('Sneha Kapoor', 'sneha@example.com', 'West'),
('Arjun Malhotra', 'arjun@example.com', 'North'),
('Pooja Nair', 'pooja@example.com', 'South');

-- Insert 10 Products (3 Categories)
INSERT INTO products (product_name, category, price) VALUES
('iPhone 14', 'Electronics', 70000),
('Samsung Galaxy S23', 'Electronics', 65000),
('Dell Laptop', 'Electronics', 55000),
('Wooden Table', 'Furniture', 8000),
('Sofa Set', 'Furniture', 25000),
('Dining Chair', 'Furniture', 5000),
('Nike Sneakers', 'Clothing', 4500),
('Adidas Jacket', 'Clothing', 6000),
('Levi''s Jeans', 'Clothing', 3500),
('Puma T-Shirt', 'Clothing', 2000);

-- Insert 20 Orders
INSERT INTO orders (customer_id, order_date, total_amount) VALUES
(1, '2025-08-01', 70000),
(2, '2025-08-01', 65000),
(3, '2025-08-02', 4500),
(4, '2025-08-02', 25000),
(5, '2025-08-03', 2000),
(6, '2025-08-03', 8000),
(7, '2025-08-04', 3500),
(8, '2025-08-04', 55000),
(9, '2025-08-05', 6000),
(10, '2025-08-05', 5000),
(1, '2025-08-06', 8000),
(2, '2025-08-06', 4500),
(3, '2025-08-07', 70000),
(4, '2025-08-07', 65000),
(5, '2025-08-08', 55000),
(6, '2025-08-08', 3500),
(7, '2025-08-09', 2000),
(8, '2025-08-09', 6000),
(9, '2025-08-10', 25000),
(10, '2025-08-10', 5000);

-- Insert 20 Order Items (Linked Properly)
INSERT INTO order_items (order_id, product_id, quantity, price) VALUES
(1, 1, 1, 70000),
(2, 2, 1, 65000),
(3, 7, 1, 4500),
(4, 5, 1, 25000),
(5, 10, 1, 2000),
(6, 4, 1, 8000),
(7, 9, 1, 3500),
(8, 3, 1, 55000),
(9, 8, 1, 6000),
(10, 6, 1, 5000),
(11, 4, 1, 8000),
(12, 7, 1, 4500),
(13, 1, 1, 70000),
(14, 2, 1, 65000),
(15, 3, 1, 55000),
(16, 9, 1, 3500),
(17, 10, 1, 2000),
(18, 8, 1, 6000),
(19, 5, 1, 25000),
(20, 6, 1, 5000);

-- Insert Data into Discount Log
INSERT INTO discount_log (order_id, discount_percent, discounted_amount) VALUES
(1, 10.00, 7000.00),
(4, 5.00, 1250.00),
(8, 15.00, 8250.00),
(13, 20.00, 14000.00),
(19, 10.00, 2500.00);

-- Insert Data into Price Adjustment Log
INSERT INTO price_adjustment_log (product_id, old_price, new_price, adjustment_date) VALUES
(1, 70000, 68000, '2025-08-05'),
(2, 65000, 62000, '2025-08-06'),
(3, 55000, 58000, '2025-08-07'),
(7, 4500, 5000, '2025-08-08'),
(10, 2000, 1800, '2025-08-09');

-- -------------------------------------------------------------
-- STEP 4: Verification Queries
-- -------------------------------------------------------------

-- 1. Check Customers
SELECT * FROM customers;

-- 2. Check Products
SELECT * FROM products;

-- 3. Check Orders with Customer Names
SELECT o.order_id, c.customer_name, o.total_amount, o.order_date
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id;

-- 4. Check Order Items with Products
SELECT oi.order_item_id, o.order_id, p.product_name, oi.quantity, oi.price
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN products p ON oi.product_id = p.product_id;

-- 5. Check Discounts Applied
SELECT d.discount_id, o.order_id, c.customer_name, d.discount_percent, d.discounted_amount
FROM discount_log d
JOIN orders o ON d.order_id = o.order_id
JOIN customers c ON o.customer_id = c.customer_id;

-- 6. Check Price Adjustments
SELECT pa.adjustment_id, p.product_name, pa.old_price, pa.new_price, pa.adjustment_date
FROM price_adjustment_log pa
JOIN products p ON pa.product_id = p.product_id;
