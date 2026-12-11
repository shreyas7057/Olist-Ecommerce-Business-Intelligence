
-- ==========================================
-- MONTHLY SALES AND REVENUE ANALYSIS
-- ==========================================

WITH monthly_sales AS (

    SELECT

        d.year,
        d.month,
        d.month_name,
        d.year_month,

        COUNT(DISTINCT oi.order_id)
            AS total_orders,

        SUM(oi.price)
            AS product_revenue,

        SUM(oi.freight_value)
            AS freight_revenue,

        SUM(oi.price + oi.freight_value)
            AS total_revenue

    FROM gold.fact_order_items oi

    JOIN gold.fact_orders fo
        ON oi.order_id = fo.order_id

    JOIN gold.dim_order_status dos
        ON fo.status_key = dos.status_key

    JOIN gold.dim_date d
        ON oi.purchase_date_key = d.date_key

    WHERE dos.order_status = 'delivered'

    GROUP BY
        d.year,
        d.month,
        d.month_name,
        d.year_month
),

monthly_growth AS (

    SELECT
        *,

        LAG(product_revenue) OVER (
            ORDER BY year, month
        ) AS previous_month_revenue

    FROM monthly_sales

)

SELECT

    year,
    month,
    month_name,
    year_month,
    total_orders,

    ROUND(product_revenue, 2)
        AS product_revenue,

    ROUND(freight_revenue, 2)
        AS freight_revenue,

    ROUND(total_revenue, 2)
        AS total_revenue,

    ROUND(previous_month_revenue, 2)
        AS previous_month_revenue,

    ROUND(
        (
            product_revenue - previous_month_revenue
        ) * 100.0
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS mom_growth_percentage

FROM monthly_growth

ORDER BY year, month;
