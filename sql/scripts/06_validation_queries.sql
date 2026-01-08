/*Which database are we using?*/
SELECT DATABASE() AS current_db;

/*How many rows were loaded into the dataset? (Proof of 107 rows)*/
SELECT COUNT(*) AS total_rows
FROM tobacco_raw;

/*How many distinct States are there? (Proof of 36 states)*/
SELECT COUNT(DISTINCT state_ut) AS distinct_states
FROM tobacco_raw;

/*How many distinct Areas exist, and what are they? (Total/Urban/Rural proof)*/
SELECT COUNT(DISTINCT area) AS distinct_areas
FROM tobacco_raw;

SELECT DISTINCT area
FROM tobacco_raw
ORDER BY area;

/*How many distinct State × Area combinations exist? (Expected 36*3=108, we have 107)*/
SELECT COUNT(DISTINCT CONCAT(state_ut, ' | ', area)) AS distinct_state_area_pairs
FROM tobacco_raw;

/*Are any State-Area combinations missing?
   (Expected: all states × {Total, Urban, Rural}. Missing ones will be listed.)*/
WITH RECURSIVE
areas AS (
  SELECT 'Total' AS area
  UNION ALL SELECT 'Urban'
  UNION ALL SELECT 'Rural'
),
states AS (
  SELECT DISTINCT state_ut FROM tobacco_raw
),
expected AS (
  SELECT s.state_ut, a.area
  FROM states s CROSS JOIN areas a
)
SELECT e.state_ut, e.area
FROM expected e
LEFT JOIN tobacco_raw r
  ON r.state_ut = e.state_ut AND r.area = e.area
WHERE r.state_ut IS NULL
ORDER BY e.state_ut, e.area;

/* To show this is a wide-format table: how many columns does tobacco_raw have? */
SELECT COUNT(*) AS column_count
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND table_name = 'tobacco_raw';

/* Wide-format indicator proof: how many indicator columns match col001..col057? */
SELECT COUNT(*) AS indicator_column_count
FROM information_schema.columns
WHERE table_schema = DATABASE()
  AND table_name = 'tobacco_raw'
  AND column_name REGEXP '^col[0-9]{3}$';

/* Goal proof: row counts after normalization into dimensions + fact table (if already populated) */
SELECT 'state' AS table_name, COUNT(*) AS row_count FROM state
UNION ALL
SELECT 'area', COUNT(*) FROM area
UNION ALL
SELECT 'indicator', COUNT(*) FROM indicator
UNION ALL
SELECT 'fact_tobacco', COUNT(*) FROM fact_tobacco;

/* Do we have the view v_current_tobacco_users? */
SELECT table_name, table_type
FROM information_schema.tables
WHERE table_schema = DATABASE()
  AND table_name = 'v_current_tobacco_users';


/* List all indexes on the fact table */
SHOW INDEX FROM fact_tobacco;

/* List indexes on dimension tables too */
SHOW INDEX FROM state;
SHOW INDEX FROM area;
SHOW INDEX FROM indicator;

