from decimal import Decimal, InvalidOperation

import mysql.connector
from flask import (Blueprint, abort, flash, redirect, render_template,
                   request, session, url_for)

import db
from auth import role_required

bp = Blueprint("catalog", __name__)


def category_options():
    return db.query_all(
        """
        WITH RECURSIVE t AS (
          SELECT category_id, category_name, 0 AS level,
                 CAST(category_name AS CHAR(300)) AS path
          FROM categories WHERE parent_category_id IS NULL
          UNION ALL
          SELECT c.category_id, c.category_name, t.level + 1,
                 CONCAT(t.path, ' > ', c.category_name)
          FROM categories c JOIN t ON c.parent_category_id = t.category_id
        )
        SELECT category_id, category_name, level FROM t ORDER BY path
        """
    )


# ---------------------------------------------------------------- products
@bp.get("/products")
def products():
    q = request.args.get("q", "").strip()
    cat = request.args.get("category", type=int)
    status = request.args.get("status", "all")

    cte, cte_params, where, params = "", [], [], []
    if q:
        like = f"%{q}%"
        where.append("(p.product_name LIKE %s OR p.sku LIKE %s)")
        params += [like, like]
    if cat:
        cte = (
            "WITH RECURSIVE sub AS ("
            " SELECT category_id FROM categories WHERE category_id = %s"
            " UNION ALL"
            " SELECT c.category_id FROM categories c"
            " JOIN sub ON c.parent_category_id = sub.category_id) "
        )
        cte_params = [cat]
        where.append("p.category_id IN (SELECT category_id FROM sub)")
    if status == "active":
        where.append("p.is_active = TRUE")
    elif status == "inactive":
        where.append("p.is_active = FALSE")

    sql = cte + """
        SELECT p.product_id, p.sku, p.product_name, c.category_name, p.unit,
               p.selling_price, p.is_active,
               COALESCE(SUM(s.quantity), 0) AS on_hand
        FROM products p
        JOIN categories c ON c.category_id = p.category_id
        LEFT JOIN stock s ON s.product_id = p.product_id
    """
    if where:
        sql += " WHERE " + " AND ".join(where)
    sql += """
        GROUP BY p.product_id, p.sku, p.product_name, c.category_name,
                 p.unit, p.selling_price, p.is_active
        ORDER BY p.product_name
    """
    rows = db.query_all(sql, tuple(cte_params + params))
    return render_template(
        "products.html", rows=rows, cats=category_options(),
        q=q, cat=cat, status=status,
    )


def read_product_form():
    f = request.form
    errors = []
    data = {
        "sku": f.get("sku", "").strip().upper(),
        "product_name": f.get("product_name", "").strip(),
        "unit": f.get("unit", "").strip(),
        "selling_price": f.get("selling_price", "").strip(),
        "is_active": 1 if f.get("is_active") == "1" else 0,
    }
    try:
        data["category_id"] = int(f.get("category_id", ""))
    except ValueError:
        data["category_id"] = None
        errors.append("Choose a category.")
    if not data["sku"] or len(data["sku"]) > 30:
        errors.append("SKU is required (max 30 characters).")
    if not data["product_name"] or len(data["product_name"]) > 120:
        errors.append("Product name is required (max 120 characters).")
    if not data["unit"] or len(data["unit"]) > 20:
        errors.append("Unit is required (max 20 characters).")
    try:
        price = Decimal(data["selling_price"])
        if price < 0 or price >= Decimal("100000000"):
            raise InvalidOperation
        data["selling_price"] = price.quantize(Decimal("0.01"))
    except InvalidOperation:
        errors.append("Price must be a number from 0 to 99,999,999.")
    return data, errors


