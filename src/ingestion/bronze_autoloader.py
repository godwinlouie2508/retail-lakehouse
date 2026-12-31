"""Load landed CSV files into bronze Delta tables with Auto Loader.

Bronze is append-only and keeps every business column as a string: bad values must reach
the warehouse so dbt can quarantine them, instead of being lost at the door.
The checkpoint makes each file load exactly once, so reruns are safe.
"""

import argparse
import os

ENTITIES: dict[str, list[str]] = {
    "customers": [
        "customer_id", "first_name", "last_name", "email", "city", "state", "segment",
        "created_at", "updated_at",
    ],
    "products": [
        "product_id", "product_name", "category", "unit_cost", "list_price", "updated_at",
    ],
    "orders": ["order_id", "customer_id", "order_ts", "status", "channel", "updated_at"],
    "order_items": [
        "order_id", "line_number", "product_id", "quantity", "unit_price", "discount_pct",
        "updated_at",
    ],
}  # fmt: skip


def string_schema(columns: list[str]) -> str:
    return ", ".join(f"{column} STRING" for column in columns)


def ingest(spark, catalog: str, entity: str, columns: list[str]) -> None:
    from pyspark.sql import functions as F

    source = f"/Volumes/{catalog}/landing/files/{entity}"
    checkpoint = f"/Volumes/{catalog}/landing/checkpoints/bronze_{entity}"
    target = f"{catalog}.bronze.{entity}"

    # Create source folder and table up front so dbt works even before the first file lands.
    os.makedirs(source, exist_ok=True)
    spark.sql(
        f"CREATE TABLE IF NOT EXISTS {target} ({string_schema(columns)}, "
        "_rescued_data STRING, _source_file STRING, _ingested_at TIMESTAMP)"
    )

    stream = (
        spark.readStream.format("cloudFiles")
        .option("cloudFiles.format", "csv")
        .option("header", "true")
        .option("rescuedDataColumn", "_rescued_data")  # unexpected columns land here
        .schema(string_schema(columns))
        .load(source)
        .select(
            *columns,
            "_rescued_data",
            F.col("_metadata.file_path").alias("_source_file"),
            F.current_timestamp().alias("_ingested_at"),
        )
    )
    query = (
        stream.writeStream.option("checkpointLocation", checkpoint)
        .trigger(availableNow=True)
        .toTable(target)
    )
    query.awaitTermination()
    print(f"{target}: {spark.table(target).count()} rows in total")


def main() -> None:
    from pyspark.sql import SparkSession

    parser = argparse.ArgumentParser()
    parser.add_argument("--catalog", required=True)
    args = parser.parse_args()

    spark = SparkSession.builder.getOrCreate()
    for entity, columns in ENTITIES.items():
        ingest(spark, args.catalog, entity, columns)


if __name__ == "__main__":
    main()
