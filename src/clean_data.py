"""Cleaning: menjalankan sql/02_clean.sql untuk membangun schema clean."""
import logging
from pathlib import Path

from sqlalchemy import text

from load_data import get_engine

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger(__name__)

SQL_FILE = Path(__file__).resolve().parent.parent / "sql" / "02_clean.sql"


def main():
    engine = get_engine()
    sql = SQL_FILE.read_text(encoding="utf-8")
    with engine.begin() as conn:
        conn.execute(text(sql))
    log.info("Schema clean selesai dibangun dari %s", SQL_FILE.name)


if __name__ == "__main__":
    main()