# Functional Dependencies and Normalization

Goal: every table in BCNF.
BCNF rule: for every non-trivial functional dependency X -> Y, X must be a superkey.

## 1NF check (all tables)
- Every column holds one atomic value; there are no repeating groups.
- Multi-item orders are stored as separate rows in the item tables, not as lists.
- `audit_log.old_values` / `new_values` hold a JSON snapshot of a row. It is stored and read as a single value (never searched by element), so it is treated as atomic.
- Every table has a primary key.

## Functional dependencies per table

| # | Table | Functional dependencies | Candidate keys | BCNF? |
|---|---|---|---|---|
| 1 | roles | role_id -> role_name; role_name -> role_id | role_id, role_name | Yes |
| 2 | users | user_id -> all; email -> all | user_id, email | Yes |
| 3 | categories | category_id -> parent_category_id, category_name | category_id | Yes |
| 4 | products | product_id -> all; sku -> all | product_id, sku | Yes |
| 5 | suppliers | supplier_id -> all; email -> all | supplier_id, email | Yes |
| 6 | product_suppliers | (product_id, supplier_id) -> supply_price, lead_time_days | (product_id, supplier_id) | Yes |
| 7 | warehouses | warehouse_id -> all; warehouse_name -> all | warehouse_id, warehouse_name | Yes |
| 8 | stock | (warehouse_id, product_id) -> quantity, reorder_level | (warehouse_id, product_id) | Yes |
| 9 | customers | customer_id -> all; phone -> all | customer_id, phone | Yes |
| 10 | purchase_orders | po_id -> supplier_id, warehouse_id, created_by, order_date, status | po_id | Yes |
| 11 | purchase_order_items | (po_id, product_id) -> quantity, unit_price | (po_id, product_id) | Yes |
| 12 | sales_orders | so_id -> customer_id, warehouse_id, created_by, order_date, status | so_id | Yes |
| 13 | sales_order_items | (so_id, product_id) -> quantity, unit_price | (so_id, product_id) | Yes |
| 14 | stock_movements | movement_id -> all | movement_id | Yes (see note 3) |
| 15 | audit_log | log_id -> all | log_id | Yes |

## 2NF check
2NF only matters where the key is composite (tables 6, 8, 11, 13). In each, every non-key attribute depends on the whole key:
- supply_price and lead_time_days depend on the (product, supplier) pair, not on product or supplier alone.
- quantity and reorder_level depend on the (warehouse, product) pair.
- Item quantity and unit_price depend on the (order, product) pair.

So there is no partial dependency. All tables with a single-column key are automatically in 2NF.

## 3NF check
There is no transitive dependency (non-key -> non-key) in any table:
- Product details (name, price) are not repeated in order items or stock. Only product_id is stored.
- Customer, supplier and warehouse details are not repeated in orders. Only their IDs are stored.
- Category names are not stored in products. Only category_id is stored.
- `city` is a plain attribute in suppliers, warehouses and customers; it determines no other column.

## BCNF check
In every table above, the left side of each functional dependency is a candidate key, so all 15 tables are in BCNF. Tables with two candidate keys (users, products, suppliers, warehouses, customers, roles) are still in BCNF because both determinants are keys.

## Design notes
1. **unit_price in item tables** is a price snapshot at order time. It does not depend on `products.selling_price`; if the product price changes later, old orders must keep their old price. So it is not redundancy.
2. **stock.quantity** can be derived by summing `stock_movements.quantity_change`. We keep it deliberately for fast reads. Consistency is guaranteed because it changes in the same transaction as its movement row (stored procedures), and quantity can never be negative.
3. **stock_movements.warehouse_id vs the order's warehouse:** a movement linked to a PO or SO must be in that order's warehouse. This is a business rule across tables, enforced by the stored procedures, not a structural dependency between non-key columns of this table. We accept this small trade-off because the composite FK to `stock` requires warehouse_id here.
4. **Result:** all 15 tables are in BCNF, with the controlled denormalization in note 2.