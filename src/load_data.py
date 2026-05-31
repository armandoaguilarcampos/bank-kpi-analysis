"""
load_data.py
------------
Loads the UCI Bank Marketing dataset (bank-additional-full.csv)
into a local MySQL database for further SQL and Python analysis.

Author: Armando Aguilar
"""

import os
import logging
import pandas as pd
from sqlalchemy import create_engine, text
from dotenv import load_dotenv

# ── Logging setup ────────────────────────────────────────────────────────────
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S"
)
log = logging.getLogger(__name__)

# ── Config ───────────────────────────────────────────────────────────────────
load_dotenv()

RAW_PATH = os.path.join("data", "raw", "bank-additional-full.csv")
PROCESSED_PATH = os.path.join("data", "processed", "bank_clean.csv")
TABLE_NAME = "bank_marketing"

DB_URL = (
    f"mysql+mysqlconnector://"
    f"{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}"
    f"@{os.getenv('DB_HOST')}:{os.getenv('DB_PORT')}"
    f"/{os.getenv('DB_NAME')}"
)


# ── Step 1: Load raw CSV ─────────────────────────────────────────────────────
def load_raw(path: str) -> pd.DataFrame:
    log.info(f"Reading CSV from: {path}")
    df = pd.read_csv(path, sep=";")
    log.info(f"Raw shape: {df.shape[0]:,} rows × {df.shape[1]} columns")
    return df


# ── Step 2: Clean and type-cast ──────────────────────────────────────────────
def clean(df: pd.DataFrame) -> pd.DataFrame:
    log.info("Cleaning dataset...")

    original_rows = len(df)

    # Rename target column to something SQL-friendly
    df = df.rename(columns={"y": "subscribed"})

    # Replace "unknown" strings with proper NaN
    df = df.replace("unknown", pd.NA)

    # Strip whitespace from all string columns
    str_cols = df.select_dtypes(include="str").columns
    df[str_cols] = df[str_cols].apply(lambda col: col.str.strip())

    # Encode target: yes → 1, no → 0
    df["subscribed_flag"] = df["subscribed"].map({"yes": 1, "no": 0})

    # Explicit dtypes for MySQL compatibility
    int_cols = ["age", "duration", "campaign", "pdays",
                "previous", "subscribed_flag"]
    for col in int_cols:
        df[col] = pd.to_numeric(df[col], errors="coerce")

    float_cols = ["emp.var.rate", "cons.price.idx",
                  "cons.conf.idx", "euribor3m", "nr.employed"]
    for col in float_cols:
        df[col] = pd.to_numeric(df[col], errors="coerce")

    # Rename columns: dots → underscores (MySQL doesn't like dots)
    df.columns = df.columns.str.replace(".", "_", regex=False)

    # Report nulls
    null_counts = df.isnull().sum()
    null_cols   = null_counts[null_counts > 0]
    if not null_cols.empty:
        log.info("Columns with nulls (from 'unknown' replacement):")
        for col, count in null_cols.items():
            pct = count / len(df) * 100
            log.info(f"   {col}: {count:,} nulls ({pct:.1f}%)")

    log.info(f"Clean shape: {df.shape[0]:,} rows × {df.shape[1]} columns")
    log.info(f"Rows dropped: {original_rows - len(df)}")
    return df


# ── Step 3: Save processed CSV ───────────────────────────────────────────────
def save_processed(df: pd.DataFrame, path: str) -> None:
    df.to_csv(path, index=False)
    log.info(f"Processed CSV saved to: {path}")


# ── Step 4: Load into MySQL ──────────────────────────────────────────────────
def load_to_mysql(df: pd.DataFrame, table: str) -> None:
    log.info(f"Connecting to MySQL...")
    engine = create_engine(DB_URL)

    with engine.connect() as conn:
        conn.execute(text(f"DROP TABLE IF EXISTS {table}"))
        conn.commit()
        log.info(f"Table '{table}' dropped (if existed)")

    df.to_sql(
        name=table,
        con=engine,
        if_exists="replace",
        index=False,
        chunksize=1000,
        method="multi"
    )
    log.info(f"Data loaded into MySQL table '{table}'")

    # Verify row count in DB
    with engine.connect() as conn:
        result = conn.execute(text(f"SELECT COUNT(*) FROM {table}"))
        db_rows = result.scalar()
    log.info(f"Verification: {db_rows:,} rows in MySQL table '{table}'")

    if db_rows != len(df):
        log.warning(f"Row count mismatch! DataFrame: {len(df):,} vs MySQL: {db_rows:,}")
    else:
        log.info("✅ Row count matches — load successful")


# ── Main ─────────────────────────────────────────────────────────────────────
def main():
    log.info("=" * 55)
    log.info("Bank Marketing — Data Load Pipeline")
    log.info("=" * 55)

    df_raw = load_raw(RAW_PATH)
    df_clean = clean(df_raw)
    save_processed(df_clean, PROCESSED_PATH)
    load_to_mysql(df_clean, TABLE_NAME)

    log.info("=" * 55)
    log.info("Pipeline complete.")
    log.info("=" * 55)


if __name__ == "__main__":
    main()