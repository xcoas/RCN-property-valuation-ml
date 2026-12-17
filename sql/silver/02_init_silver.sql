-- Builds and cleans Silver layer with English naming normalizing types

CREATE SCHEMA IF NOT EXISTS silver;

-- parsing ownership share rations from the Bronze RCN tables
CREATE OR REPLACE FUNCTION silver.parse_share_ratio(raw_val TEXT)
RETURNS NUMERIC(10, 4)
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
	cleaned TEXT;
	parts TEXT[];
	num_val NUMERIC;
	den_val NUMERIC;
BEGIN
	IF raw_val IS NULL THEN
		RETURN NULL;
	END IF;

	cleaned := btrim(raw_val);
	IF cleaned = '' THEN
		RETURN NULL;
	END IF;

	IF position('/' in cleaned) > 0 THEN
		parts := string_to_array(cleaned, '/');
		IF array_length(parts, 1) <> 2 THEN
			RETURN NULL;
		END IF;

		BEGIN
			num_val := btrim(parts[1])::NUMERIC;
			den_val := btrim(parts[2])::NUMERIC;
		EXCEPTION WHEN OTHERS THEN
			RETURN NULL;
		END;

		IF den_val IS NULL OR den_val = 0 THEN
			RETURN NULL;
		END IF;

		RETURN round((num_val / den_val)::NUMERIC, 4);
	END IF;

	-- different conversion if string is not for example 1/3 but 0,3
	BEGIN
		num_val := replace(cleaned, ',', '.')::NUMERIC;
		RETURN round(num_val::NUMERIC, 4);
	EXCEPTION WHEN OTHERS THEN
		RETURN NULL;
	END;
END;
$$;

-- parsing text columns to numeric if possible
CREATE OR REPLACE FUNCTION silver.try_to_numeric(raw_val TEXT)
RETURNS NUMERIC
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
	cleaned TEXT;
	numeric_val NUMERIC;
BEGIN
	IF raw_val IS NULL THEN
		RETURN NULL;
	END IF;	
	
	-- deleting every white space
	cleaned := regexp_replace(btrim(raw_val), '\s+', '', 'g');
	cleaned := replace(cleaned, ',', '.');
	
	if cleaned = '' THEN
		RETURN NULL;
	END IF;
	
	BEGIN
		numeric_val := cleaned::NUMERIC;
		RETURN round(numeric_val, 4);
	EXCEPTION WHEN OTHERS THEN
		RETURN NULL;
	END;	
END;
$$;

-- 1. Transactions
DROP TABLE IF EXISTS silver.transactions CASCADE;
CREATE TABLE silver.transactions AS
SELECT 
	gml_id,
	NULLIF(btrim(przestrzennazw), '') AS namespace,
	NULLIF(btrim(lokalnyid), '') AS local_id,
	wersjaid AS version_id,
	NULLIF(btrim(oznaczenietransakcji), '') AS transaction_code,
	rodzajtransakcji AS transaction_type_code,
	rodzajrynku AS market_type_code,
	stronasprzedajaca AS seller_count,
	stronakupujaca AS buyer_count,
	silver.try_to_numeric(cenatransakcjibrutto::TEXT)::NUMERIC(14, 2) AS transaction_price_pln,
	silver.try_to_numeric(kwotapodatkuvat::TEXT)::NUMERIC(14, 2) AS vat_amount_pln
FROM bronze.rcn_transakcja;

-- 2. Addresses
DROP TABLE IF EXISTS silver.addresses CASCADE;
CREATE TABLE silver.addresses AS
SELECT
	gml_id,
	NULLIF(btrim(miejscowosc), '') AS city,
	NULLIF(btrim(ulica), '') AS street,
	NULLIF(btrim(numerporzadkowy), '') AS street_number
FROM bronze.rcn_adres;

-- 3. Buildings
DROP TABLE IF EXISTS silver.buildings CASCADE;
CREATE TABLE silver.buildings AS
SELECT
	gml_id,
	NULLIF(btrim(idbudynku), '') AS building_id,
	rodzajbudynku AS building_type_code,
	powierzchniauzytkowabudynku::NUMERIC(12, 2) AS usable_area_sqm,
	NULLIF(btrim(powierzchniauzytkowabudynku_uom), '') AS usable_area_uom,
	cenabudynkubrutto::NUMERIC(14, 2) AS building_price_pln,
	kwotapodatkuvat::NUMERIC(14, 2) AS vat_amount_pln,
	NULLIF(btrim(dodatkoweinformacje), '') AS additional_info_pl,
	NULLIF(btrim(geometria), '') AS geometry_raw,
	NULLIF(btrim(geometry), '') AS geometry_wkt_raw
FROM bronze.rcn_budynek;

-- 4. Documents
DROP TABLE IF EXISTS silver.documents CASCADE;
CREATE TABLE silver.documents AS
SELECT
	gml_id,
	NULLIF(btrim(oznaczeniedokumentu), '') AS document_code,
	datasporzadzeniadokumentu::DATE AS document_date,
	NULLIF(btrim(tworcadokumentu), '') AS document_author_pl
FROM bronze.rcn_dokument;

