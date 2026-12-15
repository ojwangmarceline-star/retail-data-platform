import time
import pandas as pd
from Retail_data_platform.src.src.db import get_source_connection
from Retail_data_platform.src.src.logger import get_logger

logger = get_logger("extract")

TABLES = [
    ("categories", "category_id"),
    ("customers", "customer_id"),
    ("addresses", "address_id"),
    ("products", "product_id"),
    ("orders", "order_id"),
    ("order_items", "order_item_id"),
    ("payments", "payment_id"),
]


def extract_table(table_name: str, last_watermark=None, retries: int = 3) -> pd.DataFrame:
    if retries < 1:
        raise ValueError("retries must be at least 1")

    for attempt in range(1, retries + 1):
        try:
            with get_source_connection() as conn:
                if last_watermark is not None:
                    query = f"SELECT * FROM shop.{table_name} WHERE updated_at > %s ORDER BY updated_at ASC;"
                    df = pd.read_sql_query(query, conn, params=(last_watermark,))
                else:
                    query = f"SELECT * FROM shop.{table_name} ORDER BY updated_at ASC;"
                    df = pd.read_sql_query(query, conn)

                logger.info(f"Extracted {len(df)} rows from shop.{table_name} (watermark={last_watermark})")
                return df
        except Exception as exc:
            logger.warning(f"Attempt {attempt}/{retries} failed extracting {table_name}: {exc}")
            if attempt == retries:
                logger.error(f"All retries failed for {table_name}")
                raise
            time.sleep(2 ** attempt)

    raise RuntimeError(f"Failed to extract {table_name}")
