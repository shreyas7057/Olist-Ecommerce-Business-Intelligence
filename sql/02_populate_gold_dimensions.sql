
BEGIN;

-- ==========================================
-- 1. POPULATE CUSTOMER DIMENSION
-- ==========================================

INSERT INTO gold.dim_customers (
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
)
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    customer_city,
    customer_state
FROM staging.customers
ON CONFLICT (customer_id) DO NOTHING;


-- ==========================================
-- 2. POPULATE PRODUCT DIMENSION
-- ==========================================

INSERT INTO gold.dim_products (
    product_id,
    product_category_name,
    product_category_english,
    product_category_reporting,
    product_name_length,
    product_description_length,
    product_photos_qty,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm,
    missing_category_flag,
    missing_physical_attributes_flag
)
SELECT
    p.product_id,
    p.product_category_name,
    t.product_category_name_english,
    p.product_category_reporting,
    p.product_name_length,
    p.product_description_length,
    p.product_photos_qty,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm,
    p.missing_category_flag,
    p.missing_physical_attributes_flag
FROM staging.products p
LEFT JOIN staging.category_translation t
    ON p.product_category_name =
       t.product_category_name
ON CONFLICT (product_id) DO NOTHING;


-- ==========================================
-- 3. POPULATE SELLER DIMENSION
-- ==========================================

INSERT INTO gold.dim_sellers (
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
)
SELECT
    seller_id,
    seller_zip_code_prefix,
    seller_city,
    seller_state
FROM staging.sellers
ON CONFLICT (seller_id) DO NOTHING;


-- ==========================================
-- 4. POPULATE ORDER STATUS DIMENSION
-- ==========================================

INSERT INTO gold.dim_order_status (
    order_status
)
SELECT DISTINCT
    order_status
FROM staging.orders
WHERE order_status IS NOT NULL
ON CONFLICT (order_status) DO NOTHING;


-- ==========================================
-- 5. POPULATE PAYMENT TYPE DIMENSION
-- ==========================================

INSERT INTO gold.dim_payment_type (
    payment_type
)
SELECT DISTINCT
    payment_type
FROM staging.payments
WHERE payment_type IS NOT NULL
ON CONFLICT (payment_type) DO NOTHING;


-- ==========================================
-- 6. POPULATE DATE DIMENSION
-- ==========================================

WITH all_dates AS (

    SELECT order_purchase_timestamp::date AS dt
    FROM staging.orders
    WHERE order_purchase_timestamp IS NOT NULL

    UNION ALL

    SELECT order_approved_at::date
    FROM staging.orders
    WHERE order_approved_at IS NOT NULL

    UNION ALL

    SELECT order_delivered_carrier_date::date
    FROM staging.orders
    WHERE order_delivered_carrier_date IS NOT NULL

    UNION ALL

    SELECT order_delivered_customer_date::date
    FROM staging.orders
    WHERE order_delivered_customer_date IS NOT NULL

    UNION ALL

    SELECT order_estimated_delivery_date::date
    FROM staging.orders
    WHERE order_estimated_delivery_date IS NOT NULL

    UNION ALL

    SELECT shipping_limit_date::date
    FROM staging.order_items
    WHERE shipping_limit_date IS NOT NULL

    UNION ALL

    SELECT review_creation_date::date
    FROM staging.reviews
    WHERE review_creation_date IS NOT NULL

    UNION ALL

    SELECT review_answer_timestamp::date
    FROM staging.reviews
    WHERE review_answer_timestamp IS NOT NULL

),

date_bounds AS (
    SELECT
        MIN(dt) AS min_date,
        MAX(dt) AS max_date
    FROM all_dates
),

calendar AS (
    SELECT
        generate_series(
            min_date,
            max_date,
            INTERVAL '1 day'
        )::date AS full_date
    FROM date_bounds
)

INSERT INTO gold.dim_date (
    date_key,
    full_date,
    year,
    quarter,
    month,
    month_name,
    year_month,
    day_of_month,
    day_of_week,
    day_name,
    is_weekend
)

SELECT
    TO_CHAR(full_date, 'YYYYMMDD')::INTEGER,
    full_date,
    EXTRACT(YEAR FROM full_date)::SMALLINT,
    EXTRACT(QUARTER FROM full_date)::SMALLINT,
    EXTRACT(MONTH FROM full_date)::SMALLINT,
    TO_CHAR(full_date, 'FMMonth'),
    TO_CHAR(full_date, 'YYYY-MM'),
    EXTRACT(DAY FROM full_date)::SMALLINT,
    EXTRACT(ISODOW FROM full_date)::SMALLINT,
    TO_CHAR(full_date, 'FMDay'),
    EXTRACT(ISODOW FROM full_date) IN (6, 7)
FROM calendar
ON CONFLICT (date_key) DO NOTHING;


COMMIT;















SELECT 'dim_customers' AS table_name,
       COUNT(*) AS total_records
FROM gold.dim_customers

UNION ALL

SELECT 'dim_products', COUNT(*)
FROM gold.dim_products

UNION ALL

SELECT 'dim_sellers', COUNT(*)
FROM gold.dim_sellers

UNION ALL

SELECT 'dim_order_status', COUNT(*)
FROM gold.dim_order_status

UNION ALL

SELECT 'dim_payment_type', COUNT(*)
FROM gold.dim_payment_type

UNION ALL

SELECT 'dim_date', COUNT(*)
FROM gold.dim_date;


SELECT *
FROM gold.dim_products
LIMIT 10;

SELECT *
FROM gold.dim_date
ORDER BY full_date
LIMIT 10;



SELECT 'dim_customers' AS table_name, COUNT(*) AS total_records
FROM gold.dim_customers

UNION ALL

SELECT 'dim_products', COUNT(*)
FROM gold.dim_products

UNION ALL

SELECT 'dim_sellers', COUNT(*)
FROM gold.dim_sellers

UNION ALL

SELECT 'dim_order_status', COUNT(*)
FROM gold.dim_order_status

UNION ALL

SELECT 'dim_payment_type', COUNT(*)
FROM gold.dim_payment_type

UNION ALL

SELECT 'dim_date', COUNT(*)
FROM gold.dim_date;
