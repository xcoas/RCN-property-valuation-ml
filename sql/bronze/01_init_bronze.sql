CREATE SCHEMA IF NOT EXISTS bronze;

CREATE TABLE IF NOT EXISTS bronze.RCN_Nieruchomosc (
    gml_id TEXT PRIMARY KEY,
    rodzajNieruchomosci FLOAT,
    rodzajPrawaDoNieruchomosci FLOAT,
    udzialWPrawieDoNieruchomosci TEXT,
    polePowierzchniNieruchomosciGruntowej FLOAT,
    polePowierzchniNieruchomosciGruntowej_uom TEXT,
    cenaNieruchomosciBrutto FLOAT,
    opis TEXT
);

CREATE TABLE IF NOT EXISTS bronze.RCN_Transakcja (
    gml_id TEXT PRIMARY KEY,
    przestrzenNazw TEXT,
    lokalnyId TEXT,
    wersjaId TIMESTAMP,
    oznaczenieTransakcji TEXT,
    rodzajTransakcji INT,
    rodzajRynku FLOAT,
    stronaSprzedajaca FLOAT,
    stronaKupujaca FLOAT,
    cenaTransakcjiBrutto FLOAT,
    kwotaPodatkuVAT FLOAT
);

CREATE TABLE IF NOT EXISTS bronze.RCN_Budynek (
    gml_id TEXT PRIMARY KEY,
    geometria TEXT,
    powierzchniaUzytkowaBudynku FLOAT,
    powierzchniaUzytkowaBudynku_uom TEXT,
    idBudynku TEXT,
    rodzajBudynku FLOAT,
    cenaBudynkuBrutto FLOAT,
    dodatkoweInformacje TEXT,
    kwotaPodatkuVAT FLOAT,
    geometry TEXT
);

CREATE TABLE IF NOT EXISTS bronze.RCN_Lokal (
    gml_id TEXT PRIMARY KEY,
    funkcjaLokalu FLOAT,
    liczbaIzb FLOAT,
    powUzytkowaLokalu FLOAT,
    powUzytkowaLokalu_uom TEXT,
    cenaLokaluBrutto FLOAT,
    idLokalu TEXT,
    nrKondygnacji FLOAT,
    dodatkoweInformacje TEXT,
    powUzytkowaPomieszczenPrzynal FLOAT,
    powUzytkowaPomieszczenPrzynal_uom TEXT,
    kwotaPodatkuVAT FLOAT,
    geometry TEXT
);

CREATE TABLE IF NOT EXISTS bronze.RCN_Dzialka (
    gml_id TEXT PRIMARY KEY,
    idDzialki TEXT,
    geometria TEXT,
    przeznaczenieWMPZP TEXT,
    polePowierzchniEwidencyjnej FLOAT,
    polePowierzchniEwidencyjnej_uom TEXT,
    cenaDzialkiEwidencyjnejBrutto FLOAT,
    sposobUzytkowania FLOAT,
    dodatkoweInformacje TEXT,
    kwotaPodatkuVAT FLOAT,
    geometry TEXT
);

CREATE TABLE IF NOT EXISTS bronze.RCN_Dokument (
    gml_id TEXT PRIMARY KEY,
    oznaczenieDokumentu TEXT,
    dataSporzadzeniaDokumentu TIMESTAMP,
    tworcaDokumentu TEXT
);

CREATE TABLE IF NOT EXISTS bronze.RCN_Adres (
    gml_id TEXT PRIMARY KEY,
    miejscowosc TEXT,
    numerPorzadkowy TEXT,
    ulica TEXT
);