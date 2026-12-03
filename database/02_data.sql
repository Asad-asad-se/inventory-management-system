-- =====================================================================
-- Inventory Management System
-- File: database/02_data.sql
-- Purpose: Sample data for all 15 tables
-- Run after: database/01_schema.sql
-- Note: to reset, run 01_schema.sql again (it recreates the database),
--       then run this file.
-- =====================================================================

USE inventory_db;

-- ---------------------------------------------------------------------
-- 1. roles
-- ---------------------------------------------------------------------
INSERT INTO roles (role_id, role_name) VALUES
  (1, 'Admin'),
  (2, 'Manager'),
  (3, 'Staff');

-- ---------------------------------------------------------------------
-- 2. users
-- password_hash holds a placeholder for now. Real password hashes are
-- set by the web app setup in Phase 5.
-- ---------------------------------------------------------------------
INSERT INTO users (user_id, role_id, full_name, email, password_hash, is_active, created_at) VALUES
  (1, 1, 'Ahmed Raza',     'ahmed.raza@example.com',     'PLACEHOLDER_HASH', TRUE,  '2026-09-25 10:00:00'),
  (2, 2, 'Sana Malik',     'sana.malik@example.com',     'PLACEHOLDER_HASH', TRUE,  '2026-09-25 10:15:00'),
  (3, 3, 'Bilal Hussain',  'bilal.hussain@example.com',  'PLACEHOLDER_HASH', TRUE,  '2026-09-26 09:00:00'),
  (4, 3, 'Hira Fatima',    'hira.fatima@example.com',    'PLACEHOLDER_HASH', TRUE,  '2026-09-26 09:10:00'),
  (5, 2, 'Usman Tariq',    'usman.tariq@example.com',    'PLACEHOLDER_HASH', TRUE,  '2026-09-27 11:00:00'),
  (6, 3, 'Kamran Ali',     'kamran.ali@example.com',     'PLACEHOLDER_HASH', FALSE, '2026-09-27 11:30:00');

-- ---------------------------------------------------------------------
-- 3. categories (parents are inserted before children)
-- ---------------------------------------------------------------------
INSERT INTO categories (category_id, parent_category_id, category_name) VALUES
  (1, NULL, 'Electronics'),
  (2, NULL, 'Home Appliances'),
  (3, NULL, 'Grocery'),
  (4, NULL, 'Stationery');

INSERT INTO categories (category_id, parent_category_id, category_name) VALUES
  (5,  1, 'Mobile Phones'),
  (6,  1, 'Laptops and Accessories'),
  (7,  2, 'Kitchen Appliances'),
  (8,  3, 'Cooking Oil and Ghee'),
  (9,  3, 'Rice and Pulses'),
  (10, 4, 'Office Supplies');

INSERT INTO categories (category_id, parent_category_id, category_name) VALUES
  (11, 5, 'Chargers and Cables'),
  (12, 9, 'Basmati Rice');

-- ---------------------------------------------------------------------
-- 4. suppliers
-- ---------------------------------------------------------------------
INSERT INTO suppliers (supplier_id, supplier_name, phone, email, city) VALUES
  (1, 'Al-Noor Electronics Distributors', '021-5550101', 'sales@alnoor-electronics.example.com',     'Karachi'),
  (2, 'Lahore Digital Traders',           '042-5550102', 'orders@lahoredigital.example.com',         'Lahore'),
  (3, 'Capital Home Appliances',          '051-5550103', 'info@capitalhome.example.com',             'Islamabad'),
  (4, 'Punjab Food Suppliers',            '041-5550104', 'supply@punjabfood.example.com',            'Faisalabad'),
  (5, 'Karachi Stationers Mart',          '021-5550105', 'sales@karachistationers.example.com',      'Karachi'),
  (6, 'Rawalpindi Wholesale Grocers',     '051-5550106', 'wholesale@rwpgrocers.example.com',         'Rawalpindi');

-- ---------------------------------------------------------------------
-- 5. warehouses
-- ---------------------------------------------------------------------
INSERT INTO warehouses (warehouse_id, warehouse_name, city) VALUES
  (1, 'Karachi Central Warehouse',     'Karachi'),
  (2, 'Lahore Main Depot',             'Lahore'),
  (3, 'Islamabad Distribution Hub',    'Islamabad');

