-- Check all available tables
SELECT
table_name
FROM information_schema.tables
WHERE table_schema = 'public'
AND table_type = 'BASE TABLE'
ORDER BY table_name;
-- Understand the columns and data types
SELECT
table_name,
column_name,
data_type
FROM information_schema.columns
WHERE table_schema = 'public'
ORDER BY table_name, ordinal_position;
-- Check the number of records in each table
SELECT 'orders' AS table_name, COUNT(*) AS total_rows
FROM olist_orders_dataset
UNION ALL
SELECT 'customers', COUNT(*)
FROM olist_customers_dataset
UNION ALL
SELECT 'order_items', COUNT(*)
FROM olist_order_items_dataset
UNION ALL
SELECT 'payments', COUNT(*)
FROM olist_order_payments_dataset
UNION ALL
SELECT 'reviews', COUNT(*)
FROM olist_order_reviews_dataset
UNION ALL
SELECT 'products', COUNT(*)
FROM olist_products_dataset
UNION ALL
SELECT 'sellers', COUNT(*)
FROM olist_sellers_dataset
UNION ALL
SELECT 'geolocation', COUNT(*)
FROM olist_geolocation_dataset
UNION ALL
SELECT 'category_translation', COUNT(*)
FROM product_category_name_translation;
-- Check actual unique customers
SELECT
COUNT(*) AS customer_records,
COUNT(DISTINCT customer_id) AS unique_customer_ids,
COUNT(DISTINCT customer_unique_id) AS actual_unique_customers
FROM olist_customers_dataset;
-- Check missing values in important columns
SELECT
COUNT(*) AS total_rows,
COUNT(*) FILTER (WHERE order_id IS NULL) AS missing_order_id,
COUNT(*) FILTER (WHERE customer_id IS NULL) AS missing_customer_id,
COUNT(*) FILTER (WHERE order_status IS NULL) AS missing_order_status,
COUNT(*) FILTER (WHERE order_purchase_timestamp IS NULL) AS
missing_purchase_date,
COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL) AS
missing_delivery_date
FROM olist_orders_dataset;


SELECT
COUNT(*) AS total_rows,
COUNT(*) FILTER (WHERE product_id IS NULL) AS missing_product_id,
COUNT(*) FILTER (WHERE seller_id IS NULL) AS missing_seller_id,
COUNT(*) FILTER (WHERE price IS NULL) AS missing_price,
COUNT(*) FILTER (WHERE freight_value IS NULL) AS missing_freight
FROM olist_order_items_dataset;
-- check order status distribution
SELECT
order_status,
COUNT(*) AS total_orders,
ROUND(
COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
2
) AS percentage
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY total_orders DESC;
-- validate delivery timestamps
SELECT
COUNT(*) AS invalid_delivery_records
FROM olist_orders_dataset
WHERE order_delivered_customer_date
< order_delivered_carrier_date
OR order_delivered_carrier_date
< order_purchase_timestamp;
-- Identify duplicate primary-key-like records
SELECT
order_id,
COUNT(*) AS record_count
FROM olist_orders_dataset
GROUP BY order_id
HAVING COUNT(*) > 1;


SELECT
customer_id,
COUNT(*) AS record_count
FROM olist_customers_dataset
GROUP BY customer_id
HAVING COUNT(*) > 1;


SELECT
product_id,
COUNT(*) AS record_count
FROM olist_products_dataset
GROUP BY product_id
HAVING COUNT(*) > 1;


SELECT
seller_id,
COUNT(*) AS record_count
FROM olist_sellers_dataset
GROUP BY seller_id
HAVING COUNT(*) > 1;

-- Check invalid business values
-- Negative or zero product prices and negative freight.
SELECT *
FROM olist_order_items_dataset
WHERE price <= 0
OR freight_value < 0;
-- Review scores should be between 1 and 5.
SELECT *
FROM olist_order_reviews_dataset
WHERE review_score NOT BETWEEN 1 AND 5
OR review_score IS NULL;
-- Create order-level summary view
CREATE OR REPLACE VIEW vw_order_summary AS

WITH item_summary AS (
    SELECT
        order_id,
        COUNT(*) AS total_items,
        COUNT(DISTINCT product_id) AS unique_products,
        COUNT(DISTINCT seller_id) AS unique_sellers,
        SUM(price) AS item_revenue,
        SUM(freight_value) AS total_freight
    FROM olist_order_items_dataset
    GROUP BY order_id
),

