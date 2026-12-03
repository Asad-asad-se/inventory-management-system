# Relational Schema

Notation: **bold** = primary key, `FK -> table(column)` = foreign key.
UK = unique key.

1. roles(**role_id**, role_name[UK])
2. users(**user_id**, role_id, full_name, email[UK], password_hash, is_active, created_at)
3. categories(**category_id**, parent_category_id, category_name)
4. products(**product_id**, category_id, sku[UK], product_name, unit, selling_price, is_active)
5. suppliers(**supplier_id**, supplier_name, phone, email[UK], city)
6. product_suppliers(**product_id**, **supplier_id**, supply_price, lead_time_days)
7. warehouses(**warehouse_id**, warehouse_name[UK], city)
8. stock(**warehouse_id**, **product_id**, quantity, reorder_level)
9. customers(**customer_id**, customer_name, phone[UK], city)
10. purchase_orders(**po_id**, supplier_id, warehouse_id, created_by, order_date, status)
11. purchase_order_items(**po_id**, **product_id**, quantity, unit_price)
12. sales_orders(**so_id**, customer_id, warehouse_id, created_by, order_date, status)
13. sales_order_items(**so_id**, **product_id**, quantity, unit_price)
14. stock_movements(**movement_id**, warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change, moved_at)
15. audit_log(**log_id**, user_id, table_name, record_id, action, old_values, new_values, logged_at)

## Foreign keys and proposed delete rules
(Final rules are implemented in database/01_schema.sql.)

| Child (column) | Parent | ON DELETE |
|---|---|---|
| users(role_id) | roles | RESTRICT |
| categories(parent_category_id) | categories | RESTRICT |
| products(category_id) | categories | RESTRICT |
| product_suppliers(product_id) | products | CASCADE |
| product_suppliers(supplier_id) | suppliers | CASCADE |
| stock(warehouse_id) | warehouses | RESTRICT |
| stock(product_id) | products | RESTRICT |
| purchase_orders(supplier_id) | suppliers | RESTRICT |
| purchase_orders(warehouse_id) | warehouses | RESTRICT |
| purchase_orders(created_by) | users | RESTRICT |
| purchase_order_items(po_id) | purchase_orders | CASCADE |
| purchase_order_items(product_id) | products | RESTRICT |
| sales_orders(customer_id) | customers | RESTRICT |
| sales_orders(warehouse_id) | warehouses | RESTRICT |
| sales_orders(created_by) | users | RESTRICT |
| sales_order_items(so_id) | sales_orders | CASCADE |
| sales_order_items(product_id) | products | RESTRICT |
| stock_movements(warehouse_id, product_id) | stock(warehouse_id, product_id) | RESTRICT |
| stock_movements(user_id) | users | RESTRICT |
| stock_movements(po_id) | purchase_orders | RESTRICT |
| stock_movements(so_id) | sales_orders | RESTRICT |
| audit_log(user_id) | users | RESTRICT |

Reason: business history (orders, movements, audit) must never disappear by accident.
Users and products are deactivated with `is_active` instead of being deleted.