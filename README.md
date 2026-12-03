# Inventory Management System

A warehouse inventory database built for the Database Systems course. It tracks products, suppliers, customers, warehouses, stock levels and the purchase and sales orders that move stock in and out. MySQL is the core of the project; a small Flask web app sits on top of it.

## Why this design

Stock is the part that goes wrong in most inventory systems, so the database is built to protect it:

- Stock can never go below zero (`CHECK` constraint).
- Every change to stock is written to `stock_movements` in the same transaction as the change itself.
- Orders are received or shipped through stored procedures that lock the stock rows, so two people cannot sell the same units at once. If anything fails, the whole transaction rolls back.
- Changes to the main tables are recorded in an audit log by triggers.
- Orders, movements and audit history cannot be deleted by accident (foreign keys use `RESTRICT`). Users and products are deactivated, not deleted.

## Database at a glance

15 tables, all normalized to BCNF.

| Area | Tables |
|---|---|
| Access | `roles`, `users` |
| Catalog | `categories` (self-referencing hierarchy), `products` |
| Suppliers | `suppliers`, `product_suppliers` |
| Locations and stock | `warehouses`, `stock` |
| Buying | `purchase_orders`, `purchase_order_items` |
| Selling | `customers`, `sales_orders`, `sales_order_items` |
| History | `stock_movements`, `audit_log` |

Design documents are in [`docs/`](docs):

- [ERD](docs/erd.md)
- [Relational schema](docs/01_relational_schema.md)
- [Data dictionary](docs/02_data_dictionary.md)
- [Functional dependencies and normalization](docs/03_normalization.md)

## Database logic

| Object | Purpose |
|---|---|
| `sp_receive_purchase_order` | Receives a pending purchase order in full and adds stock |
| `sp_ship_sales_order` | Ships a pending sales order; rolls back if any item is short |
| `sp_adjust_stock` | Manual correction, cannot make stock negative |
| `sp_cancel_order` | Cancels a pending purchase or sales order |
| Audit triggers | Log changes to products, customers and order status |
| Category trigger | Stops a category from being its own parent |
| `ims_app`, `ims_report` | Limited database users (no root in the app) |

## Project structure

```
database/   SQL scripts, run in numbered order
docs/       ERD, schema, data dictionary, normalization
app/        Flask web application
.env.example   Template for connection settings (copy to .env)
```

## Status

| Part | State |
|---|---|
| Design, schema docs, normalization | Done |
| Tables and sample data | Done |
| Queries, views, indexes | Done |
| Procedures, triggers, security, tests | Done |
| Web app | Pending |
| Online deployment | Pending |

This table is updated as each part is finished.

## Running it locally with MySQL Workbench

Requires MySQL 8.0 and MySQL Workbench.

1. Open MySQL Workbench and connect as `root`.
2. Open and run (lightning icon) each script in `database/` in this order:
   1. `01_schema.sql` (creates `inventory_db` and all tables)
   2. `02_data.sql`
   3. `03_queries.sql` (optional, sample queries only)
   4. `04_views_indexes.sql`
   5. `05_procedures_triggers.sql`
   6. `06_security.sql`
   7. `07_tests.sql`
3. Before `07_tests.sql`, turn on **Query > Continue on SQL Query Error**. Some tests are meant to fail, for example selling more than is in stock.
4. To start fresh, run the scripts again from `01_schema.sql`.

The passwords in `06_security.sql` are placeholders. Change them before any online use.

## Team

| Name | CMS ID |
|------|--------|
| Muhammad Asad Ullah | 576339 |
| Muhammad Jawad Iqbal | 572633 |
| Muhammad Zakriya Anjum | 551011 |
| Muhammad Afrasyab Asif | 540409 |

## Live demo

Not deployed yet.

## Screenshots

Screenshots of the ERD, the database in Workbench and the web app will be added here at the end of the project.

<!-- Final format, to be used in Phase 6:
![Dashboard](docs/screenshots/dashboard.png)
-->