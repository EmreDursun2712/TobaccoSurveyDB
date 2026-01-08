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
