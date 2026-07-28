-- ============================================================
-- Simple Warehouse Management System (WMS) — Schema
-- 7 tables, easy to explain in an interview
-- ============================================================

PRAGMA foreign_keys = ON;

-- A warehouse location
CREATE TABLE warehouses (
    warehouse_id    INTEGER PRIMARY KEY,
    warehouse_name  TEXT NOT NULL,
    city            TEXT NOT NULL
);

-- A supplier who sends us products
CREATE TABLE suppliers (
    supplier_id     INTEGER PRIMARY KEY,
    supplier_name   TEXT NOT NULL,
    city            TEXT NOT NULL
);

-- A customer who buys products from us
CREATE TABLE customers (
    customer_id     INTEGER PRIMARY KEY,
    customer_name   TEXT NOT NULL,
    city            TEXT NOT NULL
);

-- The product catalog
CREATE TABLE products (
    product_id      INTEGER PRIMARY KEY,
    product_name    TEXT NOT NULL,
    category        TEXT NOT NULL,
    unit_cost       REAL NOT NULL,     -- what we pay the supplier
    unit_price      REAL NOT NULL,     -- what we sell it for
    reorder_point   INTEGER NOT NULL,  -- if stock falls below this, reorder
    supplier_id     INTEGER NOT NULL REFERENCES suppliers(supplier_id)
);

-- Current stock on hand, per product, per warehouse
CREATE TABLE inventory (
    warehouse_id       INTEGER NOT NULL REFERENCES warehouses(warehouse_id),
    product_id         INTEGER NOT NULL REFERENCES products(product_id),
    quantity_on_hand   INTEGER NOT NULL DEFAULT 0,
    PRIMARY KEY (warehouse_id, product_id)
);

-- Inbound: an order we place with a supplier to restock a product
CREATE TABLE purchase_orders (
    po_id           INTEGER PRIMARY KEY,
    product_id      INTEGER NOT NULL REFERENCES products(product_id),
    supplier_id     INTEGER NOT NULL REFERENCES suppliers(supplier_id),
    warehouse_id    INTEGER NOT NULL REFERENCES warehouses(warehouse_id),
    quantity        INTEGER NOT NULL,
    order_date      TEXT NOT NULL,
    expected_date   TEXT NOT NULL,
    received_date   TEXT,               -- NULL until it actually arrives
    status          TEXT NOT NULL CHECK (status IN ('pending','received','cancelled'))
);

-- Outbound: an order a customer places with us
CREATE TABLE sales_orders (
    so_id           INTEGER PRIMARY KEY,
    product_id      INTEGER NOT NULL REFERENCES products(product_id),
    customer_id     INTEGER NOT NULL REFERENCES customers(customer_id),
    warehouse_id    INTEGER NOT NULL REFERENCES warehouses(warehouse_id),
    quantity        INTEGER NOT NULL,
    order_date      TEXT NOT NULL,
    promised_date   TEXT NOT NULL,
    shipped_date    TEXT,               -- NULL until it actually ships
    status          TEXT NOT NULL CHECK (status IN ('pending','shipped','cancelled'))
);