-- 5. Parcels
DROP TABLE IF EXISTS silver.parcels CASCADE;
CREATE TABLE silver.parcels AS
SELECT
	gml_id,
	NULLIF(btrim(iddzialki), '') AS parcel_id,
	polepowierzchniewidencyjnej::NUMERIC(14, 4) AS cadastral_area_val,
	NULLIF(btrim(polepowierzchniewidencyjnej_uom), '') AS cadastral_area_uom,
	cenadzialkiewidencyjnejbrutto::NUMERIC(14, 2) AS parcel_price_pln,
	kwotapodatkuvat::NUMERIC(14, 2) AS vat_amount_pln,
	sposobuzytkowania AS land_use_code,
	NULLIF(btrim(przeznaczeniewmpzp), '') AS mpzp_designation_pl,
	NULLIF(btrim(dodatkoweinformacje), '') AS additional_info_pl,
	NULLIF(btrim(geometria), '') AS geometry_raw,
	NULLIF(btrim(geometry), '') AS geometry_wkt_raw
FROM bronze.rcn_dzialka;

-- 6. Premises
DROP TABLE IF EXISTS silver.premises CASCADE;
CREATE TABLE silver.premises AS
SELECT
	gml_id,
	NULLIF(btrim(idlokalu), '') AS premise_id,
	funkcjalokalu AS premise_function_code,
	liczbaizb AS room_count,
	nrkondygnacji AS floor_number,
	powuzytkowalokalu::NUMERIC(12, 2) AS usable_area_val,
	NULLIF(btrim(powuzytkowalokalu_uom), '') AS usable_area_uom,
	powuzytkowapomieszczenprzynal::NUMERIC(12, 2) AS ancillary_area_val,
	NULLIF(btrim(powuzytkowapomieszczenprzynal_uom), '') AS ancillary_area_uom,
	cenalokalubrutto::NUMERIC(14, 2) AS premise_price_pln,
	kwotapodatkuvat::NUMERIC(14, 2) AS vat_amount_pln,
	NULLIF(btrim(dodatkoweinformacje), '') AS additional_info_pl,
	NULLIF(btrim(geometry), '') AS geometry_raw
FROM bronze.rcn_lokal;

-- 7. Properties
DROP TABLE IF EXISTS silver.properties CASCADE;
CREATE TABLE silver.properties AS
SELECT
	gml_id,
	rodzajnieruchomosci AS property_type_code,
	rodzajprawadonieruchomosci AS property_right_type_code,
	NULLIF(btrim(udzialwprawiedonieruchomosci), '') AS share_ratio_raw,
	silver.parse_share_ratio(udzialwprawiedonieruchomosci) AS share_ratio,
	polepowierzchninieruchomoscigruntowej::NUMERIC(14, 4) AS land_property_area_val,
	NULLIF(btrim(polepowierzchninieruchomoscigruntowej_uom), '') AS land_property_area_uom,
	cenanieruchomoscibrutto::NUMERIC(14, 2) AS property_price_pln,
	NULLIF(btrim(opis), '') AS description_pl
FROM bronze.rcn_nieruchomosc;

-- 8. Relations
DROP TABLE IF EXISTS silver.relations CASCADE;
CREATE TABLE silver.relations AS
SELECT
	NULLIF(btrim(source_gml_id), '') AS source_gml_id,
	NULLIF(btrim(target_gml_id), '') AS target_gml_id,
	CASE btrim(relation_type)
		WHEN 'dzialka_adres' THEN 'parcel_address'
		WHEN 'transakcja_nieruchomosc' THEN 'transaction_property'
		WHEN 'nieruchomosc_dzialka' THEN 'property_parcel'
		WHEN 'lokal_adres' THEN 'premise_address'
		WHEN 'budynek_adres' THEN 'building_address'
		WHEN 'nieruchomosc_lokal' THEN 'property_premise'
		WHEN 'transakcja_dokument' THEN 'transaction_document'
		WHEN 'nieruchomosc_budynek' THEN 'property_building'
		ELSE NULLIF(btrim(relation_type), '')
	END AS relation_type,
	CASE btrim(source_layer)
		WHEN 'RCN_Transakcja' THEN 'Transaction'
		WHEN 'RCN_Nieruchomosc' THEN 'Property'
		WHEN 'RCN_Dzialka' THEN 'Parcel'
		WHEN 'RCN_Lokal' THEN 'Premise'
		WHEN 'RCN_Budynek' THEN 'Building'
		ELSE NULLIF(btrim(source_layer), '')
	END AS source_layer,
	CASE btrim(ref_tag) 
		WHEN 'adresBudynkuZLokalem' THEN 'building_with_premise_address'
		WHEN 'lokal' THEN 'premise'
		WHEN 'nieruchomosc' THEN 'property'
		WHEN 'dzialka' THEN 'parcel'
		WHEN 'budynek' THEN 'building'
		WHEN 'adresDzialki' THEN 'parcel_address'
		WHEN 'adresBudynku' THEN 'building_address'
		WHEN 'podstawaPrawna' THEN 'legal_basis'
		ELSE NULLIF(btrim(ref_tag), '')
	END AS ref_tag
FROM bronze.rcn_relations;

CREATE INDEX IF NOT EXISTS idx_properties_gml_id
	ON silver.properties (gml_id);

CREATE INDEX IF NOT EXISTS idx_transactions_gml_id
	ON silver.transactions (gml_id);

CREATE INDEX IF NOT EXISTS idx_relations_source_gml_id
	ON silver.relations (source_gml_id);

CREATE INDEX IF NOT EXISTS idx_relations_target_gml_id
	ON silver.relations (target_gml_id);