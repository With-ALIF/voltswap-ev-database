# Database Scripts (`database/`)

PostgreSQL 18 SQL scripts for the **VoltSwap Dhaka** database.

## Files

| File | Purpose |
|---|---|
| [`schema.sql`](schema.sql) | Complete DDL — 23 tables, composite/deferrable FKs, CHECK constraints, partial unique index, and triggers |
| [`seed.sql`](seed.sql) | Calibrated sample data — stations (Dhaka, Narayanganj, Gazipur, Chattogram, Rangpur), operators, batteries, vehicles, drivers, swaps, and payments |
| [`queries.sql`](queries.sql) | 32 analytical, operational, and transactional SQL queries (`A1`–`A8`, `B1`–`B6`, `C1`–`C9`, `M1`–`M4`, DML examples) |
| [`tests.sql`](tests.sql) | 7 automated negative constraint validation tests (`P4.16.1`–`P4.16.7`) |

## Execution Order

```bash
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/schema.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/seed.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/queries.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/tests.sql
```
