WITH expected AS (
    SELECT *
    FROM (VALUES
        ('customers', 99441),
        ('geolocation', 738332),
        ('orders', 99441),
        ('order_items', 112650),
        ('payments', 103886),
        ('reviews', 99224),
        ('products', 32951),
        ('sellers', 3095),
        ('category_translation', 71)
    ) AS t(table_name, expected_rows)
),

actual AS (
    SELECT 'customers' AS table_name, COUNT(*) AS actual_rows
    FROM staging.customers

    UNION ALL
    SELECT 'geolocation', COUNT(*) FROM staging.geolocation

    UNION ALL
    SELECT 'orders', COUNT(*) FROM staging.orders

    UNION ALL
    SELECT 'order_items', COUNT(*) FROM staging.order_items

    UNION ALL
    SELECT 'payments', COUNT(*) FROM staging.payments

    UNION ALL
    SELECT 'reviews', COUNT(*) FROM staging.reviews

    UNION ALL
    SELECT 'products', COUNT(*) FROM staging.products

    UNION ALL
    SELECT 'sellers', COUNT(*) FROM staging.sellers

    UNION ALL
    SELECT 'category_translation', COUNT(*)
    FROM staging.category_translation
)

SELECT
    e.table_name,
    e.expected_rows,
    a.actual_rows,
    CASE
        WHEN e.expected_rows = a.actual_rows THEN 'PASS'
        ELSE 'CHECK'
    END AS validation_status
FROM expected e
JOIN actual a USING (table_name)
ORDER BY e.table_name;


CREATE SCHEMA IF NOT EXISTS gold;