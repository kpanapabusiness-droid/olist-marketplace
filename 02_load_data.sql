-- ============================================================
-- OLIST MARKETPLACE  |  02 - LOAD DATA
-- Run AFTER 01_create_tables.sql, in the same Query Tool.
-- Loads all nine CSVs, then prints row counts to verify the load.
--
-- IF A COPY LINE ERRORS WITH "could not open file ... Permission denied":
--   The PostgreSQL service account can't read your Documents folder.
--   Easiest fix: make a folder C:\olist_data, move the nine CSVs there,
--   then Find & Replace the folder path below with  C:/olist_data/
--   and re-run. (Keeping raw CSVs out of the repo folder is tidier anyway.)
--   Alternative: use pgAdmin's right-click > Import/Export Data wizard
--   per table (no permission issues, but nine manual imports).
-- ============================================================

COPY customers
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_customers_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY geolocation
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_geolocation_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY order_items
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_order_items_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY order_payments
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_order_payments_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY order_reviews
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_order_reviews_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY orders
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_orders_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY products
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_products_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY sellers
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/olist_sellers_dataset.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

COPY product_category_name_translation
FROM 'C:/Users/panap/Documents/Data Analyst Projects/olist-marketplace/product_category_name_translation.csv'
WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- ============================================================
-- VERIFY THE LOAD
-- The right-hand numbers are the expected counts. Yours should be
-- within a row or two (they're the standard Olist figures).
-- ============================================================
SELECT 'customers'                         AS table_name, COUNT(*) AS rows FROM customers
UNION ALL SELECT 'geolocation',                COUNT(*) FROM geolocation
UNION ALL SELECT 'order_items',                COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments',             COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',              COUNT(*) FROM order_reviews
UNION ALL SELECT 'orders',                     COUNT(*) FROM orders
UNION ALL SELECT 'products',                   COUNT(*) FROM products
UNION ALL SELECT 'sellers',                    COUNT(*) FROM sellers
UNION ALL SELECT 'product_category_name_translation', COUNT(*) FROM product_category_name_translation
ORDER BY table_name;

-- Expected:
--   customers                          99441
--   geolocation                      1000163
--   order_items                       112650
--   order_payments                    103886
--   order_reviews                      99224
--   orders                             99441
--   products                           32951
--   sellers                             3095
--   product_category_name_translation     71
