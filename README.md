# KartLog

Lap times from our go-karting sessions, in one place. Every track has its own app that only shows a driver's own details, so I built a shared place where my friends and I log our laps and see who's fastest on each track.

![Leaderboard](docs/leaderboard.png)

![Adding a lap](docs/add-lap.png)

## Features
- **Leaderboard per track**: best lap per driver, shown as `m:ss.mmm`
- **Accounts**: register + login, passwords hashed with Argon2 (salted, never stored or returned in plain text)
- **JWT auth**: login returns a signed token (30 min); protected endpoints answer **401** without a valid one
- **Roles**: drivers can delete only their own laps, admins can delete any (**403** otherwise, **404** for a missing lap)
- **Validation**: bad input gets a clear **422** (e.g. a negative lap time), a used email gets **409**, never a raw 500
- **REST API** with interactive docs at `/docs`
- **Runs in Docker Compose** (API + database) and comes back on its own after a reboot

## Stack
PostgreSQL 16 · FastAPI · psycopg 3 · PyJWT · pwdlib (Argon2) · Docker Compose · plain HTML + JavaScript (no framework)

## Quick start
```bash
git clone git@github.com:prashamshah16/kartlog.git && cd kartlog
cp .env.example .env            # then set your own POSTGRES_PASSWORD and JWT_SECRET
docker compose up -d --build
```
Then create the tables and load the sample data once (steps 5-6 under **Details**), and open http://127.0.0.1:8000.

Make a strong `JWT_SECRET` with:
```bash
python3 -c "import secrets; print(secrets.token_hex(32))"
```

## API
| Method | Path | Auth | What it does |
|---|---|---|---|
| GET | `/health` | – | `{"status": "ok"}` |
| GET | `/drivers` | – | All drivers |
| GET | `/tracks` | – | All tracks |
| GET | `/leaderboard/{track_id}` | – | Best lap per driver on one track, fastest first (404 if the track doesn't exist) |
| GET | `/laps?driver_id=&track_id=` | – | Laps, optionally filtered |
| POST | `/register` | – | Create an account → 201 (409 if the email is taken) |
| POST | `/login` | – | Get a JWT → `{"access_token", "token_type": "bearer"}` (401 on a wrong email or password) |
| GET | `/me` | Bearer | Who the token belongs to |
| POST | `/laps` | Bearer | Add a lap → 201 |
| DELETE | `/laps/{lap_id}` | Bearer | Delete a lap: its own driver or an admin → 204 |

---

# Details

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
If you already run a project called `kartlog` on this machine, clone into a different folder name (`git clone ... kartlog-test`), or both will share the same database volume.

### 3. Set your secrets
```bash
cp .env.example .env
```
Open `.env` and set your own values (at least `POSTGRES_PASSWORD` and `JWT_SECRET`). `.env` is gitignored, so your secrets never get committed.

### 4. Start the database and the API
```bash
docker compose up -d --build
docker compose ps    # db and api should show "Up"
```
Postgres runs on `127.0.0.1:5433` and the API on `127.0.0.1:8000`, so only this machine can reach them. Data is kept in a named volume, so it survives `docker compose down` (but not `down -v`).

### 5. Create the tables
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < schema.sql
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < migrations/002_auth.sql
```
⚠️ `schema.sql` drops and recreates all tables, so re-running it wipes the data.

### 6. Load the sample data
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < seed.sql
```
Expected: `INSERT 0 5`, `INSERT 0 2`, `INSERT 0 9`, `INSERT 0 45`.

### 7. Run the example queries
```bash
docker compose exec -T db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"' < queries.sql
```

### 8. (Optional) Explore in psql
```bash
docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```
Useful commands: `\dt` (list tables), `\d laps` (describe a table), `\q` (quit).

### 9. (Optional) Run the API without Docker, for development
```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
fastapi dev app/main.py --host 127.0.0.1 --port 8000
```
Stop the `api` container first (`docker compose stop api`), since both use port 8000. Open `http://127.0.0.1:8000/docs` to try the endpoints.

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
All 10 queries are in `queries.sql`.
