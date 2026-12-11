
BEGIN;

-- ==========================================
-- 1. POPULATE FACT ORDERS
-- Grain: One row per order
-- ==========================================

INSERT INTO gold.fact_orders (
    order_id,
    customer_key,
    status_key,
    purchase_date_key,
    approved_date_key,
    carrier_date_key,
    delivered_date_key,
    estimated_delivery_date_key,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    delivery_days,
    delivery_delay_days
)

SELECT
    o.order_id,
    c.customer_key,
    s.status_key,

    dp.date_key,
    da.date_key,
    dc.date_key,
    dd.date_key,
    de.date_key,

    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
         AND o.order_purchase_timestamp IS NOT NULL
        THEN ROUND(
            (
                EXTRACT(EPOCH FROM (
                    o.order_delivered_customer_date
                    - o.order_purchase_timestamp
                )) / 86400.0
            )::NUMERIC,
            2
        )
        ELSE NULL
    END,

    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
         AND o.order_estimated_delivery_date IS NOT NULL
        THEN
            o.order_delivered_customer_date::DATE
            - o.order_estimated_delivery_date::DATE
        ELSE NULL
    END

FROM staging.orders o

JOIN gold.dim_customers c
    ON o.customer_id = c.customer_id

JOIN gold.dim_order_status s
    ON o.order_status = s.order_status

LEFT JOIN gold.dim_date dp
    ON o.order_purchase_timestamp::DATE = dp.full_date

LEFT JOIN gold.dim_date da
    ON o.order_approved_at::DATE = da.full_date

LEFT JOIN gold.dim_date dc
    ON o.order_delivered_carrier_date::DATE = dc.full_date

LEFT JOIN gold.dim_date dd
    ON o.order_delivered_customer_date::DATE = dd.full_date

LEFT JOIN gold.dim_date de
    ON o.order_estimated_delivery_date::DATE = de.full_date

ON CONFLICT (order_id) DO NOTHING;


-- ==========================================
-- 2. POPULATE FACT ORDER ITEMS
-- Grain: One row per order item
-- ==========================================

INSERT INTO gold.fact_order_items (
    order_id,
    order_item_id,
    customer_key,
    product_key,
    seller_key,
    purchase_date_key,
    shipping_limit_date_key,
    shipping_limit_date,
    price,
    freight_value
)

SELECT
    oi.order_id,
    oi.order_item_id,

    c.customer_key,
    p.product_key,
    s.seller_key,

    d_purchase.date_key,
    d_shipping.date_key,

    oi.shipping_limit_date,
    oi.price,
    oi.freight_value

FROM staging.order_items oi

JOIN staging.orders o
    ON oi.order_id = o.order_id

JOIN gold.dim_customers c
    ON o.customer_id = c.customer_id

JOIN gold.dim_products p
    ON oi.product_id = p.product_id

JOIN gold.dim_sellers s
    ON oi.seller_id = s.seller_id

LEFT JOIN gold.dim_date d_purchase
    ON o.order_purchase_timestamp::DATE =
       d_purchase.full_date

LEFT JOIN gold.dim_date d_shipping
    ON oi.shipping_limit_date::DATE =
       d_shipping.full_date

ON CONFLICT (order_id, order_item_id) DO NOTHING;


-- ==========================================
-- 3. POPULATE FACT PAYMENTS
-- Grain: One payment sequence per order
-- ==========================================

INSERT INTO gold.fact_payments (
    order_id,
    payment_sequential,
    customer_key,
    purchase_date_key,
    payment_type_key,
    payment_installments,
    payment_value
)

SELECT
    pay.order_id,
    pay.payment_sequential,

    c.customer_key,
    d.date_key,
    pt.payment_type_key,

    pay.payment_installments,
    pay.payment_value

FROM staging.payments pay

JOIN staging.orders o
    ON pay.order_id = o.order_id

JOIN gold.dim_customers c
    ON o.customer_id = c.customer_id

JOIN gold.dim_payment_type pt
    ON pay.payment_type = pt.payment_type

LEFT JOIN gold.dim_date d
    ON o.order_purchase_timestamp::DATE =
       d.full_date

ON CONFLICT (order_id, payment_sequential) DO NOTHING;


-- ==========================================
-- 4. POPULATE FACT REVIEWS
-- Grain: One source review record
-- ==========================================

INSERT INTO gold.fact_reviews (
    review_key,
    review_id,
    order_id,
    customer_key,
    order_purchase_date_key,
    review_creation_date_key,
    review_answer_date_key,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp,
    missing_comment_title_flag,
    missing_comment_message_flag
)

SELECT
    r.review_key,
    r.review_id,
    r.order_id,

    c.customer_key,

    dp.date_key,
    dr.date_key,
    da.date_key,

    r.review_score,
    r.review_comment_title,
    r.review_comment_message,

    r.review_creation_date,
    r.review_answer_timestamp,

    r.missing_comment_title_flag,
    r.missing_comment_message_flag

FROM staging.reviews r

JOIN staging.orders o
    ON r.order_id = o.order_id

JOIN gold.dim_customers c
    ON o.customer_id = c.customer_id

LEFT JOIN gold.dim_date dp
    ON o.order_purchase_timestamp::DATE =
       dp.full_date

LEFT JOIN gold.dim_date dr
    ON r.review_creation_date::DATE =
       dr.full_date

LEFT JOIN gold.dim_date da
    ON r.review_answer_timestamp::DATE =
       da.full_date

ON CONFLICT (review_key) DO NOTHING;


COMMIT;
