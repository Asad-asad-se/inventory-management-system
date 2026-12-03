-- =====================================================================
-- Inventory Management System
-- File: database/05_procedures_triggers.sql
-- Purpose: Stored procedures (with transactions and row locking)
--          and triggers (audit log, category rule)
-- Run after: database/04_views_indexes.sql
-- Note: the app sets @app_user_id on each connection. Triggers use it
--       to record who made a change. NULL means "unknown / direct SQL".
-- =====================================================================

USE inventory_db;

DROP PROCEDURE IF EXISTS sp_receive_purchase_order;
DROP PROCEDURE IF EXISTS sp_ship_sales_order;
DROP PROCEDURE IF EXISTS sp_adjust_stock;
DROP PROCEDURE IF EXISTS sp_cancel_order;

DELIMITER $$

-- ---------------------------------------------------------------------
-- 1. Receive a purchase order in full
--    Adds stock, logs PURCHASE_IN movements, sets status RECEIVED.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_receive_purchase_order(IN p_po_id INT, IN p_user_id INT)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_wh     INT;
  DECLARE v_items  INT DEFAULT 0;
  DECLARE v_active INT DEFAULT 0;

  -- Any SQL error: undo everything, then pass the error to the caller
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET @app_user_id = p_user_id;
  START TRANSACTION;

  SELECT COUNT(*) INTO v_active
  FROM users WHERE user_id = p_user_id AND is_active = TRUE;
  IF v_active = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found or inactive';
  END IF;

  -- Lock the order row so no one else can receive it at the same time
  SELECT status, warehouse_id INTO v_status, v_wh
  FROM purchase_orders WHERE po_id = p_po_id
  FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Purchase order not found';
  END IF;
  IF v_status <> 'PENDING' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only a PENDING purchase order can be received';
  END IF;

  SELECT COUNT(*) INTO v_items FROM purchase_order_items WHERE po_id = p_po_id;
  IF v_items = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Purchase order has no items';
  END IF;

  -- Lock existing stock rows for these products
  SELECT COUNT(*) INTO v_items
  FROM stock s
  JOIN purchase_order_items i ON i.product_id = s.product_id
  WHERE i.po_id = p_po_id AND s.warehouse_id = v_wh
  FOR UPDATE OF s;

  -- Add quantity (creates the stock row if the product is new here)
  INSERT INTO stock (warehouse_id, product_id, quantity)
  SELECT * FROM (
    SELECT v_wh AS w, i.product_id AS p, i.quantity AS q
    FROM purchase_order_items i
    WHERE i.po_id = p_po_id
  ) AS src
  ON DUPLICATE KEY UPDATE quantity = stock.quantity + src.q;

  INSERT INTO stock_movements
    (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change)
  SELECT v_wh, i.product_id, p_user_id, p_po_id, NULL, 'PURCHASE_IN', i.quantity
  FROM purchase_order_items i
  WHERE i.po_id = p_po_id;

  UPDATE purchase_orders SET status = 'RECEIVED' WHERE po_id = p_po_id;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- 2. Ship a sales order in full
--    Locks stock rows, checks every item, then reduces stock.
--    If any item is short, nothing changes (ROLLBACK).
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_ship_sales_order(IN p_so_id INT, IN p_user_id INT)
BEGIN
  DECLARE v_status VARCHAR(20);
  DECLARE v_wh     INT;
  DECLARE v_items  INT DEFAULT 0;
  DECLARE v_found  INT DEFAULT 0;
  DECLARE v_short  INT DEFAULT 0;
  DECLARE v_active INT DEFAULT 0;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET @app_user_id = p_user_id;
  START TRANSACTION;

  SELECT COUNT(*) INTO v_active
  FROM users WHERE user_id = p_user_id AND is_active = TRUE;
  IF v_active = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User not found or inactive';
  END IF;

  SELECT status, warehouse_id INTO v_status, v_wh
  FROM sales_orders WHERE so_id = p_so_id
  FOR UPDATE;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sales order not found';
  END IF;
  IF v_status <> 'PENDING' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only a PENDING sales order can be shipped';
  END IF;

  SELECT COUNT(*) INTO v_items FROM sales_order_items WHERE so_id = p_so_id;
  IF v_items = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Sales order has no items';
  END IF;

  -- Lock the stock rows and count items that are short (locking read)
  SELECT COUNT(*), COALESCE(SUM(s.quantity < i.quantity), 0)
    INTO v_found, v_short
  FROM sales_order_items i
  JOIN stock s ON s.product_id = i.product_id AND s.warehouse_id = v_wh
  WHERE i.so_id = p_so_id
  FOR UPDATE OF s;

  IF v_found < v_items OR v_short > 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient stock for one or more items';
  END IF;

  UPDATE stock s
  JOIN sales_order_items i ON i.product_id = s.product_id
  SET s.quantity = s.quantity - i.quantity
  WHERE i.so_id = p_so_id AND s.warehouse_id = v_wh;

  INSERT INTO stock_movements
    (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change)
  SELECT v_wh, i.product_id, p_user_id, NULL, p_so_id, 'SALE_OUT', -i.quantity
  FROM sales_order_items i
  WHERE i.so_id = p_so_id;

  UPDATE sales_orders SET status = 'SHIPPED' WHERE so_id = p_so_id;

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- 3. Manual stock adjustment (damage, count correction)
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_adjust_stock(IN p_warehouse_id INT, IN p_product_id INT,
                                 IN p_user_id INT, IN p_change INT)
