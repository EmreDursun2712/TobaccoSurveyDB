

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
