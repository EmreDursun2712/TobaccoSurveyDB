SELECT s.state_id, a.area_id, i.indicator_id
FROM state s
CROSS JOIN area a
CROSS JOIN indicator i
LEFT JOIN fact_tobacco f
  ON f.state_id = s.state_id
 AND f.area_id = a.area_id
 AND f.indicator_id = i.indicator_id
WHERE f.fact_id IS NULL
LIMIT 1;


START TRANSACTION;

/* INSERT */
INSERT INTO fact_tobacco (state_id, area_id, indicator_id, value)
VALUES (36, 1, 1, 12.34);

/* Show inserted row */
SELECT *
FROM fact_tobacco
WHERE state_id = 36 AND area_id = 1 AND indicator_id = 1;

/* UPDATE */
UPDATE fact_tobacco
SET value = 45.67
WHERE state_id = 36 AND area_id = 1 AND indicator_id = 1;

/* Show after update */
SELECT *
FROM fact_tobacco
WHERE state_id = 36 AND area_id = 1 AND indicator_id = 1;

/* DELETE */
DELETE FROM fact_tobacco
WHERE state_id = 36 AND area_id = 1 AND indicator_id = 1;

/* Confirm deletion inside the transaction (should return 0 rows now) */
SELECT *
FROM fact_tobacco
WHERE state_id = 36 AND area_id = 1 AND indicator_id = 1;

/* Undo everything */
ROLLBACK;
