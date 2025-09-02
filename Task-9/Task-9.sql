/* 
   Task-9: Advanced Aggregations & Grouping Sets
   

/* 
   1) Monthly sales grouped by region and customer_name
   - Uses line-level revenue = oi.quantity * oi.price
   */
SELECT
    DATE_TRUNC('month', o.order_date) AS sales_month,
    c.region,
    c.customer_name,
    SUM(oi.quantity * oi.price) AS total_sales
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY
    DATE_TRUNC('month', o.order_date),
    c.region,
    c.customer_name
ORDER BY
    sales_month,
    c.region,
    c.customer_name;



-- 2) Count customers by spend bucket (<100, 100-500, 500+)
-- - Compute total_spent per customer from order_items (safe against schema)
-- - Include customers with zero spend using LEFT JOIN

SELECT
    spend_bucket,
    COUNT(*) AS customer_count
FROM (
    SELECT
        c.customer_id,
        COALESCE(SUM(oi.quantity * oi.price), 0) AS total_spent
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    LEFT JOIN order_items oi ON o.order_id = oi.order_id
    GROUP BY c.customer_id
) AS customer_totals
CROSS JOIN LATERAL (
    SELECT
        CASE
            WHEN total_spent < 100 THEN '<100'
            WHEN total_spent BETWEEN 100 AND 500 THEN '100-500'
            ELSE '500+'
        END AS spend_bucket
) AS bucket
GROUP BY spend_bucket
ORDER BY
    CASE spend_bucket WHEN '<100' THEN 1 WHEN '100-500' THEN 2 ELSE 3 END;



-- 3) For each category, show avg price of discounted vs non-discounted products
--    Definition used:
--      - A product is considered "discounted" if it appears in price_adjustment_log.
--      - For discounted products we use the latest new_price (per product) as the
--        representative discounted price; for non-discounted we use products.price.
--    Implementation: first derive latest_new_price per product, then aggregate by category.

WITH product_price_info AS (
    SELECT
        p.product_id,
        p.category,
        p.price AS original_price,
        -- latest_new_price (NULL if never adjusted)
        (
            SELECT pal.new_price
            FROM price_adjustment_log pal
            WHERE pal.product_id = p.product_id
            ORDER BY pal.adjustment_date DESC, pal.adjustment_id DESC
            LIMIT 1
        ) AS latest_new_price
    FROM products p
)
SELECT
    ppi.category,
    ROUND(AVG(CASE WHEN ppi.latest_new_price IS NOT NULL THEN ppi.latest_new_price END), 2) AS avg_discounted_price,
    ROUND(AVG(CASE WHEN ppi.latest_new_price IS NULL THEN ppi.original_price END), 2)     AS avg_non_discounted_price,
    COUNT(*) AS products_in_category
FROM product_price_info ppi
GROUP BY ppi.category
ORDER BY ppi.category;



-- 4) BONUS: Regional + total sales using GROUPING SETS
--    - Returns region + month rows, region totals, and grand total

SELECT
    CASE WHEN GROUPING(c.region) = 1 THEN 'ALL_REGIONS' ELSE c.region END AS region_or_all,
    CASE WHEN GROUPING(DATE_TRUNC('month', o.order_date)) = 1 THEN NULL
         ELSE DATE_TRUNC('month', o.order_date) END AS sales_month,
    SUM(oi.quantity * oi.price) AS total_sales,
    GROUPING(c.region) AS grp_region_flag,
    GROUPING(DATE_TRUNC('month', o.order_date)) AS grp_month_flag
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
GROUP BY GROUPING SETS (
    (c.region, DATE_TRUNC('month', o.order_date)),  -- region + month
    (c.region),                                     -- region totals
    ()                                              -- grand total
)
ORDER BY
    region_or_all NULLS LAST,
    sales_month NULLS LAST;
