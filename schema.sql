-- ============================================================================
-- Dawaya Pharmacy - Normalized Database Schema (3NF)
-- File: scripts/schema.sql
-- Target DBMS: PostgreSQL 14+
-- ============================================================================

DROP TABLE IF EXISTS sale_items CASCADE;
DROP TABLE IF EXISTS sales CASCADE;
DROP TABLE IF EXISTS products CASCADE;
DROP TABLE IF EXISTS categories CASCADE;
DROP TABLE IF EXISTS customers CASCADE;
DROP TABLE IF EXISTS pharmacists CASCADE;
DROP TABLE IF EXISTS branches CASCADE;

CREATE TABLE branches (
    branch_id VARCHAR(10) PRIMARY KEY,
    branch_name VARCHAR(100) NOT NULL UNIQUE,
    branch_address TEXT NOT NULL
);

CREATE TABLE pharmacists (
    pharmacist_id VARCHAR(10) PRIMARY KEY,
    pharmacist_name VARCHAR(100) NOT NULL,
    branch_id VARCHAR(10) NOT NULL REFERENCES branches(branch_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE products (
    product_id VARCHAR(15) PRIMARY KEY,
    product_name VARCHAR(150) NOT NULL,
    category_id INT NOT NULL REFERENCES categories(category_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    current_unit_price NUMERIC(10, 2) NOT NULL CHECK (current_unit_price > 0)
);

CREATE TABLE customers (
    customer_id VARCHAR(15) PRIMARY KEY,
    customer_name VARCHAR(100) NOT NULL,
    customer_phone VARCHAR(20) NOT NULL UNIQUE
);

CREATE TABLE sales (
    transaction_id VARCHAR(15) PRIMARY KEY,
    transaction_date TIMESTAMP NOT NULL,
    branch_id VARCHAR(10) NOT NULL REFERENCES branches(branch_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    pharmacist_id VARCHAR(10) NOT NULL REFERENCES pharmacists(pharmacist_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    customer_id VARCHAR(15) NULL REFERENCES customers(customer_id) ON UPDATE CASCADE ON DELETE SET NULL,
    payment_method VARCHAR(20) NOT NULL CHECK (payment_method IN ('Cash', 'Card', 'InstaPay'))
);

CREATE TABLE sale_items (
    sale_item_id SERIAL PRIMARY KEY,
    transaction_id VARCHAR(15) NOT NULL REFERENCES sales(transaction_id) ON UPDATE CASCADE ON DELETE CASCADE,
    product_id VARCHAR(15) NOT NULL REFERENCES products(product_id) ON UPDATE CASCADE ON DELETE RESTRICT,
    quantity_sold INT NOT NULL CHECK (quantity_sold >= 1),
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price > 0),
    total_line_price NUMERIC(10, 2) NOT NULL CHECK (total_line_price > 0),
    CONSTRAINT uq_sale_item_txn_product UNIQUE (transaction_id, product_id)
);

CREATE INDEX idx_sales_branch_date ON sales(branch_id, transaction_date);
CREATE INDEX idx_sales_pharmacist ON sales(pharmacist_id);
CREATE INDEX idx_sales_customer ON sales(customer_id);
CREATE INDEX idx_sale_items_product ON sale_items(product_id);