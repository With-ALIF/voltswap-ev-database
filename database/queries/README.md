# Feature Queries (`database/queries/`)

Runnable SQL scripts for the extended **VoltSwap Dhaka** features.

## Files

| File | Description |
|---|---|
| [`features.sql`](features.sql) | T1–T4 queries for customer types, subscription expiry, returning customers, and preserved swap/payment history |

## How to Run

Ensure the migration (`database/migrations/features.sql`) and seed data (`database/seed/seed_temp_customers.sql` or `database/seed_temp_customers.sql`) are loaded first, then run:

```bash
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/queries/features.sql
```

> For full query explanations, see [`query_docs/features.md`](../../query_docs/features.md).
