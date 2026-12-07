# VoltSwap Dhaka — Feature Extensions & Query Guide

SQL query documentation for extended database features, including Permanent & Temporary Customer Management, Short-Term Passes, Expiry Logic, and Returning Customers.

> **Seed Data:** Load sample records for these features using [`database/seed/seed_customer.sql`](../database/seed/seed_customer.sql).

---

## Feature 1: Permanent & Temporary Customer Management (`T1`–`T4`)

---

### T1 — Customer Type Breakdown

List drivers along with their `customer_type` (`PERMANENT` vs `TEMPORARY`) and total subscription count.

```sql
SELECT
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    d.customer_type,
    COUNT(s.sub_id) AS total_subscriptions
FROM driver AS d
LEFT JOIN subscription AS s
    ON d.driver_id = s.driver_id
GROUP BY d.driver_id, d.first_name, d.last_name, d.customer_type
ORDER BY d.customer_type DESC, d.driver_id ASC;
```

---

### T2 — Subscription Status & Expiry Logic

Classify every subscription as `ACTIVE`, `EXPIRED`, or `UPCOMING` relative to `DATE '2026-12-07'` (or `CURRENT_DATE`), including `duration_days` for short-term passes.

```sql
SELECT
    s.sub_id,
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    d.customer_type,
    sp.plan_code,
    sp.duration_days,
    s.start_date,
    s.end_date,
    CASE
        WHEN s.start_date > DATE '2026-12-07' THEN 'UPCOMING'
        WHEN s.end_date IS NOT NULL AND s.end_date <= DATE '2026-12-07' THEN 'EXPIRED'
        ELSE 'ACTIVE'
    END AS subscription_status
FROM subscription AS s
JOIN driver AS d
    ON s.driver_id = d.driver_id
JOIN subscription_plan AS sp
    ON s.plan_code = sp.plan_code
ORDER BY s.sub_id ASC;
```

---

### T3 — Returning Customers (Multiple Subscriptions on Same Driver ID)

Identify returning customers who hold multiple subscriptions over time using the same `driver_id`.

```sql
SELECT
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    d.customer_type,
    COUNT(s.sub_id) AS subscription_count,
    MIN(s.start_date) AS first_sub_date,
    MAX(s.start_date) AS latest_sub_date
FROM driver AS d
JOIN subscription AS s
    ON d.driver_id = s.driver_id
GROUP BY d.driver_id, d.first_name, d.last_name, d.customer_type
HAVING COUNT(s.sub_id) > 1
ORDER BY subscription_count DESC, d.driver_id ASC;
```

---

### T4 — Preserved Swap & Payment History

Verify that customer, vehicle, swap, and payment records remain intact even after a temporary subscription expires.

```sql
SELECT
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    d.customer_type,
    COUNT(DISTINCT sw.swap_id) AS total_swaps,
    COALESCE(SUM(p.amount) FILTER (WHERE p.status = 'SUCCESS'), 0) AS total_paid_bdt
FROM driver AS d
LEFT JOIN swap AS sw
    ON d.driver_id = sw.driver_id
LEFT JOIN subscription AS sb
    ON d.driver_id = sb.driver_id
LEFT JOIN payment AS p
    ON p.swap_id = sw.swap_id OR p.sub_id = sb.sub_id
WHERE d.customer_type = 'TEMPORARY'
GROUP BY d.driver_id, d.first_name, d.last_name, d.customer_type
ORDER BY d.driver_id ASC;
```
