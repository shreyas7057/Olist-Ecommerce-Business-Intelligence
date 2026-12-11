from pathlib import Path
import pandas as pd

# Get src directory
BASE_DIR = Path(__file__).resolve().parent.parent

# Dataset directory
DATA_DIR = BASE_DIR / "data"

print("Source directory:", BASE_DIR)
print("Dataset directory:", DATA_DIR)

csv_files = sorted(DATA_DIR.glob("*.csv"))

print(f"\nTotal CSV files found: {len(csv_files)}")

for file in csv_files:
    df = pd.read_csv(file, nrows=3)

    print("\n" + "=" * 60)
    print("File:", file.name)
    print("Columns:", len(df.columns))
    print("Column names:", df.columns.tolist())
    print("\nSample:")
    print(df.head(2).to_string(index=False))