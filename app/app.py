import os

import mysql.connector
from flask import Flask, render_template
from flask_wtf.csrf import CSRFError, CSRFProtect

import db
from config import Config

csrf = CSRFProtect()


def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)
    csrf.init_app(app)
    db.init_app(app)

    @app.get("/")
    def home():
        info = db.query_one(
            "SELECT DATABASE() AS db, VERSION() AS version, CURRENT_USER() AS db_user"
        )
        counts = db.query_all(
            """
            SELECT 'Products' AS item, COUNT(*) AS n FROM products
            UNION ALL SELECT 'Customers', COUNT(*) FROM customers
            UNION ALL SELECT 'Suppliers', COUNT(*) FROM suppliers
            UNION ALL SELECT 'Warehouses', COUNT(*) FROM warehouses
            UNION ALL SELECT 'Stock rows', COUNT(*) FROM stock
            """
        )
        return render_template("home.html", info=info, counts=counts)

    @app.get("/health")
    def health():
        return "ok"

    @app.errorhandler(mysql.connector.Error)
    def on_db_error(e):
        app.logger.error("Database error: %s", e)
        return render_template(
            "error.html", code=500,
            message="Database error. Check the connection settings and try again.",
        ), 500

    @app.errorhandler(CSRFError)
    def on_csrf_error(e):
        return render_template(
            "error.html", code=400,
            message="Your form expired. Go back, reload the page and try again.",
        ), 400

    @app.errorhandler(404)
    def on_404(e):
        return render_template("error.html", code=404, message="Page not found."), 404

    return app


app = create_app()

if __name__ == "__main__":
    app.run(debug=True, port=int(os.getenv("PORT", "5000")))