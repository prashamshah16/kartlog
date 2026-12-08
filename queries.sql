-- best lap per driver per track
SELECT d.name AS driver_name, t.name AS track_name, MIN(l.time_ms) AS best_lap_time_ms
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN tracks t ON s.track_id = t.id
JOIN laps l ON s.id = l.session_id
GROUP BY d.name, t.name
ORDER BY d.name, t.name;       

-- leaderboard for indikarting track, fastest first
SELECT d.name AS driver_name, MIN(l.time_ms) AS best_lap_time_ms
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN tracks t ON s.track_id = t.id
JOIN laps l ON s.id = l.session_id
WHERE t.name = 'indikarting'
GROUP BY d.name
ORDER BY best_lap_time_ms ASC; 

--laps per session using count
SELECT s.id AS session_id, COUNT(l.id) AS laps_count
FROM sessions s
JOIN laps l ON s.id = l.session_id
GROUP BY s.id
ORDER BY s.id;  

--average lap per driver, in seconds , 3 decimal places
SELECT d.name AS driver_name, ROUND(AVG(l.time_ms) / 1000., 3) AS average_lap_time_seconds
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN laps l ON s.id = l.session_id
GROUP BY d.name
ORDER BY average_lap_time_seconds ASC;  

--track record per track , with the drivers name , find min per track and then find who did it
SELECT t.name  AS track_name, d.name  AS driver_name, rec.record_ms
FROM (
    SELECT s.track_id, MIN(l.time_ms) AS record_ms
    FROM sessions s
    JOIN laps l ON l.session_id = s.id
    GROUP BY s.track_id
) AS rec
JOIN sessions s ON s.track_id   = rec.track_id
JOIN laps l     ON l.session_id = s.id AND l.time_ms    = rec.record_ms
JOIN drivers d  ON d.id = s.driver_id
JOIN tracks t   ON t.id = rec.track_id
ORDER BY t.name, d.name;

--driver without any laps
-- Expected output: karthik
SELECT d.name AS driver_name
FROM drivers d
LEFT JOIN sessions s ON d.id = s.driver_id
LEFT JOIN laps l ON s.id = l.session_id
WHERE l.id IS NULL;

--driver whose average lap is under 30 seconds
-- Expected output: aarush, khushi, aryan

SELECT d.name AS driver_name, ROUND(AVG(l.time_ms) / 1000., 3) AS average_lap_time_seconds
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN laps l ON s.id = l.session_id
GROUP BY d.name
HAVING AVG(l.time_ms) < 30000;

--same filter using where clause instead of having
-- Expected output: error as WHERE clause cannot be used with aggregate functions like AVG() in this context. The correct approach is to use the HAVING clause as shown in the previous query.
/*SELECT d.name AS driver_name, ROUND(AVG(l.time_ms) / 1000., 3) AS average_lap_time_seconds
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN laps l ON s.id = l.session_id
WHERE AVG(l.time_ms) < 30000
GROUP BY d.name;
*/

--imporvement over time
-- Expected output: driver_name, track_name, session_date, best_lap_time_ms
-- 
SELECT d.name AS driver_name, t.name AS track_name, s.session_date, MIN(l.time_ms) AS best_lap_time_ms
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN tracks t ON s.track_id = t.id
JOIN laps l ON s.id = l.session_id
GROUP BY d.name, t.name, s.session_date, s.id
ORDER BY d.name, t.name, s.session_date;

--personal best  vs track record
-- Expected output: driver_name, track_name, personal_best_lap_time_ms, track_record
SELECT d.name AS driver_name, t.name AS track_name, MIN(l.time_ms) AS personal_best_lap_time_ms, rec.record_ms AS track_record , ROUND((MIN(l.time_ms) - rec.record_ms)/1000., 3) AS difference_from_record
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN tracks t ON s.track_id = t.id
JOIN laps l ON s.id = l.session_id
JOIN (
    SELECT s.track_id, MIN(l.time_ms) AS record_ms
    FROM sessions s
    JOIN laps l ON l.session_id = s.id
    GROUP BY s.track_id
) AS rec ON rec.track_id = t.id
GROUP BY d.name, t.name, rec.record_ms  
ORDER BY d.name, t.name;