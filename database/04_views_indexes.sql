-- =====================================================================
-- Inventory Management System
-- File: database/04_views_indexes.sql
-- Purpose: 3 views (current inventory, low stock, sales summary)
--          and extra indexes
-- Run after: 01_schema.sql and 02_data.sql
-- Note: views use CREATE OR REPLACE so they can be run again. Indexes
--       cannot, so run the index part once (01_schema.sql resets it).
-- =====================================================================

USE inventory_db;

-- ---------------------------------------------------------------------
-- View 1: current inventory, one row per warehouse and product
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_current_inventory AS
SELECT w.warehouse_name,
       p.sku,
       p.product_name,
       cat.category_name,
       s.quantity,
       s.reorder_level,
       s.quantity * p.selling_price AS stock_value_pkr,
       CASE WHEN s.quantity <= s.reorder_level THEN 'LOW' ELSE 'OK' END AS stock_status
FROM stock s
JOIN warehouses w ON w.warehouse_id = s.warehouse_id
JOIN products p   ON p.product_id   = s.product_id
JOIN categories cat ON cat.category_id = p.category_id;

-- ---------------------------------------------------------------------
-- View 2: low stock, only active products (discontinued items are not
-- reordered). shortage = how far below the reorder level we are.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_low_stock AS
SELECT w.warehouse_name,
       p.sku,
       p.product_name,
       s.quantity,
       s.reorder_level,
       s.reorder_level - s.quantity AS shortage
FROM stock s
JOIN warehouses w ON w.warehouse_id = s.warehouse_id
JOIN products p   ON p.product_id   = s.product_id
WHERE s.quantity <= s.reorder_level
  AND p.is_active = TRUE;

-- ---------------------------------------------------------------------
-- View 3: sales summary, one row per sales order with its total
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_sales_summary AS
SELECT so.so_id,
       so.order_date,
       so.status,
       c.customer_name,
       w.warehouse_name,
       COUNT(soi.product_id)              AS item_lines,
       SUM(soi.quantity)                  AS total_units,
       SUM(soi.quantity * soi.unit_price) AS order_total_pkr
FROM sales_orders so
JOIN customers c   ON c.customer_id   = so.customer_id
JOIN warehouses w  ON w.warehouse_id  = so.warehouse_id
JOIN sales_order_items soi ON soi.so_id = so.so_id
GROUP BY so.so_id, so.order_date, so.status, c.customer_name, w.warehouse_name;

-- ---------------------------------------------------------------------
-- Indexes. Primary keys, UNIQUE keys and foreign keys already have
-- indexes, so these cover the other common searches.
-- ---------------------------------------------------------------------
CREATE INDEX idx_so_status_date ON sales_orders (status, order_date);
CREATE INDEX idx_po_status_date ON purchase_orders (status, order_date);
CREATE INDEX idx_sm_moved_at    ON stock_movements (moved_at);
CREATE INDEX idx_products_name  ON products (product_name);

-- ---------------------------------------------------------------------
-- Checks
-- ---------------------------------------------------------------------
SELECT * FROM v_current_inventory ORDER BY warehouse_name, product_name;
SELECT * FROM v_low_stock;
SELECT * FROM v_sales_summary ORDER BY so_id;

SHOW INDEX FROM sales_orders;

EXPLAIN SELECT * FROM sales_orders
WHERE status = 'SHIPPED' AND order_date >= '2026-11-01';