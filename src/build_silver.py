from sqlalchemy import create_engine, text
import time
from config import DB_URL, SILVER_SCHEMA, INIT_SILVER_PATH

SILVER_TABLES = [
    "transactions",
    "addresses",
    "buildings",
    "documents",
    "parcels",
    "premises",
    "properties",
    "relations",
]

def run_sql_file(engine, sql_file_path):
    sql_script = sql_file_path.read_text(encoding='utf-8')
    raw_conn = engine.raw_connection()
    try:
        with raw_conn.cursor() as curr:
            curr.execute(sql_script)
        raw_conn.commit()
    except Exception as e:
        raw_conn.rollback()
        raise e
    finally:
        raw_conn.close()

def main():
    start = time.perf_counter()
    engine = create_engine(DB_URL)

    print(f"Initializing Silver schema '{SILVER_SCHEMA}'...")
    run_sql_file(engine, INIT_SILVER_PATH)

    with engine.connect() as conn:
        for table in SILVER_TABLES:
            count = conn.execute(
                text(f'SELECT COUNT(*) FROM {SILVER_SCHEMA}.{table}')
            ).scalar_one()
            print(f"Table '{SILVER_SCHEMA}.{table}' has {count} rows.")

    elapsed = time.perf_counter() - start
    print(f"Silver schema initialization completed in {elapsed:.2f} seconds.")

if __name__ == "__main__":
    main()