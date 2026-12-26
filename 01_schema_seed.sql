-- =====================================================================
-- File:   01_schema_seed.sql
-- Owner:  Vuon Sethar Tykun (e20230389), Role 1 Setup and concept
-- Team:   B05 Bookshop stock
-- Run in: MySQL Workbench (MySQL 8.x). Run the whole script once.
-- Result: schema bookshop with 4 InnoDB tables and synthetic data.
--         About 2,000 rows in the main reporting table (stock).
-- =====================================================================

DROP SCHEMA IF EXISTS bookshop;
CREATE SCHEMA bookshop CHARACTER SET utf8mb4;
USE bookshop;

-- ---------- Tables ----------
CREATE TABLE suppliers (
  supplier_id INT AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(100) NOT NULL UNIQUE
) ENGINE = InnoDB;

CREATE TABLE books (
  book_id     INT AUTO_INCREMENT PRIMARY KEY,
  title       VARCHAR(150) NOT NULL,
  price       DECIMAL(8,2) NOT NULL CHECK (price > 0),
  supplier_id INT NOT NULL,
  CONSTRAINT fk_books_supplier
    FOREIGN KEY (supplier_id) REFERENCES suppliers (supplier_id)
) ENGINE = InnoDB;

CREATE TABLE stock (
  stock_id   INT AUTO_INCREMENT PRIMARY KEY,
  book_id    INT NOT NULL,
  quantity   INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
             ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_stock_book
    FOREIGN KEY (book_id) REFERENCES books (book_id)
) ENGINE = InnoDB;

CREATE TABLE sales (
  sale_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  qty     INT NOT NULL CHECK (qty > 0),
  sold_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sales_book
    FOREIGN KEY (book_id) REFERENCES books (book_id)
) ENGINE = InnoDB;

-- Allow the recursive queries below to generate up to 2,000 rows.
SET SESSION cte_max_recursion_depth = 5000;

-- ---------- Seed: suppliers ----------
INSERT INTO suppliers (supplier_id, name) VALUES
  (1, 'Supplier A'),
  (2, 'Supplier B'),
  (3, 'Supplier C'),
  (4, 'Supplier D'),
  (5, 'Supplier E');

-- ---------- Seed: books ----------
-- Three known books used in the report and the workflow demo.
INSERT INTO books (book_id, title, price, supplier_id) VALUES
  (101, 'Database Systems', 45.00, 1),
  (102, 'Intro to SQL',     22.50, 1),
  (103, 'Data Modeling',    38.00, 2);

-- Synthetic books 104 to 400 (297 books).
INSERT INTO books (book_id, title, price, supplier_id)
WITH RECURSIVE n AS (
  SELECT 104 AS id
  UNION ALL
  SELECT id + 1 FROM n WHERE id < 400
)
SELECT id,
       CONCAT('Book Title ', id),
       ROUND(8 + MOD(id * 7, 60) + 0.99, 2),
       1 + MOD(id, 5)
FROM n;

-- ---------- Seed: stock ----------
-- Known rows first, so the report examples match.
INSERT INTO stock (stock_id, book_id, quantity) VALUES
  (1, 101, 10),
  (2, 101, 5),
  (3, 102, 8);

-- Synthetic stock rows 4 to 2000.
-- Each row belongs to one of the books 103 to 400, so books 101 and 102
-- keep exactly the stock rows above (101 has 15 copies, 102 has 8).
-- Quantity is between 1 and 50.
INSERT INTO stock (stock_id, book_id, quantity)
WITH RECURSIVE n AS (
  SELECT 4 AS id
  UNION ALL
  SELECT id + 1 FROM n WHERE id < 2000
)
SELECT id,
       103 + MOD(id * 13, 298),
       1 + MOD(id * 17, 50)
FROM n;

-- ---------- Check ----------
SELECT 'suppliers' AS tbl, COUNT(*) AS row_count FROM suppliers
UNION ALL SELECT 'books',  COUNT(*) FROM books
UNION ALL SELECT 'stock',  COUNT(*) FROM stock
UNION ALL SELECT 'sales',  COUNT(*) FROM sales;

SELECT s.name AS supplier, b.title, b.price, SUM(st.quantity) AS total_stock
FROM suppliers s
JOIN books b  ON b.supplier_id = s.supplier_id
JOIN stock st ON st.book_id = b.book_id
WHERE b.book_id IN (101, 102, 103)
GROUP BY s.name, b.title, b.price
ORDER BY b.title;
