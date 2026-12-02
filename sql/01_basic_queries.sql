-- =====================================================================
-- Olist E-Commerce: 10 Query SQL Dasar
-- Database: olist (PostgreSQL), schema: public
-- Catatan: kolom tanggal di tabel orders masih bertipe text,
--          jadi diubah dengan ::timestamp saat query.
-- =====================================================================


-- 1. Berapa total jumlah order?
SELECT COUNT(*) AS total_order
FROM orders;


-- 2. Ada berapa status order, dan berapa jumlah masing-masing?
SELECT order_status, COUNT(*) AS jumlah
FROM orders
GROUP BY order_status
ORDER BY jumlah DESC;


-- 3. Berapa jumlah order per bulan?
SELECT DATE_TRUNC('month', order_purchase_timestamp::timestamp) AS bulan,
       COUNT(*) AS jumlah_order
FROM orders
GROUP BY bulan
ORDER BY bulan;
-- Insight: lonjakan Nov 2017 (7.544 order, kemungkinan Black Friday).
-- Data 2016 dan Sep-Okt 2018 tidak lengkap, dikecualikan dari analisis tren.


-- 4. 10 kota dengan pelanggan unik terbanyak
-- customer_id unik per order, customer_unique_id unik per orang.
SELECT customer_city,
       COUNT(DISTINCT customer_unique_id) AS jumlah_pelanggan
FROM customers
GROUP BY customer_city
ORDER BY jumlah_pelanggan DESC
LIMIT 10;


-- 5. Metode pembayaran yang paling sering dipakai
-- Menghitung baris pembayaran, bukan order (satu order bisa punya beberapa pembayaran).
SELECT payment_type, COUNT(*) AS jumlah
FROM order_payments
GROUP BY payment_type
ORDER BY jumlah DESC;
-- Catatan: ada 3 baris dengan payment_type 'not_defined' (anomali).


-- 6. Rata-rata nilai pembayaran per order
-- Subquery dipakai agar pembayaran ganda dalam satu order dijumlahkan dulu.
SELECT ROUND(AVG(total_bayar), 2) AS rata_rata_per_order
FROM (
    SELECT order_id, SUM(payment_value) AS total_bayar
    FROM order_payments
    GROUP BY order_id
) t;


-- 7. 10 kategori produk terlaris (berdasarkan jumlah item terjual)
SELECT COALESCE(t.product_category_name_english, p.product_category_name) AS kategori,
       COUNT(*) AS jumlah_item
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation t ON p.product_category_name = t.product_category_name
GROUP BY kategori
ORDER BY jumlah_item DESC
LIMIT 10;


-- 8. Rata-rata skor review
SELECT ROUND(AVG(review_score), 2) AS rata_rata_skor
FROM order_reviews;


-- 9. Jumlah order terlambat (tiba setelah tanggal estimasi)
-- Order tanpa tanggal terima (termasuk 8 order delivered yang anomali) otomatis dikecualikan.
SELECT COUNT(*) AS order_terlambat
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_customer_date::timestamp > order_estimated_delivery_date::timestamp;


-- 10. 10 seller dengan pendapatan tertinggi
SELECT seller_id, SUM(price) AS total_pendapatan
FROM order_items
GROUP BY seller_id
ORDER BY total_pendapatan DESC
LIMIT 10;