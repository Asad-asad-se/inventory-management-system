"""Replace PLACEHOLDER_HASH with real password hashes. Run once per database."""
import getpass

import mysql.connector
from werkzeug.security import generate_password_hash

from config import Config


def main():
    pw = getpass.getpass("Password for all demo users (typing is hidden): ")
    if len(pw) < 8:
        raise SystemExit("Use at least 8 characters.")
    if pw != getpass.getpass("Repeat password: "):
        raise SystemExit("Passwords do not match.")

    conn = mysql.connector.connect(
        host=Config.DB_HOST, port=Config.DB_PORT, database=Config.DB_NAME,
        user=Config.DB_USER, password=Config.DB_PASSWORD,
    )
    cur = conn.cursor()
    cur.execute("SELECT user_id, email FROM users WHERE password_hash = 'PLACEHOLDER_HASH'")
    rows = cur.fetchall()
    for user_id, email in rows:
        cur.execute(
            "UPDATE users SET password_hash = %s WHERE user_id = %s",
            (generate_password_hash(pw, method="pbkdf2:sha256"), user_id),
        )
        print("Password set for", email)
    conn.commit()
    cur.close()
    conn.close()
    print(f"Done. {len(rows)} user(s) updated.")


if __name__ == "__main__":
    main()