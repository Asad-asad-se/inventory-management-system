from decimal import Decimal, InvalidOperation

import mysql.connector
from flask import (Blueprint, abort, flash, redirect, render_template,
                   request, session)

import db
from auth import role_required

bp = Blueprint("orders", __name__)

LINES = 6

# Table and column names below are fixed constants (never user input).
KINDS = {
    "po": dict(
        base="/purchase-orders", title="Purchase Orders", one="Purchase order",
        table="purchase_orders", items="purchase_order_items", pk="po_id",
        party_table="suppliers", party_pk="supplier_id", party_name="supplier_name",
        party_label="Supplier", statuses=["PENDING", "RECEIVED", "CANCELLED"],
        main_path="receive", main_label="Receive", done="received",
        code="PO", proc="sp_receive_purchase_order",
    ),
    "so": dict(
        base="/sales-orders", title="Sales Orders", one="Sales order",
        table="sales_orders", items="sales_order_items", pk="so_id",
        party_table="customers", party_pk="customer_id", party_name="customer_name",
        party_label="Customer", statuses=["PENDING", "SHIPPED", "CANCELLED"],
        main_path="ship", main_label="Ship", done="shipped",
        code="SO", proc="sp_ship_sales_order",
    ),
}


def to_int(value):
    try:
        return int(value)
    except (TypeError, ValueError):
        return None


def parse_price(text):
    try:
        price = Decimal(text)
    except InvalidOperation:
        return None
    if price < 0 or price >= Decimal("100000000"):
        return None
    return price.quantize(Decimal("0.01"))


# -------------------------------------------------------------------- list
def list_view(kind):
    k = KINDS[kind]
    status = request.args.get("status", "all")
    where, params = "", []
    if status in k["statuses"]:
        where, params = "WHERE o.status = %s", [status]
    rows = db.query_all(
        f"""
        SELECT o.{k['pk']} AS id, o.order_date, o.status,
               p.{k['party_name']} AS party, w.warehouse_name,
               COUNT(i.product_id) AS line_count,
               SUM(i.quantity * i.unit_price) AS total
        FROM {k['table']} o
        JOIN {k['party_table']} p ON p.{k['party_pk']} = o.{k['party_pk']}
        JOIN warehouses w ON w.warehouse_id = o.warehouse_id
        JOIN {k['items']} i ON i.{k['pk']} = o.{k['pk']}
        {where}
        GROUP BY o.{k['pk']}, o.order_date, o.status, p.{k['party_name']}, w.warehouse_name
        ORDER BY o.order_date DESC, o.{k['pk']} DESC
        """,
        tuple(params),
    )
    return render_template("orders.html", k=k, rows=rows, status=status)


# ------------------------------------------------------------------ detail
def detail_view(kind, oid):
    k = KINDS[kind]
    head = db.query_one(
        f"""
        SELECT o.{k['pk']} AS id, o.order_date, o.status, o.warehouse_id,
               p.{k['party_name']} AS party, w.warehouse_name, u.full_name AS created_by
        FROM {k['table']} o
        JOIN {k['party_table']} p ON p.{k['party_pk']} = o.{k['party_pk']}
        JOIN warehouses w ON w.warehouse_id = o.warehouse_id
        JOIN users u ON u.user_id = o.created_by
        WHERE o.{k['pk']} = %s
        """,
        (oid,),
    )
    if not head:
        abort(404)
    if kind == "so":
        extra = (", COALESCE((SELECT s.quantity FROM stock s WHERE s.warehouse_id = %s"
                 " AND s.product_id = i.product_id), 0) AS available")
        params = (head["warehouse_id"], oid)
    else:
        extra, params = ", NULL AS available", (oid,)
    items = db.query_all(
        f"""
        SELECT pr.sku, pr.product_name, i.quantity, i.unit_price,
               i.quantity * i.unit_price AS line_total {extra}
        FROM {k['items']} i
        JOIN products pr ON pr.product_id = i.product_id
        WHERE i.{k['pk']} = %s
        ORDER BY pr.product_name
        """,
        params,
    )
    total = sum(r["line_total"] for r in items)
    return render_template("order_detail.html", k=k, head=head, items=items, total=total)


