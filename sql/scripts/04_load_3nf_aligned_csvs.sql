-- 04_load_3nf_aligned_csvs.sql
-- Demonstrates CSV loading with LOAD DATA LOCAL INFILE.
-- Two options are included:
--   Option A) Load raw_data.csv into tobacco_raw (recommended) then run 05_etl_raw_to_3nf.sql
--   Option B) Load already-normalized CSVs (dim_*.csv / fact_tobacco.csv) directly into 3NF tables.

USE tobacco_survey;

-- IMPORTANT:
-- 1) Start MySQL with local infile enabled:
--    mysql --local-infile=1 -u <user> -p
-- 2) Or (MySQL 8+): SET GLOBAL local_infile=1;  (requires permissions)
-- 3) Replace the file paths below with your local absolute path.

-- =========================
-- Option A: Raw wide table
-- =========================
TRUNCATE TABLE tobacco_raw;

LOAD DATA LOCAL INFILE '<ABS_PATH>/data/raw/raw_data.csv'
INTO TABLE tobacco_raw
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(state_ut, area, col001, col002, col003, col004, col005, col006, col007, col008, col009, col010, col011, col012, col013, col014, col015, col016, col017, col018, col019, col020, col021, col022, col023, col024, col025, col026, col027, col028, col029, col030, col031, col032, col033, col034, col035, col036, col037, col038, col039, col040, col041, col042, col043, col044, col045, col046, col047, col048, col049, col050, col051, col052, col053, col054, col055, col056, col057);

-- After this, run:
--   SOURCE sql/scripts/05_etl_raw_to_3nf.sql

-- =========================
-- Option B: Pre-normalized CSVs
-- =========================
-- Use this ONLY if you want to load the prepared 3NF CSVs directly.

-- Dimensions
TRUNCATE TABLE fact_tobacco;
TRUNCATE TABLE indicator;
TRUNCATE TABLE area;
TRUNCATE TABLE state;

LOAD DATA LOCAL INFILE '<ABS_PATH>/data/normalized_3nf/dim_state.csv'
INTO TABLE state
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(state_id, state_name);

LOAD DATA LOCAL INFILE '<ABS_PATH>/data/normalized_3nf/dim_area.csv'
INTO TABLE area
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(area_id, area_name);

LOAD DATA LOCAL INFILE '<ABS_PATH>/data/normalized_3nf/dim_indicator.csv'
INTO TABLE indicator
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(indicator_id, indicator_code, indicator_label, unit);

-- Fact (explicitly loads fact_id even though it is AUTO_INCREMENT)
LOAD DATA LOCAL INFILE '<ABS_PATH>/data/normalized_3nf/fact_tobacco.csv'
INTO TABLE fact_tobacco
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(fact_id, state_id, area_id, indicator_id, value);
