-- =====================================================================
-- File:   01_access.sql
-- Owner:  Vuon Sethar Tykun (e20230389), Role 1 Setup and concept
-- Team:   B05 Bookshop stock
-- Needs:  01_schema_seed.sql already run.
-- Run in: MySQL Workbench, connected as root (or another admin account).
-- Result: reporting account report_user that can read the bookshop
--         tables but is denied any write.
-- NOTE:   Do not submit a real password. Replace the placeholder below
--         when you run this, and keep the real one out of the files.
-- =====================================================================

-- ---------- Create the reporting account ----------
-- Local Workbench: host is localhost.
-- Docker or AWS later: change 'localhost' to '%' so it can connect remotely.
DROP USER IF EXISTS 'report_user'@'localhost';
CREATE USER 'report_user'@'localhost' IDENTIFIED BY 'REPLACE_WITH_PASSWORD';

-- ---------- Limited access: read only ----------
GRANT SELECT ON bookshop.* TO 'report_user'@'localhost';
FLUSH PRIVILEGES;

-- ---------- Show what the account is allowed to do ----------
SHOW GRANTS FOR 'report_user'@'localhost';

-- =====================================================================
-- ACCESS TEST
-- Open a NEW connection in Workbench as report_user (the + next to
-- MySQL Connections, username report_user, default schema bookshop).
-- Then run the two statements below in that connection.
--
-- Test A, read. Expected: the rows are returned.
-- Test B, write. Expected: denied with Error 1142
--         (INSERT command denied to user 'report_user').
-- Keep the output of both tests as the access evidence.
-- =====================================================================

USE bookshop;

-- Test A: read is allowed
SELECT s.name AS supplier, b.title, SUM(st.quantity) AS total_stock
FROM suppliers s
JOIN books b  ON b.supplier_id = s.supplier_id
JOIN stock st ON st.book_id = b.book_id
WHERE b.book_id IN (101, 102, 103)
GROUP BY s.name, b.title
ORDER BY b.title;

-- Test B: write is denied (this line is expected to fail)
INSERT INTO suppliers (name) VALUES ('Supplier Z');
