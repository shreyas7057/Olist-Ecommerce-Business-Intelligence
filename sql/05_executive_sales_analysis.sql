
-- ==========================================
-- EXECUTIVE SALES ANALYSIS
-- ==========================================

WITH delivered_orders AS (

    SELECT
        fo.order_id,
        fo.customer_key
    FROM gold.fact_orders fo

    JOIN gold.dim_order_status dos
        ON fo.status_key = dos.status_key

    WHERE dos.order_status = 'delivered'

),

order_revenue AS (

    SELECT
        order_id,
        SUM(price) AS product_revenue,
        SUM(freight_value) AS freight_revenue

    FROM gold.fact_order_items

    GROUP BY order_id

)

SELECT

    COUNT(DISTINCT d.order_id) AS total_delivered_orders,

    COUNT(DISTINCT c.customer_unique_id)
        AS unique_customers,

    ROUND(
        SUM(r.product_revenue),
        2
    ) AS total_product_revenue,

    ROUND(
        SUM(r.freight_revenue),
        2
    ) AS total_freight_revenue,

    ROUND(
        SUM(r.product_revenue + r.freight_revenue),
        2
    ) AS total_revenue_including_freight,

    ROUND(
        AVG(r.product_revenue),
        2
    ) AS average_product_value_per_order,

    ROUND(
        AVG(r.product_revenue + r.freight_revenue),
        2
    ) AS average_order_value_including_freight

FROM delivered_orders d

LEFT JOIN order_revenue r
    ON d.order_id = r.order_id

JOIN gold.dim_customers c
    ON d.customer_key = c.customer_key;