-- ---------------------------------------------------------------------
-- 6. customers
-- ---------------------------------------------------------------------
INSERT INTO customers (customer_id, customer_name, phone, city) VALUES
  (1, 'Hamza Electronics',           '0300-5550201', 'Karachi'),
  (2, 'City Mart Superstore',        '0321-5550202', 'Lahore'),
  (3, 'Al-Madina Karyana Store',     '0333-5550203', 'Karachi'),
  (4, 'Bahria Home Solutions',       '0345-5550204', 'Islamabad'),
  (5, 'Gulberg Office Solutions',    '0300-5550205', 'Lahore'),
  (6, 'Tariq Mobile Center',         '0312-5550206', 'Karachi'),
  (7, 'Margalla Departmental Store', '0322-5550207', 'Islamabad'),
  (8, 'Johar Computers',             '0301-5550208', 'Lahore');

-- ---------------------------------------------------------------------
-- 7. products (prices in PKR; product 15 is discontinued)
-- ---------------------------------------------------------------------
INSERT INTO products (product_id, category_id, sku, product_name, unit, selling_price, is_active) VALUES
  (1,  5,  'MOB-SAM-A15',   'Samsung Galaxy A15 128GB',            'pcs',   52999.00, TRUE),
  (2,  5,  'MOB-XIA-N13',   'Xiaomi Redmi Note 13',                'pcs',   59999.00, TRUE),
  (3,  11, 'CHG-ANK-20W',   'Anker 20W Fast Charger',              'pcs',    2499.00, TRUE),
  (4,  11, 'CBL-USB-C1M',   'USB-C Cable 1m',                      'pcs',     599.00, TRUE),
  (5,  6,  'LAP-HP-15',     'HP 15 Laptop Core i5',                'pcs',  139999.00, TRUE),
  (6,  6,  'MOU-LOG-M185',  'Logitech M185 Wireless Mouse',        'pcs',    1899.00, TRUE),
  (7,  7,  'APL-DAW-MW20',  'Dawlance Microwave Oven 20L',         'pcs',   24999.00, TRUE),
  (8,  7,  'APL-PEL-BL3',   'PEL Blender 3-in-1',                  'pcs',    7499.00, TRUE),
  (9,  8,  'OIL-DAL-5L',    'Dalda Cooking Oil 5L',                'tin',    2650.00, TRUE),
  (10, 8,  'GHE-HAB-1KG',   'Habib Banaspati Ghee 1kg',            'pouch',   520.00, TRUE),
  (11, 12, 'RIC-SUP-5KG',   'Super Kernel Basmati Rice 5kg',       'bag',    1850.00, TRUE),
  (12, 9,  'PUL-MSR-1KG',   'Masoor Dal 1kg',                      'pack',    340.00, TRUE),
  (13, 10, 'STA-A4-REAM',   'A4 Paper Ream 500 Sheets',            'ream',   1450.00, TRUE),
  (14, 10, 'STA-DOL-PEN50', 'Dollar Ball Pen Box of 50',           'box',     750.00, TRUE),
  (15, 10, 'STA-STP-HD',    'Heavy Duty Stapler',                  'pcs',    1200.00, FALSE);

-- ---------------------------------------------------------------------
-- 8. product_suppliers
-- ---------------------------------------------------------------------
INSERT INTO product_suppliers (product_id, supplier_id, supply_price, lead_time_days) VALUES
  (1,  1, 47500.00, 5),
  (1,  2, 48200.00, 4),
  (2,  1, 54500.00, 5),
  (2,  2, 55000.00, 3),
  (3,  1,  1800.00, 3),
  (3,  2,  1850.00, 2),
  (4,  2,   350.00, 2),
  (5,  2, 128000.00, 7),
  (5,  3, 129500.00, 6),
  (6,  2,  1350.00, 3),
  (7,  3, 21500.00, 6),
  (8,  3,  6100.00, 5),
  (9,  4,  2400.00, 3),
  (9,  6,  2450.00, 2),
  (10, 4,   430.00, 3),
  (10, 6,   445.00, 2),
  (11, 4,  1600.00, 4),
  (11, 6,  1620.00, 3),
  (12, 6,   260.00, 2),
  (13, 5,  1200.00, 2),
  (14, 5,   580.00, 2),
  (15, 5,   950.00, 2);

