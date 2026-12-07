# Database Scripts (`database/`)

PostgreSQL 18 SQL scripts for the **VoltSwap Dhaka** database — schema, sample data, analytical queries, and constraint tests.

## Contents

| File / Folder | Purpose |
|---|---|
| [`schema.sql`](schema.sql) | Complete DDL — 23 tables, composite and deferrable FKs, CHECK constraints, indexes, and triggers |
| [`seed.sql`](seed.sql) | Calibrated sample data — stations, employees, batteries, vehicles, drivers, swaps, and payments |
| [`queries.sql`](queries.sql) | Analytical, operational, and transactional SQL queries |
| [`queries/`](queries/) | Runnable SQL for extended features (`T1`–`T4`) |
| [`tests.sql`](tests.sql) | Automated negative constraint validation tests |
| [`migrations/`](migrations/) | Incremental upgrade scripts for an existing database |
| [`seed/`](seed/) | Optional sample data for extended features |

## Execution Order

Run from the repository root against a fresh database:

```bash
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/schema.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/seed.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/queries.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/tests.sql
```

## Optional Feature Upgrade

For a database that already has the schema and seed data:

```bash
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/migrations/features.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/seed/seed_customer.sql
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/queries/features.sql
```

See [`migrations/README.md`](migrations/README.md), [`seed/README.md`](seed/README.md), and [`queries/README.md`](queries/README.md) for details.

## Reset Data (Before Re-running `seed.sql`)

```sql
TRUNCATE TABLE
    payment, swap, subscription, subscription_plan,
    vehicle_assignment, vehicle_battery_compatibility,
    e_motorbike, e_rickshaw, vehicle,
    driver_phone, driver,
    telemetry_reading, maintenance_ticket, tech_certification,
    battery, battery_model,
    slot, cabinet, station_phone,
    station_operator, technician, employee, station
RESTART IDENTITY CASCADE;
```

## Check Table Row Counts (with Total)

```sql
SELECT
    (SELECT COUNT(*) FROM station) + (SELECT COUNT(*) FROM station_phone) +
    (SELECT COUNT(*) FROM cabinet) + (SELECT COUNT(*) FROM slot) +
    (SELECT COUNT(*) FROM employee) + (SELECT COUNT(*) FROM technician) +
    (SELECT COUNT(*) FROM station_operator) + (SELECT COUNT(*) FROM battery_model) +
    (SELECT COUNT(*) FROM battery) + (SELECT COUNT(*) FROM telemetry_reading) +
    (SELECT COUNT(*) FROM tech_certification) + (SELECT COUNT(*) FROM maintenance_ticket) +
    (SELECT COUNT(*) FROM vehicle) + (SELECT COUNT(*) FROM e_rickshaw) +
    (SELECT COUNT(*) FROM e_motorbike) + (SELECT COUNT(*) FROM vehicle_battery_compatibility) +
    (SELECT COUNT(*) FROM driver) + (SELECT COUNT(*) FROM driver_phone) +
    (SELECT COUNT(*) FROM vehicle_assignment) + (SELECT COUNT(*) FROM subscription_plan) +
    (SELECT COUNT(*) FROM subscription) + (SELECT COUNT(*) FROM swap) +
    (SELECT COUNT(*) FROM payment) AS exact_total_rows;
```
