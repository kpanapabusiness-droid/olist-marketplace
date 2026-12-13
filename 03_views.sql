-- =============================================
-- 03_views.sql
-- Analytical views for the Olist Power BI dashboard
-- Guardrails: delivered only | Jan 2017–Aug 2018 | revenue = SUM(price)
-- Answer key: total revenue = 13,181,027.13
-- Answer key: delivered orders in window = 96,203
-- =============================================

-- Drop all views first, dependents before the views they depend on
DROP VIEW IF EXISTS vw_reviews_vs_delivery;    -- depends on Table 4
DROP VIEW IF EXISTS vw_delivery_performance;
DROP VIEW IF EXISTS vw_state_revenue;
DROP VIEW IF EXISTS vw_category_performance;
DROP VIEW IF EXISTS vw_monthly_revenue;

-- Table 1: monthly revenue + month-on-month growth
-- Amended 13 Nov: yr/mth cast to int (EXTRACT returns a decimal), real month_start date
-- added for the Power BI Date relationship, and an order count added.
-- COUNT(DISTINCT) because the join to order_items is item grain, not order grain.
CREATE VIEW vw_monthly_revenue AS
WITH monthly_revenue AS (
    SELECT
        EXTRACT(YEAR  FROM o.order_purchase_timestamp)::int AS yr,
        EXTRACT(MONTH FROM o.order_purchase_timestamp)::int AS mth,
        DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month_start,
        SUM(oi.price) AS revenue,
        COUNT(DISTINCT o.order_id) AS orders
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
    GROUP BY yr, mth, month_start
)
SELECT
    yr,
    mth,
    month_start,
    revenue,
    orders,
    revenue - LAG(revenue) OVER (ORDER BY month_start) AS mom_change,
    ROUND(
        100.0 * (revenue - LAG(revenue) OVER (ORDER BY month_start))
        / NULLIF(LAG(revenue) OVER (ORDER BY month_start), 0)
    , 1) AS mom_pct
FROM monthly_revenue;


-- Table 2: category revenue + YTD growth (Jan–Aug 2018 vs Jan–Aug 2017)
CREATE VIEW vw_category_performance AS

WITH grouped_category AS (
SELECT 
	COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category_name, 
	SUM(CASE WHEN o.order_purchase_timestamp < '2017-09-01' THEN oi.price ELSE 0 END) AS rev_2017,
	SUM(CASE WHEN o.order_purchase_timestamp >= '2018-01-01' THEN oi.price ELSE 0 END) AS rev_2018,
	SUM(oi.price) AS total_revenue
FROM products p
JOIN order_items oi ON  p.product_id = oi.product_id
JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN product_category_name_translation ct ON p.product_category_name = ct.product_category_name
WHERE o.order_purchase_timestamp >= '2017-01-01'
AND o.order_purchase_timestamp < '2018-09-01'
AND o.order_status = 'delivered'
GROUP BY category_name
)

SELECT category_name, rev_2017, rev_2018, 
	(rev_2018 - rev_2017) AS yoy_change,
	ROUND(100.0 * (rev_2018 - rev_2017) / NULLIF(rev_2017, 0), 1) AS yoy_pct,
	total_revenue
FROM grouped_category;

-- Table 3: State revenue + revenue % by state
CREATE VIEW vw_state_revenue AS

WITH revenue_by_state AS (
SELECT c.customer_state, SUM(oi.price) AS revenue, COUNT(DISTINCT o.order_id) AS orders
	FROM orders o
	JOIN order_items oi ON o.order_id = oi.order_id
	JOIN customers c ON o.customer_id = c.customer_id
		WHERE o.order_purchase_timestamp >= '2017-01-01'
		AND o.order_purchase_timestamp < '2018-09-01'
		AND o.order_status = 'delivered'

		GROUP BY c.customer_state
	
)

SELECT 	customer_state, revenue, orders,
	ROUND(100.00 * revenue / SUM(revenue) OVER (), 1) AS state_revenue_pct
	FROM revenue_by_state;


-- Table 4: delivery performance (one row per order)
CREATE VIEW vw_delivery_performance AS

SELECT order_id, 
		order_purchase_timestamp::date AS purchase_date,
		order_delivered_customer_date::date - order_purchase_timestamp::date AS delivery_days, 
		order_delivered_customer_date::date - order_estimated_delivery_date::date AS days_vs_estimate, 
		CASE WHEN order_delivered_customer_date::date <= order_estimated_delivery_date::date THEN 1 ELSE 0 END AS is_on_time
	FROM ORDERS
		WHERE order_purchase_timestamp >= '2017-01-01'
		AND order_purchase_timestamp < '2018-09-01'
		AND order_status = 'delivered'
		AND order_delivered_customer_date IS NOT NULL;


   -- Table 5: review score by delivery lateness (one row per bucket)
   CREATE VIEW vw_reviews_vs_delivery AS
   
 WITH order_scores AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM order_reviews
    GROUP BY order_id
)
SELECT
    CASE
        WHEN d.days_vs_estimate < 0  THEN 'Early'
        WHEN d.days_vs_estimate = 0  THEN 'On the day'
        WHEN d.days_vs_estimate <= 3 THEN '1-3 days late'
        WHEN d.days_vs_estimate <= 7 THEN '4-7 days late'
        ELSE '8+ days late'
    END AS delivery_bucket,
    CASE
        WHEN d.days_vs_estimate < 0  THEN 1
        WHEN d.days_vs_estimate = 0  THEN 2
        WHEN d.days_vs_estimate <= 3 THEN 3
        WHEN d.days_vs_estimate <= 7 THEN 4
        ELSE 5
    END AS bucket_order,
    COUNT(*) AS orders,
    ROUND(AVG(s.review_score), 2) AS avg_review_score
FROM vw_delivery_performance d
JOIN order_scores s ON s.order_id = d.order_id
GROUP BY delivery_bucket, bucket_order;