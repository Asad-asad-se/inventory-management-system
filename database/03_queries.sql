-- =====================================================================
-- Inventory Management System
-- File: database/03_queries.sql
-- Purpose: 18 queries (joins, GROUP BY, HAVING, subqueries,
--          self join, recursive CTE)
-- Run after: 01_schema.sql and 02_data.sql
-- Note: every query is read only (SELECT). Run them one by one with
--       Ctrl+Enter, or run the whole file and check each result tab.
-- =====================================================================

USE inventory_db;

-- Q1. Active products with their category (INNER JOIN)
SELECT p.product_id, p.sku, p.product_name, c.category_name, p.selling_price
FROM products p
JOIN categories c ON c.category_id = p.category_id
WHERE p.is_active = TRUE
ORDER BY c.category_name, p.product_name;

-- Q2. Category and its parent (SELF JOIN, LEFT JOIN keeps top-level rows)
SELECT c.category_id, c.category_name, parent.category_name AS parent_category
FROM categories c
LEFT JOIN categories parent ON parent.category_id = c.parent_category_id
ORDER BY c.category_id;

-- Q3. Total stock of each product across all warehouses (GROUP BY, SUM)
SELECT p.sku, p.product_name,
       SUM(s.quantity) AS total_qty,
       COUNT(*)        AS warehouses_holding
FROM products p
JOIN stock s ON s.product_id = p.product_id
GROUP BY p.product_id, p.sku, p.product_name
ORDER BY total_qty DESC, p.product_name;

-- Q4. Warehouse summary: distinct products and total units (GROUP BY)
SELECT w.warehouse_name, w.city,
       COUNT(s.product_id) AS products_stocked,
       SUM(s.quantity)     AS total_units
FROM warehouses w
JOIN stock s ON s.warehouse_id = w.warehouse_id
GROUP BY w.warehouse_id, w.warehouse_name, w.city
ORDER BY total_units DESC;

-- Q5. Rows at or below their reorder level (3-table JOIN, WHERE)
SELECT w.warehouse_name, p.sku, p.product_name,
       s.quantity, s.reorder_level,
       s.reorder_level - s.quantity AS gap
FROM stock s
JOIN warehouses w ON w.warehouse_id = s.warehouse_id
JOIN products p   ON p.product_id   = s.product_id
WHERE s.quantity <= s.reorder_level
ORDER BY gap DESC;

-- Q6. Stock value per warehouse at selling price (SUM of an expression)
SELECT w.warehouse_name,
       SUM(s.quantity * p.selling_price) AS stock_value_pkr
FROM stock s
JOIN warehouses w ON w.warehouse_id = s.warehouse_id
JOIN products p   ON p.product_id   = s.product_id
GROUP BY w.warehouse_id, w.warehouse_name
ORDER BY stock_value_pkr DESC;

-- Q7. Products that were never sold (LEFT JOIN ... IS NULL)
SELECT p.product_id, p.sku, p.product_name, p.is_active
FROM products p
LEFT JOIN sales_order_items soi ON soi.product_id = p.product_id
WHERE soi.product_id IS NULL;

-- Q8. Customers ranked by revenue from shipped orders (GROUP BY, ORDER BY)
SELECT c.customer_name, c.city,
       COUNT(DISTINCT so.so_id)          AS shipped_orders,
       SUM(soi.quantity * soi.unit_price) AS revenue_pkr
FROM customers c
JOIN sales_orders so       ON so.customer_id = c.customer_id
JOIN sales_order_items soi ON soi.so_id      = so.so_id
WHERE so.status = 'SHIPPED'
GROUP BY c.customer_id, c.customer_name, c.city
ORDER BY revenue_pkr DESC;

-- Q9. Customers with more than PKR 100,000 shipped revenue (HAVING)
SELECT c.customer_name,
       SUM(soi.quantity * soi.unit_price) AS revenue_pkr
FROM customers c
JOIN sales_orders so       ON so.customer_id = c.customer_id
JOIN sales_order_items soi ON soi.so_id      = so.so_id
WHERE so.status = 'SHIPPED'
GROUP BY c.customer_id, c.customer_name
HAVING SUM(soi.quantity * soi.unit_price) > 100000
ORDER BY revenue_pkr DESC;

-- Q10. Shipped sales revenue per month (GROUP BY on a date expression)
SELECT DATE_FORMAT(so.order_date, '%Y-%m') AS sales_month,
       COUNT(DISTINCT so.so_id)            AS orders,
       SUM(soi.quantity * soi.unit_price)  AS revenue_pkr
