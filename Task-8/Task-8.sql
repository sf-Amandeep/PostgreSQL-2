/* 

TASK-8: Advanced Joins & Multi-Join Queries
Schema used from Task-1..7 (no changes).
Tables: customers, orders, order_items, products
Key columns:
  order_items(price, quantity), products(category, product_name),
  orders(order_id, customer_id, order_date), customers(customer_id, ...)

*/

/* 
Quick JOIN recap
- INNER JOIN: only matching rows.
- LEFT JOIN: all rows from left + matches from right.
- Anti-join pattern: LEFT JOIN ... WHERE right.col IS NULL.
- DISTINCT: remove duplicates created by many-to-many joins.
*/


/*
1) Join orders → order_items → products → customers
   (4-table inner join, shows line-level detail)
*/
SELECT 
    c.customer_id,
    c.customer_name,
    o.order_id,
    o.order_date,
    p.product_name,
    p.category,
    oi.quantity,
    oi.price,                              -- unit price captured on the line
    (oi.quantity * oi.price) AS total_price
FROM customers c
JOIN orders o       ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id     = oi.order_id
JOIN products p     ON oi.product_id  = p.product_id
ORDER BY c.customer_id, o.order_id, p.product_name;


/* 
2) Customers who’ve NEVER ordered any product in 
   category 'Electronics' (anti-join)
   - Use a LEFT JOIN against the set of Electronics buyers
   - WHERE eb.customer_id IS NULL keeps only non-buyers
 */
WITH electronics_buyers AS (
  SELECT DISTINCT o.customer_id
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  WHERE p.category = 'Electronics'
)
SELECT 
  c.customer_id,
  c.customer_name,
  c.email,
  c.region
FROM customers c
LEFT JOIN electronics_buyers eb
  ON eb.customer_id = c.customer_id
WHERE eb.customer_id IS NULL
ORDER BY c.customer_id;


/*
3) Top 5 product categories by total order amount,
   along with customer names (multi-join + aggregate)
   - Revenue per (category, customer)
   - Then top 5 rows by revenue
*/
SELECT 
    p.category,
    c.customer_name,
    SUM(oi.quantity * oi.price) AS total_revenue
FROM orders o
JOIN customers c  ON c.customer_id  = o.customer_id
JOIN order_items oi ON oi.order_id  = o.order_id
JOIN products p   ON p.product_id   = oi.product_id
GROUP BY p.category, c.customer_name
ORDER BY total_revenue DESC
LIMIT 5;


/*
4) DISTINCT usage to filter duplicates created by joins
   - If a customer buys multiple items in a category,
     their name repeats; DISTINCT collapses duplicates.
   - Example: unique customers who bought 'Electronics'
 */
SELECT DISTINCT
    c.customer_id,
    c.customer_name
FROM customers c
JOIN orders o       ON c.customer_id = o.customer_id
JOIN order_items oi ON o.order_id    = oi.order_id
JOIN products p     ON oi.product_id = p.product_id
WHERE p.category = 'Electronics'
ORDER BY c.customer_id, c.customer_name;