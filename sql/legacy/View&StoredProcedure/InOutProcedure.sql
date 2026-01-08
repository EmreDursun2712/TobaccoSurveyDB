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