FROM sales_orders so
JOIN sales_order_items soi ON soi.so_id = so.so_id
WHERE so.status = 'SHIPPED'
GROUP BY DATE_FORMAT(so.order_date, '%Y-%m')
ORDER BY sales_month;

-- Q11. Products priced above the average selling price (scalar subquery)
SELECT product_name, selling_price
FROM products
WHERE selling_price > (SELECT AVG(selling_price) FROM products)
ORDER BY selling_price DESC;

-- Q12. Top 5 best selling products by units shipped (JOIN, LIMIT)
SELECT p.product_name, SUM(soi.quantity) AS units_sold
FROM sales_order_items soi
JOIN sales_orders so ON so.so_id = soi.so_id
JOIN products p      ON p.product_id = soi.product_id
WHERE so.status = 'SHIPPED'
GROUP BY p.product_id, p.product_name
ORDER BY units_sold DESC, p.product_name
LIMIT 5;

-- Q13. Supplier spending on received purchase orders above PKR 500,000
--      (GROUP BY, HAVING)
SELECT s.supplier_name, s.city,
       COUNT(DISTINCT po.po_id)           AS received_orders,
       SUM(poi.quantity * poi.unit_price) AS total_spent_pkr
FROM suppliers s
JOIN purchase_orders po       ON po.supplier_id = s.supplier_id
JOIN purchase_order_items poi ON poi.po_id      = po.po_id
WHERE po.status = 'RECEIVED'
GROUP BY s.supplier_id, s.supplier_name, s.city
HAVING SUM(poi.quantity * poi.unit_price) > 500000
ORDER BY total_spent_pkr DESC;

-- Q14. Cheapest supplier for every product (correlated subquery)
SELECT p.product_name, s.supplier_name, ps.supply_price, ps.lead_time_days
FROM product_suppliers ps
JOIN products p  ON p.product_id  = ps.product_id
JOIN suppliers s ON s.supplier_id = ps.supplier_id
WHERE ps.supply_price = (SELECT MIN(ps2.supply_price)
                         FROM product_suppliers ps2
                         WHERE ps2.product_id = ps.product_id)
ORDER BY p.product_name;

-- Q15. Pending purchase orders with supplier, warehouse and total value
SELECT po.po_id, po.order_date, s.supplier_name, w.warehouse_name,
       SUM(poi.quantity * poi.unit_price) AS order_value_pkr
FROM purchase_orders po
JOIN suppliers s              ON s.supplier_id  = po.supplier_id
JOIN warehouses w             ON w.warehouse_id = po.warehouse_id
JOIN purchase_order_items poi ON poi.po_id      = po.po_id
WHERE po.status = 'PENDING'
GROUP BY po.po_id, po.order_date, s.supplier_name, w.warehouse_name
ORDER BY po.po_id;

-- Q16. Full category tree with level and path (RECURSIVE CTE)
WITH RECURSIVE category_tree AS (
  SELECT category_id, category_name, 0 AS level,
         CAST(category_name AS CHAR(300)) AS path
  FROM categories
  WHERE parent_category_id IS NULL
  UNION ALL
  SELECT c.category_id, c.category_name, t.level + 1,
         CONCAT(t.path, ' > ', c.category_name)
  FROM categories c
  JOIN category_tree t ON c.parent_category_id = t.category_id
)
SELECT category_id, level, path
FROM category_tree
ORDER BY path;

-- Q17. Units in stock rolled up to each top-level category
--      (RECURSIVE CTE finds the root of every category, then GROUP BY)
WITH RECURSIVE category_root AS (
  SELECT category_id, category_id AS root_id
  FROM categories
  WHERE parent_category_id IS NULL
  UNION ALL
  SELECT c.category_id, r.root_id
  FROM categories c
  JOIN category_root r ON c.parent_category_id = r.category_id
)
SELECT top.category_name AS top_category,
       COUNT(DISTINCT p.product_id) AS products,
       SUM(s.quantity)              AS total_units
FROM category_root r
JOIN categories top ON top.category_id = r.root_id
JOIN products p     ON p.category_id   = r.category_id
JOIN stock s        ON s.product_id    = p.product_id
GROUP BY top.category_id, top.category_name
ORDER BY total_units DESC;

-- Q18. Consistency check: stock.quantity must equal the sum of its
--      movements. An empty result means everything matches.
SELECT s.warehouse_id, s.product_id, s.quantity AS stock_qty,
       COALESCE(SUM(m.quantity_change), 0) AS movement_sum
FROM stock s
LEFT JOIN stock_movements m
       ON m.warehouse_id = s.warehouse_id AND m.product_id = s.product_id
GROUP BY s.warehouse_id, s.product_id, s.quantity
HAVING s.quantity <> COALESCE(SUM(m.quantity_change), 0);