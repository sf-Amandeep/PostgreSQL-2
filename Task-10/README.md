--Mini Project: Retention & Revenue Growth Insights

Task-10 | PostgreSQL Analytics Project

This project simulates a real-world analytics request from the Product Team.
The goal is to generate insights on customer retention, revenue growth, and product performance using the existing e-commerce dataset.

This project builds on concepts learned in Task-1 → Task-9 and integrates them into a single modular reporting framework.

📂 Dataset & Schema

We’re using the same database schema from previous tasks:

Tables used:

1. customers → Customer details (customer_id, customer_name, region, etc.)
2. orders → Order-level data (order_id, order_date, customer_id, etc.)
3. order_items → Item-level details (order_item_id, order_id, product_id, quantity, price)
4. products → Product details (product_id, product_name, category)
5. discount_log → Discount amounts (order_id, discounted_amount)

--Business Objectives

The product team needs insights into:

1. Top 10 customers by total spend.
2. Retention trends → New vs. repeat customers over time.
3. Revenue breakdown by product category.
4. Drop-off detection → Customers inactive for 90+ days.
5. Best-selling product categories by month.

---Query Design & Logic
Step A — Create Reusable Reporting View

We first build a layered CTE pipeline wrapped inside a view:

Stage 1 — base_lines
Joins orders → order_items → products → customers → discount_log
Adds calculated columns:

line_revenue = quantity * price

order_discount_amount

order_month = DATE_TRUNC('month', order_date)

Stage 2 — first_order
Finds each customer’s first purchase date.

Stage 3 — enriched
Adds flags for:

is_new_in_month

is_repeat_in_month

This view (reporting_orders_enriched_vw) is used in all subsequent queries.

B1) Top 10 Customers by Spend

Goal: Identify the highest-spending customers.
Logic:

Aggregate line-level revenue → SUM(line_revenue)

Count total orders per customer

Sort by total spend, then by order count

Limit results to top 10

Business Impact:
Helps marketing & retention teams target high-value customers.

B2) Retention Trend — New vs Repeat Customers

Goal: Track monthly customer retention.
Logic:

Uses first_order info from the view.

Flags a customer as:

New → First order month = current order month.

Repeat → First order month < current order month.

Groups by order_month.

Business Impact:
Shows whether growth is driven by new customer acquisition or repeat business.

B3) Revenue Breakdown by Category

Goal: Understand monthly revenue trends by category.
Logic:

Group by DATE_TRUNC('month', order_date) and category.

Sum up line_revenue.

Business Impact:
Helps the product team identify high-performing product categories and adjust inventory.

B4) Drop-off Customers — Inactive for 90+ Days

Goal: Identify churned customers.
Logic:

Find MAX(order_date) per customer.

Compare with dataset’s latest order date.

Customers with:

No orders OR

Last order ≥ 90 days ago
are considered inactive.

Business Impact:
Supports re-engagement campaigns to win back inactive users.

B5) Best-Selling Product Categories by Month

Goal: Find top-performing categories per month.

Logic:

1. Aggregate monthly revenue per category.

2. Use RANK() OVER (PARTITION BY month ORDER BY revenue DESC) to find the top 1 category.

3. Filters only category_rank = 1.

Business Impact:
Helps inventory planners stock top-selling products at the right time.

---Optimization Techniques Used

1. Reusable reporting view → avoids repetitive joins.
2. Uses CTEs for modularity & readability.
3. Uses indexes on:
   - orders(order_date)
   - orders(customer_id)
   - order_items(product_id)
4. Simplifies revenue calculations using precomputed line_revenue.

--- Assumptions & Edge Cases

1. If a customer has no orders, they are treated as inactive.
2. Discounts come only from discount_log.
3. No overlapping orders — each order_id is unique.
4. Time comparisons assume UTC order dates.