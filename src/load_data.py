"""Ingestion: memuat 9 CSV Olist ke PostgreSQL (schema raw)."""
import os
import logging
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
from sqlalchemy.types import Numeric

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger(__name__)

# Lokasi folder data (relatif terhadap file ini: src/ -> ../data)
DATA_DIR = Path(__file__).resolve().parent.parent / "data"

# nama tabel -> (nama file CSV, tipe kolom khusus)
TABLES = {
    "customers": ("olist_customers_dataset.csv", {}),
    "geolocation": ("olist_geolocation_dataset.csv", {}),
    "order_items": ("olist_order_items_dataset.csv",
                    {"price": Numeric(12, 2), "freight_value": Numeric(12, 2)}),
    "order_payments": ("olist_order_payments_dataset.csv",
                       {"payment_value": Numeric(12, 2)}),
    "order_reviews": ("olist_order_reviews_dataset.csv", {}),
    "orders": ("olist_orders_dataset.csv", {}),
    "products": ("olist_products_dataset.csv", {}),
    "sellers": ("olist_sellers_dataset.csv", {}),
    "category_translation": ("product_category_name_translation.csv", {}),
}


def get_engine():
    load_dotenv(Path(__file__).resolve().parent.parent / ".env")
    url = URL.create(
        "postgresql+psycopg2",
        username=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        host=os.getenv("DB_HOST"),
        port=int(os.getenv("DB_PORT", 5432)),
        database=os.getenv("DB_NAME"),
    )
    return create_engine(url)


def main():
    engine = get_engine()
    with engine.begin() as conn:
        conn.execute(text("CREATE SCHEMA IF NOT EXISTS raw"))

    for tabel, (nama_file, tipe) in TABLES.items():
        path = DATA_DIR / nama_file
        df = pd.read_csv(path)
        df.to_sql(tabel, engine, schema="raw", if_exists="replace",
                  index=False, dtype=tipe, chunksize=10000)
        log.info("Dimuat raw.%s: %s baris, %s kolom", tabel, *df.shape)

    log.info("Selesai. Semua tabel ada di schema raw.")


if __name__ == "__main__":
    main()