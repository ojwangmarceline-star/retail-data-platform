import pandas as pd
from psycopg2.extras import execute_values
from Retail_data_platform.src.src.db import get_warehouse_connection
from Retail_data_platform.src.src.logger import get_logger

logger = get_logger("load")


def init_staging_schema():
    with get_warehouse_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("CREATE SCHEMA IF NOT EXISTS staging;")
            cur.execute("""
                CREATE TABLE IF NOT EXISTS staging._etl_watermarks (
                    table_name TEXT PRIMARY KEY,
                    last_updated_at TIMESTAMPTZ,
                    rows_loaded INT,
                    synced_at TIMESTAMPTZ DEFAULT NOW()
                );
            """)
        conn.commit()
    logger.info("Verified staging schema and watermark table.")


def get_watermark(table_name: str):
    with get_warehouse_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT last_updated_at FROM staging._etl_watermarks WHERE table_name = %s;",
                (table_name,),
            )
            row = cur.fetchone()
            return row[0] if row else None


def _pg_type(dtype) -> str:
    s = str(dtype)
    if "int" in s:
        return "BIGINT"
    if "float" in s:
        return "NUMERIC"
    if "bool" in s:
        return "BOOLEAN"
    if "datetime" in s:
        return "TIMESTAMPTZ"
    return "TEXT"


def upsert_dataframe(df: pd.DataFrame, table_name: str, pk_col: str):
    if df.empty:
        logger.info(f"No new/updated rows to load for staging.{table_name}.")
        return

    cols = list(df.columns)
    col_defs = ", ".join(
        f"{c} {_pg_type(df[c].dtype)}{' PRIMARY KEY' if c == pk_col else ''}"
        for c in cols
    )

    records = [
        tuple(None if pd.isna(v) else (v.item() if hasattr(v, "item") else v) for v in row)
        for row in df.itertuples(index=False, name=None)
    ]

    col_names = ", ".join(cols)
    update_cols = [c for c in cols if c != pk_col]
    update_clause = ", ".join(f"{c} = EXCLUDED.{c}" for c in update_cols)

    upsert_sql = f"""
        INSERT INTO staging.{table_name} ({col_names})
        VALUES %s
        ON CONFLICT ({pk_col}) DO UPDATE SET {update_clause};
    """

    max_updated_at = df["updated_at"].max() if "updated_at" in df.columns else None

    with get_warehouse_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(f"CREATE TABLE IF NOT EXISTS staging.{table_name} ({col_defs});")
            execute_values(cur, upsert_sql, records)
            cur.execute(
                """
                INSERT INTO staging._etl_watermarks (table_name, last_updated_at, rows_loaded, synced_at)
                VALUES (%s, %s, %s, NOW())
                ON CONFLICT (table_name) DO UPDATE SET
                    last_updated_at = EXCLUDED.last_updated_at,
                    rows_loaded = EXCLUDED.rows_loaded,
                    synced_at = NOW();
                """,
                (table_name, max_updated_at, len(df)),
            )
        conn.commit()

    logger.info(f"Upserted {len(df)} rows into staging.{table_name} (new watermark={max_updated_at})")
