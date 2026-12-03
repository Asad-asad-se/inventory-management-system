from datetime import datetime

from flask import Blueprint, flash, render_template, request, session

import db

bp = Blueprint("reports", __name__)


def parse_date(text):
    try:
        return datetime.strptime(text, "%Y-%m-%d").date()
    except ValueError:
        return None


def date_clause(column, start, end):
    sql, params = "", []
    if start:
        sql += f" AND {column} >= %s"
        params.append(start)
    if end:
        sql += f" AND {column} <= %s"
        params.append(end)
    return sql, params


@bp.get("/reports")
def reports():
    raw_from = request.args.get("from", "").strip()
    raw_to = request.args.get("to", "").strip()
    start, end = parse_date(raw_from), parse_date(raw_to)
    if (raw_from and not start) or (raw_to and not end):
        flash("Dates must look like 2026-11-30. The filter was ignored.", "error")
        start = end = None
    if start and end and start > end:
        flash("'From' is after 'To'. The filter was ignored.", "error")
        start = end = None

    so_sql, so_p = date_clause("so.order_date", start, end)
    po_sql, po_p = date_clause("po.order_date", start, end)

    monthly = db.query_all(
        f"""
        SELECT DATE_FORMAT(so.order_date, '%Y-%m') AS month,
               COUNT(DISTINCT so.so_id) AS orders,
               SUM(i.quantity) AS units,
               SUM(i.quantity * i.unit_price) AS revenue
        FROM sales_orders so
        JOIN sales_order_items i ON i.so_id = so.so_id
        WHERE so.status = 'SHIPPED'{so_sql}
        GROUP BY DATE_FORMAT(so.order_date, '%Y-%m')
        ORDER BY month
        """,
        tuple(so_p),
    )
    top_products = db.query_all(
        f"""
        SELECT p.sku, p.product_name, SUM(i.quantity) AS units,
               SUM(i.quantity * i.unit_price) AS revenue
        FROM sales_order_items i
        JOIN sales_orders so ON so.so_id = i.so_id
        JOIN products p ON p.product_id = i.product_id
        WHERE so.status = 'SHIPPED'{so_sql}
        GROUP BY p.product_id, p.sku, p.product_name
        ORDER BY units DESC, p.product_name
        LIMIT 5
        """,
        tuple(so_p),
    )
    customers = db.query_all(
        f"""
        SELECT c.customer_name, c.city, COUNT(DISTINCT so.so_id) AS orders,
               SUM(i.quantity * i.unit_price) AS revenue
        FROM customers c
        JOIN sales_orders so ON so.customer_id = c.customer_id
        JOIN sales_order_items i ON i.so_id = so.so_id
        WHERE so.status = 'SHIPPED'{so_sql}
        GROUP BY c.customer_id, c.customer_name, c.city
        HAVING SUM(i.quantity * i.unit_price) > 100000
        ORDER BY revenue DESC
        """,
        tuple(so_p),
    )
    suppliers = db.query_all(
        f"""
        SELECT s.supplier_name, s.city, COUNT(DISTINCT po.po_id) AS orders,
               SUM(i.quantity * i.unit_price) AS spent
        FROM suppliers s
        JOIN purchase_orders po ON po.supplier_id = s.supplier_id
        JOIN purchase_order_items i ON i.po_id = po.po_id
        WHERE po.status = 'RECEIVED'{po_sql}
        GROUP BY s.supplier_id, s.supplier_name, s.city
        ORDER BY spent DESC
        """,
        tuple(po_p),
    )
    warehouses = db.query_all(
        """
        SELECT w.warehouse_name, w.city, COUNT(s.product_id) AS products,
               SUM(s.quantity) AS units, SUM(s.quantity * p.selling_price) AS value
        FROM warehouses w
        JOIN stock s ON s.warehouse_id = w.warehouse_id
        JOIN products p ON p.product_id = s.product_id
        GROUP BY w.warehouse_id, w.warehouse_name, w.city
        ORDER BY value DESC
        """
    )
    mismatches = db.query_all(
        """
        SELECT w.warehouse_name, p.sku, p.product_name, s.quantity AS stock_qty,
               COALESCE(SUM(m.quantity_change), 0) AS movement_sum
        FROM stock s
        JOIN warehouses w ON w.warehouse_id = s.warehouse_id
        JOIN products p ON p.product_id = s.product_id
        LEFT JOIN stock_movements m
               ON m.warehouse_id = s.warehouse_id AND m.product_id = s.product_id
        GROUP BY s.warehouse_id, s.product_id, w.warehouse_name, p.sku, p.product_name, s.quantity
        HAVING s.quantity <> COALESCE(SUM(m.quantity_change), 0)
        """
    )

    audit = []
    if session.get("role") in ("Manager", "Admin"):
        audit = db.query_all(
            """
            SELECT a.logged_at, a.table_name, a.record_id, a.action,
                   a.old_values, a.new_values, u.full_name
            FROM audit_log a
            LEFT JOIN users u ON u.user_id = a.user_id
            ORDER BY a.logged_at DESC, a.log_id DESC
            LIMIT 15
            """
        )
        for a in audit:
            for key in ("old_values", "new_values"):
                v = a[key]
                if isinstance(v, (bytes, bytearray)):
                    v = v.decode("utf-8")
                a[key] = v

    return render_template(
        "reports.html", monthly=monthly, top_products=top_products, customers=customers,
        suppliers=suppliers, warehouses=warehouses, mismatches=mismatches, audit=audit,
        start=start.isoformat() if start else "", end=end.isoformat() if end else "",
    )