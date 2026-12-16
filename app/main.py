import os 

import psycopg
from dotenv import load_dotenv
from fastapi import FastAPI

load_dotenv()

app = FastAPI()

def get_conn():
    return psycopg.connect(
        host="127.0.0.1",
        port=5433,
        user=os.environ["POSTGRES_USER"],
        password=os.environ["POSTGRES_PASSWORD"],
        dbname=os.environ["POSTGRES_DB"],
    )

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