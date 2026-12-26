-- =====================================================================
-- File:    05_system_design.sql
-- Owner:   Vuon Sethar Tykun (e20230389), Role 1 Setup and concept
-- Team:    B05 Bookshop stock
-- Concept: Caching (cache-aside pattern)
-- Needs:   01_schema_seed.sql already run.
-- Run in:  MySQL Workbench, connected as root.
-- Result:  a cache table for book lookups. The first lookup is a MISS,
--          the same lookup again is a HIT. A price change shows why the
--          entry must be refreshed.
-- NOTE:    This is a SQL simulation of a cache. A real cache would be a
--          separate service such as Redis, and here a table plays that role.
-- =====================================================================

USE bookshop;

-- ---------- Cache table ----------
-- Stores book title and price only. Stock is NOT cached, because the
-- stock count changes with every sale and must always be read live.
DROP TABLE IF EXISTS book_cache;
CREATE TABLE book_cache (
  book_id   INT PRIMARY KEY,
  title     VARCHAR(150) NOT NULL,
  price     DECIMAL(8,2) NOT NULL,
  cached_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE = InnoDB;

-- ---------- Lookup with cache-aside ----------
-- 1. Look in the cache first. Found: return it and say HIT.
-- 2. Not found: read the books table, save it in the cache, say MISS.
DROP PROCEDURE IF EXISTS get_book_cached;

DELIMITER $$

CREATE PROCEDURE get_book_cached(IN p_book_id INT)
BEGIN
  IF EXISTS (SELECT 1 FROM book_cache WHERE book_id = p_book_id) THEN
    SELECT 'HIT' AS cache_result, book_id, title, price, cached_at
    FROM book_cache
    WHERE book_id = p_book_id;
  ELSE
    INSERT INTO book_cache (book_id, title, price)
    SELECT book_id, title, price FROM books WHERE book_id = p_book_id;

    SELECT 'MISS' AS cache_result, book_id, title, price, cached_at
    FROM book_cache
    WHERE book_id = p_book_id;
  END IF;
END$$

DELIMITER ;

-- =====================================================================
-- TEST 1: MISS then HIT
-- Expected: the cache is empty, so the first lookup of book 1 is MISS.
--           The same lookup again is HIT.
-- =====================================================================

SELECT COUNT(*) AS rows_in_cache FROM book_cache;   -- expected 0

CALL get_book_cached(1);    -- expected MISS
CALL get_book_cached(1);    -- expected HIT

SELECT * FROM book_cache;   -- book 1 is now stored

-- =====================================================================
-- TEST 2: When the entry must be refreshed
-- If the real price changes, the cache keeps the old price until the
-- entry is removed. Stock is not affected, because it is not cached.
-- Expected: HIT still shows 45.00, then after the refresh it shows the
--           new price 50.00 with MISS.
-- =====================================================================

UPDATE books SET price = 50.00 WHERE book_id = 1;   -- price changes in the real table

CALL get_book_cached(1);    -- HIT, but still the OLD price 45.00 (stale)

DELETE FROM book_cache WHERE book_id = 1;           -- refresh: clear the entry

CALL get_book_cached(1);    -- MISS, loads the NEW price 50.00
CALL get_book_cached(1);    -- HIT with the new price

-- ---------- Put the price back to the original ----------
UPDATE books SET price = 45.00 WHERE book_id = 1;
DELETE FROM book_cache WHERE book_id = 1;
