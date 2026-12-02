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

-- Insight: lonjakan Nov 2017 (7.544 order); data 2016 dan Sep-Okt 2018 tidak lengkap, dikecualikan dari analisis tren.