BEGIN
  DECLARE v_qty INT;

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  IF p_change IS NULL OR p_change = 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Adjustment must be non-zero';
  END IF;

  SET @app_user_id = p_user_id;
  START TRANSACTION;

  SELECT quantity INTO v_qty
  FROM stock WHERE warehouse_id = p_warehouse_id AND product_id = p_product_id
  FOR UPDATE;

  IF v_qty IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock row not found';
  END IF;
  IF v_qty + p_change < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Adjustment would make stock negative';
  END IF;

  UPDATE stock SET quantity = quantity + p_change
  WHERE warehouse_id = p_warehouse_id AND product_id = p_product_id;

  INSERT INTO stock_movements
    (warehouse_id, product_id, user_id, po_id, so_id, movement_type, quantity_change)
  VALUES (p_warehouse_id, p_product_id, p_user_id, NULL, NULL, 'ADJUSTMENT', p_change);

  COMMIT;
END$$

-- ---------------------------------------------------------------------
-- 4. Cancel a PENDING order. p_type is 'PO' or 'SO'. No stock change.
-- ---------------------------------------------------------------------
CREATE PROCEDURE sp_cancel_order(IN p_type CHAR(2), IN p_id INT, IN p_user_id INT)
BEGIN
  DECLARE v_status VARCHAR(20);

  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  SET @app_user_id = p_user_id;
  START TRANSACTION;

  IF p_type = 'PO' THEN
    SELECT status INTO v_status FROM purchase_orders WHERE po_id = p_id FOR UPDATE;
  ELSEIF p_type = 'SO' THEN
    SELECT status INTO v_status FROM sales_orders WHERE so_id = p_id FOR UPDATE;
  ELSE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order type must be PO or SO';
  END IF;

  IF v_status IS NULL THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Order not found';
  END IF;
  IF v_status <> 'PENDING' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Only a PENDING order can be cancelled';
  END IF;

  IF p_type = 'PO' THEN
    UPDATE purchase_orders SET status = 'CANCELLED' WHERE po_id = p_id;
  ELSE
    UPDATE sales_orders SET status = 'CANCELLED' WHERE so_id = p_id;
  END IF;

  COMMIT;
END$$

DELIMITER ;

-- =====================================================================
-- TRIGGERS
-- =====================================================================

DROP TRIGGER IF EXISTS trg_categories_bi;
DROP TRIGGER IF EXISTS trg_categories_bu;
DROP TRIGGER IF EXISTS trg_products_ai;
DROP TRIGGER IF EXISTS trg_products_au;
DROP TRIGGER IF EXISTS trg_products_ad;
DROP TRIGGER IF EXISTS trg_customers_ai;
DROP TRIGGER IF EXISTS trg_customers_au;
DROP TRIGGER IF EXISTS trg_customers_ad;
DROP TRIGGER IF EXISTS trg_po_au;
DROP TRIGGER IF EXISTS trg_so_au;

DELIMITER $$

-- ---------------------------------------------------------------------
-- Category rule: a category cannot be its own parent
-- (a CHECK cannot use the AUTO_INCREMENT column, so a trigger does it)
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_categories_bi BEFORE INSERT ON categories
FOR EACH ROW
BEGIN
  IF NEW.parent_category_id IS NOT NULL
     AND NEW.parent_category_id = NEW.category_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A category cannot be its own parent';
  END IF;
