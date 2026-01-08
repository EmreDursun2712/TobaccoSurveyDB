USE tobacco_survey;

-- (0) Clean rebuild from staging (recommended for demo)
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE fact_tobacco;
TRUNCATE TABLE indicator;
TRUNCATE TABLE area;
TRUNCATE TABLE state;
SET FOREIGN_KEY_CHECKS = 1;

-- Load indicator dimension (codes match your queries: col001..col057)
INSERT INTO indicator (indicator_id, indicator_code, indicator_label, unit) VALUES
  (1, 'col001', 'Ever tobacco users (%)', 'percent'),
  (2, 'col002', 'Current tobacco users (%)', 'percent'),
  (3, 'col003', 'Ever tobacco smokers (%)', 'percent'),
  (4, 'col004', 'Current tobacco smokers (%)', 'percent'),
  (5, 'col005', 'Ever cigarette users (%)', 'percent'),
  (6, 'col006', 'Current cigarette users (%)', 'percent'),
  (7, 'col007', 'Ever bidi users (%)', 'percent'),
  (8, 'col008', 'Current bidi users (%)', 'percent'),
  (9, 'col009', 'Ever smokeless tobacco users (%)', 'percent'),
  (10, 'col010', 'Current smokeless tobacco users (%)', 'percent'),
  (11, 'col011', 'Ever users of paan masala together with tobacco (%)', 'percent'),
  (12, 'col012', 'Never cigarette smokers susceptible to cigarette use in future (%)', 'percent'),
  (13, 'col013', 'Median age of initiation of Cigarette (in years)', 'years'),
  (14, 'col014', 'Median age of initiation of Bidi (in years)', 'years'),
  (15, 'col015', 'Median age of initiation of smokeless tobacco (in years)', 'years'),
  (16, 'col016', 'Awareness about e-cigarette (%)', 'percent'),
  (17, 'col017', 'Ever e-cigarette use (%)', 'percent'),
  (18, 'col018', 'Ever tobacco smokers who quit in last 12 months (%)', 'percent'),
  (19, 'col019', 'Current tobacco smokers who tried to quit smoking in the past 12 months (%)', 'percent'),
  (20, 'col020', 'Current tobacco smokers who wanted to quit smoking now (%)', 'percent'),
  (21, 'col021', 'Ever smokeless tobacco users who quit in last 12 months (%)', 'percent'),
  (22, 'col022', 'Current smokeless tobacco users who tried to quit tobacco in the past 12 months (%)', 'percent'),
  (23, 'col023', 'Current smokeless tobacco users who wanted to quit tobacco now (%)', 'percent'),
  (24, 'col024', 'Exposure to tobacco smoke at home/public place (%)', 'percent'),
  (25, 'col025', 'Exposure to tobacco smoke at home (%)', 'percent'),
  (26, 'col026', 'Exposure to tobacco smoke inside any enclosed public places (%)', 'percent'),
  (27, 'col027', 'Exposure to tobacco smoke at any outdoor public places (%)', 'percent'),
  (28, 'col028', 'Students who saw anyone smoking inside the school building or outside school property (%)', 'percent'),
  (29, 'col029', 'Major source of tobacco product- Cigarette: Store (%)', 'percent'),
  (30, 'col030', 'Major source of tobacco product- Cigarette: Paan shop (%)', 'percent'),
  (31, 'col031', 'Major source of tobacco product- Bidi: Store (%)', 'percent'),
  (32, 'col032', 'Major source of tobacco product- Bidi: Paan shop (%)', 'percent'),
  (33, 'col033', 'Major source of tobacco product- Smokeless tobacco: Store (%)', 'percent'),
  (34, 'col034', 'Major source of tobacco product- Smokeless tobacco: Paan shop (%)', 'percent'),
  (35, 'col035', 'Current cigarette smokers who bought cigarettes from a store, paan shop, street vendor, or vending machine (%)', 'percent'),
  (36, 'col036', 'Current bidi smokers who bought bidi from a store, paan shop, or street vendor (%)', 'percent'),
  (37, 'col037', 'Refused sale of cigarette because of age in past 30 days (%)', 'percent'),
  (38, 'col038', 'Refused sale of bidi because of age in past 30 days (%)', 'percent'),
  (39, 'col039', 'Refused sale of smokeless tobacco because of age in past 30 days (%)', 'percent'),
  (40, 'col040', 'Bought Cigarette as individual sticks in past 30 days (%)', 'percent'),
  (41, 'col041', 'Bought Bidi as individual sticks in past 30 days (%)', 'percent'),
  (42, 'col042', 'Students who noticed anti-tobacco messages anywhere in past 30 days (%)', 'percent'),
  (43, 'col043', 'Students who noticed anti-tobacco messages in mass media in past 30 days (%)', 'percent'),
  (44, 'col044', 'Students who noticed anti-tobacco messages at sporting, fairs, concerts, community events or social gatherings in past 30 days (%)', 'percent'),
  (45, 'col045', 'Students who noticed health warnings on any tobacco product/cigarette packages in past 30 days (%)', 'percent'),
  (46, 'col046', 'Students who saw tobacco advertisements anywhere in past 30 days (%)', 'percent'),
  (47, 'col047', 'Students who saw anyone using tobacco on mass media in past 30 days (%)', 'percent'),
  (48, 'col048', 'Students who noticed cigarette advertisements/promotions at point of sale in past 30 days (%)', 'percent'),
  (49, 'col049', 'Students who were taught in class about harmful effects of tobacco use during past 12 months (%)', 'percent'),
  (50, 'col050', 'Students who thought it is difficult to quit once someone starts smoking tobacco (%)', 'percent'),
  (51, 'col051', 'Students who thought other people''s tobacco smoking is harmful to them (%)', 'percent'),
  (52, 'col052', 'Students who favoured ban on smoking inside enclosed public places (%)', 'percent'),
  (53, 'col053', 'Students who favoured ban on smoking at outdoor public places (%)', 'percent'),
  (54, 'col054', 'School heads aware of COTPA, 2003 (%)', 'percent'),
  (55, 'col055', 'Schools authorized by the state government to collect fine for violation under Section-6 of the COTPA, 2003 (%)', 'percent'),
  (56, 'col056', 'Schools followed ''tobacco-free school'' guidelines (%)', 'percent'),
  (57, 'col057', 'Schools aware of the policy for displaying ''tobacco-free school'' board (%)', 'percent');


