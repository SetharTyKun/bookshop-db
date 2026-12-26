USE bookshop;

-- Start clean: empty cache and original price
DELETE FROM book_cache;
UPDATE books SET price = 45.00 WHERE book_id = 1;

-- Test 1, MISS then HIT
SELECT COUNT(*) AS rows_in_cache FROM book_cache;   -- should show 0
CALL get_book_cached(1);                            -- should show MISS, 45.00
CALL get_book_cached(1);                            -- should show HIT, 45.00
SELECT * FROM book_cache;                           -- one row, book 1

-- Test 2, stale price and refresh
UPDATE books SET price = 50.00 WHERE book_id = 1;   -- real price changes
CALL get_book_cached(1);                            -- should show HIT, still 45.00 (stale)
DELETE FROM book_cache WHERE book_id = 1;           -- refresh: clear the entry
CALL get_book_cached(1);                            -- should show MISS, new price 50.00
CALL get_book_cached(1);                            -- should show HIT, 50.00

-- Put everything back
UPDATE books SET price = 45.00 WHERE book_id = 1;
DELETE FROM book_cache WHERE book_id = 1;
