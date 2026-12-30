-- =====================================================================
-- File:   04_verify.sql
-- Owner:  Sok Makara (e20230987), Role 4 Backup and restore
-- Team:   B05 Bookshop stock
-- Needs:  backup.sql already restored into recovery_db.
-- Run in: MySQL Workbench, connected as root. Run the whole script.
-- =====================================================================

SHOW TABLES FROM recovery_db;
SELECT * FROM recovery_db.sales;

SHOW VARIABLES LIKE 'log_bin';
SHOW BINARY LOGS;

-- 1: row counts (every row should say MATCH)
SELECT t.*, IF(source_rows = restored_rows, 'MATCH', 'DIFFERENT') AS result
FROM (
  SELECT 'suppliers' AS table_name,
         (SELECT COUNT(*) FROM bookshop.suppliers)    AS source_rows,
         (SELECT COUNT(*) FROM recovery_db.suppliers) AS restored_rows
  UNION ALL SELECT 'books',
         (SELECT COUNT(*) FROM bookshop.books),
         (SELECT COUNT(*) FROM recovery_db.books)
  UNION ALL SELECT 'stock',
         (SELECT COUNT(*) FROM bookshop.stock),
         (SELECT COUNT(*) FROM recovery_db.stock)
  UNION ALL SELECT 'sales',
         (SELECT COUNT(*) FROM bookshop.sales),
         (SELECT COUNT(*) FROM recovery_db.sales)
) AS t;

-- 2: checksums (each pair of tables should have the same number)
CHECKSUM TABLE
  bookshop.suppliers, recovery_db.suppliers,
  bookshop.books,     recovery_db.books,
  bookshop.stock,     recovery_db.stock,
  bookshop.sales,     recovery_db.sales;

-- 3: latest sale from the workflow (two identical rows)
-- No rows means no sale has been committed yet: run 02_workflow.sql,
-- then back up and restore again.
SET @id = (SELECT MAX(sale_id) FROM bookshop.sales);

SELECT 'source' AS copy_name, s.* FROM bookshop.sales s WHERE s.sale_id = @id
UNION ALL
SELECT 'restored', s.* FROM recovery_db.sales s WHERE s.sale_id = @id;

-- 4: stock rows of the book in that sale (source and restored match)
SELECT 'source' AS copy_name, st.* FROM bookshop.stock st
  WHERE st.book_id = (SELECT book_id FROM bookshop.sales WHERE sale_id = @id)
UNION ALL
SELECT 'restored', st.* FROM recovery_db.stock st
  WHERE st.book_id = (SELECT book_id FROM recovery_db.sales WHERE sale_id = @id);
