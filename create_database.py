# 1. Import the required libraries for handling CSV files and connecting to PostgreSQL
from pathlib import Path
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL
from getpass import getpass

# 2. Locate the extracted dataset folder and count the CSV files
data_folder = Path.home() / "Downloads" / "data" / "data"
csv_files = list(data_folder.glob("*.csv"))
print("Total CSV files:", len(csv_files))

# 3. Create a connection to the ecommerce_db PostgreSQL database
engine = create_engine(
    URL.create(
        "postgresql+psycopg2",
        username="postgres",
        password=getpass("Enter PostgreSQL password: "),
        host="localhost",
        port=5432,
        database="ecommerce_db"
    )
)

# 4. Verify that the connection is using the correct database
with engine.connect() as conn:
    print(conn.execute(text("SELECT current_database()")).scalar())

# 5. Read each CSV file and upload its data into a separate PostgreSQL table
for file in csv_files:
    df = pd.read_csv(file)
    table_name = file.stem.lower()

    df.to_sql(
        table_name,
        engine,
        if_exists="fail",
        index=False,
        chunksize=1000
    )

    print(f"{table_name} uploaded successfully!")