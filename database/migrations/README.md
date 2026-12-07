# Database Migrations (`database/migrations/`)

Incremental SQL scripts for upgrading an existing **VoltSwap Dhaka** database. Migrations add new features without dropping tables, deleting rows, or rebuilding existing data.

## Overview

| File | Purpose |
|---|---|
| [`features.sql`](features.sql) | Adds temporary-customer support and short-term pass durations |
| [`../seed/seed_customer.sql`](../seed/seed_customer.sql) | Optional sample data for the new features (plans, temporary drivers, vehicles, subscriptions, swaps, payments) |

## What `features.sql` Changes

1. **Temporary customers**
   - Adds `driver.customer_type` (`PERMANENT` or `TEMPORARY`, defaults to `PERMANENT`).
   - Enforces allowed values with the `chk_driver_customer_type` check constraint.
   - Indexes the column (`idx_driver_customer_type`) for filtering and reporting.

2. **Short-term subscription passes**
   - Adds `subscription_plan.duration_days` for 1-day, 2-day, and longer walk-in passes.
   - Requires any provided value to be positive through the `chk_plan_duration_days` check constraint.
   - Existing monthly plans keep `duration_days` as `NULL`.

## Design Notes

- **Idempotent** — every statement uses `IF NOT EXISTS` or catches `duplicate_object`, so the script is safe to re-run.
- **Transactional** — all changes run inside a single `BEGIN` / `COMMIT` block and roll back together on failure.
- **Non-destructive** — only columns, constraints, and one index are added; no table or row is removed.
- **Backward compatible** — existing rows receive safe defaults (`PERMANENT`, `NULL`), so current application queries keep working.


## Notes

- There is no rollback script. To undo the migration, drop the two columns (`driver.customer_type` and `subscription_plan.duration_days`); PostgreSQL removes their dependent constraints and index automatically.
- For a clean rebuild instead of an upgrade, use `database/schema.sql` and `database/seed.sql` directly; they already include these changes.
