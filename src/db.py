import psycopg2
from Retail_data_platform.src.src.config import SOURCE_DB, WAREHOUSE_DB


def get_source_connection():
    return psycopg2.connect(**SOURCE_DB)


def get_warehouse_connection():
    return psycopg2.connect(**WAREHOUSE_DB)


if __name__ == "__main__":
    print("Testing Source DB connection...")
    with get_source_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) FROM shop.customers;")
            print(f"Source OK! shop.customers count = {cur.fetchone()[0]}")

    print("Testing Warehouse DB connection...")
    with get_warehouse_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT current_database();")
            print(f"Warehouse OK! Connected to = {cur.fetchone()[0]}")
