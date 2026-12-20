import os 

import jwt
from datetime import datetime, timedelta, timezone
import psycopg
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Depends, status
from fastapi.staticfiles import StaticFiles
from psycopg.rows import dict_row
from pydantic import BaseModel, Field
from pwdlib import PasswordHash
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

load_dotenv()

JWT_SECRET = os.environ["JWT_SECRET"]
ALGORITHM = "HS256"
TOKEN_MINUTES = 30

app = FastAPI()
hasher = PasswordHash.recommended()
bearer = HTTPBearer(auto_error=False)

class RegisterIn(BaseModel):
    name: str
    email: str
    password: str

class LoginIn(BaseModel):
    email: str
    password: str

class LapIn(BaseModel):
    session_id: int
    lap_number: int = Field(gt=0)
    time_ms: int = Field(gt=0)

def get_conn():
    return psycopg.connect(
        host=os.environ.get("DB_HOST", "127.0.0.1"),
        port=int(os.environ.get("DB_PORT", "5433")),
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        dbname=os.environ["POSTGRES_DB"],
    )

def create_token(driver_id: int, role: str) -> str:
    payload = {
        "sub": str(driver_id),
        "role": role, 
        "exp": datetime.now(timezone.utc) + timedelta(minutes=TOKEN_MINUTES),
    }
    return jwt.encode(payload, JWT_SECRET, algorithm=ALGORITHM)

def get_current_user(creds: HTTPAuthorizationCredentials | None = Depends(bearer)):
    if creds is None:
        raise HTTPException(status_code=401, detail="Not authenticated")
    try:
        payload = jwt.decode(creds.credentials, JWT_SECRET,algorithms=[ALGORITHM])
    except jwt.InvalidTokenError:
        raise HTTPException(status_code=401, detail="Invalid or expired token")
    return {"id": int(payload["sub"]),"role": payload["role"]}

@app.get("/health")
def health():
    return {"status": "ok"}

@app.get("/drivers")
def list_driver():
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT id , name FROM drivers ORDER BY id;")
            rows = cur.fetchall()
    return [{"id": id_, "name": name} for id_, name in rows]

@app.get("/tracks")
def list_tracks():
    with get_conn() as conn:
        with conn.cursor(row_factory=dict_row) as cur:
            cur.execute("SELECT id , name FROM tracks ORDER BY id;")
            rows = cur.fetchall()
    return rows

@app.get("/leaderboard/{track_id}")
def leaderboard(track_id: int):
    with get_conn() as conn:
        with conn.cursor(row_factory=dict_row) as cur:
            cur.execute("SELECT 1 FROM tracks WHERE id = %s;",(track_id,))
            if cur.fetchone() is  None:
                raise HTTPException(status_code=404,detail="Track not found")
            cur.execute("""select d.name as driver_name , MIN(l.time_ms) as best_lap_time_ms
                                from drivers d 
                                    inner join sessions s 
                                        on d.id = s.driver_id
                                    inner join laps l 
                                        on s.id = l.session_id
                                where s.track_id = %s
                                group by d.name 
                                order by best_lap_time_ms ;""",(track_id,))
            rows = cur.fetchall()
    return rows


@app.get("/laps")
def list_laps(driver_id: int | None = None, track_id: int | None = None):
    conditions = []
    params = []

    if driver_id is not None:
        conditions.append("s.driver_id = %s")
        params.append(driver_id)
    if track_id is not None:
        conditions.append("s.track_id = %s")
        params.append(track_id)

    sql="""
        SELECT l.id,d.name AS driver_name , t.name AS track_name, s.session_date,l.lap_number,l.time_ms
        FROM laps l
        JOIN sessions s ON s.id = l.session_id
        JOIN drivers d ON d.id = s.driver_id
        JOIN tracks t ON t.id = s.track_id
    """
    if conditions:
        sql += " WHERE " + " AND ".join(conditions)
    sql += " ORDER BY s.session_date,l.session_id,l.lap_number"

    with get_conn() as conn:
        with conn.cursor(row_factory=dict_row) as cur:
            cur.execute(sql, params)
            return cur.fetchall()


@app.post("/register", status_code=201)
def register(body: RegisterIn):
    hashed = hasher.hash(body.password)
    with get_conn() as conn:
        with conn.cursor(row_factory=dict_row) as cur:
            try:    
                cur.execute(
                    """
                    INSERT INTO drivers (name,email,password_hash)
                    VALUES (%s, %s, %s)
                    RETURNING id, name, email, role
                    """,
                    (body.name, body.email, hashed),
                    
                )
            except psycopg.errors.UniqueViolation:
                raise HTTPException(status_code=409, detail="Email already registered")
            return cur.fetchone()


@app.post("/login")
def login(body: LoginIn):
    with get_conn() as conn:
            with conn.cursor(row_factory=dict_row) as cur:
                    cur.execute(
                        "SELECT id, name,role,password_hash FROM drivers WHERE email = %s",(body.email,)
                    )
                    row = cur.fetchone()
    if row is None or not hasher.verify(body.password, row["password_hash"]):
        raise HTTPException(status_code=401,detail="Invalid email or password")
    token = create_token(row["id"], row["role"])
    return {"access_token": token, "token_type": "bearer"}


@app.get("/me")
def me(user: dict = Depends(get_current_user)):
    return user


@app.post("/laps", status_code=201)
def create_lap(
    body: LapIn,
    user: dict = Depends(get_current_user),
):
    with get_conn()as conn: 
        with conn.cursor(row_factory=dict_row) as cur:
            try:
                cur.execute(
                    """
                    INSERT INTO laps (session_id, lap_number, time_ms)
                    VALUES (%s, %s, %s)
                    RETURNING id, session_id, lap_number, time_ms
                    """,
                    (body.session_id, body.lap_number, body.time_ms),
                )
            except psycopg.errors.ForeignKeyViolation:
                raise HTTPException(status_code=404, detail="Session not found")
            return cur.fetchone()


@app.delete("/laps/{lap_id}", status_code=204)
def delete_lap(lap_id: int, user: dict = Depends(get_current_user)):
    with get_conn() as conn:
        with conn.cursor(row_factory=dict_row) as cur:
            cur.execute(
                """
                SELECT s.driver_id
                FROM laps l
                JOIN sessions s ON s.id = l.session_id
                WHERE l.id = %s
                """,
                (lap_id,),
            )
            row = cur.fetchone()
            if not row:
                raise HTTPException(status_code=404, detail="Lap not found")
            if row["driver_id"] != user["id"] and user["role"] != "admin":
                raise HTTPException(status_code=403, detail="Not your lap")
            cur.execute(
                "DELETE FROM laps WHERE id = %s",
                (lap_id,),
            )

app.mount("/", StaticFiles(directory="static", html=True), name="static")
