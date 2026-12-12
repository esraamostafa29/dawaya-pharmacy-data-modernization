-- ============================================================================
-- Dawaya Pharmacy - Analytical & Operational Business Queries
-- File: scripts/queries.sql
-- Target DBMS: PostgreSQL 14+
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Part 1: Filtering and Sorting (WHERE, AND/OR, ORDER BY)
-- ----------------------------------------------------------------------------

-- Question 1:
-- List every product whose current unit price is above EGP 300, with its
-- category, sorted from the most expensive.
SELECT
    p.product_id,
    p.product_name,
    c.category_name,
    p.current_unit_price
FROM products p
JOIN categories c
    ON p.category_id = c.category_id
WHERE p.current_unit_price > 300
ORDER BY
    p.current_unit_price DESC,
    p.product_name ASC;

-- Question 2:
-- List all transactions at Dawaya Heliopolis in August 2026 with their date,
-- pharmacist and payment method, newest first.
SELECT
    s.transaction_id,
    s.transaction_date,
    ph.pharmacist_name,
    s.payment_method
FROM sales s
JOIN branches b
    ON s.branch_id = b.branch_id
JOIN pharmacists ph
    ON s.pharmacist_id = ph.pharmacist_id
WHERE b.branch_name = 'Dawaya Heliopolis'
  AND s.transaction_date >= TIMESTAMP '2026-08-01 00:00:00'
  AND s.transaction_date <  TIMESTAMP '2026-09-01 00:00:00'
ORDER BY s.transaction_date DESC;

-- Question 3:
-- List the guest checkouts (no loyalty customer) that were paid in cash at
-- Dawaya Nasr City or Dawaya Dokki, sorted by date.
SELECT
    s.transaction_id,
    s.transaction_date,
    b.branch_name,
    ph.pharmacist_name,
    s.payment_method
FROM sales s
JOIN branches b
    ON s.branch_id = b.branch_id
JOIN pharmacists ph
    ON s.pharmacist_id = ph.pharmacist_id
WHERE s.customer_id IS NULL
  AND s.payment_method = 'Cash'
  AND (
        b.branch_name = 'Dawaya Nasr City'
     OR b.branch_name = 'Dawaya Dokki'
  )
ORDER BY s.transaction_date ASC;

-- ----------------------------------------------------------------------------
-- Part 2: Aggregation (GROUP BY, HAVING, SUM, COUNT, AVG)
-- ----------------------------------------------------------------------------

-- Question 4:
-- For each branch, show the total revenue and the number of transactions.
-- Show only branches with more than 35 transactions, highest revenue first.
SELECT
    b.branch_id,
    b.branch_name,
    COUNT(DISTINCT s.transaction_id) AS transactions_count,
    COALESCE(SUM(si.total_line_price), 0) AS total_revenue
FROM branches b
JOIN sales s
    ON b.branch_id = s.branch_id
LEFT JOIN sale_items si
    ON s.transaction_id = si.transaction_id
GROUP BY
    b.branch_id,
    b.branch_name
HAVING COUNT(DISTINCT s.transaction_id) > 35
ORDER BY
    total_revenue DESC,
    b.branch_name ASC;

-- Question 5:
-- For each product category, show the total quantity sold and the average unit
-- price. Show only categories with more than 90 units sold.
SELECT
    c.category_id,
    c.category_name,
    COALESCE(SUM(si.quantity_sold), 0) AS total_quantity_sold,
    COALESCE(AVG(si.unit_price), 0) AS avg_unit_price
FROM categories c
JOIN products p
    ON c.category_id = p.category_id
JOIN sale_items si
    ON p.product_id = si.product_id
GROUP BY
    c.category_id,
    c.category_name
HAVING COALESCE(SUM(si.quantity_sold), 0) > 90
ORDER BY
    total_quantity_sold DESC,
    c.category_name ASC;

-- Question 6:
-- For each pharmacist, show the total revenue they handled and their average
-- transaction value. Show only pharmacists above EGP 15,000.
-- Note: Transaction totals are aggregated per transaction via a derived table
-- using standard SQL joins/aggregations (no CTEs or window functions).
SELECT
    ph.pharmacist_id,
    ph.pharmacist_name,
    COALESCE(SUM(txn_totals.transaction_total), 0) AS total_revenue_handled,
    COALESCE(AVG(txn_totals.transaction_total), 0) AS avg_transaction_value
