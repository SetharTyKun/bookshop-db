-- =====================================================================
-- File:   03_query_routing.sql
-- Owner:  Phy Sopanha (e20230530), Role 3 Query and distribution
-- Team:   B05 Bookshop stock
-- Needs:  01_schema_seed.sql already run.
-- Run in: MySQL Workbench, connected to bookshop (local or AWS).
-- Result: Compares the stock-by-supplier-and-title report plan before
--         and after adding one index, then runs a MOD(book_id, 2) shard
--         test and reconciles shard totals against the full stock table.
-- =====================================================================

USE bookshop;

-- ---------- 1. Check existing indexes ----------
SHOW INDEX FROM books;
SHOW INDEX FROM stock;

-- =====================================================================
-- BEFORE INDEX
-- Run the report query and its EXPLAIN plan before changing indexes.
-- Keep the EXPLAIN output (type, key, rows, Extra) as baseline evidence.
-- =====================================================================

-- Report query: total stock by supplier and title
SELECT
    s.name AS supplier,
    b.title,
    SUM(st.quantity) AS total_stock
FROM suppliers s
JOIN books b  ON b.supplier_id = s.supplier_id
JOIN stock st ON st.book_id = b.book_id
GROUP BY s.supplier_id, s.name, b.book_id, b.title
ORDER BY s.name, b.title;

-- Baseline EXPLAIN (before adding index)
EXPLAIN FORMAT=TRADITIONAL
SELECT
    s.name AS supplier,
    b.title,
    SUM(st.quantity) AS total_stock
FROM suppliers s
JOIN books b  ON b.supplier_id = s.supplier_id
JOIN stock st ON st.book_id = b.book_id
GROUP BY s.supplier_id, s.name, b.book_id, b.title
ORDER BY s.name, b.title;

-- =====================================================================
-- AFTER INDEX
-- Add one covering index on stock (book_id, quantity) and re-run the
-- same EXPLAIN plan.
-- Expected: EXPLAIN uses idx_stock_book_qty on st (Extra: Using index).
-- Keep SHOW INDEX and the post-index EXPLAIN output as evidence.
-- =====================================================================

-- ---------- Add the covering index ----------
CREATE INDEX idx_stock_book_qty ON stock (book_id, quantity);
SHOW INDEX FROM stock;    

-- Post-index EXPLAIN (after adding index)
EXPLAIN FORMAT=TRADITIONAL
SELECT
    s.name AS supplier,
    b.title,
    SUM(st.quantity) AS total_stock
FROM suppliers s
JOIN books b  ON b.supplier_id = s.supplier_id
JOIN stock st ON st.book_id = b.book_id
GROUP BY s.supplier_id, s.name, b.book_id, b.title
ORDER BY s.name, b.title;

-- =====================================================================
-- SHARD TEST & RECONCILIATION
-- Split stock logically into 2 shards with MOD(book_id, 2).
-- Expected: Shard 0 + Shard 1 matches the Full Table totals for rows,
--           distinct books, and total quantity.
-- Keep both result grids as routing and reconciliation evidence.
-- =====================================================================

-- ---------- Distribution per shard: MOD(book_id, 2) ----------
SELECT
    MOD(book_id, 2) AS shard_id,
    COUNT(*) AS stock_rows,
    COUNT(DISTINCT book_id) AS distinct_books,
    SUM(quantity) AS total_quantity
FROM stock
GROUP BY MOD(book_id, 2)
ORDER BY shard_id;

-- ---------- Reconciliation: Full Table vs Shard Sum (0 + 1) ----------
SELECT
    'Full Table' AS source,
    COUNT(*) AS stock_rows,
    COUNT(DISTINCT book_id) AS distinct_books,
    SUM(quantity) AS total_quantity
FROM stock
UNION ALL
SELECT
    'Shard Sum (0 + 1)' AS source,
    SUM(stock_rows),
    SUM(distinct_books),
    SUM(total_quantity)
FROM (
    SELECT
        MOD(book_id, 2) AS shard_id,
        COUNT(*) AS stock_rows,
        COUNT(DISTINCT book_id) AS distinct_books,
        SUM(quantity) AS total_quantity
    FROM stock
    GROUP BY MOD(book_id, 2)
) AS shards;
