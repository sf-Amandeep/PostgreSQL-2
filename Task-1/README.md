# PostgreSQL Project - Task 1: Database Schema Setup

## **Overview**
This task sets up the initial database schema for a retail system.  
It creates all the required tables, relationships, and inserts **sample data** for testing and analytics purposes.

The schema includes six main tables:

- **customers**
- **products**
- **orders**
- **order_items**
- **price_adjustment_log**
- **discount_log**

This setup forms the foundation for future tasks involving **queries, analytics, and data processing**.

---

## **Schema Design**

### **1. customers**
Stores customer details.

| Column Name    | Data Type      | Constraints               | Description             |
|---------------|---------------|--------------------------|------------------------|
| customer_id   | SERIAL        | PRIMARY KEY              | Unique ID for customer |
| customer_name | VARCHAR(100)  | NOT NULL                 | Name of the customer   |
| email         | VARCHAR(150)  | UNIQUE, NOT NULL         | Customer email address |
| region        | VARCHAR(50)   | NOT NULL                 | Customer's region      |

---

### **2. products**
Stores product information.

| Column Name   | Data Type      | Constraints               | Description          |
|--------------|---------------|--------------------------|---------------------|
| product_id   | SERIAL        | PRIMARY KEY              | Unique ID for product |
| product_name | VARCHAR(100)  | NOT NULL                 | Name of the product  |
| price        | NUMERIC(10,2) | NOT NULL                | Product price       |
| stock_qty    | INT           | DEFAULT 0                | Available stock     |
| last_updated | TIMESTAMP     | DEFAULT NOW()            | Last update time    |

---

### **3. orders**
Stores order-related information.

| Column Name | Data Type      | Constraints             | Description           |
|------------|---------------|----------------------|----------------------|
| order_id   | SERIAL        | PRIMARY KEY          | Unique ID for order  |
| customer_id| INT          | FOREIGN KEY → customers(customer_id) | Customer placing order |
| order_date | DATE         | DEFAULT CURRENT_DATE | Order date          |
| total_amount | NUMERIC(10,2) | DEFAULT 0           | Total order value   |

---

### **4. order_items**
Stores individual items in each order.

| Column Name | Data Type      | Constraints               | Description        |
|------------|---------------|-------------------------|-------------------|
| order_item_id | SERIAL    | PRIMARY KEY            | Unique item ID    |
| order_id   | INT          | FOREIGN KEY → orders(order_id) | Linked order    |
| product_id | INT          | FOREIGN KEY → products(product_id) | Ordered product |
| quantity   | INT          | NOT NULL               | Quantity ordered |
| unit_price | NUMERIC(10,2) | NOT NULL              | Price per unit   |

---

### **5. price_adjustment_log**
Logs all price changes for products.

| Column Name   | Data Type      | Description              |
|--------------|---------------|------------------------|
| log_id       | SERIAL        | PRIMARY KEY            |
| product_id   | INT          | Product whose price was updated |
| old_price    | NUMERIC(10,2) | Price before update    |
| new_price    | NUMERIC(10,2) | Price after update     |
| updated_at   | TIMESTAMP     | Time of change         |

---

### **6. discount_log**
Tracks discounts applied to orders.

| Column Name   | Data Type      | Description               |
|--------------|---------------|-------------------------|
| log_id       | SERIAL        | PRIMARY KEY             |
| order_id     | INT          | Order where discount applied |
| discount_amt | NUMERIC(10,2) | Discount applied        |
| applied_at   | TIMESTAMP     | When discount applied   |

---

## **Sample Data Inserted**

### **customers**
| customer_id | customer_name   | email                 | region    |
|------------|----------------|----------------------|-----------|
| 1          | John Smith     | john@example.com     | North     |
| 2          | Sarah Johnson  | sarah@example.com    | South     |
| 3          | David Miller   | david@example.com    | East      |
| 4          | Emma Brown     | emma@example.com     | West      |

---

### **products**
| product_id | product_name | price   | stock_qty |
|-----------|--------------|---------|-----------|
| 1         | Laptop       | 750.00  | 50        |
| 2         | Smartphone   | 550.00  | 80        |
| 3         | Headphones   | 80.00   | 100       |
| 4         | Keyboard     | 40.00   | 120       |
| 5         | Monitor      | 180.00  | 60        |

---

### **orders**
| order_id | customer_id | order_date  | total_amount |
|---------|------------|------------|-------------|
| 1       | 1          | 2025-08-01 | 1330.00     |
| 2       | 2          | 2025-08-02 | 870.00      |
| 3       | 3          | 2025-08-05 | 220.00      |
| 4       | 1          | 2025-08-07 | 750.00      |

---

### **order_items**
| order_item_id | order_id | product_id | quantity | unit_price |
|--------------|---------|-----------|---------|-----------|
| 1           | 1       | 1         | 1       | 750.00    |
| 2           | 1       | 3         | 2       | 80.00     |
| 3           | 1       | 4         | 1       | 40.00     |
| 4           | 2       | 2         | 1       | 550.00    |
| 5           | 2       | 5         | 1       | 180.00    |
| 6           | 3       | 3         | 2       | 80.00     |
| 7           | 4       | 1         | 1       | 750.00    |


