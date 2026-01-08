-- 07_report_outputs_demo.sql
-- Demo queries used for report screenshots/outputs:
-- - View: v_current_tobacco_users
-- - Procedures: sp_count_observations_over_min, sp_stats_over_threshold_inout

USE tobacco_survey;

-- View demos
/* Show the view definition */
SHOW CREATE VIEW v_current_tobacco_users;


/* Basic select from the view */
SELECT *
FROM v_current_tobacco_users
LIMIT 10;

/* Area-based filter */
SELECT *
FROM v_current_tobacco_users
WHERE area_name = 'Urban'
ORDER BY current_tobacco_users_pct DESC
LIMIT 10;

/* State-based filter */
SELECT *
FROM v_current_tobacco_users
WHERE state_name LIKE 'A%'
ORDER BY state_name, area_name;

-- Stored procedure validation demos
/* Create the stored procedure */


DELIMITER $$

CREATE PROCEDURE sp_count_observations_over_min(
  IN  p_indicator_code VARCHAR(10),
  IN  p_minValue DECIMAL(10,2),
  OUT p_result_count INT
)
BEGIN
  SELECT COUNT(*) INTO p_result_count
  FROM fact_tobacco f
  JOIN indicator i ON i.indicator_id = f.indicator_id
  WHERE (i.indicator_code COLLATE utf8mb4_unicode_ci)
        = (p_indicator_code COLLATE utf8mb4_unicode_ci)
    AND f.value > p_minValue;
END $$

DELIMITER ;


SET @cnt := 0;
CALL sp_count_observations_over_min('col002', 20.00, @cnt);
SELECT @cnt AS result_count;


SHOW CREATE PROCEDURE sp_count_observations_over_min;

-- Outputs used in report
USE tobacco_survey;


-- A) VIEW outputs (v_current_tobacco_users)
SELECT *
FROM v_current_tobacco_users
ORDER BY area_name, current_tobacco_users_pct DESC
LIMIT 10;

-- Top 5 states by Current tobacco users (%) for Urban
SELECT state_name, area_name, current_tobacco_users_pct
FROM v_current_tobacco_users
WHERE area_name = 'Urban'
ORDER BY current_tobacco_users_pct DESC
LIMIT 5;

-- Top 5 states by Current tobacco users (%) for Rural
SELECT state_name, area_name, current_tobacco_users_pct
FROM v_current_tobacco_users
WHERE area_name = 'Rural'
ORDER BY current_tobacco_users_pct DESC
LIMIT 5;

-- Average Current tobacco users (%) per Area (GROUP BY)
SELECT area_name, ROUND(AVG(current_tobacco_users_pct), 2) AS avg_current_tobacco_users_pct
FROM v_current_tobacco_users
GROUP BY area_name
ORDER BY area_name;

-- "Interesting insight": Rural vs Urban difference per State
--     (positive means Rural > Urban)
SELECT
  u.state_name,
  u.current_tobacco_users_pct AS urban_pct,
  r.current_tobacco_users_pct AS rural_pct,
  ROUND(r.current_tobacco_users_pct - u.current_tobacco_users_pct, 2) AS rural_minus_urban
FROM v_current_tobacco_users u
JOIN v_current_tobacco_users r
  ON r.state_name = u.state_name
WHERE u.area_name = 'Urban'
  AND r.area_name = 'Rural'
ORDER BY rural_minus_urban DESC
LIMIT 10;


-- B) STORED PROCEDURE outputs


-- Existing IN + OUT procedure
SET @cnt := 0;
CALL sp_count_observations_over_min('col002', 20.00, @cnt);
SELECT @cnt AS count_above_20_for_col002;


-- INOUT Stored Procedure
--  sp_stats_over_threshold_inout
--  (1) clamping with INOUT, (2) OUT count + average

-- (Re)Create procedure
DROP PROCEDURE IF EXISTS sp_stats_over_threshold_inout;
DELIMITER $$

CREATE PROCEDURE sp_stats_over_threshold_inout(
  IN    p_indicator_code VARCHAR(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  INOUT p_minValue       DECIMAL(10,2),
  OUT   p_result_count   INT,
  OUT   p_avg_above      DECIMAL(10,2)
)
BEGIN
  -- Clamp threshold for percent indicators
  IF p_minValue < 0   THEN SET p_minValue = 0;   END IF;
  IF p_minValue > 100 THEN SET p_minValue = 100; END IF;

  SELECT COUNT(*), AVG(f.value)
    INTO p_result_count, p_avg_above
  FROM fact_tobacco f
  JOIN indicator i ON i.indicator_id = f.indicator_id
  WHERE i.indicator_code = p_indicator_code
    AND f.value > p_minValue;
END $$

DELIMITER ;


-- Example 1) Negative threshold -> becomes 0

SET @minv := -5.00;
SET @c := 0;
SET @avg := NULL;

CALL sp_stats_over_threshold_inout('col002', @minv, @c, @avg);

SELECT
  'Example 1: -5 -> clamp to 0' AS demo_case,
  'col002' AS indicator_code,
  @minv AS threshold_after_inout,
  @c    AS count_above_threshold,
  @avg  AS avg_above_threshold;


-- Example 2) Too large threshold -> becomes 100

SET @minv := 999.00;
SET @c := 0;
SET @avg := NULL;

CALL sp_stats_over_threshold_inout('col002', @minv, @c, @avg);

SELECT
  'Example 2: 999 -> clamp to 100' AS demo_case,
  'col002' AS indicator_code,
  @minv AS threshold_after_inout,
  @c    AS count_above_threshold,
  @avg  AS avg_above_threshold;


-- Example 3) Another indicator (col006) with normal threshold

SET @minv := 10.00;
SET @c := 0;
SET @avg := NULL;

CALL sp_stats_over_threshold_inout('col006', @minv, @c, @avg);

SELECT
  'Example 3: normal threshold' AS demo_case,
  'col006' AS indicator_code,
  @minv AS threshold_after_inout,
  @c    AS count_above_threshold,
  @avg  AS avg_above_threshold;
