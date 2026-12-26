# Advanced Database Final Project: B05 Bookshop Stock

- **MySQL version:** 8.0.46 (the brief asks for 8.4)
- **Tools:** MySQL Workbench and Windows Command Prompt
- **Source schema:** `bookshop`
- **Recovery schema:** `recovery_db`
- **Core tables:** `suppliers`, `books`, `stock`, `sales`

## Files and owners

| File | Role | Owner |
|---|---|---|
| `01_schema_seed.sql`, `01_access.sql`, `05_system_design.sql` | 1: Setup and concept | Vuon Sethar Tykun (e20230389) |
| `02_workflow.sql` | 2: Transaction | Vutha Daraleap (e20230820) |
| `03_query_routing.sql` | 3: Query and distribution | (add name and ID) |
| `backup.sql`, `04_verify.sql`, `README.md` | 4: Backup and restore | Sok Makara (e20230987) |

## Run order

1. `01_schema_seed.sql` (deletes and rebuilds `bookshop`)
2. `01_access.sql` (replace the password placeholder when running; never save a real password)
3. `02_workflow.sql`
   - `CALL sell_book(1, 101, 999)` fails on purpose with Error 3819.
   - Then select the rest of the script below it and run it.
4. `03_query_routing.sql`
5. `05_system_design.sql`
6. Backup and restore (below)
7. `04_verify.sql`

## Backup and restore

Use **Command Prompt**, not PowerShell. Go to the project folder first.

**1. Backup**

```
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqldump.exe" -u root -p --single-transaction --no-tablespaces --set-gtid-purged=OFF --result-file=backup.sql bookshop suppliers books stock sales
```

**2. Create an empty recovery schema** (in Workbench)

```sql
DROP DATABASE IF EXISTS recovery_db;
CREATE DATABASE recovery_db;
```

**3. Restore**

```
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p recovery_db < backup.sql
```

**4. Verify**

Run all of `04_verify.sql` in Workbench.

## Expected results

| Test | Expected |
|---|---|
| 1. Row counts | `MATCH` for all four tables |
| 2. Checksums | Source and restored values are equal |
| 3. Latest sale | Same row in both schemas (book 101, quantity 2) |
| 4. Stock of book 101 | Stock row 1 = 8 and row 2 = 5 in both |

## Not included in the backup

Stored procedures, the `report_user` account and demo tables are not in `backup.sql`. Recreate them with the team scripts.
