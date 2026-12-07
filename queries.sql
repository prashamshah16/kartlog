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