FROM pharmacists ph
JOIN sales s
    ON ph.pharmacist_id = s.pharmacist_id
LEFT JOIN (
    SELECT
        transaction_id,
        SUM(total_line_price) AS transaction_total
    FROM sale_items
    GROUP BY transaction_id
) txn_totals
    ON s.transaction_id = txn_totals.transaction_id
GROUP BY
    ph.pharmacist_id,
    ph.pharmacist_name
HAVING COALESCE(SUM(txn_totals.transaction_total), 0) > 15000
ORDER BY
    total_revenue_handled DESC,
    ph.pharmacist_name ASC;

-- ----------------------------------------------------------------------------
-- Part 3: Joins Across Three or More Tables (INNER JOIN, LEFT JOIN, Aliases)
-- ----------------------------------------------------------------------------

-- Question 7:
-- Who are the top 10 loyalty customers by total spend? Show name, phone,
-- number of visits and total spent.
SELECT
    cu.customer_id,
    cu.customer_name,
    cu.customer_phone,
    COUNT(DISTINCT s.transaction_id) AS visits_count,
    COALESCE(SUM(si.total_line_price), 0) AS total_spent
FROM customers cu
JOIN sales s
    ON cu.customer_id = s.customer_id
LEFT JOIN sale_items si
    ON s.transaction_id = si.transaction_id
GROUP BY
    cu.customer_id,
    cu.customer_name,
    cu.customer_phone
ORDER BY
    total_spent DESC,
    visits_count DESC,
    cu.customer_name ASC
LIMIT 10;

-- Question 8:
-- Print an itemized receipt for transaction TXN-7009: date, branch,
-- pharmacist, customer, each product with quantity, unit price and line total.
SELECT
    s.transaction_id,
    s.transaction_date,
    b.branch_name,
    ph.pharmacist_name,
    COALESCE(cu.customer_name, 'Guest Checkout') AS customer_name,
    p.product_name,
    si.quantity_sold,
    si.unit_price,
    si.total_line_price
FROM sales s
JOIN branches b
    ON s.branch_id = b.branch_id
JOIN pharmacists ph
    ON s.pharmacist_id = ph.pharmacist_id
LEFT JOIN customers cu
    ON s.customer_id = cu.customer_id
JOIN sale_items si
    ON s.transaction_id = si.transaction_id
JOIN products p
    ON si.product_id = p.product_id
WHERE s.transaction_id = 'TXN-7009'
ORDER BY p.product_name ASC;

-- Question 9:
-- For Dawaya Smouha, list every product sold with its category and total
-- quantity, sorted by category and then by quantity (highest first).
SELECT
    c.category_name,
    p.product_id,
    p.product_name,
    SUM(si.quantity_sold) AS total_quantity_sold
FROM sales s
JOIN branches b
    ON s.branch_id = b.branch_id
JOIN sale_items si
    ON s.transaction_id = si.transaction_id
JOIN products p
    ON si.product_id = p.product_id
JOIN categories c
    ON p.category_id = c.category_id
WHERE b.branch_name = 'Dawaya Smouha'
GROUP BY
    c.category_name,
    p.product_id,
    p.product_name
ORDER BY
    c.category_name ASC,
    total_quantity_sold DESC,
    p.product_name ASC;

-- Question 10:
-- List every branch with each of its pharmacists and the revenue each
-- pharmacist handled. Branches and pharmacists with no sales (such as the
-- new Dawaya New Capital branch in data_dictionary.md) must still appear,
-- with 0 revenue.
SELECT
    b.branch_id,
    b.branch_name,
    ph.pharmacist_id,
    ph.pharmacist_name,
    COALESCE(SUM(si.total_line_price), 0) AS pharmacist_revenue
FROM branches b
LEFT JOIN pharmacists ph
    ON b.branch_id = ph.branch_id
LEFT JOIN sales s
    ON ph.pharmacist_id = s.pharmacist_id
LEFT JOIN sale_items si
    ON s.transaction_id = si.transaction_id
GROUP BY
    b.branch_id,
    b.branch_name,
    ph.pharmacist_id,
    ph.pharmacist_name
ORDER BY
    b.branch_name ASC,
    pharmacist_revenue DESC,
    ph.pharmacist_name ASC;