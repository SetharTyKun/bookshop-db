-- =====================================================================
-- File:   02_workflow.sql
-- Owner:  Vutha Daraleap (e20230820), Role 2 Transaction
-- Team:   B05 Bookshop stock
-- Needs:  01_schema_seed.sql already run.
-- Run in: MySQL Workbench (MySQL 8.x), connected as root (NOT report_user).
-- Result: Stored procedure sell_book with two related writes (INSERT into
--         sales + UPDATE stock) inside one transaction, tested with one
--         rollback and one commit, capturing before/after values in both tables.
-- =====================================================================

USE bookshop;

-- ---------- Stored procedure: sell_book ----------
-- Performs both writes inside one transaction:
--   1. Insert a new sale row into sales.
--   2. Deduct the sold quantity from the target row in stock.
-- If either write fails (e.g., Error 3819 from CHECK quantity >= 0),
-- the EXIT HANDLER rolls back the entire transaction and re-raises the error.
DROP PROCEDURE IF EXISTS sell_book;

DELIMITER $$

CREATE PROCEDURE sell_book(
  IN p_stock_id INT,
  IN p_book_id  INT,
  IN p_qty      INT
)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

  -- Write 1: record the sale
  INSERT INTO sales (book_id, qty)
  VALUES (p_book_id, p_qty);

  -- Write 2: deduct stock from the target stock batch
  UPDATE stock
  SET quantity = quantity - p_qty
  WHERE stock_id = p_stock_id
    AND book_id  = p_book_id;

  -- Guard: roll back if stock_id/book_id did not match any row
  IF ROW_COUNT() = 0 THEN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Stock row not found for this book_id';
  END IF;

  COMMIT;
END$$

DELIMITER ;

-- =====================================================================
-- TEST 1: ROLLBACK TEST (failed sale - overselling 999 copies)
-- Expected:
--   Before: stock_id = 1 has quantity = 10; sales has 0 rows for book 101.
--   Call:   fails with Error 3819 (CHECK constraint violated) and
--           automatically rolls back the tentative INSERT into sales.
--   After:  stock_id = 1 stays 10; sales stays 0 rows.
-- =====================================================================

-- Before rollback test (both tables)
SELECT stock_id, book_id, quantity, updated_at
FROM stock
WHERE stock_id = 1;

SELECT COUNT(*) AS sales_rows
FROM sales
WHERE book_id = 101;

-- Expected to fail with Error 3819 and roll back automatically
CALL sell_book(1, 101, 999);

-- After rollback test (both tables) - run from here after Error 3819
SELECT stock_id, book_id, quantity, updated_at
FROM stock
WHERE stock_id = 1;

SELECT COUNT(*) AS sales_rows
FROM sales
WHERE book_id = 101;

-- =====================================================================
-- TEST 2: COMMIT TEST (valid sale - 2 copies of book 101)
-- Expected:
--   Before: stock_id = 1 has quantity = 10; sales has 0 rows for book 101.
--   Call:   succeeds and commits both writes together.
--   After:  stock_id = 1 becomes 8; sales has 1 row (qty = 2).
-- =====================================================================

-- Before commit test (both tables)
SELECT stock_id, book_id, quantity, updated_at
FROM stock
WHERE stock_id = 1;

SELECT COUNT(*) AS sales_rows
FROM sales
WHERE book_id = 101;

-- Expected to succeed and commit
CALL sell_book(1, 101, 2);

-- After commit test (both tables)
SELECT stock_id, book_id, quantity, updated_at
FROM stock
WHERE stock_id = 1;

SELECT COUNT(*) AS sales_rows
FROM sales
WHERE book_id = 101;

SELECT sale_id, book_id, qty, sold_at
FROM sales
WHERE book_id = 101;
