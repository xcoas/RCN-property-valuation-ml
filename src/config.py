import os
from pathlib import Path
from dotenv import load_dotenv

BASE_DIR = Path(__file__).resolve().parent.parent
ENV_FILE = BASE_DIR / '.env'

# loading dotenv variables from .env
load_dotenv(dotenv_path=ENV_FILE)

DB_URL = os.getenv('DB_URL')
GML_NAME = os.getenv('GML_NAME')
BRONZE_SCHEMA = 'bronze'
SILVER_SCHEMA = 'silver'

RAW_DATA_FILEPATH = BASE_DIR / 'data/raw'
RAW_DATA_GML = RAW_DATA_FILEPATH / f'{GML_NAME}.gml'

INIT_BRONZE_PATH = BASE_DIR / 'sql/bronze/01_init_bronze.sql'
INIT_SILVER_PATH = BASE_DIR / 'sql/silver/02_init_silver.sql'

if not DB_URL:
    raise ValueError('No variable named DB_URL in .env file')

if not GML_NAME:
    raise ValueError('No variable named GML_NAME in .env file')