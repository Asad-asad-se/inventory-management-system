-- =====================================================================
-- Inventory Management System
-- File: database/01_schema.sql
-- Purpose: Create database and all 15 tables (dependency order)
-- Engine: MySQL 8.0, InnoDB, utf8mb4
-- =====================================================================

DROP DATABASE IF EXISTS inventory_db;
CREATE DATABASE inventory_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE inventory_db;

-- ---------------------------------------------------------------------
-- 1. roles
-- ---------------------------------------------------------------------
CREATE TABLE roles (
  role_id   INT AUTO_INCREMENT PRIMARY KEY,
  role_name VARCHAR(30) NOT NULL,
  CONSTRAINT uq_roles_name UNIQUE (role_name)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. users
-- ---------------------------------------------------------------------
CREATE TABLE users (
  user_id       INT AUTO_INCREMENT PRIMARY KEY,
  role_id       INT NOT NULL,
  full_name     VARCHAR(100) NOT NULL,
  email         VARCHAR(120) NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  created_at    DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_users_email UNIQUE (email),
  CONSTRAINT fk_users_role FOREIGN KEY (role_id)
    REFERENCES roles (role_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. categories (self-referencing hierarchy)
-- ---------------------------------------------------------------------
CREATE TABLE categories (
  category_id        INT AUTO_INCREMENT PRIMARY KEY,
  parent_category_id INT NULL,
  category_name      VARCHAR(80) NOT NULL,
  CONSTRAINT fk_categories_parent FOREIGN KEY (parent_category_id)
    REFERENCES categories (category_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. products
-- ---------------------------------------------------------------------
CREATE TABLE products (
  product_id    INT AUTO_INCREMENT PRIMARY KEY,
  category_id   INT NOT NULL,
  sku           VARCHAR(30) NOT NULL,
  product_name  VARCHAR(120) NOT NULL,
  unit          VARCHAR(20) NOT NULL,
  selling_price DECIMAL(10,2) NOT NULL,
  is_active     BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT uq_products_sku UNIQUE (sku),
  CONSTRAINT chk_products_price CHECK (selling_price >= 0),
  CONSTRAINT fk_products_category FOREIGN KEY (category_id)
    REFERENCES categories (category_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. suppliers
-- ---------------------------------------------------------------------
CREATE TABLE suppliers (
  supplier_id   INT AUTO_INCREMENT PRIMARY KEY,
  supplier_name VARCHAR(100) NOT NULL,
  phone         VARCHAR(20) NOT NULL,
  email         VARCHAR(120) NOT NULL,
  city          VARCHAR(50) NOT NULL,
  CONSTRAINT uq_suppliers_email UNIQUE (email)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. product_suppliers (products <-> suppliers, many-to-many)
-- ---------------------------------------------------------------------
CREATE TABLE product_suppliers (
  product_id     INT NOT NULL,
  supplier_id    INT NOT NULL,
  supply_price   DECIMAL(10,2) NOT NULL,
  lead_time_days INT NOT NULL,
  PRIMARY KEY (product_id, supplier_id),
  CONSTRAINT chk_ps_price CHECK (supply_price >= 0),
  CONSTRAINT chk_ps_lead  CHECK (lead_time_days >= 0),
  CONSTRAINT fk_ps_product FOREIGN KEY (product_id)
    REFERENCES products (product_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_ps_supplier FOREIGN KEY (supplier_id)
    REFERENCES suppliers (supplier_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. warehouses
-- ---------------------------------------------------------------------
CREATE TABLE warehouses (
  warehouse_id   INT AUTO_INCREMENT PRIMARY KEY,
  warehouse_name VARCHAR(80) NOT NULL,
  city           VARCHAR(50) NOT NULL,
  CONSTRAINT uq_warehouses_name UNIQUE (warehouse_name)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8. stock (current quantity per warehouse and product)
-- ---------------------------------------------------------------------
CREATE TABLE stock (
  warehouse_id  INT NOT NULL,
  product_id    INT NOT NULL,
  quantity      INT NOT NULL DEFAULT 0,
  reorder_level INT NOT NULL DEFAULT 10,
  PRIMARY KEY (warehouse_id, product_id),
  CONSTRAINT chk_stock_qty     CHECK (quantity >= 0),
  CONSTRAINT chk_stock_reorder CHECK (reorder_level >= 0),
  CONSTRAINT fk_stock_warehouse FOREIGN KEY (warehouse_id)
    REFERENCES warehouses (warehouse_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_stock_product FOREIGN KEY (product_id)
    REFERENCES products (product_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 9. customers
-- ---------------------------------------------------------------------
CREATE TABLE customers (
  customer_id   INT AUTO_INCREMENT PRIMARY KEY,
  customer_name VARCHAR(100) NOT NULL,
  phone         VARCHAR(20) NOT NULL,
  city          VARCHAR(50) NOT NULL,
  CONSTRAINT uq_customers_phone UNIQUE (phone)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 10. purchase_orders
-- ---------------------------------------------------------------------
CREATE TABLE purchase_orders (
  po_id        INT AUTO_INCREMENT PRIMARY KEY,
  supplier_id  INT NOT NULL,
  warehouse_id INT NOT NULL,
  created_by   INT NOT NULL,
  order_date   DATE NOT NULL DEFAULT (CURRENT_DATE),
  status       ENUM('PENDING','RECEIVED','CANCELLED') NOT NULL DEFAULT 'PENDING',
  CONSTRAINT fk_po_supplier FOREIGN KEY (supplier_id)
    REFERENCES suppliers (supplier_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_po_warehouse FOREIGN KEY (warehouse_id)
    REFERENCES warehouses (warehouse_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_po_user FOREIGN KEY (created_by)
    REFERENCES users (user_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 11. purchase_order_items
-- ---------------------------------------------------------------------
CREATE TABLE purchase_order_items (
  po_id      INT NOT NULL,
  product_id INT NOT NULL,
  quantity   INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (po_id, product_id),
  CONSTRAINT chk_poi_qty   CHECK (quantity > 0),
  CONSTRAINT chk_poi_price CHECK (unit_price >= 0),
  CONSTRAINT fk_poi_po FOREIGN KEY (po_id)
    REFERENCES purchase_orders (po_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_poi_product FOREIGN KEY (product_id)
    REFERENCES products (product_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 12. sales_orders
-- ---------------------------------------------------------------------
CREATE TABLE sales_orders (
  so_id        INT AUTO_INCREMENT PRIMARY KEY,
  customer_id  INT NOT NULL,
  warehouse_id INT NOT NULL,
  created_by   INT NOT NULL,
  order_date   DATE NOT NULL DEFAULT (CURRENT_DATE),
  status       ENUM('PENDING','SHIPPED','CANCELLED') NOT NULL DEFAULT 'PENDING',
  CONSTRAINT fk_so_customer FOREIGN KEY (customer_id)
    REFERENCES customers (customer_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_so_warehouse FOREIGN KEY (warehouse_id)
    REFERENCES warehouses (warehouse_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_so_user FOREIGN KEY (created_by)
    REFERENCES users (user_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 13. sales_order_items
-- ---------------------------------------------------------------------
CREATE TABLE sales_order_items (
  so_id      INT NOT NULL,
  product_id INT NOT NULL,
  quantity   INT NOT NULL,
  unit_price DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (so_id, product_id),
  CONSTRAINT chk_soi_qty   CHECK (quantity > 0),
  CONSTRAINT chk_soi_price CHECK (unit_price >= 0),
  CONSTRAINT fk_soi_so FOREIGN KEY (so_id)
    REFERENCES sales_orders (so_id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_soi_product FOREIGN KEY (product_id)
    REFERENCES products (product_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 14. stock_movements (log of every stock change)
-- ---------------------------------------------------------------------
CREATE TABLE stock_movements (
  movement_id     INT AUTO_INCREMENT PRIMARY KEY,
  warehouse_id    INT NOT NULL,
  product_id      INT NOT NULL,
  user_id         INT NOT NULL,
  po_id           INT NULL,
  so_id           INT NULL,
  movement_type   ENUM('PURCHASE_IN','SALE_OUT','ADJUSTMENT') NOT NULL,
  quantity_change INT NOT NULL,
  moved_at        DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_sm_rule CHECK (
       (movement_type = 'PURCHASE_IN' AND po_id IS NOT NULL AND so_id IS NULL     AND quantity_change > 0)
    OR (movement_type = 'SALE_OUT'    AND so_id IS NOT NULL AND po_id IS NULL     AND quantity_change < 0)
    OR (movement_type = 'ADJUSTMENT'  AND po_id IS NULL     AND so_id IS NULL     AND quantity_change <> 0)
  ),
  CONSTRAINT fk_sm_stock FOREIGN KEY (warehouse_id, product_id)
    REFERENCES stock (warehouse_id, product_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_sm_user FOREIGN KEY (user_id)
    REFERENCES users (user_id) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT fk_sm_po FOREIGN KEY (po_id)
    REFERENCES purchase_orders (po_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
  CONSTRAINT fk_sm_so FOREIGN KEY (so_id)
    REFERENCES sales_orders (so_id) ON DELETE RESTRICT ON UPDATE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 15. audit_log (filled by triggers, Phase 4)
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
  log_id     INT AUTO_INCREMENT PRIMARY KEY,
  user_id    INT NULL,
  table_name VARCHAR(64) NOT NULL,
  record_id  INT NOT NULL,
  action     ENUM('INSERT','UPDATE','DELETE') NOT NULL,
  old_values JSON NULL,
  new_values JSON NULL,
  logged_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_audit_user FOREIGN KEY (user_id)
    REFERENCES users (user_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;