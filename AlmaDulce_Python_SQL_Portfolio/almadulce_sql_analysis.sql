-- ============================================================================
-- AlmaDulce: Personalized Natural Skincare — SQL Business Intelligence Queries
-- Database: SQLite (almadulce.db) | Tables: customers, products, orders
-- ============================================================================

-- 1. Monthly Revenue, Completed Orders, MoM Growth & Customization Attach Rate
WITH monthly_sales AS (
    SELECT
        strftime('%Y-%m', order_date) AS year_month,
        COUNT(order_id) AS completed_orders,
        ROUND(SUM(total_amount_try), 2) AS total_revenue_try,
        ROUND(SUM(net_margin_try), 2) AS net_margin_try,
        ROUND(AVG(total_amount_try), 2) AS avg_order_value_try,
        ROUND(SUM(is_customized) * 100.0 / COUNT(order_id), 1) AS customization_rate_pct
    FROM orders
    WHERE order_status = 'Completed'
    GROUP BY 1
)
SELECT
    year_month,
    completed_orders,
    total_revenue_try,
    net_margin_try,
    avg_order_value_try,
    customization_rate_pct,
    ROUND(
        (total_revenue_try - LAG(total_revenue_try) OVER (ORDER BY year_month)) * 100.0 /
        NULLIF(LAG(total_revenue_try) OVER (ORDER BY year_month), 0),
        1
    ) AS mom_revenue_growth_pct
FROM monthly_sales
ORDER BY year_month;


-- 2. Impact of Online Skin Analysis on AOV, Repeat Purchase Rate, Return Rate & Rating
WITH cust_order_counts AS (
    SELECT
        c.customer_id,
        c.completed_skin_analysis,
        COUNT(CASE WHEN o.order_status = 'Completed' THEN 1 END) AS completed_orders
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.completed_skin_analysis
),
repeat_summary AS (
    SELECT
        completed_skin_analysis,
        ROUND(SUM(CASE WHEN completed_orders >= 2 THEN 1.0 ELSE 0.0 END) * 100.0 /
              NULLIF(SUM(CASE WHEN completed_orders >= 1 THEN 1.0 ELSE 0.0 END), 0), 1) AS repeat_customer_pct
    FROM cust_order_counts
    GROUP BY completed_skin_analysis
)
SELECT
    CASE WHEN c.completed_skin_analysis = 1 THEN 'Completed Skin Analysis' ELSE 'No Skin Analysis' END AS analysis_group,
    COUNT(o.order_id) AS total_orders,
    ROUND(AVG(CASE WHEN o.order_status = 'Completed' THEN o.total_amount_try END), 2) AS avg_order_value_try,
    ROUND(SUM(CASE WHEN o.order_status = 'Returned' THEN 1.0 ELSE 0.0 END) * 100.0 / COUNT(o.order_id), 2) AS return_rate_pct,
    ROUND(AVG(CASE WHEN o.order_status = 'Completed' THEN o.rating END), 2) AS avg_rating,
    r.repeat_customer_pct
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN repeat_summary r ON c.completed_skin_analysis = r.completed_skin_analysis
GROUP BY c.completed_skin_analysis;


-- 3. Gender x Sales Channel Performance (Revenue, AOV & Net Margin %)
SELECT
    c.gender,
    o.channel,
    COUNT(o.order_id) AS completed_orders,
    ROUND(SUM(o.total_amount_try), 2) AS total_revenue_try,
    ROUND(AVG(o.total_amount_try), 2) AS avg_order_value_try,
    ROUND(SUM(o.net_margin_try) * 100.0 / SUM(o.total_amount_try), 1) AS net_margin_pct
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'Completed'
GROUP BY c.gender, o.channel
ORDER BY total_revenue_try DESC;


-- 4. Skin Type x Product Category Demand Matrix
SELECT
    c.skin_type,
    p.category,
    COUNT(o.order_id) AS completed_orders,
    ROUND(SUM(o.total_amount_try), 2) AS total_revenue_try,
    ROUND(AVG(o.rating), 2) AS avg_rating
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status = 'Completed'
GROUP BY c.skin_type, p.category
ORDER BY completed_orders DESC;


-- 5. Top Performing SKUs Ranked by Net Margin (Window Function)
SELECT
    p.product_name,
    p.category,
    CASE WHEN p.requires_cold_chain = 1 THEN 'Yes' ELSE 'No' END AS cold_chain,
    COUNT(o.order_id) AS units_sold,
    ROUND(SUM(o.total_amount_try), 2) AS total_revenue_try,
    ROUND(SUM(o.net_margin_try), 2) AS total_net_margin_try,
    ROUND(AVG(o.rating), 2) AS avg_rating,
    RANK() OVER (ORDER BY SUM(o.net_margin_try) DESC) AS margin_rank
FROM orders o
JOIN products p ON o.product_id = p.product_id
WHERE o.order_status = 'Completed'
GROUP BY p.product_id
ORDER BY margin_rank;


-- 6. Soul Points Loyalty Impact: Member vs Non-Member Lifetime Value (LTV)
SELECT
    CASE WHEN c.soul_points_member = 1 THEN 'Soul Points Member' ELSE 'Non-Member' END AS loyalty_status,
    COUNT(DISTINCT c.customer_id) AS active_customers,
    COUNT(o.order_id) AS completed_orders,
    ROUND(COUNT(o.order_id) * 1.0 / COUNT(DISTINCT c.customer_id), 2) AS orders_per_customer,
    ROUND(SUM(o.total_amount_try) / COUNT(DISTINCT c.customer_id), 2) AS customer_ltv_try
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_status = 'Completed'
GROUP BY c.soul_points_member;
