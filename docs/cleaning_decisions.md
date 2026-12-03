# Keputusan Cleaning

| Tabel | Masalah | Keputusan | Alasan |
|---|---|---|---|
| orders | Kolom tanggal bertipe text | Diubah ke timestamp | Agar selisih waktu bisa dihitung |
| orders | 8 order delivered tanpa tanggal terima | Dipertahankan, ditandai is_delivery_date_missing | Sah untuk analisis penjualan; dikecualikan dari analisis keterlambatan |
| order_reviews | review_id tidak unik (789 dipakai di beberapa order) | Kunci diganti ke order_id | review_id tidak bisa dipercaya sebagai kunci |
| order_reviews | 547 order punya lebih dari satu review | Simpan review terbaru per order | Satu order dihitung satu kali; pendapat terakhir dianggap final |
| order_payments | 3 baris not_defined dengan nilai 0.00 | Dibuang | Tidak berguna untuk analisis nilai pembayaran |
| products | 610 produk tanpa kategori | Diisi 'unknown', ditambah kolom category_english | Agar tidak hilang saat join |

# Keputusan Modeling
- Dua tabel fakta: fact_orders (grain order) dan fact_order_items (grain item), karena satu order bisa berisi banyak item dari seller berbeda.
- Item dan pembayaran diagregasi per order sebelum di-join, agar nilai uang tidak berlipat.
- dim_customer berkunci customer_id (per order); customer_unique_id dipakai untuk menghitung orang unik.
- is_late bernilai NULL untuk order tanpa tanggal terima, sehingga otomatis tidak masuk analisis keterlambatan.