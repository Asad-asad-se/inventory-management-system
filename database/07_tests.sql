-- =====================================================================
-- Inventory Management System
-- File: database/07_tests.sql
-- Purpose: Test procedures, transactions, constraints and triggers
-- Run after: 01 to 06, on fresh data.
-- Some tests are MEANT to fail. In Workbench, turn on
-- "Continue on SQL Query Error" (Query menu) before running this file.
-- To run the tests again, first run 01, 02, 04, 05, 06 again.
-- =====================================================================

USE inventory_db;
SET @app_user_id = NULL;

-- ---------------------------------------------------------------------
-- TEST 1: Receive purchase order 7 (PENDING, Karachi)
-- Expected: product 1 goes 45 -> 70, product 3 goes 90 -> 150
-- ---------------------------------------------------------------------
SELECT product_id, quantity FROM stock
WHERE warehouse_id = 1 AND product_id IN (1, 3);

CALL sp_receive_purchase_order(7, 2);

SELECT product_id, quantity FROM stock
WHERE warehouse_id = 1 AND product_id IN (1, 3);
SELECT po_id, status FROM purchase_orders WHERE po_id = 7;   -- RECEIVED

-- ---------------------------------------------------------------------
-- TEST 2: Receive the same order again
-- Expected ERROR: Only a PENDING purchase order can be received
-- ---------------------------------------------------------------------
CALL sp_receive_purchase_order(7, 2);

-- ---------------------------------------------------------------------
-- TEST 3: Ship sales order 8 (PENDING, Karachi)
-- Expected: product 1 goes 70 -> 60, product 3 goes 150 -> 125
-- ---------------------------------------------------------------------
CALL sp_ship_sales_order(8, 3);

SELECT product_id, quantity FROM stock
WHERE warehouse_id = 1 AND product_id IN (1, 3);
SELECT so_id, status FROM sales_orders WHERE so_id = 8;      -- SHIPPED

-- ---------------------------------------------------------------------
-- TEST 4: Sell more than is in stock (main test)
-- New order 11 at Lahore: product 4 x 5 (stock 210, OK)
--                         product 1 x 50 (stock 6, NOT enough)
-- Expected ERROR: Insufficient stock for one or more items
-- Expected after: stock unchanged (210 and 6), order still PENDING
-- ---------------------------------------------------------------------
INSERT INTO sales_orders (so_id, customer_id, warehouse_id, created_by, order_date, status)
VALUES (11, 2, 2, 4, '2026-12-03', 'PENDING');
INSERT INTO sales_order_items (so_id, product_id, quantity, unit_price) VALUES
  (11, 4,  5,   599.00),
  (11, 1, 50, 52999.00);

CALL sp_ship_sales_order(11, 4);

SELECT product_id, quantity FROM stock
WHERE warehouse_id = 2 AND product_id IN (1, 4);             -- 6 and 210
SELECT so_id, status FROM sales_orders WHERE so_id = 11;     -- PENDING
SELECT COUNT(*) AS movements_for_so11
FROM stock_movements WHERE so_id = 11;                       -- 0

-- ---------------------------------------------------------------------
-- TEST 5: CHECK constraint blocks negative stock directly
-- Expected ERROR 3819: Check constraint 'chk_stock_qty' is violated
-- ---------------------------------------------------------------------
UPDATE stock SET quantity = -1 WHERE warehouse_id = 2 AND product_id = 1;

-- ---------------------------------------------------------------------
-- TEST 6: Stock adjustment
-- 6a: remove 2 damaged units of product 1 at Lahore. Expected 6 -> 4
-- 6b: remove 100 units. Expected ERROR: Adjustment would make stock negative
-- ---------------------------------------------------------------------
CALL sp_adjust_stock(2, 1, 4, -2);
SELECT quantity FROM stock WHERE warehouse_id = 2 AND product_id = 1;
CALL sp_adjust_stock(2, 1, 4, -100);

-- ---------------------------------------------------------------------
-- TEST 7: Cancel order 11, then try to ship it
-- Expected: status CANCELLED, then ERROR: Only a PENDING sales order...
-- ---------------------------------------------------------------------
CALL sp_cancel_order('SO', 11, 4);
SELECT so_id, status FROM sales_orders WHERE so_id = 11;
CALL sp_ship_sales_order(11, 4);

-- ---------------------------------------------------------------------
-- TEST 8: Inactive user cannot ship (user 6 is inactive)
-- Expected ERROR: User not found or inactive
-- ---------------------------------------------------------------------
CALL sp_ship_sales_order(9, 6);

-- ---------------------------------------------------------------------
-- TEST 9: Category cannot be its own parent
-- Expected ERROR: A category cannot be its own parent
-- ---------------------------------------------------------------------
UPDATE categories SET parent_category_id = 1 WHERE category_id = 1;

-- ---------------------------------------------------------------------
-- TEST 10: Audit trigger on products
-- Expected: a new audit_log row with old and new selling_price
-- ---------------------------------------------------------------------
SET @app_user_id = 1;
UPDATE products SET selling_price = selling_price + 100 WHERE product_id = 3;
SET @app_user_id = NULL;

SELECT log_id, user_id, table_name, record_id, action,
       old_values ->> '$.selling_price' AS old_price,
       new_values ->> '$.selling_price' AS new_price
FROM audit_log
WHERE table_name = 'products' AND record_id = 3
ORDER BY log_id DESC LIMIT 1;

-- Order status changes from the tests above, logged by triggers
SELECT log_id, user_id, table_name, record_id, old_values, new_values
FROM audit_log
WHERE table_name IN ('purchase_orders', 'sales_orders')
ORDER BY log_id DESC LIMIT 5;

-- ---------------------------------------------------------------------
-- TEST 11: Stock matches its movement history
-- Expected: 0 rows (every stock quantity = sum of its movements)
-- ---------------------------------------------------------------------
SELECT s.warehouse_id, s.product_id, s.quantity,
       COALESCE(SUM(m.quantity_change), 0) AS movement_total
FROM stock s
LEFT JOIN stock_movements m
       ON m.warehouse_id = s.warehouse_id AND m.product_id = s.product_id
GROUP BY s.warehouse_id, s.product_id, s.quantity
HAVING s.quantity <> COALESCE(SUM(m.quantity_change), 0);

-- ---------------------------------------------------------------------
-- TEST 12: Privileges of the app user
-- Expected: SELECT, INSERT/UPDATE on some tables, EXECUTE on procedures,
--           and no UPDATE or DELETE on stock
-- ---------------------------------------------------------------------
SHOW GRANTS FOR 'ims_app'@'%';