payment_summary AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment,
        COUNT(*) AS payment_records,
        STRING_AGG(
            DISTINCT payment_type, ', ' ORDER BY payment_type
        ) AS payment_methods
    FROM olist_order_payments_dataset
    GROUP BY order_id
),

review_summary AS (
    SELECT
        order_id,
        AVG(review_score) AS avg_review_score,
        COUNT(*) AS total_reviews
    FROM olist_order_reviews_dataset
    GROUP BY order_id
)

SELECT
    o.order_id,
    o.customer_id,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    i.total_items,
    i.unique_products,
    i.unique_sellers,
    i.item_revenue,
    i.total_freight,

    p.total_payment,
    p.payment_records,
    p.payment_methods,

    r.avg_review_score,
    r.total_reviews

FROM olist_orders_dataset o

LEFT JOIN item_summary i
    ON o.order_id = i.order_id

LEFT JOIN payment_summary p
    ON o.order_id = p.order_id

LEFT JOIN review_summary r
    ON o.order_id = r.order_id;
-- check views
SELECT *
FROM vw_order_summary
LIMIT 10;
-- Validate row count and data grain
SELECT
COUNT(*) AS total_rows,
COUNT(DISTINCT order_id) AS unique_orders
FROM vw_order_summary;

-- Create a view with one row per order item
CREATE OR REPLACE VIEW vw_product_summary AS
SELECT
    -- Order item information
    oi.order_id,
    oi.order_item_id,

    -- Customer information
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,

    -- Order information
    o.order_status,

    -- Convert dates safely when imported as text
    NULLIF(o.order_purchase_timestamp::text, '')::timestamp
        AS order_purchase_timestamp,

    NULLIF(o.order_delivered_customer_date::text, '')::timestamp
        AS order_delivered_customer_date,

    NULLIF(o.order_estimated_delivery_date::text, '')::timestamp
        AS order_estimated_delivery_date,

    -- Product information
    oi.product_id,
    p.product_category_name,

    -- Use English category names when available
    COALESCE(
        t.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category_name,

    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,

    -- Seller information
    oi.seller_id,
    s.seller_city,
    s.seller_state,

    -- Revenue and freight information
    oi.price,
    oi.freight_value

FROM olist_order_items_dataset oi

-- Join order details
LEFT JOIN olist_orders_dataset o
    ON oi.order_id = o.order_id

-- Join customer details
LEFT JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id

-- Join product details
LEFT JOIN olist_products_dataset p
    ON oi.product_id = p.product_id

-- Join seller details
LEFT JOIN olist_sellers_dataset s
    ON oi.seller_id = s.seller_id

-- Join English category names
LEFT JOIN product_category_name_translation t
    ON p.product_category_name = t.product_category_name;
-- Check the first 10 rows of the product summary view
SELECT *
FROM vw_product_summary
LIMIT 10;

-- Check total rows, unique orders and unique order items
SELECT
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(DISTINCT (order_id, order_item_id)) AS unique_order_items
FROM vw_product_summary;

-- Count items by category, including unknown categories
SELECT
    category_name,
    COUNT(*) AS total_items
FROM vw_product_summary
GROUP BY category_name
ORDER BY total_items DESC;

-- Calculate key business metrics for delivered orders
SELECT
    COUNT(*) AS delivered_orders,

    -- Count unique customers
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,

    -- Calculate total product revenue
    ROUND(SUM(o.item_revenue)::numeric, 2) AS total_revenue,

    -- Calculate average revenue per delivered order
    ROUND(
        SUM(o.item_revenue)::numeric / NULLIF(COUNT(*), 0),
        2
    ) AS average_order_value,

    -- Calculate average freight per order
    ROUND(
        AVG(o.total_freight)::numeric, 2
    ) AS average_freight_per_order,

    -- Calculate average review score per order
    ROUND(
        AVG(o.avg_review_score)::numeric, 2
    ) AS average_review_score

FROM vw_order_summary o

-- Join customers to access customer_unique_id
LEFT JOIN olist_customers_dataset c
    ON o.customer_id = c.customer_id

-- Include only delivered orders
WHERE o.order_status = 'delivered';