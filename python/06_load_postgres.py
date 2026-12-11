
import os
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv

from sqlalchemy import create_engine, text, URL

PROJECT_DIR = Path(__file__).resolve().parents[2]

DATA_DIR = PROJECT_DIR / "src" / "data_processed"

PROJECT_DIR = Path(__file__).resolve().parents[2]

DATA_DIR = PROJECT_DIR / "src" / "data_processed"

# .env file is inside src folder
ENV_FILE = PROJECT_DIR / "src" / ".env"

if not ENV_FILE.exists():
    raise FileNotFoundError(
        f".env file not found: {ENV_FILE}"
    )

load_dotenv(dotenv_path=ENV_FILE)

required_variables = [
    "DB_HOST",
    "DB_PORT",
    "DB_NAME",
    "DB_USER",
    "DB_PASSWORD"
]

missing_variables = [
    key for key in required_variables
    if not os.getenv(key)
]

if missing_variables:
    raise EnvironmentError(
        f"Missing environment variables: {missing_variables}"
    )

database_url = URL.create(
    drivername="postgresql+psycopg2",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT")),
    database=os.getenv("DB_NAME")
)

engine = create_engine(
    database_url,
    pool_pre_ping=True
)

datasets = [
    (
        "customers.csv",
        "customers",
        {"dtype": {"customer_zip_code_prefix": "string"}}
    ),
    (
        "geolocation.csv",
        "geolocation",
        {"dtype": {"geolocation_zip_code_prefix": "string"}}
    ),
    (
        "orders.csv",
        "orders",
        {
            "parse_dates": [
                "order_purchase_timestamp",
                "order_approved_at",
                "order_delivered_carrier_date",
                "order_delivered_customer_date",
                "order_estimated_delivery_date"
            ]
        }
    ),
    (
        "order_items.csv",
        "order_items",
        {
            "parse_dates": ["shipping_limit_date"]
        }
    ),
    ("payments.csv", "payments", {}),
    (
        "reviews.csv",
        "reviews",
        {
            "parse_dates": [
                "review_creation_date",
                "review_answer_timestamp"
            ]
        }
    ),
    ("products.csv", "products", {}),
    (
        "sellers.csv",
        "sellers",
        {"dtype": {"seller_zip_code_prefix": "string"}}
    ),
    (
        "category_translation.csv",
        "category_translation",
        {}
    )
]


# -----------------------------------------
# 4. CREATE STAGING SCHEMA
# -----------------------------------------

with engine.begin() as connection:

    connection.execute(
        text("CREATE SCHEMA IF NOT EXISTS staging")
    )

    print("Staging schema is ready!")


# -----------------------------------------
# 5. LOAD DATA INTO POSTGRESQL
# -----------------------------------------

try:

    for filename, table_name, options in datasets:

        file_path = DATA_DIR / filename

        if not file_path.exists():
            raise FileNotFoundError(file_path)

        print("\n" + "=" * 60)
        print(f"Loading: {filename}")
        print("=" * 60)

        total_loaded = 0
        first_chunk = True

        # Read large datasets in chunks
        reader = pd.read_csv(
            file_path,
            chunksize=50000,
            low_memory=False,
            **options
        )

        for chunk in reader:

            chunk.to_sql(
                name=table_name,
                con=engine,
                schema="staging",
                if_exists=(
                    "replace" if first_chunk else "append"
                ),
                index=False,
                chunksize=1000,
                method="multi"
            )

            total_loaded += len(chunk)
            first_chunk = False

            print(
                f"Loaded records: {total_loaded:,}",
                end="\r"
            )

        if first_chunk:
            raise ValueError(
                f"No records found in {filename}"
            )

        # Validate records in PostgreSQL
        with engine.connect() as connection:

            database_count = connection.execute(
                text(
                    f'SELECT COUNT(*) FROM staging."{table_name}"'
                )
            ).scalar_one()

        if database_count != total_loaded:
            raise ValueError(
                f"Row count mismatch for {table_name}"
            )

        print(f"\nTable: staging.{table_name}")
        print(f"Python records: {total_loaded:,}")
        print(f"Database records: {database_count:,}")
        print("Validation: PASSED")


    print("\n" + "=" * 60)
    print("ALL DATASETS LOADED SUCCESSFULLY!")
    print("=" * 60)

except Exception as error:

    print("\nDATABASE LOADING FAILED")
    print(f"Error: {error}")
    raise

finally:
    engine.dispose()