def product_form(product):
    cats = category_options()
    if request.method == "POST":
        data, errors = read_product_form()
        if not errors:
            cur = db.get_db().cursor()
            try:
                if product is None:
                    cur.execute(
                        """INSERT INTO products
                           (category_id, sku, product_name, unit, selling_price, is_active)
                           VALUES (%s, %s, %s, %s, %s, %s)""",
                        (data["category_id"], data["sku"], data["product_name"],
                         data["unit"], data["selling_price"], data["is_active"]),
                    )
                    msg = "Product added."
                else:
                    cur.execute(
                        """UPDATE products SET category_id = %s, sku = %s, product_name = %s,
                           unit = %s, selling_price = %s, is_active = %s
                           WHERE product_id = %s""",
                        (data["category_id"], data["sku"], data["product_name"],
                         data["unit"], data["selling_price"], data["is_active"],
                         product["product_id"]),
                    )
                    msg = "Product updated."
                db.commit()
                flash(msg, "success")
                return redirect(url_for("catalog.products"))
            except mysql.connector.Error as e:
                db.rollback()
                if e.errno == 1062:
                    errors.append("This SKU already exists.")
                else:
                    errors.append("The database rejected these values.")
            finally:
                cur.close()
        for m in errors:
            flash(m, "error")
        form = data
    else:
        form = product or {"is_active": 1}
    return render_template("product_form.html", form=form, cats=cats, product=product)


@bp.route("/products/new", methods=["GET", "POST"])
@role_required("Manager")
def product_new():
    return product_form(None)


@bp.route("/products/<int:product_id>/edit", methods=["GET", "POST"])
@role_required("Manager")
def product_edit(product_id):
    product = db.query_one("SELECT * FROM products WHERE product_id = %s", (product_id,))
    if not product:
        abort(404)
    return product_form(product)


# ------------------------------------------------------------------- stock
@bp.get("/stock")
def stock():
    wh = request.args.get("warehouse", type=int)
    only_low = request.args.get("low") == "1"
    q = request.args.get("q", "").strip()

    where, params = [], []
    if wh:
        where.append("s.warehouse_id = %s")
        params.append(wh)
    if only_low:
        where.append("s.quantity <= s.reorder_level")
    if q:
        like = f"%{q}%"
        where.append("(p.product_name LIKE %s OR p.sku LIKE %s)")
        params += [like, like]

    sql = """
        SELECT s.warehouse_id, s.product_id, w.warehouse_name, p.sku, p.product_name,
               p.is_active, s.quantity, s.reorder_level,
               (s.quantity <= s.reorder_level) AS is_low,
               CASE WHEN s.reorder_level = 0 THEN 100
                    ELSE LEAST(100, ROUND(s.quantity * 100 / (s.reorder_level * 2)))
               END AS pct
        FROM stock s
        JOIN warehouses w ON w.warehouse_id = s.warehouse_id
        JOIN products p   ON p.product_id   = s.product_id
    """
    if where:
        sql += " WHERE " + " AND ".join(where)
    sql += " ORDER BY w.warehouse_name, p.product_name"

    rows = db.query_all(sql, tuple(params))
    warehouses = db.query_all("SELECT warehouse_id, warehouse_name FROM warehouses ORDER BY warehouse_name")
    return render_template(
        "stock.html", rows=rows, warehouses=warehouses, wh=wh, only_low=only_low, q=q,
    )


@bp.post("/stock/adjust")
@role_required("Manager")
def stock_adjust():
    try:
        wh = int(request.form["warehouse_id"])
        pid = int(request.form["product_id"])
        change = int(request.form["change"])
    except (KeyError, ValueError):
        flash("Enter a whole number for the adjustment.", "error")
        return redirect(url_for("catalog.stock"))
    if change == 0 or abs(change) > 100000:
        flash("Adjustment must be a non-zero whole number up to 100000.", "error")
        return redirect(url_for("catalog.stock", warehouse=wh))

    cur = db.get_db().cursor()
    try:
        cur.execute("CALL sp_adjust_stock(%s, %s, %s, %s)", (wh, pid, session["user_id"], change))
        flash(f"Stock adjusted by {change:+d}.", "success")
    except mysql.connector.Error as e:
        db.rollback()
        flash(e.msg if e.errno == 1644 else "Could not adjust stock.", "error")
    finally:
        cur.close()
    return redirect(url_for("catalog.stock", warehouse=wh))