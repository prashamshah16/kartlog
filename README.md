# KartLog

## What it is
This is a project which stores the lap timings of the karting sessions done by me and my friends. Each track has its own application and each application just showcasing drivers details only. I created a place where me and my friends can store our track times of different sessions and easily compare the differences. Its build with postgresql database and runs in a docker container on my server . Right now it's the database layer; an API and a web page for friends (over Tailscale) are planned. 


## Tables

```mermaid
erDiagram
    DRIVERS ||--o{ SESSIONS : "drives"
    TRACKS ||--o{ SESSIONS : "records"
    SESSIONS ||--o{ LAPS : "times" 
```

## How to run it

### 1. Requirements
- Docker with Docker Compose
- Git

### 2. Get the code
```bash
git clone git@github.com:prashamshah16/kartlog.git
cd kartlog
```

### 3. Set your secrets
```bash
cp .env.example .env
```
Open `.env` and set your own values (at least change `POSTGRES_PASSWORD`). `.env` is gitignored, so your password never gets committed.

### 4. Start the database
```bash
docker compose up -d
docker compose ps    # db should show "Up"
```
Postgres runs on `127.0.0.1:5433`, so only this machine can reach it. Data is kept in a named volume, so it survives `docker compose down` (but not `down -v`).

### 5. Create the tables
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < schema.sql
```
⚠️ `schema.sql` drops and recreates all tables, so re-running it wipes the data.

### 5b. Apply migrations
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < migrations/002_auth.sql
```


### 6. Load the sample data
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < seed.sql
```
Expected: `INSERT 0 5`, `INSERT 0 2`, `INSERT 0 9`, `INSERT 0 45`.

### 7. Run the queries
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < queries.sql
```

### 8. (Optional) Explore in psql
```bash
docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```
Useful commands: `\dt` (list tables), `\d laps` (describe a table), `\q` (quit).

## Example queries

### 1. Best lap per driver per track
```sql
SELECT d.name AS driver_name, t.name AS track_name, MIN(l.time_ms) AS best_lap_time_ms
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN tracks t   ON s.track_id = t.id
JOIN laps l     ON s.id = l.session_id
GROUP BY d.name, t.name
ORDER BY d.name, t.name;
```
```
 driver_name |   track_name   | best_lap_time_ms
-------------+----------------+------------------
 aarush      | erdas speedway |            30000
 aarush      | indikarting    |            25000
 aryan       | indikarting    |            25000
 khushi      | indikarting    |            26000
 prasham     | erdas speedway |            31980
 prasham     | indikarting    |            26392
(6 rows)
```
Karthik has no sessions, so the INNER JOINs leave him out.

### 2. Track record per track, and who holds it
```sql
SELECT t.name AS track_name, d.name AS driver_name, rec.record_ms
FROM (
    SELECT s.track_id, MIN(l.time_ms) AS record_ms
    FROM sessions s
    JOIN laps l ON l.session_id = s.id
    GROUP BY s.track_id
) AS rec
JOIN sessions s ON s.track_id   = rec.track_id
JOIN laps l     ON l.session_id = s.id
               AND l.time_ms    = rec.record_ms
JOIN drivers d  ON d.id = s.driver_id
JOIN tracks t   ON t.id = rec.track_id
ORDER BY t.name, d.name;
```
```
   track_name   | driver_name | record_ms
----------------+-------------+-----------
 erdas speedway | aarush      |     30000
 indikarting    | aarush      |     25000
 indikarting    | aryan       |     25000
(3 rows)
```
Two passes: find the record per track first, then join back to find who drove it. A tie gives two record holders.

### 3. Personal best vs track record
```sql
SELECT d.name AS driver_name, t.name AS track_name,
       MIN(l.time_ms) AS personal_best_lap_time_ms,
       rec.record_ms  AS track_record,
       ROUND((MIN(l.time_ms) - rec.record_ms) / 1000., 3) AS difference_from_record
FROM drivers d
JOIN sessions s ON d.id = s.driver_id
JOIN tracks t   ON s.track_id = t.id
JOIN laps l     ON s.id = l.session_id
JOIN (
    SELECT s.track_id, MIN(l.time_ms) AS record_ms
    FROM sessions s
    JOIN laps l ON l.session_id = s.id
    GROUP BY s.track_id
) AS rec ON rec.track_id = t.id
GROUP BY d.name, t.name, rec.record_ms
ORDER BY d.name, t.name;
```
```
 driver_name |   track_name   | personal_best_lap_time_ms | track_record | difference_from_record
-------------+----------------+---------------------------+--------------+------------------------
 aarush      | erdas speedway |                     30000 |        30000 |                  0.000
 aarush      | indikarting    |                     25000 |        25000 |                  0.000
 aryan       | indikarting    |                     25000 |        25000 |                  0.000
 khushi      | indikarting    |                     26000 |        25000 |                  1.000
 prasham     | erdas speedway |                     31980 |        30000 |                  1.980
 prasham     | indikarting    |                     26392 |        25000 |                  1.392
(6 rows)
```
All 10 queries are in `queries.sql`.

### 9. Run the API

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
fastapi dev app/main.py --host 127.0.0.1 --port 8000
```
Open `http://127.0.0.1:8000/docs` to try the endpoints.