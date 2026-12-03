import mysql.connector
from flask import current_app, g, session


def get_db():
    """One connection per request. Sets @app_user_id for triggers and procedures."""
    if "db" not in g:
        c = current_app.config
        conn = mysql.connector.connect(
            host=c["DB_HOST"],
            port=c["DB_PORT"],
            database=c["DB_NAME"],
            user=c["DB_USER"],
            password=c["DB_PASSWORD"],
            charset="utf8mb4",
            autocommit=False,
            connection_timeout=10,
        )
        cur = conn.cursor()
        cur.execute("SET @app_user_id = %s", (session.get("user_id"),))
        cur.close()
        g.db = conn
    return g.db


def query_all(sql, params=()):
    cur = get_db().cursor(dictionary=True)
    try:
        cur.execute(sql, params)
        return cur.fetchall()
    finally:
        cur.close()


def query_one(sql, params=()):
    cur = get_db().cursor(dictionary=True)
    try:
        cur.execute(sql, params)
        return cur.fetchone()
    finally:
        cur.close()


def commit():
    get_db().commit()


def rollback():
    get_db().rollback()


def close_db(exc=None):
    conn = g.pop("db", None)
    if conn is not None:
        try:
            conn.rollback()  # anything not committed is discarded
        finally:
            conn.close()


def init_app(app):
    app.teardown_appcontext(close_db)