# --------------------------------------------------------------- new order
def new_view(kind):
    k = KINDS[kind]
    parties = db.query_all(
        f"SELECT {k['party_pk']} AS id, {k['party_name']} AS name "
        f"FROM {k['party_table']} ORDER BY {k['party_name']}"
    )
    warehouses = db.query_all("SELECT warehouse_id, warehouse_name FROM warehouses ORDER BY warehouse_name")
    products = db.query_all(
        "SELECT product_id, sku, product_name, selling_price FROM products "
        "WHERE is_active = TRUE ORDER BY product_name"
    )
    by_id = {p["product_id"]: p for p in products}
    form = {"party": "", "warehouse": "",
            "lines": [{"product": "", "qty": "", "price": ""} for _ in range(LINES)]}

    if request.method == "POST":
        f = request.form
        form["party"] = f.get("party", "")
        form["warehouse"] = f.get("warehouse", "")
        form["lines"] = [
            {"product": f.get(f"product_{n}", "").strip(),
             "qty": f.get(f"qty_{n}", "").strip(),
             "price": f.get(f"price_{n}", "").strip()}
            for n in range(LINES)
        ]
        errors = []
        party_id = to_int(form["party"])
        wh_id = to_int(form["warehouse"])
        if party_id not in {p["id"] for p in parties}:
            errors.append(f"Choose a {k['party_label'].lower()}.")
        if wh_id not in {w["warehouse_id"] for w in warehouses}:
            errors.append("Choose a warehouse.")

        lines, seen = [], set()
        for n, ln in enumerate(form["lines"], start=1):
            if not (ln["product"] or ln["qty"] or ln["price"]):
                continue
            pid, qty = to_int(ln["product"]), to_int(ln["qty"])
            if pid not in by_id:
                errors.append(f"Line {n}: choose a product.")
                continue
            if pid in seen:
                errors.append(f"Line {n}: {by_id[pid]['product_name']} is already on this order.")
                continue
            seen.add(pid)
            if qty is None or not 1 <= qty <= 100000:
                errors.append(f"Line {n}: quantity must be a whole number from 1 to 100000.")
                continue
            price = None
            if ln["price"]:
                price = parse_price(ln["price"])
                if price is None:
                    errors.append(f"Line {n}: price must be a number from 0 to 99,999,999.")
                    continue
            elif kind == "so":
                price = by_id[pid]["selling_price"]
            else:
                row = db.query_one(
                    "SELECT supply_price FROM product_suppliers WHERE supplier_id = %s AND product_id = %s",
                    (party_id, pid),
                )
                if not row:
                    errors.append(f"Line {n}: this supplier has no listed price, enter one.")
                    continue
                price = row["supply_price"]
            lines.append((pid, qty, price))
        if not lines and not errors:
            errors.append("Add at least one product line.")

        if not errors:
            cur = db.get_db().cursor()
            try:
                cur.execute(
                    f"INSERT INTO {k['table']} ({k['party_pk']}, warehouse_id, created_by) "
                    "VALUES (%s, %s, %s)",
                    (party_id, wh_id, session["user_id"]),
                )
                oid = cur.lastrowid
                cur.executemany(
                    f"INSERT INTO {k['items']} ({k['pk']}, product_id, quantity, unit_price) "
                    "VALUES (%s, %s, %s, %s)",
                    [(oid, pid, qty, price) for pid, qty, price in lines],
                )
                db.commit()
                flash(f"{k['one']} {oid} created as PENDING.", "success")
                return redirect(f"{k['base']}/{oid}")
            except mysql.connector.Error:
                db.rollback()
                errors.append("The database rejected this order. Nothing was saved.")
            finally:
                cur.close()
        for m in errors:
            flash(m, "error")

    return render_template("order_form.html", k=k, kind=kind, form=form, parties=parties,
                           warehouses=warehouses, products=products)


# ----------------------------------------------------- receive/ship/cancel
def act(kind, oid, what):
    k = KINDS[kind]
    uid = session["user_id"]
    cur = db.get_db().cursor()
    try:
        if what == "cancel":
            cur.execute("CALL sp_cancel_order(%s, %s, %s)", (k["code"], oid, uid))
            flash(f"{k['one']} {oid} cancelled.", "success")
        else:
            cur.execute(f"CALL {k['proc']}(%s, %s)", (oid, uid))
            flash(f"{k['one']} {oid} {k['done']}. Stock updated.", "success")
    except mysql.connector.Error as e:
        db.rollback()
        flash(e.msg if e.errno == 1644 else "The action failed. Nothing was changed.", "error")
    finally:
        cur.close()
    return redirect(f"{k['base']}/{oid}")


# ------------------------------------------------------------------ routes
@bp.get("/purchase-orders")
def po_list():
    return list_view("po")


@bp.route("/purchase-orders/new", methods=["GET", "POST"])
@role_required("Staff")
def po_new():
    return new_view("po")


@bp.get("/purchase-orders/<int:oid>")
def po_detail(oid):
    return detail_view("po", oid)


@bp.post("/purchase-orders/<int:oid>/receive")
@role_required("Staff")
def po_receive(oid):
    return act("po", oid, "main")


@bp.post("/purchase-orders/<int:oid>/cancel")
@role_required("Manager")
def po_cancel(oid):
    return act("po", oid, "cancel")


@bp.get("/sales-orders")
def so_list():
    return list_view("so")


@bp.route("/sales-orders/new", methods=["GET", "POST"])
@role_required("Staff")
def so_new():
    return new_view("so")


@bp.get("/sales-orders/<int:oid>")
def so_detail(oid):
    return detail_view("so", oid)


@bp.post("/sales-orders/<int:oid>/ship")
@role_required("Staff")
def so_ship(oid):
    return act("so", oid, "main")


@bp.post("/sales-orders/<int:oid>/cancel")
@role_required("Manager")
def so_cancel(oid):
    return act("so", oid, "cancel")