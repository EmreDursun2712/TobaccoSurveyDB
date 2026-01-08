-- 1) For each Area (e.g., Total/Urban/Rural), what is the average percentage of “Current tobacco users (%)” across all states?
SELECT
  a.area_name,
  AVG(f.value) AS avg_current_tobacco_users_pct
FROM fact_tobacco f
JOIN area a      ON a.area_id = f.area_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col002'
GROUP BY a.area_name
ORDER BY a.area_name;

-- 2) For each State, what is the average percentage of “Ever tobacco users (%)” when combining all available areas (Total/Urban/Rural)?
SELECT
  s.state_name,
  AVG(f.value) AS avg_ever_tobacco_users_pct
FROM fact_tobacco f
JOIN state s     ON s.state_id = f.state_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col001'
GROUP BY s.state_name
ORDER BY s.state_name;

-- 3) For each State, what is the maximum observed value of “Current cigarette users (%)” across all areas (Total/Urban/Rural)?
SELECT
  s.state_name,
  MAX(f.value) AS max_current_cigarette_users_pct
FROM fact_tobacco f
JOIN state s     ON s.state_id = f.state_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col006'
GROUP BY s.state_name
ORDER BY max_current_cigarette_users_pct DESC;

-- 4) For each State, what is the minimum reported “Median age of initiation of Cigarette (in years)” across areas (Total/Urban/Rural)?
SELECT
  s.state_name,
  MIN(f.value) AS min_median_age_initiation_cigarette_years
FROM fact_tobacco f
JOIN state s     ON s.state_id = f.state_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col013'
GROUP BY s.state_name
ORDER BY min_median_age_initiation_cigarette_years ASC;

-- 5) For each Area (Total/Urban/Rural), what is the total (sum) of “Current smokeless tobacco users (%)” values across all states?
SELECT
  a.area_name,
  SUM(f.value) AS sum_current_smokeless_tobacco_users_pct
FROM fact_tobacco f
JOIN area a      ON a.area_id = f.area_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col010'
GROUP BY a.area_name
ORDER BY a.area_name;

-- 6) For each State, how many distinct indicators have a value greater than 20 (counting each indicator at most once per state, regardless of area)?
SELECT
  s.state_name,
  COUNT(DISTINCT f.indicator_id) AS indicator_count_value_gt_20
FROM fact_tobacco f
JOIN state s ON s.state_id = f.state_id
WHERE f.value > 20
GROUP BY s.state_name
ORDER BY indicator_count_value_gt_20 DESC;

-- 7) For each Area (Total/Urban/Rural), what is the average percentage of “Exposure to tobacco smoke at home/public place (%)” across all states?
SELECT
  a.area_name,
  AVG(f.value) AS avg_exposure_home_public_pct
FROM fact_tobacco f
JOIN area a      ON a.area_id = f.area_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE i.indicator_code = 'col028'
GROUP BY a.area_name
ORDER BY a.area_name;

-- 8) For each State, what is the average value of tobacco-use-related indicators where the indicator label contains “tobacco” and also mentions “users” or “smokers” (to focus on usage measures)?
SELECT
  s.state_name,
  AVG(f.value) AS avg_tobacco_use_related_indicators
FROM fact_tobacco f
JOIN state s     ON s.state_id = f.state_id
JOIN indicator i ON i.indicator_id = f.indicator_id
WHERE LOWER(TRIM(i.indicator_label)) LIKE '%tobacco%'
  AND (
       LOWER(TRIM(i.indicator_label)) LIKE '%users%'
    OR LOWER(TRIM(i.indicator_label)) LIKE '%smokers%'
  )
GROUP BY s.state_name
ORDER BY avg_tobacco_use_related_indicators DESC;

-- 9) For each Indicator, what is the maximum value observed anywhere in the dataset (across all states and all areas)?
SELECT
  i.indicator_code,
  TRIM(i.indicator_label) AS indicator_label,
  MAX(f.value) AS max_value_across_all
FROM fact_tobacco f
JOIN indicator i ON i.indicator_id = f.indicator_id
GROUP BY i.indicator_code, TRIM(i.indicator_label)
ORDER BY max_value_across_all DESC;

-- 10) For each Indicator, how many state–area observations are available in the fact table (i.e., how many rows exist for that indicator)?
SELECT
  i.indicator_code,
  TRIM(i.indicator_label) AS indicator_label,
  COUNT(*) AS observation_count
FROM fact_tobacco f
JOIN indicator i ON i.indicator_id = f.indicator_id
GROUP BY i.indicator_code, TRIM(i.indicator_label)
ORDER BY observation_count DESC;
