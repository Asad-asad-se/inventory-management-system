# Entity Relationship Diagram

```mermaid
erDiagram
  roles ||--o{ users : "has"
  users ||--o{ purchase_orders : "creates"
  users ||--o{ sales_orders : "creates"
  users ||--o{ stock_movements : "records"
  users ||--o{ audit_log : "performs"
  categories |o--o{ categories : "parent of"
  categories ||--o{ products : "classifies"
  products ||--o{ product_suppliers : "supplied via"
  suppliers ||--o{ product_suppliers : "supplies"
  products ||--o{ stock : "held as"
  warehouses ||--o{ stock : "holds"
  suppliers ||--o{ purchase_orders : "receives"
  warehouses ||--o{ purchase_orders : "receives into"
  purchase_orders ||--|{ purchase_order_items : "contains"
  products ||--o{ purchase_order_items : "ordered in"
  customers ||--o{ sales_orders : "places"
  warehouses ||--o{ sales_orders : "ships from"
  sales_orders ||--|{ sales_order_items : "contains"
  products ||--o{ sales_order_items : "sold in"
  stock ||--o{ stock_movements : "logs changes of"
  purchase_orders |o--o{ stock_movements : "causes"
  sales_orders |o--o{ stock_movements : "causes"

  roles {
    int role_id PK
    varchar role_name UK
  }
  users {
    int user_id PK
    int role_id FK
    varchar full_name
    varchar email UK
    varchar password_hash
    boolean is_active
    datetime created_at
  }
  categories {
    int category_id PK
    int parent_category_id FK
    varchar category_name
  }
  products {
    int product_id PK
    int category_id FK
    varchar sku UK
    varchar product_name
    varchar unit
    decimal selling_price
    boolean is_active
  }
  suppliers {
    int supplier_id PK
    varchar supplier_name
    varchar phone
    varchar email UK
    varchar city
  }
  product_suppliers {
    int product_id PK, FK
    int supplier_id PK, FK
    decimal supply_price
    int lead_time_days
  }
  warehouses {
    int warehouse_id PK
    varchar warehouse_name UK
    varchar city
  }
  stock {
    int warehouse_id PK, FK
    int product_id PK, FK
    int quantity
    int reorder_level
  }
  customers {
    int customer_id PK
    varchar customer_name
    varchar phone UK
    varchar city
  }
  purchase_orders {
    int po_id PK
    int supplier_id FK
    int warehouse_id FK
    int created_by FK
    date order_date
    enum status
  }
  purchase_order_items {
    int po_id PK, FK
    int product_id PK, FK
    int quantity
    decimal unit_price
  }
  sales_orders {
    int so_id PK
    int customer_id FK
    int warehouse_id FK
    int created_by FK
    date order_date
    enum status
  }
  sales_order_items {
    int so_id PK, FK
    int product_id PK, FK
    int quantity
    decimal unit_price
  }
  stock_movements {
    int movement_id PK
    int warehouse_id FK
    int product_id FK
    int user_id FK
    int po_id FK
    int so_id FK
    enum movement_type
    int quantity_change
    datetime moved_at
  }
  audit_log {
    int log_id PK
    int user_id FK
    varchar table_name
    int record_id
    enum action
    json old_values
    json new_values
    datetime logged_at
  }
```