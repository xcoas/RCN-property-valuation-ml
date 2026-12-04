import xml.etree.ElementTree as ET
import pandas as pd
from sqlalchemy import create_engine, text
from config import BRONZE_SCHEMA, DB_URL, RAW_DATA_GML

GML_ID = "{http://www.opengis.net/gml/3.2}id"
XLINK_HREF = "{http://www.w3.org/1999/xlink}href"

TARGET_RELATIONS = {
    ("RCN_Transakcja", "nieruchomosc"): "transakcja_nieruchomosc",
    ("RCN_Transakcja", "podstawaPrawna"): "transakcja_dokument",
    ("RCN_Nieruchomosc", "dzialka"): "nieruchomosc_dzialka",
    ("RCN_Nieruchomosc", "budynek"): "nieruchomosc_budynek",
    ("RCN_Nieruchomosc", "lokal"): "nieruchomosc_lokal",
    ("RCN_Dzialka", "adresDzialki"): "dzialka_adres",
    ("RCN_Budynek", "adresBudynku"): "budynek_adres",
    ("RCN_Lokal", "adresBudynkuZLokalem"): "lokal_adres",
}

def extract_relations(gml_path: str) -> pd.DataFrame:
    rows = []

    root = ET.parse(gml_path).getroot()

    for parent in root.iter():
        parent_gml_id = parent.attrib.get(GML_ID)
        if not parent_gml_id:
            continue
        parent_tag = parent.tag.split('}')[-1]

        for child in parent.iter():
            child_tag = child.tag.split('}')[-1]
            rel_name = TARGET_RELATIONS.get((parent_tag, child_tag))
            if not rel_name:
                continue

            href = child.attrib.get(XLINK_HREF)
            if href:
                target_gml_id = href.lstrip('#')
                rows.append({
                    "source_gml_id": parent_gml_id,
                    "target_gml_id": target_gml_id,
                    "relation_type": rel_name,
                    "source_layer": parent_tag,
                    "ref_tag": child_tag,
                })

    df = pd.DataFrame(rows).drop_duplicates()
    return df

def main():
    engine = create_engine(DB_URL)
    df_rel = extract_relations(RAW_DATA_GML)

    table_name = 'rcn_relations'
    with engine.begin() as conn:
        conn.execute(text(f"""
            CREATE TABLE IF NOT EXISTS {BRONZE_SCHEMA}.{table_name} (
                source_gml_id TEXT NOT NULL,
                target_gml_id TEXT NOT NULL,
                relation_type TEXT NOT NULL,
                source_layer TEXT NOT NULL,
                ref_tag TEXT NOT NULL
            );
        """))
        conn.execute(text(f"TRUNCATE TABLE {BRONZE_SCHEMA}.{table_name};"))

    df_rel.to_sql(
        name=table_name,
        con=engine,
        schema=BRONZE_SCHEMA,
        if_exists="append",
        index=False,
        chunksize=2000,
    )
    print(f"Loaded {len(df_rel)} unique relations into {BRONZE_SCHEMA}.{table_name}")

if __name__ == "__main__":
    main()