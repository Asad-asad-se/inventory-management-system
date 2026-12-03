from functools import wraps

from flask import (Blueprint, abort, flash, redirect, render_template,
                   request, session, url_for)
from werkzeug.security import check_password_hash

import db

bp = Blueprint("auth", __name__)

RANK = {"Staff": 1, "Manager": 2, "Admin": 3}


def role_required(minimum):
    """Allow this role and every role above it."""
    def deco(view):
        @wraps(view)
        def wrapper(*args, **kwargs):
            if RANK.get(session.get("role"), 0) < RANK[minimum]:
                abort(403)
            return view(*args, **kwargs)
        return wrapper
    return deco


def _safe_next(target):
    if target and target.startswith("/") and not target.startswith("//") and "\\" not in target:
        return target
    return url_for("home")


@bp.route("/login", methods=["GET", "POST"])
def login():
    if session.get("user_id"):
        return redirect(url_for("home"))
    nxt = request.values.get("next", "")
    if request.method == "POST":
        email = request.form.get("email", "").strip()
        password = request.form.get("password", "")
        user = db.query_one(
            """SELECT u.user_id, u.full_name, u.password_hash, u.is_active, r.role_name
               FROM users u JOIN roles r ON r.role_id = u.role_id
               WHERE u.email = %s""",
            (email,),
        )
        if user and user["is_active"] and check_password_hash(user["password_hash"], password):
            session.clear()
            session["user_id"] = user["user_id"]
            session["user_name"] = user["full_name"]
            session["role"] = user["role_name"]
            return redirect(_safe_next(nxt))
        flash("Wrong email or password, or the account is disabled.", "error")
    return render_template("login.html", next=nxt)


@bp.post("/logout")
def logout():
    session.clear()
    return redirect(url_for("auth.login"))


@bp.get("/users")
@role_required("Admin")
def users():
    rows = db.query_all(
        """SELECT u.user_id, u.full_name, u.email, r.role_name, u.is_active, u.created_at
           FROM users u JOIN roles r ON r.role_id = u.role_id
           ORDER BY u.user_id"""
    )
    return render_template("users.html", rows=rows)


@bp.post("/users/<int:user_id>/toggle")
@role_required("Admin")
def toggle_user(user_id):
    if user_id == session["user_id"]:
        flash("You cannot deactivate your own account.", "error")
        return redirect(url_for("auth.users"))
    cur = db.get_db().cursor()
    try:
        cur.execute("UPDATE users SET is_active = NOT is_active WHERE user_id = %s", (user_id,))
        found = cur.rowcount
    finally:
        cur.close()
    if not found:
        db.rollback()
        abort(404)
    db.commit()
    flash("User status updated.", "success")
    return redirect(url_for("auth.users"))