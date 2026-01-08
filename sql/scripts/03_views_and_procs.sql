-- 03_views_and_procs.sql
-- Creates the reporting view and stored procedures used in the report.
-- Re-runnable: drops existing objects first.

USE tobacco_survey;

-- Drop in safe order
DROP VIEW IF EXISTS v_current_tobacco_users;
DROP PROCEDURE IF EXISTS sp_count_observations_over_min;
DROP PROCEDURE IF EXISTS sp_stats_over_threshold_inout;

-- =========================
-- View + Required Procedure
-- =========================
USE tobacco_survey;


-- View: Current tobacco users (%) by State and Area
CREATE VIEW v_current_tobacco_users AS
SELECT
  s.state_name,
  a.area_name,
  f.value AS current_tobacco_users_pct
FROM fact_tobacco f
JOIN state s      ON s.state_id = f.state_id
JOIN area a       ON a.area_id  = f.area_id
JOIN indicator i  ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col002';


-- Stored Procedure: Count observations above a threshold

DELIMITER $$

CREATE PROCEDURE sp_count_observations_over_min(
  IN  p_indicator_code VARCHAR(10),
  IN  p_minValue       DECIMAL(10,2),
  OUT p_result_count   INT
)
BEGIN
  SELECT COUNT(*) INTO p_result_count
  FROM fact_tobacco f
  JOIN indicator i ON i.indicator_id = f.indicator_id
  WHERE i.indicator_code = p_indicator_code
    AND f.value IS NOT NULL
    AND f.value > p_minValue;
END $$

DELIMITER ;

-- =========================
-- BONUS INOUT Procedure
-- =========================
use tobacco_survey;

DELIMITER $$

CREATE PROCEDURE sp_stats_over_threshold_inout(
  IN     p_indicator_code VARCHAR(10),
  INOUT  p_minValue       DECIMAL(10,2),
  OUT    p_result_count   INT,
  OUT    p_avg_above      DECIMAL(10,2)
)
BEGIN
  DECLARE v_unit VARCHAR(50);

  
  IF p_minValue IS NULL THEN
    SET p_minValue := 0.00;
  END IF;

  
  SELECT unit INTO v_unit
  FROM indicator
  WHERE indicator_code = p_indicator_code
  LIMIT 1;

  IF v_unit = 'percent' THEN
    IF p_minValue < 0 THEN
      SET p_minValue := 0.00;
    ELSEIF p_minValue > 100 THEN
      SET p_minValue := 100.00;
    END IF;
  END IF;

  SELECT COUNT(*), ROUND(AVG(f.value), 2)
    INTO p_result_count, p_avg_above
  FROM fact_tobacco f
  JOIN indicator i ON i.indicator_id = f.indicator_id
  WHERE i.indicator_code = p_indicator_code
    AND f.value IS NOT NULL
    AND f.value > p_minValue;
END $$

DELIMITER ;
