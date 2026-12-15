from src.extract import TABLES, extract_table
from src.load import get_watermark, init_staging_schema, upsert_dataframe
from src.logger import get_logger

logger = get_logger("pipeline")


def run_pipeline():
    logger.info("=== Starting Retail Data Platform EL Pipeline ===")
    init_staging_schema()

    for table_name, pk_col in TABLES:
        try:
            watermark = get_watermark(table_name)
            df = extract_table(table_name, last_watermark=watermark)
            upsert_dataframe(df, table_name, pk_col)
        except Exception as exc:
            logger.error(f"Pipeline failed on table {table_name}: {exc}")
            raise

    logger.info("=== EL Pipeline Completed Successfully ===")


if __name__ == "__main__":
    run_pipeline()
