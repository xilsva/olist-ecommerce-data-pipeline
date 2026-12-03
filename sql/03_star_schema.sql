-- =====================================================================
-- Star schema: clean -> analytics
-- =====================================================================

DROP SCHEMA IF EXISTS analytics CASCADE;
CREATE SCHEMA analytics;

-- ---------- Dimensi ----------

CREATE TABLE analytics.dim_customer AS
SELECT customer_id,
       customer_unique_id,
       customer_zip_code_prefix,
       customer_city,
       customer_state
FROM clean.customers;

CREATE TABLE analytics.dim_product AS
SELECT product_id,
       product_category_name,
       category_english,
       product_photos_qty,
       product_weight_g,
       product_length_cm,
       product_height_cm,
       product_width_cm
FROM clean.products;

CREATE TABLE analytics.dim_seller AS
SELECT seller_id,
       seller_zip_code_prefix,
       seller_city,
       seller_state
FROM clean.sellers;

CREATE TABLE analytics.dim_date AS
SELECT to_char(d, 'YYYYMMDD')::int         AS date_key,
       d::date                             AS full_date,
       EXTRACT(YEAR FROM d)::int           AS year,
       EXTRACT(QUARTER FROM d)::int        AS quarter,
       EXTRACT(MONTH FROM d)::int          AS month,
       to_char(d, 'Mon')                   AS month_name,
       EXTRACT(DAY FROM d)::int            AS day,
       EXTRACT(ISODOW FROM d)::int         AS day_of_week,
       EXTRACT(ISODOW FROM d) IN (6, 7)    AS is_weekend
FROM generate_series('2016-01-01'::date, '2018-12-31'::date, interval '1 day') AS d;

-- ---------- Fakta: satu baris per item ----------

CREATE TABLE analytics.fact_order_items AS
SELECT oi.order_id,
       oi.order_item_id,
       oi.product_id,
       oi.seller_id,
       to_char(o.order_purchase_timestamp, 'YYYYMMDD')::int AS purchase_date_key,
       oi.price,
       oi.freight_value
FROM clean.order_items oi
JOIN clean.orders o ON oi.order_id = o.order_id;

-- ---------- Fakta: satu baris per order ----------
-- Item dan pembayaran diagregasi dulu agar tidak terhitung berlipat.

CREATE TABLE analytics.fact_orders AS
WITH items AS (
    SELECT order_id,
           COUNT(*)           AS item_count,
           SUM(price)         AS items_value,
           SUM(freight_value) AS freight_value
    FROM clean.order_items
    GROUP BY order_id
),
payments AS (
    SELECT order_id,
           SUM(payment_value) AS payment_value
    FROM clean.order_payments
    GROUP BY order_id
)
SELECT o.order_id,
       o.customer_id,
       o.order_status,
       to_char(o.order_purchase_timestamp, 'YYYYMMDD')::int AS purchase_date_key,
       o.order_purchase_timestamp,
       o.order_approved_at,
       o.order_delivered_customer_date,
       o.order_estimated_delivery_date,
       COALESCE(i.item_count, 0)    AS item_count,
       i.items_value,
       i.freight_value,
       p.payment_value,
       r.review_score,
       ROUND((EXTRACT(EPOCH FROM (o.order_delivered_customer_date
                                  - o.order_purchase_timestamp)) / 86400)::numeric, 1) AS delivery_days,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            ELSE o.order_delivered_customer_date > o.order_estimated_delivery_date
       END                          AS is_late,
       o.is_delivery_date_missing
FROM clean.orders o
LEFT JOIN items i          ON o.order_id = i.order_id
LEFT JOIN payments p       ON o.order_id = p.order_id
LEFT JOIN clean.order_reviews r ON o.order_id = r.order_id;

-- ---------- Kunci utama dan relasi ----------

ALTER TABLE analytics.dim_customer     ADD PRIMARY KEY (customer_id);
ALTER TABLE analytics.dim_product      ADD PRIMARY KEY (product_id);
ALTER TABLE analytics.dim_seller       ADD PRIMARY KEY (seller_id);
ALTER TABLE analytics.dim_date         ADD PRIMARY KEY (date_key);
ALTER TABLE analytics.fact_orders      ADD PRIMARY KEY (order_id);
ALTER TABLE analytics.fact_order_items ADD PRIMARY KEY (order_id, order_item_id);

ALTER TABLE analytics.fact_orders
    ADD FOREIGN KEY (customer_id)       REFERENCES analytics.dim_customer (customer_id),
    ADD FOREIGN KEY (purchase_date_key) REFERENCES analytics.dim_date (date_key);

ALTER TABLE analytics.fact_order_items
    ADD FOREIGN KEY (order_id)          REFERENCES analytics.fact_orders (order_id),
    ADD FOREIGN KEY (product_id)        REFERENCES analytics.dim_product (product_id),
    ADD FOREIGN KEY (seller_id)         REFERENCES analytics.dim_seller (seller_id),
    ADD FOREIGN KEY (purchase_date_key) REFERENCES analytics.dim_date (date_key);