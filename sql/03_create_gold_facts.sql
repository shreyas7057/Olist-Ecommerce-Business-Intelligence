
-- ==========================================
-- GOLD LAYER: FACT TABLES
-- ==========================================

-- 1. FACT ORDERS
-- Grain: One row per order

CREATE TABLE IF NOT EXISTS gold.fact_orders (

    order_id TEXT PRIMARY KEY,

    customer_key BIGINT NOT NULL,
    status_key SMALLINT NOT NULL,

    purchase_date_key INTEGER,
    approved_date_key INTEGER,
    carrier_date_key INTEGER,
    delivered_date_key INTEGER,
    estimated_delivery_date_key INTEGER,

    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,

    delivery_days NUMERIC(12,2),
    delivery_delay_days INTEGER,

    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_key)
        REFERENCES gold.dim_customers(customer_key),

    CONSTRAINT fk_orders_status
        FOREIGN KEY (status_key)
        REFERENCES gold.dim_order_status(status_key),

    CONSTRAINT fk_orders_purchase_date
        FOREIGN KEY (purchase_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_orders_approved_date
        FOREIGN KEY (approved_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_orders_carrier_date
        FOREIGN KEY (carrier_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_orders_delivered_date
        FOREIGN KEY (delivered_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_orders_estimated_date
        FOREIGN KEY (estimated_delivery_date_key)
        REFERENCES gold.dim_date(date_key)
);


-- ==========================================
-- 2. FACT ORDER ITEMS
-- Grain: One row per order item
-- ==========================================

CREATE TABLE IF NOT EXISTS gold.fact_order_items (

    order_item_fact_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    order_id TEXT NOT NULL,
    order_item_id INTEGER NOT NULL,

    customer_key BIGINT NOT NULL,
    product_key BIGINT NOT NULL,
    seller_key BIGINT NOT NULL,

    purchase_date_key INTEGER,
    shipping_limit_date_key INTEGER,

    shipping_limit_date TIMESTAMP,

    price NUMERIC(12,2),
    freight_value NUMERIC(12,2),

    CONSTRAINT uq_order_item
        UNIQUE (order_id, order_item_id),

    CONSTRAINT fk_items_customer
        FOREIGN KEY (customer_key)
        REFERENCES gold.dim_customers(customer_key),

    CONSTRAINT fk_items_product
        FOREIGN KEY (product_key)
        REFERENCES gold.dim_products(product_key),

    CONSTRAINT fk_items_seller
        FOREIGN KEY (seller_key)
        REFERENCES gold.dim_sellers(seller_key),

    CONSTRAINT fk_items_purchase_date
        FOREIGN KEY (purchase_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_items_shipping_date
        FOREIGN KEY (shipping_limit_date_key)
        REFERENCES gold.dim_date(date_key)
);


-- ==========================================
-- 3. FACT PAYMENTS
-- Grain: One payment sequence per order
-- ==========================================

CREATE TABLE IF NOT EXISTS gold.fact_payments (

    payment_fact_key BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    order_id TEXT NOT NULL,
    payment_sequential INTEGER NOT NULL,

    customer_key BIGINT NOT NULL,
    purchase_date_key INTEGER,
    payment_type_key SMALLINT,

    payment_installments INTEGER,
    payment_value NUMERIC(12,2),

    CONSTRAINT uq_order_payment
        UNIQUE (order_id, payment_sequential),

    CONSTRAINT fk_payments_customer
        FOREIGN KEY (customer_key)
        REFERENCES gold.dim_customers(customer_key),

    CONSTRAINT fk_payments_date
        FOREIGN KEY (purchase_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_payments_type
        FOREIGN KEY (payment_type_key)
        REFERENCES gold.dim_payment_type(payment_type_key)
);


-- ==========================================
-- 4. FACT REVIEWS
-- Grain: One source review record
-- ==========================================

CREATE TABLE IF NOT EXISTS gold.fact_reviews (

    review_key BIGINT PRIMARY KEY,

    review_id TEXT NOT NULL,
    order_id TEXT NOT NULL,

    customer_key BIGINT NOT NULL,

    order_purchase_date_key INTEGER,
    review_creation_date_key INTEGER,
    review_answer_date_key INTEGER,

    review_score SMALLINT,

    review_comment_title TEXT,
    review_comment_message TEXT,

    review_creation_date TIMESTAMP,
    review_answer_timestamp TIMESTAMP,

    missing_comment_title_flag SMALLINT,
    missing_comment_message_flag SMALLINT,

    CONSTRAINT fk_reviews_customer
        FOREIGN KEY (customer_key)
        REFERENCES gold.dim_customers(customer_key),

    CONSTRAINT fk_reviews_order_date
        FOREIGN KEY (order_purchase_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_reviews_creation_date
        FOREIGN KEY (review_creation_date_key)
        REFERENCES gold.dim_date(date_key),

    CONSTRAINT fk_reviews_answer_date
        FOREIGN KEY (review_answer_date_key)
        REFERENCES gold.dim_date(date_key)
);


-- ==========================================
-- 5. CREATE INDEXES
-- ==========================================

CREATE INDEX IF NOT EXISTS idx_fact_orders_customer
ON gold.fact_orders(customer_key);

CREATE INDEX IF NOT EXISTS idx_fact_orders_purchase_date
ON gold.fact_orders(purchase_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_items_customer
ON gold.fact_order_items(customer_key);

CREATE INDEX IF NOT EXISTS idx_fact_items_product
ON gold.fact_order_items(product_key);

CREATE INDEX IF NOT EXISTS idx_fact_items_seller
ON gold.fact_order_items(seller_key);

CREATE INDEX IF NOT EXISTS idx_fact_items_purchase_date
ON gold.fact_order_items(purchase_date_key);

CREATE INDEX IF NOT EXISTS idx_fact_payments_customer
ON gold.fact_payments(customer_key);

CREATE INDEX IF NOT EXISTS idx_fact_reviews_customer
ON gold.fact_reviews(customer_key);


SELECT
    table_name
FROM information_schema.tables
WHERE table_schema = 'gold'
AND table_name LIKE 'fact_%'
ORDER BY table_name;

