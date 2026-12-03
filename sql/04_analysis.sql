-- =====================================================================
-- Olist E-Commerce: Analisis SQL Lanjutan
-- Sumber: schema analytics (star schema)
-- Catatan: data 2016 dan setelah Agustus 2018 tidak lengkap, dikecualikan.
-- =====================================================================


-- 1. Pendapatan, jumlah order, dan pertumbuhan per bulan
-- Periode: Jan 2017 - Agu 2018. Order canceled/unavailable tidak dihitung.
WITH bulanan AS (
    SELECT MAKE_DATE(d.year, d.month, 1) AS bulan,
           COUNT(*)                      AS jumlah_order,
           SUM(f.items_value)            AS pendapatan
    FROM analytics.fact_orders f
    JOIN analytics.dim_date d ON f.purchase_date_key = d.date_key
    WHERE f.order_status NOT IN ('canceled', 'unavailable')
      AND f.order_purchase_timestamp >= '2017-01-01'
      AND f.order_purchase_timestamp <  '2018-09-01'
    GROUP BY d.year, d.month
)
SELECT bulan,
       jumlah_order,
       pendapatan,
       LAG(pendapatan) OVER (ORDER BY bulan) AS pendapatan_bulan_lalu,
       ROUND(100.0 * (pendapatan - LAG(pendapatan) OVER (ORDER BY bulan))
             / NULLIF(LAG(pendapatan) OVER (ORDER BY bulan), 0), 1) AS pertumbuhan_persen
FROM bulanan
ORDER BY bulan;
-- Insight: (tulis dengan kata-katamu sendiri)


-- 2. 10 kategori dengan pendapatan tertinggi, beserta porsinya
SELECT RANK() OVER (ORDER BY SUM(i.price) DESC)                    AS peringkat,
       p.category_english                                           AS kategori,
       COUNT(*)                                                     AS item_terjual,
       SUM(i.price)                                                 AS pendapatan,
       ROUND(100.0 * SUM(i.price) / SUM(SUM(i.price)) OVER (), 1)   AS persen_dari_total
FROM analytics.fact_order_items i
JOIN analytics.dim_product p ON i.product_id = p.product_id
JOIN analytics.fact_orders o ON i.order_id = o.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.category_english
ORDER BY pendapatan DESC
LIMIT 10;
-- Insight: (tulis dengan kata-katamu sendiri)


-- 3. Rata-rata lama pengiriman dan persentase terlambat per state pelanggan
-- Hanya order delivered yang punya tanggal terima. State dengan <100 order dikecualikan.
SELECT c.customer_state,
       COUNT(*)                                                      AS order_terkirim,
       ROUND(AVG(f.delivery_days), 1)                                AS rata_hari_kirim,
       ROUND(100.0 * AVG(CASE WHEN f.is_late THEN 1 ELSE 0 END), 1)  AS persen_terlambat
FROM analytics.fact_orders f
JOIN analytics.dim_customer c ON f.customer_id = c.customer_id
WHERE f.order_status = 'delivered'
  AND f.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 100
ORDER BY persen_terlambat DESC;
-- Insight: Persen terlambat tertinggi di AL dan MA;
-- AM lambat tapi jarang terlambat, kemungkinan karena estimasi pengirimannya panjang.

-- 4a. Skor review: tepat waktu vs terlambat
-- Hanya order delivered dengan skor review (jadi 7.661 terlambat, bukan 7.827 seperti query 9 Minggu 2).
SELECT CASE WHEN is_late THEN 'terlambat' ELSE 'tepat waktu' END AS status_kirim,
       COUNT(*)                                   AS jumlah_order,
       ROUND(AVG(review_score), 2)                AS rata_skor,
       ROUND(100.0 * AVG(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END), 1) AS persen_skor_rendah
FROM analytics.fact_orders
WHERE order_status = 'delivered'
  AND is_late IS NOT NULL
  AND review_score IS NOT NULL
GROUP BY is_late
ORDER BY is_late;
-- Insight: (tulis dengan kata-katamu sendiri)


-- 4b. Seberapa parah telatnya memengaruhi skor?
WITH telat AS (
    SELECT review_score,
           EXTRACT(EPOCH FROM (order_delivered_customer_date
                               - order_estimated_delivery_date)) / 86400 AS hari_telat
    FROM analytics.fact_orders
    WHERE order_status = 'delivered'
      AND is_late IS NOT NULL
      AND review_score IS NOT NULL
)
SELECT CASE
           WHEN hari_telat <= 0 THEN '0 tepat waktu'
           WHEN hari_telat <= 3 THEN '1 telat sampai 3 hari'
           WHEN hari_telat <= 7 THEN '2 telat 4-7 hari'
           ELSE                      '3 telat lebih dari 7 hari'
       END AS kelompok,
       COUNT(*)                    AS jumlah_order,
       ROUND(AVG(review_score), 2) AS rata_skor
FROM telat
GROUP BY kelompok
ORDER BY kelompok;
-- Insight: (tulis dengan kata-katamu sendiri)