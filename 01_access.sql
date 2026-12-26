-- ---------- Reporting account: read only ----------
DROP USER IF EXISTS 'report_user'@'%';
CREATE USER 'report_user'@'%' IDENTIFIED BY 'REPLACE_PASSWORD_REPORT';
GRANT SELECT ON bookshop.* TO 'report_user'@'%';

-- ---------- Team accounts ----------
CREATE USER IF NOT EXISTS 'daraleap'@'%'   IDENTIFIED BY 'REPLACE_PASSWORD_VUTHA';
CREATE USER IF NOT EXISTS 'sopanha'@'%' IDENTIFIED BY 'REPLACE_PASSWORD_SOPANHA';
CREATE USER IF NOT EXISTS 'maraka'@'%'  IDENTIFIED BY 'REPLACE_PASSWORD_MARAKA';

-- Role 2, Role 3 and Role 4: work inside the bookshop schema
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, ALTER, INDEX, REFERENCES,
      CREATE ROUTINE, ALTER ROUTINE, EXECUTE, TRIGGER
  ON bookshop.* TO 'daraleap'@'%', 'sopanha'@'%', 'maraka'@'%';

-- Role 4: also the recovery schema and the rights a backup needs
GRANT ALL PRIVILEGES ON bookshop_restore.* TO 'maraka'@'%';
GRANT LOCK TABLES, SHOW VIEW, EVENT ON bookshop.* TO 'maraka'@'%';

FLUSH PRIVILEGES;

-- ---------- Check ----------
SHOW GRANTS FOR 'report_user'@'%';
SHOW GRANTS FOR 'daraleap'@'%';
SHOW GRANTS FOR 'sopanha'@'%';
SHOW GRANTS FOR 'maraka'@'%';