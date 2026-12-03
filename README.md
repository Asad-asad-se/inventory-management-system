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
| Tables and sample data | Pending |
| Queries, views, indexes | Pending |
| Procedures, triggers, security, tests | Pending |
| Web app | Pending |
| Online deployment | Pending |

This table is updated as each part is finished.

## Running it locally with MySQL Workbench

Requires MySQL 8.0 and MySQL Workbench. The scripts will be added to `database/` and should be run in this order:

1. `01_schema.sql`
2. `02_data.sql`
3. `03_queries.sql`
4. `04_views_indexes.sql`
5. `05_procedures_triggers.sql`
6. `06_security.sql`
7. `07_tests.sql`

Exact steps will be written here once the scripts are in the repository.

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