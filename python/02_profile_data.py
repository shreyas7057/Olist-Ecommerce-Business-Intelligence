
from pathlib import Path
import pandas as pd

BASE_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = BASE_DIR / "data"

OUTPUT_DIR = BASE_DIR.parent / "documentation" / "data_profile"
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

table_summary = []
null_summary = []

csv_files = sorted(DATA_DIR.glob("*.csv"))

for file in csv_files:

    print(f"\nProcessing: {file.name}")

    df = pd.read_csv(file, low_memory=False)

    rows, columns = df.shape

    duplicate_rows = int(df.duplicated().sum())

    total_missing = int(df.isna().sum().sum())

    missing_percentage = (
        total_missing / (rows * columns) * 100
        if rows * columns else 0
    )

    table_summary.append({
        "table_name": file.name,
        "total_rows": rows,
        "total_columns": columns,
        "duplicate_rows": duplicate_rows,
        "missing_values": total_missing,
        "missing_percentage": round(missing_percentage, 2)
    })

    for column in df.columns:

        missing_count = int(df[column].isna().sum())

        if missing_count > 0:

            null_summary.append({
                "table_name": file.name,
                "column_name": column,
                "missing_count": missing_count,
                "missing_percentage": round(
                    missing_count / rows * 100, 2
                )
            })

    print(f"Rows: {rows:,}")
    print(f"Columns: {columns}")
    print(f"Duplicate rows: {duplicate_rows:,}")
    print(f"Missing values: {total_missing:,}")

    del df


table_profile = pd.DataFrame(table_summary)
column_profile = pd.DataFrame(null_summary)

table_profile.to_csv(
    OUTPUT_DIR / "table_profile.csv",
    index=False
)

column_profile.to_csv(
    OUTPUT_DIR / "column_null_profile.csv",
    index=False
)

def load_columns(filename, columns):

    return pd.read_csv(
        DATA_DIR / filename,
        usecols=columns,
        low_memory=False
    )


def check_primary_key(df, table_name, key_columns):

    duplicate_count = int(
        df.duplicated(subset=key_columns).sum()
    )

    missing_count = int(
        df[key_columns].isna().any(axis=1).sum()
    )

    print(f"\nTable: {table_name}")
    print(f"Key: {key_columns}")
    print(f"Duplicate key rows: {duplicate_count}")
    print(f"Missing key rows: {missing_count}")


customers = load_columns(
    "olist_customers_dataset.csv",
    ["customer_id"]
)

orders = load_columns(
    "olist_orders_dataset.csv",
    ["order_id", "customer_id"]
)

products = load_columns(
    "olist_products_dataset.csv",
    ["product_id"]
)

sellers = load_columns(
    "olist_sellers_dataset.csv",
    ["seller_id"]
)

order_items = load_columns(
    "olist_order_items_dataset.csv",
    ["order_id", "order_item_id", "product_id", "seller_id"]
)

payments = load_columns(
    "olist_order_payments_dataset.csv",
    ["order_id", "payment_sequential"]
)

reviews = load_columns(
    "olist_order_reviews_dataset.csv",
    ["review_id", "order_id"]
)


check_primary_key(customers, "Customers", ["customer_id"])
check_primary_key(orders, "Orders", ["order_id"])
check_primary_key(products, "Products", ["product_id"])
check_primary_key(sellers, "Sellers", ["seller_id"])

check_primary_key(
    order_items,
    "Order Items",
    ["order_id", "order_item_id"]
)

check_primary_key(
    payments,
    "Payments",
    ["order_id", "payment_sequential"]
)

check_primary_key(reviews, "Reviews", ["review_id"])

def check_foreign_key(
    child_df,
    child_column,
    parent_df,
    parent_column,
    relationship
):

    valid_values = child_df[child_column].dropna()

    unmatched = int(
        (~valid_values.isin(parent_df[parent_column])).sum()
    )

    missing = int(child_df[child_column].isna().sum())

    print(f"\n{relationship}")
    print(f"Unmatched records: {unmatched}")
    print(f"Missing references: {missing}")


check_foreign_key(
    orders,
    "customer_id",
    customers,
    "customer_id",
    "Orders -> Customers"
)

check_foreign_key(
    order_items,
    "order_id",
    orders,
    "order_id",
    "Order Items -> Orders"
)

check_foreign_key(
    order_items,
    "product_id",
    products,
    "product_id",
    "Order Items -> Products"
)

check_foreign_key(
    order_items,
    "seller_id",
    sellers,
    "seller_id",
    "Order Items -> Sellers"
)

check_foreign_key(
    payments,
    "order_id",
    orders,
    "order_id",
    "Payments -> Orders"
)

check_foreign_key(
    reviews,
    "order_id",
    orders,
    "order_id",
    "Reviews -> Orders"
)


print("\nData profiling completed successfully!")

print(f"\nReports saved inside: {OUTPUT_DIR}")
