
-- ==========================================
-- PRODUCT CATEGORY PERFORMANCE ANALYSIS
-- ==========================================

WITH category_sales AS (

    SELECT

        COALESCE(
            NULLIF(dp.product_category_english, ''),
            dp.product_category_reporting,
            'Unknown'
        ) AS product_category,

        COUNT(DISTINCT oi.order_id)
            AS total_orders,

        COUNT(*)
            AS total_items_sold,

        COUNT(DISTINCT oi.product_key)
            AS unique_products,

        SUM(oi.price)
            AS product_revenue,

        SUM(oi.freight_value)
            AS freight_revenue,

        AVG(oi.price)
            AS average_item_price

    FROM gold.fact_order_items oi

    JOIN gold.fact_orders fo
        ON oi.order_id = fo.order_id

    JOIN gold.dim_order_status dos
        ON fo.status_key = dos.status_key

    JOIN gold.dim_products dp
        ON oi.product_key = dp.product_key

    WHERE dos.order_status = 'delivered'

    GROUP BY 1
),

category_ranking AS (

    SELECT
        *,

        RANK() OVER (
            ORDER BY product_revenue DESC
        ) AS revenue_rank,

        SUM(product_revenue) OVER ()
            AS total_product_revenue

    FROM category_sales

)

SELECT

    product_category,

    total_orders,

    total_items_sold,

    unique_products,

    ROUND(product_revenue, 2)
        AS product_revenue,

    ROUND(freight_revenue, 2)
        AS freight_revenue,

    ROUND(average_item_price, 2)
        AS average_item_price,

    ROUND(
        product_revenue * 100.0 /
        NULLIF(total_product_revenue, 0),
        2
    ) AS revenue_contribution_percentage,

    revenue_rank

FROM category_ranking

ORDER BY revenue_rank;
