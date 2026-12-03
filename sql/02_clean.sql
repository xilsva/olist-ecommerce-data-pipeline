-- =====================================================================
-- Cleaning: raw -> clean
-- raw tidak diubah. Keputusan dicatat di docs/cleaning_decisions.md
-- =====================================================================

DROP SCHEMA IF EXISTS clean CASCADE;
CREATE SCHEMA clean;

-- orders: tanggal text -> timestamp, plus penanda anomali pengiriman
CREATE TABLE clean.orders AS
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp::timestamp      AS order_purchase_timestamp,
    order_approved_at::timestamp             AS order_approved_at,
    order_delivered_carrier_date::timestamp  AS order_delivered_carrier_date,
    order_delivered_customer_date::timestamp AS order_delivered_customer_date,
    order_estimated_delivery_date::timestamp AS order_estimated_delivery_date,
    (order_status = 'delivered'
     AND order_delivered_customer_date IS NULL) AS is_delivery_date_missing
FROM raw.orders;

-- order_reviews: satu review per order (yang terbaru).
-- review_id tidak unik (dipakai di beberapa order), jadi kunci = order_id.
CREATE TABLE clean.order_reviews AS
SELECT
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date::timestamp    AS review_creation_date,
    review_answer_timestamp::timestamp AS review_answer_timestamp
FROM (
    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY order_id
               ORDER BY review_answer_timestamp::timestamp DESC, review_id
           ) AS rn
    FROM raw.order_reviews
) t
WHERE rn = 1;

-- order_payments: buang pembayaran not_defined (nilainya 0.00)
CREATE TABLE clean.order_payments AS
SELECT *
FROM raw.order_payments
WHERE payment_type <> 'not_defined';

-- products: tambah nama kategori Inggris, kategori kosong -> 'unknown'
CREATE TABLE clean.products AS
SELECT
    p.*,
    COALESCE(t.product_category_name_english, 'unknown') AS category_english
FROM raw.products p
LEFT JOIN raw.category_translation t
       ON p.product_category_name = t.product_category_name;

-- Tabel lain: disalin apa adanya (belum ada masalah yang ditemukan)
CREATE TABLE clean.customers            AS SELECT * FROM raw.customers;
CREATE TABLE clean.sellers              AS SELECT * FROM raw.sellers;
CREATE TABLE clean.order_items          AS SELECT * FROM raw.order_items;
CREATE TABLE clean.geolocation          AS SELECT * FROM raw.geolocation;
CREATE TABLE clean.category_translation AS SELECT * FROM raw.category_translation;