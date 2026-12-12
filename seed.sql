-- ============================================================
-- seed.sql
-- Data Migration Script for Dawaya Pharmacy (PostgreSQL)
-- Loads flat_sales_export.csv into normalized 3NF tables
-- ============================================================

BEGIN;

-- 1. Staging table matching flat_sales_export.csv
CREATE TEMP TABLE staging_flat_sales (
    transaction_id   VARCHAR(30),
    transaction_date TIMESTAMP,
    branch_id        VARCHAR(20),
    branch_name      VARCHAR(120),
    branch_address   TEXT,
    pharmacist_id    VARCHAR(20),
    pharmacist_name  VARCHAR(120),
    customer_id      VARCHAR(20),
    customer_name    VARCHAR(120),
    customer_phone   VARCHAR(40),
    payment_method   VARCHAR(40),
    product_id       VARCHAR(20),
    product_name     VARCHAR(150),
    category_name    VARCHAR(100),
    unit_price       NUMERIC(12, 2),
    quantity_sold    INT,
    total_line_price NUMERIC(12, 2)
);

-- Load CSV via psql client (adjust path if running from a different directory)
\copy staging_flat_sales FROM 'data/flat_sales_export.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8');

-- 2. Seed categories
INSERT INTO categories (category_name)
SELECT DISTINCT TRIM(category_name)
FROM staging_flat_sales
WHERE category_name IS NOT NULL
  AND TRIM(category_name) <> ''
ON CONFLICT (category_name) DO NOTHING;

-- 3. Seed branches (pick canonical non-null branch_name and branch_address per branch_id)
INSERT INTO branches (branch_id, branch_name, branch_address)
SELECT DISTINCT ON (TRIM(branch_id))
    TRIM(branch_id),
    TRIM(branch_name),
    TRIM(branch_address)
FROM staging_flat_sales
WHERE branch_id IS NOT NULL
  AND TRIM(branch_id) <> ''
ORDER BY TRIM(branch_id), transaction_date ASC
ON CONFLICT (branch_id) DO NOTHING;

-- 4. Seed pharmacists
INSERT INTO pharmacists (pharmacist_id, pharmacist_name)
SELECT DISTINCT ON (TRIM(pharmacist_id))
    TRIM(pharmacist_id),
    TRIM(pharmacist_name)
FROM staging_flat_sales
WHERE pharmacist_id IS NOT NULL
  AND TRIM(pharmacist_id) <> ''
ORDER BY TRIM(pharmacist_id), transaction_date ASC
ON CONFLICT (pharmacist_id) DO NOTHING;

-- 5. Seed customers (only rows with non-null customer_id)
INSERT INTO customers (customer_id, customer_name, customer_phone)
SELECT DISTINCT ON (TRIM(customer_id))
    TRIM(customer_id),
    NULLIF(TRIM(customer_name), ''),
    NULLIF(TRIM(customer_phone), '')
FROM staging_flat_sales
WHERE customer_id IS NOT NULL
  AND TRIM(customer_id) <> ''
ORDER BY TRIM(customer_id), transaction_date ASC
ON CONFLICT (customer_id) DO NOTHING;

-- 6. Seed products (linked to categories)
INSERT INTO products (product_id, category_id, product_name, unit_price)
SELECT DISTINCT ON (TRIM(s.product_id))
    TRIM(s.product_id),
    c.category_id,
    TRIM(s.product_name),
    CASE WHEN s.unit_price > 0 THEN s.unit_price ELSE 0.01 END
FROM staging_flat_sales s
JOIN categories c
    ON TRIM(s.category_name) = c.category_name
WHERE s.product_id IS NOT NULL
  AND TRIM(s.product_id) <> ''
ORDER BY TRIM(s.product_id), s.transaction_date DESC
ON CONFLICT (product_id) DO NOTHING;

-- 7. Seed sales headers (one row per transaction_id)
INSERT INTO sales (
    transaction_id,
    branch_id,
    pharmacist_id,
    customer_id,
    transaction_date,
    payment_method
)
SELECT DISTINCT ON (TRIM(transaction_id))
    TRIM(transaction_id),
    TRIM(branch_id),
    TRIM(pharmacist_id),
    NULLIF(TRIM(customer_id), ''),
    transaction_date,
    TRIM(payment_method)
FROM staging_flat_sales
WHERE transaction_id IS NOT NULL
  AND TRIM(transaction_id) <> ''
ORDER BY TRIM(transaction_id), transaction_date ASC
ON CONFLICT (transaction_id) DO NOTHING;

-- 8. Seed sale_items (aggregate duplicate product lines within the same transaction)
INSERT INTO sale_items (
    transaction_id,
    product_id,
    quantity_sold,
    unit_price,
    total_line_price
)
SELECT
    TRIM(transaction_id),
    TRIM(product_id),
    SUM(GREATEST(quantity_sold, 1))::INT AS quantity_sold,
    ROUND(AVG(CASE WHEN unit_price > 0 THEN unit_price ELSE 0.01 END), 2) AS unit_price,
    ROUND(SUM(
        CASE
            WHEN total_line_price > 0 THEN total_line_price
            ELSE GREATEST(quantity_sold, 1) * GREATEST(unit_price, 0.01)
        END
    ), 2) AS total_line_price
FROM staging_flat_sales
WHERE transaction_id IS NOT NULL
  AND product_id IS NOT NULL
  AND TRIM(transaction_id) <> ''
  AND TRIM(product_id) <> ''
GROUP BY
    TRIM(transaction_id),
    TRIM(product_id)
ON CONFLICT (transaction_id, product_id) DO NOTHING;

DROP TABLE IF EXISTS staging_flat_sales;

COMMIT;