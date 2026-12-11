
from pathlib import Path
import pandas as pd

BASE_DIR = Path(__file__).resolve().parent.parent

RAW_DIR = BASE_DIR / "data"
OUTPUT_DIR = BASE_DIR / "data_processed"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


def load_csv(filename):

    file_path = RAW_DIR / filename

    if not file_path.exists():
        raise FileNotFoundError(file_path)

    return pd.read_csv(file_path, low_memory=False)


def save_csv(df, filename):

    output_path = OUTPUT_DIR / filename

    df.to_csv(output_path, index=False)

    print(
        f"Saved: {filename} | Rows: {len(df):,}"
    )

customers = load_csv(
    "olist_customers_dataset.csv"
)

customers["customer_zip_code_prefix"] = (
    customers["customer_zip_code_prefix"]
    .astype("string")
    .str.zfill(5)
)

save_csv(customers, "customers.csv")

geo = load_csv(
    "olist_geolocation_dataset.csv"
)

geo["geolocation_zip_code_prefix"] = (
    geo["geolocation_zip_code_prefix"]
    .astype("string")
    .str.zfill(5)
)

original_geo_rows = len(geo)

geo = geo.drop_duplicates().copy()

print(
    "\nGeolocation duplicate rows removed:",
    original_geo_rows - len(geo)
)

save_csv(geo, "geolocation.csv")

orders = load_csv(
    "olist_orders_dataset.csv"
)

date_columns = [
    "order_purchase_timestamp",
    "order_approved_at",
    "order_delivered_carrier_date",
    "order_delivered_customer_date",
    "order_estimated_delivery_date"
]

for column in date_columns:

    orders[column] = pd.to_datetime(
        orders[column],
        errors="coerce"
    )

# Missing timestamp indicators
orders["missing_approval_flag"] = (
    orders["order_approved_at"].isna().astype("int8")
)

orders["missing_carrier_flag"] = (
    orders["order_delivered_carrier_date"]
    .isna().astype("int8")
)

orders["missing_delivery_flag"] = (
    orders["order_delivered_customer_date"]
    .isna().astype("int8")
)

# Flag delivered orders with incomplete timestamps
required_delivery_dates = [
    "order_approved_at",
    "order_delivered_carrier_date",
    "order_delivered_customer_date"
]

orders["delivered_timestamp_issue_flag"] = (
    orders["order_status"].eq("delivered")
    & orders[required_delivery_dates].isna().any(axis=1)
).astype("int8")

# Check chronological sequence of timestamps
sequence_issue = pd.Series(
    False,
    index=orders.index
)

date_pairs = [
    ("order_purchase_timestamp", "order_approved_at"),
    ("order_approved_at", "order_delivered_carrier_date"),
    (
        "order_delivered_carrier_date",
        "order_delivered_customer_date"
    )
]

for earlier, later in date_pairs:

    valid = (
        orders[earlier].notna()
        & orders[later].notna()
    )

    sequence_issue |= (
        valid & (orders[later] < orders[earlier])
    )

orders["timestamp_sequence_issue_flag"] = (
    sequence_issue.astype("int8")
)

save_csv(orders, "orders.csv")

items = load_csv(
    "olist_order_items_dataset.csv"
)

items["shipping_limit_date"] = pd.to_datetime(
    items["shipping_limit_date"],
    errors="coerce"
)

save_csv(items, "order_items.csv")

payments = load_csv(
    "olist_order_payments_dataset.csv"
)

save_csv(payments, "payments.csv")

reviews = load_csv(
    "olist_order_reviews_dataset.csv"
)

reviews.insert(
    0,
    "review_key",
    range(1, len(reviews) + 1)
)

reviews["review_creation_date"] = pd.to_datetime(
    reviews["review_creation_date"],
    errors="coerce"
)

reviews["review_answer_timestamp"] = pd.to_datetime(
    reviews["review_answer_timestamp"],
    errors="coerce"
)

reviews["missing_comment_title_flag"] = (
    reviews["review_comment_title"].isna().astype("int8")
)

reviews["missing_comment_message_flag"] = (
    reviews["review_comment_message"].isna().astype("int8")
)

save_csv(reviews, "reviews.csv")

products = load_csv(
    "olist_products_dataset.csv"
)

# Correct source column spelling
products = products.rename(
    columns={
        "product_name_lenght": "product_name_length",
        "product_description_lenght":
            "product_description_length"
    }
)

products["missing_category_flag"] = (
    products["product_category_name"]
    .isna()
    .astype("int8")
)

products["product_category_reporting"] = (
    products["product_category_name"]
    .fillna("unknown")
)

physical_columns = [
    "product_weight_g",
    "product_length_cm",
    "product_height_cm",
    "product_width_cm"
]

products["missing_physical_attributes_flag"] = (
    products[physical_columns]
    .isna()
    .any(axis=1)
    .astype("int8")
)

save_csv(products, "products.csv")

sellers = load_csv(
    "olist_sellers_dataset.csv"
)

sellers["seller_zip_code_prefix"] = (
    sellers["seller_zip_code_prefix"]
    .astype("string")
    .str.zfill(5)
)

save_csv(sellers, "sellers.csv")

translation = load_csv(
    "product_category_name_translation.csv"
)

save_csv(
    translation,
    "category_translation.csv"
)


assert orders["order_id"].is_unique
assert customers["customer_id"].is_unique
assert products["product_id"].is_unique
assert sellers["seller_id"].is_unique
assert reviews["review_key"].is_unique

assert len(orders) == 99441
assert len(reviews) == 99224

print("\n" + "=" * 55)
print("ETL PREPARATION COMPLETED SUCCESSFULLY")
print("=" * 55)

print("\nProcessed folder:", OUTPUT_DIR)
