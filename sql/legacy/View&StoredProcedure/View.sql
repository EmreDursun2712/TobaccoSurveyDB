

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
