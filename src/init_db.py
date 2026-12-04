from sqlalchemy import create_engine, text
from config import DB_URL, INIT_BRONZE_PATH

# loading database init sql script
sql_script = INIT_BRONZE_PATH.read_text(encoding='utf-8')

# creating engine using database url
engine = create_engine(DB_URL)

with engine.begin() as conn:
    # splitting sql commands on ;
    for statement in sql_script.split(';'):
        cleaned = statement.strip()
        if cleaned:
            conn.execute(text(cleaned))