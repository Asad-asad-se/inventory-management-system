# Data Dictionary

Database: `inventory_db` (MySQL 8.0, InnoDB, utf8mb4)
PK = primary key, FK = foreign key, UK = unique, NN = NOT NULL.

## 1. roles
| Column | Type | Constraints | Description |
|---|---|---|---|
| role_id | INT | PK, AUTO_INCREMENT | Role identifier |
| role_name | VARCHAR(30) | UK, NN | Role name (e.g. Admin, Manager, Staff) |

## 2. users
| Column | Type | Constraints | Description |
|---|---|---|---|
| user_id | INT | PK, AUTO_INCREMENT | User identifier |
| role_id | INT | FK -> roles, NN | User's role |
| full_name | VARCHAR(100) | NN | Full name |
| email | VARCHAR(120) | UK, NN | Login email |
| password_hash | VARCHAR(255) | NN | Hashed password (never plain text) |
| is_active | BOOLEAN | NN, DEFAULT TRUE | Account enabled or disabled |
| created_at | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Account creation time |

## 3. categories
| Column | Type | Constraints | Description |
|---|---|---|---|
| category_id | INT | PK, AUTO_INCREMENT | Category identifier |
| parent_category_id | INT | FK -> categories, NULL | Parent category; NULL for top level |
| category_name | VARCHAR(80) | NN | Category name |

## 4. products
| Column | Type | Constraints | Description |
|---|---|---|---|
| product_id | INT | PK, AUTO_INCREMENT | Product identifier |
| category_id | INT | FK -> categories, NN | Product category |
| sku | VARCHAR(30) | UK, NN | Stock keeping unit code |
| product_name | VARCHAR(120) | NN | Product name |
| unit | VARCHAR(20) | NN | Unit of measure (pcs, kg, box) |
| selling_price | DECIMAL(10,2) | NN, CHECK >= 0 | Current selling price (PKR) |
| is_active | BOOLEAN | NN, DEFAULT TRUE | Product available or discontinued |

## 5. suppliers
| Column | Type | Constraints | Description |
|---|---|---|---|
| supplier_id | INT | PK, AUTO_INCREMENT | Supplier identifier |
| supplier_name | VARCHAR(100) | NN | Supplier name |
| phone | VARCHAR(20) | NN | Contact number |
| email | VARCHAR(120) | UK, NN | Contact email |
| city | VARCHAR(50) | NN | City |

## 6. product_suppliers
| Column | Type | Constraints | Description |
|---|---|---|---|
| product_id | INT | PK, FK -> products | Product |
| supplier_id | INT | PK, FK -> suppliers | Supplier |
| supply_price | DECIMAL(10,2) | NN, CHECK >= 0 | Price this supplier charges (PKR) |
| lead_time_days | INT | NN, CHECK >= 0 | Delivery time in days |

## 7. warehouses
| Column | Type | Constraints | Description |
|---|---|---|---|
| warehouse_id | INT | PK, AUTO_INCREMENT | Warehouse identifier |
| warehouse_name | VARCHAR(80) | UK, NN | Warehouse name |
| city | VARCHAR(50) | NN | City |

## 8. stock
| Column | Type | Constraints | Description |
|---|---|---|---|
| warehouse_id | INT | PK, FK -> warehouses | Warehouse |
| product_id | INT | PK, FK -> products | Product |
| quantity | INT | NN, DEFAULT 0, CHECK >= 0 | Units on hand (never negative) |
| reorder_level | INT | NN, DEFAULT 10, CHECK >= 0 | Low-stock threshold |

## 9. customers
| Column | Type | Constraints | Description |
|---|---|---|---|
| customer_id | INT | PK, AUTO_INCREMENT | Customer identifier |
| customer_name | VARCHAR(100) | NN | Customer name |
| phone | VARCHAR(20) | UK, NN | Contact number |
| city | VARCHAR(50) | NN | City |