-- Build DIM: state and area from staging
SET @sid := 0;
INSERT INTO state (state_id, state_name)
SELECT (@sid := @sid + 1) AS state_id, x.state_ut
FROM (SELECT DISTINCT state_ut FROM tobacco_raw ORDER BY state_ut) x;

SET @aid := 0;
INSERT INTO area (area_id, area_name)
SELECT (@aid := @aid + 1) AS area_id, x.area
FROM (SELECT DISTINCT area FROM tobacco_raw ORDER BY area) x;

-- Unpivot wide staging -> FACT and load
INSERT INTO fact_tobacco (state_id, area_id, indicator_id, value)
SELECT
  s.state_id,
  a.area_id,
  i.indicator_id,
  t.val
FROM (
  SELECT state_ut, area, 'col001' AS indicator_code, col001 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col002' AS indicator_code, col002 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col003' AS indicator_code, col003 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col004' AS indicator_code, col004 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col005' AS indicator_code, col005 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col006' AS indicator_code, col006 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col007' AS indicator_code, col007 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col008' AS indicator_code, col008 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col009' AS indicator_code, col009 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col010' AS indicator_code, col010 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col011' AS indicator_code, col011 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col012' AS indicator_code, col012 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col013' AS indicator_code, col013 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col014' AS indicator_code, col014 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col015' AS indicator_code, col015 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col016' AS indicator_code, col016 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col017' AS indicator_code, col017 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col018' AS indicator_code, col018 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col019' AS indicator_code, col019 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col020' AS indicator_code, col020 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col021' AS indicator_code, col021 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col022' AS indicator_code, col022 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col023' AS indicator_code, col023 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col024' AS indicator_code, col024 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col025' AS indicator_code, col025 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col026' AS indicator_code, col026 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col027' AS indicator_code, col027 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col028' AS indicator_code, col028 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col029' AS indicator_code, col029 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col030' AS indicator_code, col030 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col031' AS indicator_code, col031 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col032' AS indicator_code, col032 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col033' AS indicator_code, col033 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col034' AS indicator_code, col034 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col035' AS indicator_code, col035 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col036' AS indicator_code, col036 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col037' AS indicator_code, col037 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col038' AS indicator_code, col038 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col039' AS indicator_code, col039 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col040' AS indicator_code, col040 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col041' AS indicator_code, col041 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col042' AS indicator_code, col042 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col043' AS indicator_code, col043 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col044' AS indicator_code, col044 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col045' AS indicator_code, col045 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col046' AS indicator_code, col046 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col047' AS indicator_code, col047 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col048' AS indicator_code, col048 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col049' AS indicator_code, col049 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col050' AS indicator_code, col050 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col051' AS indicator_code, col051 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col052' AS indicator_code, col052 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col053' AS indicator_code, col053 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col054' AS indicator_code, col054 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col055' AS indicator_code, col055 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col056' AS indicator_code, col056 AS val FROM tobacco_raw
  UNION ALL
  SELECT state_ut, area, 'col057' AS indicator_code, col057 AS val FROM tobacco_raw
) t
JOIN state s     ON s.state_name = t.state_ut
JOIN area a      ON a.area_name  = t.area
JOIN indicator i ON i.indicator_code = t.indicator_code
WHERE t.val IS NOT NULL
ON DUPLICATE KEY UPDATE value = VALUES(value);

-- Sanity checks
SELECT COUNT(*) AS n_raw_rows FROM tobacco_raw;
SELECT COUNT(*) AS n_state    FROM state;
SELECT COUNT(*) AS n_area     FROM area;
SELECT COUNT(*) AS n_ind      FROM indicator;
SELECT COUNT(*) AS n_fact     FROM fact_tobacco;
