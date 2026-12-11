
WITH date_range AS (

    SELECT
        DATE_TRUNC(
            'month',
            MIN(order_purchase_timestamp)
        ) AS start_month,

        DATE_TRUNC(
            'month',
            MAX(order_purchase_timestamp)
        ) AS end_month

    FROM gold.fact_orders

),

calendar AS (

    SELECT
        GENERATE_SERIES(
            start_month,
            end_month,
            INTERVAL '1 month'
        )::DATE AS month_start

    FROM date_range

),

monthly_order_volume AS (

    SELECT
        DATE_TRUNC(
            'month',
            order_purchase_timestamp
        )::DATE AS month_start,

        COUNT(*) AS total_orders_placed

    FROM gold.fact_orders

    WHERE order_purchase_timestamp IS NOT NULL

    GROUP BY 1

),

monthly_sales AS (

    SELECT

        DATE_TRUNC(
            'month',
            fo.order_purchase_timestamp
        )::DATE AS month_start,

        COUNT(DISTINCT fo.order_id)
            AS delivered_orders,

        SUM(oi.price)
            AS product_revenue,

        SUM(oi.freight_value)
            AS freight_revenue

    FROM gold.fact_orders fo

    JOIN gold.dim_order_status dos
        ON fo.status_key = dos.status_key

    LEFT JOIN gold.fact_order_items oi
        ON fo.order_id = oi.order_id

    WHERE dos.order_status = 'delivered'

    GROUP BY 1

),

complete_monthly_sales AS (

    SELECT

        c.month_start,

        COALESCE(
            ov.total_orders_placed, 0
        ) AS total_orders_placed,

        COALESCE(
            ms.delivered_orders, 0
        ) AS delivered_orders,

        COALESCE(
            ms.product_revenue, 0
        ) AS product_revenue,

        COALESCE(
            ms.freight_revenue, 0
        ) AS freight_revenue

    FROM calendar c

    LEFT JOIN monthly_order_volume ov
        ON c.month_start = ov.month_start

    LEFT JOIN monthly_sales ms
        ON c.month_start = ms.month_start

),

monthly_growth AS (

    SELECT

        *,

        LAG(product_revenue) OVER (
            ORDER BY month_start
        ) AS previous_month_revenue,

        LAG(delivered_orders) OVER (
            ORDER BY month_start
        ) AS previous_month_orders

    FROM complete_monthly_sales

)

SELECT

    TO_CHAR(month_start, 'YYYY-MM')
        AS year_month,

    total_orders_placed,

    delivered_orders,

    ROUND(product_revenue, 2)
        AS product_revenue,

    ROUND(freight_revenue, 2)
        AS freight_revenue,

    ROUND(
        previous_month_revenue, 2
    ) AS previous_month_revenue,

    CASE

        WHEN previous_month_revenue IS NULL
            THEN NULL

        WHEN previous_month_revenue = 0
            THEN NULL

        ELSE ROUND(
            (
                product_revenue - previous_month_revenue
            ) * 100.0
            / previous_month_revenue,
            2
        )

    END AS mom_growth_percentage,

    CASE

        WHEN previous_month_revenue IS NULL
            THEN 'No previous month'

        WHEN previous_month_revenue = 0
            THEN 'Previous month had zero revenue'

        WHEN previous_month_orders <= 1
            THEN 'Low previous-month order base'

        ELSE 'Standard comparison'

    END AS comparison_note

FROM monthly_growth

ORDER BY month_start;
