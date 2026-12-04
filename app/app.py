import os

import mysql.connector
from flask import Flask, redirect, render_template, request, session, url_for
from flask_wtf.csrf import CSRFError, CSRFProtect

import auth
import catalog
import orders
import reports
import db
from config import Config

csrf = CSRFProtect()
PUBLIC_ENDPOINTS = {"auth.login", "static", "health"}


def create_app():
    app = Flask(__name__)
    app.config.from_object(Config)
    csrf.init_app(app)
    db.init_app(app)
    app.register_blueprint(auth.bp)
    app.register_blueprint(catalog.bp)
    app.register_blueprint(orders.bp)
    app.register_blueprint(reports.bp)

    @app.template_filter("pkr")
    def pkr(value):
        return "-" if value is None else f"{value:,.0f}"

    @app.before_request
    def require_login():
        if request.endpoint is None or request.endpoint in PUBLIC_ENDPOINTS:
            return None
        uid = session.get("user_id")
        if uid:
            row = db.query_one("SELECT is_active FROM users WHERE user_id = %s", (uid,))
            if row and row["is_active"]:
                return None
            session.clear()  # user deleted or deactivated
        return redirect(url_for("auth.login", next=request.full_path.rstrip("?")))

    @app.get("/")
    def home():
        kpi = db.query_one(
            """
            SELECT
              (SELECT COALESCE(SUM(quantity), 0) FROM stock) AS units,
              (SELECT COALESCE(SUM(s.quantity * p.selling_price), 0)
                 FROM stock s JOIN products p ON p.product_id = s.product_id) AS value,
              (SELECT COUNT(*) FROM v_low_stock) AS low,
              (SELECT COUNT(*) FROM purchase_orders WHERE status = 'PENDING') AS po,
              (SELECT COUNT(*) FROM sales_orders WHERE status = 'PENDING') AS so
            """
        )
        low = db.query_all(
            """
            SELECT warehouse_name, sku, product_name, quantity, reorder_level, shortage,
                   LEAST(100, ROUND(quantity * 100 / NULLIF(reorder_level, 0))) AS pct
            FROM v_low_stock
            ORDER BY shortage DESC, product_name
            """
        )
        pending = db.query_all(
            """
            SELECT 'PO' AS kind, po.po_id AS id, po.order_date, s.supplier_name AS party,
                   w.warehouse_name, SUM(i.quantity * i.unit_price) AS total
            FROM purchase_orders po
            JOIN suppliers s ON s.supplier_id = po.supplier_id
            JOIN warehouses w ON w.warehouse_id = po.warehouse_id
            JOIN purchase_order_items i ON i.po_id = po.po_id
            WHERE po.status = 'PENDING'
            GROUP BY po.po_id, po.order_date, s.supplier_name, w.warehouse_name
            UNION ALL
            SELECT 'SO', so.so_id, so.order_date, c.customer_name,
                   w.warehouse_name, SUM(i.quantity * i.unit_price)
            FROM sales_orders so
            JOIN customers c ON c.customer_id = so.customer_id
            JOIN warehouses w ON w.warehouse_id = so.warehouse_id
            JOIN sales_order_items i ON i.so_id = so.so_id
            WHERE so.status = 'PENDING'
            GROUP BY so.so_id, so.order_date, c.customer_name, w.warehouse_name
            ORDER BY order_date, kind, id
            """
        )
        moves = db.query_all(
            """
            SELECT m.moved_at, m.movement_type, m.quantity_change,
                   p.product_name, w.warehouse_name, u.full_name
            FROM stock_movements m
            JOIN products p ON p.product_id = m.product_id
            JOIN warehouses w ON w.warehouse_id = m.warehouse_id
            JOIN users u ON u.user_id = m.user_id
            ORDER BY m.moved_at DESC, m.movement_id DESC
            LIMIT 8
            """
        )
        return render_template("dashboard.html", kpi=kpi, low=low, pending=pending, moves=moves)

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

    @app.errorhandler(403)
    def on_403(e):
        return render_template(
            "error.html", code=403, message="Your role is not allowed to open this page."
        ), 403

    @app.errorhandler(404)
    def on_404(e):
        return render_template("error.html", code=404, message="Page not found."), 404

    return app


app = create_app()

if __name__ == "__main__":
    app.run(debug=True, port=int(os.getenv("PORT", "5000")))