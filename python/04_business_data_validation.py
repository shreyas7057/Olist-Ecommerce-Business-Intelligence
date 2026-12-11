
from pathlib import Path
import pandas as pd

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

orders = pd.read_csv(
    DATA_DIR / "olist_orders_dataset.csv"
)

timestamp_columns = [
    "order_approved_at",
    "order_delivered_carrier_date",
    "order_delivered_customer_date"
]

print("\n========== ORDER STATUS ANALYSIS ==========")

status_summary = orders.groupby(
    "order_status"
).agg(
    total_orders=("order_id", "count"),
    missing_approval=("order_approved_at",
                      lambda x: x.isna().sum()),
    missing_carrier_date=(
        "order_delivered_carrier_date",
        lambda x: x.isna().sum()
    ),
    missing_delivery_date=(
        "order_delivered_customer_date",
        lambda x: x.isna().sum()
    )
)

print(status_summary.to_string())

products = pd.read_csv(
    DATA_DIR / "olist_products_dataset.csv"
)

print("\n========== PRODUCT ANALYSIS ==========")

print("Missing values:")
print(products.isna().sum().to_string())

print(
    "\nProducts without category:",
    products["product_category_name"].isna().sum()
)

print(
    "Products without physical attributes:",
    products[
        [
            "product_weight_g",
            "product_length_cm",
            "product_height_cm",
            "product_width_cm"
        ]
    ].isna().any(axis=1).sum()
)

reviews = pd.read_csv(
    DATA_DIR / "olist_order_reviews_dataset.csv"
)

print("\n========== REVIEW RELATIONSHIP ANALYSIS ==========")

# How many review IDs belong to multiple orders?
review_orders = reviews.groupby(
    "review_id"
)["order_id"].nunique()

print(
    "Review IDs linked to multiple orders:",
    (review_orders > 1).sum()
)

# How many orders have multiple review records?
order_reviews = reviews.groupby(
    "order_id"
).size()

print(
    "Orders with multiple review records:",
    (order_reviews > 1).sum()
)

print("\nReview score distribution:")

print(
    reviews["review_score"]
    .value_counts()
    .sort_index()
    .to_string()
)

print("\n========== VALIDATION COMPLETED ==========")