-- ---------------------------------------------------------------------
-- 9. stock (final quantity = sum of that row's stock_movements)
-- ---------------------------------------------------------------------
INSERT INTO stock (warehouse_id, product_id, quantity, reorder_level) VALUES
  -- Warehouse 1: Karachi
  (1, 1,   45, 10),
  (1, 2,   24, 25),
  (1, 3,   90, 25),
  (1, 9,   78, 20),
  (1, 10, 140, 40),
  (1, 11, 115, 30),
  -- Warehouse 2: Lahore
  (2, 1,    6, 10),
  (2, 4,  210, 50),
  (2, 5,   14,  5),
  (2, 6,   62, 15),
  (2, 13,  87, 40),
  (2, 14,  65, 20),
  (2, 15,   8, 10),
  -- Warehouse 3: Islamabad
  (3, 7,   19,  5),
  (3, 8,   24,  8),
  (3, 11,  55, 20),
  (3, 12,  85, 30);

-- ---------------------------------------------------------------------
-- 10. purchase_orders
-- PO 1-6 received, PO 7-8 pending (used for tests in Phase 4), PO 9 cancelled
-- ---------------------------------------------------------------------
INSERT INTO purchase_orders (po_id, supplier_id, warehouse_id, created_by, order_date, status) VALUES
  (1, 1, 1, 2, '2026-10-05', 'RECEIVED'),
  (2, 2, 2, 2, '2026-10-08', 'RECEIVED'),
  (3, 4, 1, 5, '2026-10-12', 'RECEIVED'),
  (4, 5, 2, 5, '2026-10-15', 'RECEIVED'),
  (5, 3, 3, 2, '2026-10-20', 'RECEIVED'),
  (6, 6, 3, 5, '2026-11-02', 'RECEIVED'),
  (7, 1, 1, 2, '2026-11-20', 'PENDING'),
  (8, 2, 2, 5, '2026-11-25', 'PENDING'),
  (9, 5, 2, 5, '2026-11-10', 'CANCELLED');

-- ---------------------------------------------------------------------
-- 11. purchase_order_items (unit_price = supplier's supply price)
-- ---------------------------------------------------------------------
INSERT INTO purchase_order_items (po_id, product_id, quantity, unit_price) VALUES
  (1, 1,  40,  47500.00),
  (1, 2,  30,  54500.00),
  (1, 3, 100,   1800.00),
  (2, 5,  15, 128000.00),
  (2, 6,  60,   1350.00),
  (2, 4, 200,    350.00),
  (3, 9,  80,   2400.00),
  (3, 10, 150,   430.00),
  (3, 11, 120,  1600.00),
  (4, 13, 100,  1200.00),
  (4, 14,  80,   580.00),
  (5, 7,   20, 21500.00),
  (5, 8,   25,  6100.00),
  (6, 11,  60,  1620.00),
  (6, 12,  90,   260.00),
  (7, 1,   25, 47500.00),
  (7, 3,   60,  1800.00),
  (8, 5,   10, 128000.00),
  (8, 6,   40,  1350.00),
  (9, 15,  50,   950.00);

-- ---------------------------------------------------------------------
-- 12. sales_orders
-- SO 1-7 shipped, SO 8-9 pending (used for tests in Phase 4), SO 10 cancelled
-- ---------------------------------------------------------------------
INSERT INTO sales_orders (so_id, customer_id, warehouse_id, created_by, order_date, status) VALUES
  (1,  1, 1, 3, '2026-10-25', 'SHIPPED'),
  (2,  8, 2, 4, '2026-10-28', 'SHIPPED'),
  (3,  3, 1, 3, '2026-11-03', 'SHIPPED'),
  (4,  4, 3, 4, '2026-11-06', 'SHIPPED'),
  (5,  5, 2, 4, '2026-11-12', 'SHIPPED'),
  (6,  6, 1, 3, '2026-11-15', 'SHIPPED'),
  (7,  7, 3, 4, '2026-11-22', 'SHIPPED'),
  (8,  6, 1, 3, '2026-11-28', 'PENDING'),
  (9,  8, 2, 4, '2026-11-30', 'PENDING'),
  (10, 4, 3, 4, '2026-11-18', 'CANCELLED');

-- ---------------------------------------------------------------------
-- 13. sales_order_items (unit_price = selling price at sale time)
-- ---------------------------------------------------------------------
INSERT INTO sales_order_items (so_id, product_id, quantity, unit_price) VALUES
  (1, 1,   5,  52999.00),
  (1, 3,  10,   2499.00),
  (2, 5,   3, 139999.00),
  (2, 6,   8,   1899.00),
  (3, 9,  12,   2650.00),
  (3, 10, 30,    520.00),
  (3, 11, 20,   1850.00),
  (4, 7,   4,  24999.00),
  (4, 8,   6,   7499.00),
  (5, 13, 30,   1450.00),
  (5, 14, 25,    750.00),
  (5, 4,  40,    599.00),
  (6, 2,   6,  59999.00),
  (6, 3,  20,   2499.00),
  (7, 11, 15,   1850.00),
  (7, 12, 30,    340.00),
  (8, 1,  10,  52999.00),
  (8, 3,  25,   2499.00),
  (9, 5,   4, 139999.00),
  (9, 6,  10,   1899.00),
  (10, 7,  2,  24999.00);

-- ---------------------------------------------------------------------
-- 14. stock_movements
-- (a) opening stock counts (ADJUSTMENT, recorded by admin)
-- ---------------------------------------------------------------------
INSERT INTO stock_movements (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change, moved_at) VALUES
  (1, 1,  1, NULL, NULL, 'ADJUSTMENT', 10, '2026-10-01 08:00:00'),
  (1, 3,  1, NULL, NULL, 'ADJUSTMENT', 20, '2026-10-01 08:00:00'),
  (1, 9,  1, NULL, NULL, 'ADJUSTMENT', 10, '2026-10-01 08:00:00'),
  (1, 10, 1, NULL, NULL, 'ADJUSTMENT', 20, '2026-10-01 08:00:00'),
  (1, 11, 1, NULL, NULL, 'ADJUSTMENT', 15, '2026-10-01 08:00:00'),
  (2, 1,  1, NULL, NULL, 'ADJUSTMENT',  6, '2026-10-01 08:00:00'),
  (2, 4,  1, NULL, NULL, 'ADJUSTMENT', 50, '2026-10-01 08:00:00'),
  (2, 5,  1, NULL, NULL, 'ADJUSTMENT',  2, '2026-10-01 08:00:00'),
  (2, 6,  1, NULL, NULL, 'ADJUSTMENT', 10, '2026-10-01 08:00:00'),
  (2, 13, 1, NULL, NULL, 'ADJUSTMENT', 20, '2026-10-01 08:00:00'),
  (2, 14, 1, NULL, NULL, 'ADJUSTMENT', 10, '2026-10-01 08:00:00'),
  (2, 15, 1, NULL, NULL, 'ADJUSTMENT',  8, '2026-10-01 08:00:00'),
  (3, 7,  1, NULL, NULL, 'ADJUSTMENT',  3, '2026-10-01 08:00:00'),
  (3, 8,  1, NULL, NULL, 'ADJUSTMENT',  5, '2026-10-01 08:00:00'),
  (3, 11, 1, NULL, NULL, 'ADJUSTMENT', 10, '2026-10-01 08:00:00'),
  (3, 12, 1, NULL, NULL, 'ADJUSTMENT', 25, '2026-10-01 08:00:00');

-- (b) goods received from purchase orders (PURCHASE_IN)
INSERT INTO stock_movements (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change, moved_at) VALUES
  (1, 1,  2, 1, NULL, 'PURCHASE_IN',  40, '2026-10-09 10:00:00'),
  (1, 2,  2, 1, NULL, 'PURCHASE_IN',  30, '2026-10-09 10:00:00'),
  (1, 3,  2, 1, NULL, 'PURCHASE_IN', 100, '2026-10-09 10:00:00'),
  (2, 5,  2, 2, NULL, 'PURCHASE_IN',  15, '2026-10-12 11:00:00'),
  (2, 6,  2, 2, NULL, 'PURCHASE_IN',  60, '2026-10-12 11:00:00'),
  (2, 4,  2, 2, NULL, 'PURCHASE_IN', 200, '2026-10-12 11:00:00'),
  (1, 9,  5, 3, NULL, 'PURCHASE_IN',  80, '2026-10-16 09:30:00'),
  (1, 10, 5, 3, NULL, 'PURCHASE_IN', 150, '2026-10-16 09:30:00'),
  (1, 11, 5, 3, NULL, 'PURCHASE_IN', 120, '2026-10-16 09:30:00'),
  (2, 13, 5, 4, NULL, 'PURCHASE_IN', 100, '2026-10-18 14:00:00'),
  (2, 14, 5, 4, NULL, 'PURCHASE_IN',  80, '2026-10-18 14:00:00'),
  (3, 7,  2, 5, NULL, 'PURCHASE_IN',  20, '2026-10-25 10:30:00'),
  (3, 8,  2, 5, NULL, 'PURCHASE_IN',  25, '2026-10-25 10:30:00'),
  (3, 11, 5, 6, NULL, 'PURCHASE_IN',  60, '2026-11-06 12:00:00'),
  (3, 12, 5, 6, NULL, 'PURCHASE_IN',  90, '2026-11-06 12:00:00');

-- (c) goods shipped for sales orders (SALE_OUT, negative)
INSERT INTO stock_movements (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change, moved_at) VALUES
  (1, 1,  3, NULL, 1, 'SALE_OUT',  -5, '2026-10-26 15:00:00'),
  (1, 3,  3, NULL, 1, 'SALE_OUT', -10, '2026-10-26 15:00:00'),
  (2, 5,  4, NULL, 2, 'SALE_OUT',  -3, '2026-10-29 16:00:00'),
  (2, 6,  4, NULL, 2, 'SALE_OUT',  -8, '2026-10-29 16:00:00'),
  (1, 9,  3, NULL, 3, 'SALE_OUT', -12, '2026-11-04 11:30:00'),
  (1, 10, 3, NULL, 3, 'SALE_OUT', -30, '2026-11-04 11:30:00'),
  (1, 11, 3, NULL, 3, 'SALE_OUT', -20, '2026-11-04 11:30:00'),
  (3, 7,  4, NULL, 4, 'SALE_OUT',  -4, '2026-11-07 13:00:00'),
  (3, 8,  4, NULL, 4, 'SALE_OUT',  -6, '2026-11-07 13:00:00'),
  (2, 13, 4, NULL, 5, 'SALE_OUT', -30, '2026-11-13 10:00:00'),
  (2, 14, 4, NULL, 5, 'SALE_OUT', -25, '2026-11-13 10:00:00'),
  (2, 4,  4, NULL, 5, 'SALE_OUT', -40, '2026-11-13 10:00:00'),
  (1, 2,  3, NULL, 6, 'SALE_OUT',  -6, '2026-11-16 12:30:00'),
  (1, 3,  3, NULL, 6, 'SALE_OUT', -20, '2026-11-16 12:30:00'),
  (3, 11, 4, NULL, 7, 'SALE_OUT', -15, '2026-11-23 15:30:00'),
  (3, 12, 4, NULL, 7, 'SALE_OUT', -30, '2026-11-23 15:30:00');

-- (d) manual correction: 3 damaged paper reams
INSERT INTO stock_movements (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change, moved_at) VALUES
  (2, 13, 4, NULL, NULL, 'ADJUSTMENT', -3, '2026-11-20 17:00:00');

-- ---------------------------------------------------------------------
-- 15. audit_log (sample history; triggers will fill this table in Phase 4)
-- ---------------------------------------------------------------------
INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values, logged_at) VALUES
  (1, 'users',           3,  'INSERT', NULL,
      '{"user_id": 3, "full_name": "Bilal Hussain", "role_id": 3}',
      '2026-09-26 09:00:00'),
  (1, 'products',        14, 'UPDATE',
      '{"selling_price": 700.00}',
      '{"selling_price": 750.00}',
      '2026-10-02 10:00:00'),
  (2, 'purchase_orders', 9,  'UPDATE',
      '{"status": "PENDING"}',
      '{"status": "CANCELLED"}',
      '2026-11-11 12:00:00'),
  (1, 'products',        15, 'UPDATE',
      '{"is_active": true}',
      '{"is_active": false}',
      '2026-11-12 09:00:00'),
  (4, 'sales_orders',    10, 'UPDATE',
      '{"status": "PENDING"}',
      '{"status": "CANCELLED"}',
      '2026-11-19 14:00:00'),
  (1, 'customers',       99, 'DELETE',
      '{"customer_id": 99, "customer_name": "Test Customer", "city": "Karachi"}',
      NULL,
      '2026-11-25 16:00:00');