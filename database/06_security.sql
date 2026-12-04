-- =====================================================================
-- Inventory Management System
-- File: database/06_security.sql
-- Purpose: Database users with least privilege, GRANT and REVOKE
-- Run after: database/05_procedures_triggers.sql (run as root)
-- IMPORTANT: the passwords below are placeholders. Change them before
-- any online deployment, and never put real passwords in GitHub.
-- =====================================================================

USE inventory_db;

DROP USER IF EXISTS 'ims_app'@'%';
DROP USER IF EXISTS 'ims_report'@'%';

-- ---------------------------------------------------------------------
-- 1. ims_app: the user the Flask app connects with (not root)
-- ---------------------------------------------------------------------
CREATE USER 'ims_app'@'%' IDENTIFIED BY 'REPLACE_WITH_STRONG_PASSWORD';

-- Read everything (needed for pages and login)
GRANT SELECT ON inventory_db.* TO 'ims_app'@'%';

-- Master data the app can add or edit (no DELETE: rows are deactivated)
GRANT INSERT, UPDATE ON inventory_db.products  TO 'ims_app'@'%';
GRANT INSERT, UPDATE ON inventory_db.customers TO 'ims_app'@'%';
GRANT INSERT, UPDATE ON inventory_db.suppliers TO 'ims_app'@'%';

-- Column-level privilege: the app may only change these user columns
GRANT UPDATE (password_hash, is_active) ON inventory_db.users TO 'ims_app'@'%';

-- New orders can be created; status changes go through procedures only
GRANT INSERT ON inventory_db.purchase_orders      TO 'ims_app'@'%';
GRANT INSERT ON inventory_db.purchase_order_items TO 'ims_app'@'%';
GRANT INSERT ON inventory_db.sales_orders         TO 'ims_app'@'%';
GRANT INSERT ON inventory_db.sales_order_items    TO 'ims_app'@'%';

-- Stock changes only through stored procedures (SQL SECURITY DEFINER)
GRANT EXECUTE ON PROCEDURE inventory_db.sp_receive_purchase_order TO 'ims_app'@'%';
GRANT EXECUTE ON PROCEDURE inventory_db.sp_ship_sales_order       TO 'ims_app'@'%';
GRANT EXECUTE ON PROCEDURE inventory_db.sp_adjust_stock           TO 'ims_app'@'%';
GRANT EXECUTE ON PROCEDURE inventory_db.sp_cancel_order           TO 'ims_app'@'%';

-- ---------------------------------------------------------------------
-- 2. ims_report: read-only user for reports
-- ---------------------------------------------------------------------
CREATE USER 'ims_report'@'%' IDENTIFIED BY 'REPLACE_WITH_STRONG_PASSWORD_2';

GRANT SELECT ON inventory_db.v_current_inventory TO 'ims_report'@'%';
GRANT SELECT ON inventory_db.v_low_stock         TO 'ims_report'@'%';
GRANT SELECT ON inventory_db.v_sales_summary     TO 'ims_report'@'%';
GRANT SELECT ON inventory_db.products            TO 'ims_report'@'%';
GRANT SELECT ON inventory_db.users               TO 'ims_report'@'%';

-- ---------------------------------------------------------------------
-- 3. REVOKE: the users table holds password hashes, so the report user
--    should not read it. Remove that privilege.
-- ---------------------------------------------------------------------
REVOKE SELECT ON inventory_db.users FROM 'ims_report'@'%';

FLUSH PRIVILEGES;

-- ---------------------------------------------------------------------
-- 4. Check the result
-- ---------------------------------------------------------------------
SHOW GRANTS FOR 'ims_app'@'%';
SHOW GRANTS FOR 'ims_report'@'%';