END$$

CREATE TRIGGER trg_categories_bu BEFORE UPDATE ON categories
FOR EACH ROW
BEGIN
  IF NEW.parent_category_id IS NOT NULL
     AND NEW.parent_category_id = NEW.category_id THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A category cannot be its own parent';
  END IF;
END$$

-- ---------------------------------------------------------------------
-- Audit: products
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_products_ai AFTER INSERT ON products
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
  VALUES (@app_user_id, 'products', NEW.product_id, 'INSERT', NULL,
          JSON_OBJECT('category_id', NEW.category_id, 'sku', NEW.sku,
                      'product_name', NEW.product_name, 'unit', NEW.unit,
                      'selling_price', NEW.selling_price, 'is_active', NEW.is_active));
END$$

CREATE TRIGGER trg_products_au AFTER UPDATE ON products
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
  VALUES (@app_user_id, 'products', NEW.product_id, 'UPDATE',
          JSON_OBJECT('category_id', OLD.category_id, 'sku', OLD.sku,
                      'product_name', OLD.product_name, 'unit', OLD.unit,
                      'selling_price', OLD.selling_price, 'is_active', OLD.is_active),
          JSON_OBJECT('category_id', NEW.category_id, 'sku', NEW.sku,
                      'product_name', NEW.product_name, 'unit', NEW.unit,
                      'selling_price', NEW.selling_price, 'is_active', NEW.is_active));
END$$

CREATE TRIGGER trg_products_ad AFTER DELETE ON products
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
  VALUES (@app_user_id, 'products', OLD.product_id, 'DELETE',
          JSON_OBJECT('category_id', OLD.category_id, 'sku', OLD.sku,
                      'product_name', OLD.product_name, 'unit', OLD.unit,
                      'selling_price', OLD.selling_price, 'is_active', OLD.is_active),
          NULL);
END$$

-- ---------------------------------------------------------------------
-- Audit: customers
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_customers_ai AFTER INSERT ON customers
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
  VALUES (@app_user_id, 'customers', NEW.customer_id, 'INSERT', NULL,
          JSON_OBJECT('customer_name', NEW.customer_name, 'phone', NEW.phone, 'city', NEW.city));
END$$

CREATE TRIGGER trg_customers_au AFTER UPDATE ON customers
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
  VALUES (@app_user_id, 'customers', NEW.customer_id, 'UPDATE',
          JSON_OBJECT('customer_name', OLD.customer_name, 'phone', OLD.phone, 'city', OLD.city),
          JSON_OBJECT('customer_name', NEW.customer_name, 'phone', NEW.phone, 'city', NEW.city));
END$$

CREATE TRIGGER trg_customers_ad AFTER DELETE ON customers
FOR EACH ROW
BEGIN
  INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
  VALUES (@app_user_id, 'customers', OLD.customer_id, 'DELETE',
          JSON_OBJECT('customer_name', OLD.customer_name, 'phone', OLD.phone, 'city', OLD.city),
          NULL);
END$$

-- ---------------------------------------------------------------------
-- Audit: order status changes
-- ---------------------------------------------------------------------
CREATE TRIGGER trg_po_au AFTER UPDATE ON purchase_orders
FOR EACH ROW
BEGIN
  IF NOT (OLD.status <=> NEW.status) THEN
    INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
    VALUES (@app_user_id, 'purchase_orders', NEW.po_id, 'UPDATE',
            JSON_OBJECT('status', OLD.status), JSON_OBJECT('status', NEW.status));
  END IF;
END$$

CREATE TRIGGER trg_so_au AFTER UPDATE ON sales_orders
FOR EACH ROW
BEGIN
  IF NOT (OLD.status <=> NEW.status) THEN
    INSERT INTO audit_log (user_id, table_name, record_id, action, old_values, new_values)
    VALUES (@app_user_id, 'sales_orders', NEW.so_id, 'UPDATE',
            JSON_OBJECT('status', OLD.status), JSON_OBJECT('status', NEW.status));
  END IF;
END$$

DELIMITER ;

-- Quick check: list what was created
SHOW PROCEDURE STATUS WHERE Db = 'inventory_db';
SHOW TRIGGERS FROM inventory_db;