## 10. purchase_orders
| Column | Type | Constraints | Description |
|---|---|---|---|
| po_id | INT | PK, AUTO_INCREMENT | Purchase order identifier |
| supplier_id | INT | FK -> suppliers, NN | Supplier ordered from |
| warehouse_id | INT | FK -> warehouses, NN | Warehouse that receives goods |
| created_by | INT | FK -> users, NN | User who created the order |
| order_date | DATE | NN, DEFAULT (CURRENT_DATE) | Order date |
| status | ENUM('PENDING','RECEIVED','CANCELLED') | NN, DEFAULT 'PENDING' | Order state |

## 11. purchase_order_items
| Column | Type | Constraints | Description |
|---|---|---|---|
| po_id | INT | PK, FK -> purchase_orders | Purchase order |
| product_id | INT | PK, FK -> products | Product ordered |
| quantity | INT | NN, CHECK > 0 | Units ordered |
| unit_price | DECIMAL(10,2) | NN, CHECK >= 0 | Price per unit at order time (PKR) |

## 12. sales_orders
| Column | Type | Constraints | Description |
|---|---|---|---|
| so_id | INT | PK, AUTO_INCREMENT | Sales order identifier |
| customer_id | INT | FK -> customers, NN | Customer |
| warehouse_id | INT | FK -> warehouses, NN | Warehouse shipping the goods |
| created_by | INT | FK -> users, NN | User who created the order |
| order_date | DATE | NN, DEFAULT (CURRENT_DATE) | Order date |
| status | ENUM('PENDING','SHIPPED','CANCELLED') | NN, DEFAULT 'PENDING' | Order state |

## 13. sales_order_items
| Column | Type | Constraints | Description |
|---|---|---|---|
| so_id | INT | PK, FK -> sales_orders | Sales order |
| product_id | INT | PK, FK -> products | Product sold |
| quantity | INT | NN, CHECK > 0 | Units sold |
| unit_price | DECIMAL(10,2) | NN, CHECK >= 0 | Price per unit at sale time (PKR) |

## 14. stock_movements
| Column | Type | Constraints | Description |
|---|---|---|---|
| movement_id | INT | PK, AUTO_INCREMENT | Movement identifier |
| warehouse_id | INT | FK (composite) -> stock, NN | Warehouse of the stock row |
| product_id | INT | FK (composite) -> stock, NN | Product of the stock row |
| user_id | INT | FK -> users, NN | User who recorded it |
| po_id | INT | FK -> purchase_orders, NULL | Source purchase order (PURCHASE_IN only) |
| so_id | INT | FK -> sales_orders, NULL | Source sales order (SALE_OUT only) |
| movement_type | ENUM('PURCHASE_IN','SALE_OUT','ADJUSTMENT') | NN | Kind of movement |
| quantity_change | INT | NN, CHECK (see rule) | Signed change in quantity |
| moved_at | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Time of movement |

Table CHECK rule:
- PURCHASE_IN: po_id NOT NULL, so_id NULL, quantity_change > 0
- SALE_OUT: so_id NOT NULL, po_id NULL, quantity_change < 0
- ADJUSTMENT: po_id NULL, so_id NULL, quantity_change <> 0

(Because po_id and so_id are FKs with RESTRICT, the CHECK on them is allowed in MySQL.)

## 15. audit_log
| Column | Type | Constraints | Description |
|---|---|---|---|
| log_id | INT | PK, AUTO_INCREMENT | Log identifier |
| user_id | INT | FK -> users, NULL | User who made the change (NULL if unknown) |
| table_name | VARCHAR(64) | NN | Table that changed |
| record_id | INT | NN | Primary key value of the changed row |
| action | ENUM('INSERT','UPDATE','DELETE') | NN | Type of change |
| old_values | JSON | NULL | Row before change (UPDATE, DELETE) |
| new_values | JSON | NULL | Row after change (INSERT, UPDATE) |
| logged_at | DATETIME | NN, DEFAULT CURRENT_TIMESTAMP | Time of change |

Audited tables (single-column PK): users, categories, products, suppliers,
warehouses, customers, purchase_orders, sales_orders.