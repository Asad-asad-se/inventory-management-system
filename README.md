# Inventory Management System

A warehouse inventory database with a Flask web app on top. It tracks products, suppliers, customers, warehouses, stock levels, and the purchase and sales orders that move stock in and out. Built for the Database Systems course. The database is MySQL 8.0 and is the core of the project.

## Why this design

Stock is the part that goes wrong in most inventory systems, so the database protects it:

- Stock can never go below zero (`CHECK` constraint).
- Every stock change is written to `stock_movements` in the same transaction as the change itself.
- Orders are received, shipped and cancelled through stored procedures that lock the rows involved, so two people cannot sell the same units. If anything fails, the whole transaction rolls back.
- Triggers record changes to the main tables in an audit log, with the user who made them.
- Orders, movements and audit history cannot be deleted by accident (foreign keys use `RESTRICT`). Users and products are deactivated, not deleted.
- The app connects with a limited MySQL user, not root. It can only read, create orders, and call the procedures.

## Database

15 tables, normalized to BCNF.

| Area | Tables |
|---|---|
| Access | `roles`, `users` |
| Catalog | `categories` (self-referencing hierarchy), `products` |
| Suppliers | `suppliers`, `product_suppliers` |
| Locations and stock | `warehouses`, `stock` |
| Buying | `purchase_orders`, `purchase_order_items` |
| Selling | `customers`, `sales_orders`, `sales_order_items` |
| History | `stock_movements`, `audit_log` |

Also included: 3 views (`v_current_inventory`, `v_low_stock`, `v_sales_summary`), indexes, 4 stored procedures (`sp_receive_purchase_order`, `sp_ship_sales_order`, `sp_adjust_stock`, `sp_cancel_order`), audit triggers, a category self-parent trigger, and two database users with `GRANT` and `REVOKE`.

Design documents are in [`docs/`](docs):

- [ERD](docs/erd.md)
- [Relational schema](docs/01_relational_schema.md)
- [Data dictionary](docs/02_data_dictionary.md)
- [Functional dependencies and normalization](docs/03_normalization.md)

## Web app

Pages: Dashboard, Products, Stock, Purchase Orders, Sales Orders, Reports, and Users (admin only).

| Role | Can do |
|---|---|
| Staff | View everything, create orders, receive purchase orders, ship sales orders |
| Manager | Everything Staff can, plus add and edit products, adjust stock, cancel orders, view the audit log |
| Admin | Everything Manager can, plus activate and deactivate users |

Other points: passwords are hashed, every form has CSRF protection, all queries are parameterized, and the layout works on phones and laptops.

## Screenshots

| | |
|---|---|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Stock](docs/screenshots/stock.png) |
| ![Sales order](docs/screenshots/order.png) | ![Reports](docs/screenshots/reports.png) |

## Run it locally

Requirements: MySQL 8.0, MySQL Workbench, Python 3.10 or newer.

### 1. Create the database (MySQL Workbench)

1. Open `database/06_security.sql` and replace the two `REPLACE_WITH_...` placeholders with passwords of your own. Do not commit them.
2. Connect to your local server as `root`. Use **File > Open SQL Script** and run these files, in this order, with the lightning-bolt button:

| Order | File | Purpose |
|---|---|---|
| 1 | `01_schema.sql` | Creates `inventory_db` and the 15 tables |
| 2 | `02_data.sql` | Sample data (Pakistani cities, products, orders) |
| 3 | `03_queries.sql` | Optional: 20 example queries |
| 4 | `04_views_indexes.sql` | Views and indexes |
| 5 | `05_procedures_triggers.sql` | Procedures and triggers |
| 6 | `06_security.sql` | Database users and privileges |
| 7 | `07_tests.sql` | Optional: tests. It changes data, so re-run steps 1 to 6 afterwards for a clean start. |

### 2. Start the web app (Windows CMD)

```cmd
python -m venv venv
venv\Scripts\activate
pip install -r app\requirements.txt
copy .env.example .env
```

Edit `.env`: set `DB_PASSWORD` to the `ims_app` password from step 1, and `FLASK_SECRET_KEY` to a long random value:

```cmd
python -c "import secrets; print(secrets.token_hex(32))"
```

The sample users start with a placeholder password. Set a real one for all of them once:

```cmd
cd app
python setup_passwords.py
python app.py
```

Open `http://127.0.0.1:5000`.

### Demo accounts

All use the password you chose in `setup_passwords.py`.

| Role | Email |
|---|---|
| Admin | ahmed.raza@example.com |
| Manager | sana.malik@example.com |
| Staff | bilal.hussain@example.com |

## Project structure

```
database/       SQL scripts, run in numbered order
docs/           ERD, schema, data dictionary, normalization, screenshots
app/            Flask application (routes, templates, static files)
.env.example    Template for connection settings (copy to .env)
```

## Team

| Name | CMS ID |
|------|--------|
| Muhammad Asad Ullah | 576339 |
| Muhammad Jawad Iqbal | 572633 |
| Muhammad Zakriya Anjum | 551011 |
| Muhammad Afrasyab Asif | 540409 |