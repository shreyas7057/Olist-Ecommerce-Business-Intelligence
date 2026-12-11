
from pathlib import Path
import pandas as pd

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

geo = pd.read_csv(
    DATA_DIR / "olist_geolocation_dataset.csv"
)

print("\n========== GEOLOCATION ANALYSIS ==========")

print("Original rows:", len(geo))

geo_clean = geo.drop_duplicates()

print("Rows after exact deduplication:", len(geo_clean))
print("Exact duplicate rows removed:", len(geo) - len(geo_clean))

print(
    "Unique postal code prefixes:",
    geo_clean["geolocation_zip_code_prefix"].nunique()
)

print(
    "Postal prefixes with multiple records:",
    geo_clean.duplicated(
        subset=["geolocation_zip_code_prefix"],
        keep=False
    ).sum()
)

reviews = pd.read_csv(
    DATA_DIR / "olist_order_reviews_dataset.csv"
)

print("\n========== REVIEW ANALYSIS ==========")

print("Total reviews:", len(reviews))

print(
    "Unique review IDs:",
    reviews["review_id"].nunique()
)

print(
    "Repeated review ID rows:",
    reviews.duplicated(subset=["review_id"]).sum()
)

print(
    "Exact duplicate review rows:",
    reviews.duplicated().sum()
)

print(
    "Duplicate review_id + order_id combinations:",
    reviews.duplicated(
        subset=["review_id", "order_id"]
    ).sum()
)

# Display repeated review IDs
duplicate_reviews = reviews[
    reviews.duplicated(
        subset=["review_id"],
        keep=False
    )
].sort_values("review_id")

print("\nSample repeated review records:")

print(
    duplicate_reviews[
        [
            "review_id",
            "order_id",
            "review_score",
            "review_creation_date"
        ]
    ].head(20).to_string(index=False)
)

print("\n========== NULL VALUE ANALYSIS ==========")

for filename in [
    "olist_orders_dataset.csv",
    "olist_products_dataset.csv",
    "olist_order_reviews_dataset.csv"
]:

    df = pd.read_csv(DATA_DIR / filename)

    null_counts = df.isna().sum()

    null_counts = null_counts[null_counts > 0]

    print(f"\nFile: {filename}")

    if null_counts.empty:
        print("No missing values.")
    else:
        print(null_counts.to_string())

OUTPUT_DIR = BASE_DIR / "data_processed"
OUTPUT_DIR.mkdir(exist_ok=True)

geo_clean.to_csv(
    OUTPUT_DIR / "geolocation_deduplicated.csv",
    index=False
)

print("\nInvestigation completed.")
