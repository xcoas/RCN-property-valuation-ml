import geopandas as gpd
import pandas as pd
from sqlalchemy import create_engine, inspect
from config import BRONZE_SCHEMA, DB_URL, RAW_DATA_GML
import numpy as np

engine = create_engine(DB_URL)
inspector = inspect(engine)

db_tables = inspector.get_table_names(schema=BRONZE_SCHEMA)
db_tables_map = {table.lower(): table for table in db_tables}

layers_info = gpd.list_layers(RAW_DATA_GML)

def normalize_cell(val):
  if isinstance(val, np.ndarray):
    if val.size == 0:
      return None
    return ", ".join(str(x) for x in val.tolist())
  if isinstance(val, (list, tuple)):
    if len(val) == 0:
      return None
    return ", ".join(str(x) for x in val)
  return val

for layer in layers_info['name'].tolist():
    target_table = db_tables_map.get(layer.lower())
    if not target_table:
        print(f'Skipped {layer} layer - no table in schema {BRONZE_SCHEMA}')
        continue

    gdf = gpd.read_file(RAW_DATA_GML, layer=layer)
    df = pd.DataFrame(gdf)

    db_cols = [
        col['name'] for col in inspector.get_columns(target_table, schema=BRONZE_SCHEMA)
    ]
    df_cols_map = {col.lower(): col for col in df.columns}
    matched_cols = [
        df_cols_map[db_col.lower()]
        for db_col in db_cols
        if db_col.lower() in df_cols_map
    ]
    rename_map = {
        df_cols_map[db_col.lower()]: db_col
        for db_col in db_cols
        if db_col.lower() in df_cols_map
    }

    df = df[matched_cols].rename(columns=rename_map)

    if 'geometry' in df.columns:
        df['geometry'] = df['geometry'].apply(
            lambda geom: geom.wkt if geom is not None and not geom.is_empty else None
        )

    for col in df.select_dtypes(include=["object"]).columns:
        df[col] = df[col].apply(normalize_cell)

    df.to_sql(
        name=target_table,
        con=engine,
        schema=BRONZE_SCHEMA,
        if_exists='append',
        index=False,
        chunksize=1000,
    )
    print(f'Loaded {len(df)} rows into {BRONZE_SCHEMA}.{target_table}')