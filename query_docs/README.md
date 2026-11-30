# VoltSwap Dhaka — SQL Query Documentation

সব কুয়েরির বিস্তারিত ডকুমেন্টেশন — বাংলা ও ইংরেজি ব্যাখ্যা, expected row count, এবং সম্পূর্ণ SQL কমান্ড।

---

## Section 1: Retrieval — সাধারণ ডাটা বের করা (A1–A8)

---

### A1 — ঢাকার সব স্টেশন / All Dhaka Stations

**বাংলা:** ঢাকা শহরের সব ব্যাটারি সোয়াপ স্টেশনের নাম, এলাকা এবং খোলার তারিখ বের করো — পুরনো থেকে নতুন ক্রমে। নারায়ণগঞ্জের ST-NRG বাদ যাবে কারণ সেটা ঢাকায় না।

**English:** List every station in Dhaka (name, area, opening_date) sorted oldest-first. ST-NRG in Narayanganj is excluded.

**Expected:** `6 rows`

```sql
SELECT
    name,
    area,
    opening_date
FROM station
WHERE city = 'Dhaka'
ORDER BY opening_date ASC;
```

---

### A2 — দুর্বল ব্যাটারি / Batteries Below 75% SOH

**বাংলা:** যেসব ব্যাটারির State of Health (SOH) ৭৫% এর নিচে, সেগুলো বের করো — সবচেয়ে খারাপটা আগে।

**English:** Find all batteries whose SOH is below 75%, worst first.

**Expected:** `32 rows`

```sql
SELECT
    serial_no,
    model_code,
    soh_pct,
    status
FROM battery
WHERE soh_pct < 75
ORDER BY soh_pct ASC, serial_no ASC;
```

---

### A3 — নাম দিয়ে ড্রাইভার ফিল্টার / Driver Name + Join Date Filter

**বাংলা:** যেসব ড্রাইভারের প্রথম নাম 'S' দিয়ে শুরু অথবা 'a' দিয়ে শেষ, **এবং** ২০২৫ সালের ১ জানুয়ারি বা তার পরে যোগ দিয়েছে — তাদের বের করো।

**English:** Drivers whose first name starts with 'S' or ends with 'a', AND joined on or after 2025-01-01. Parentheses around OR are critical — without them, AND binds tighter.

**Expected:** `10 rows`

```sql
SELECT
    driver_id,
    first_name || ' ' || last_name AS full_name,
    join_date
FROM driver
WHERE (first_name LIKE 'S%' OR first_name LIKE '%a')
  AND join_date >= DATE '2025-01-01'
ORDER BY join_date ASC, driver_id ASC;
```

---

### A4 — ৩০ এর নিচে বয়সী ড্রাইভার / Drivers Younger Than 30

**বাংলা:** ২০২৬-১১-৩০ তারিখে যাদের বয়স ৩০ এর কম — বের করো। বয়স ডাটাবেসে সেভ করা হয় না, `dob` থেকে `AGE()` ফাংশন দিয়ে হিসাব হয় (derived attribute)।

**English:** Drivers younger than 30 on snapshot date 2026-11-30. Age is derived from `dob` using `AGE()` — never stored.

**Expected:** `7 rows`

```sql
SELECT
    driver_id,
    first_name,
    last_name,
    dob,
    EXTRACT(YEAR FROM AGE(DATE '2026-11-30', dob))::INTEGER AS age_years
FROM driver
WHERE EXTRACT(YEAR FROM AGE(DATE '2026-11-30', dob)) < 30
ORDER BY dob DESC, driver_id ASC;
```

---

### A5 — ওপেন মেইন্টেনেন্স টিকেট / Open Maintenance Tickets

**বাংলা:** যেসব মেইন্টেনেন্স টিকেট এখনো বন্ধ হয়নি (`closed_date IS NULL`) — সবচেয়ে পুরনোটা আগে।

**English:** All maintenance tickets that are still open, oldest first.

**Expected:** `7 rows`

```sql
SELECT
    ticket_no,
    battery_serial,
    model_code,
    tech_emp_id,
    opened_date,
    fault_description
FROM maintenance_ticket
WHERE closed_date IS NULL
ORDER BY opened_date ASC, ticket_no ASC;
```

---

### A6 — সন্ধ্যার পিক আওয়ার সোয়াপ / Evening Peak Swaps

**বাংলা:** ১৫ নভেম্বর ২০২৬ সন্ধ্যা ৫টা থেকে রাত ৮টার আগে পর্যন্ত [17:00, 20:00) — কতগুলো সোয়াপ হয়েছে? Half-open range ব্যবহার করা হচ্ছে (>= এবং <)।

**English:** Swaps during the evening peak on 15 Nov 2026, using a half-open interval [17:00, 20:00).

**Expected:** `14 rows`

```sql
SELECT
    swap_id,
    swap_time,
    station_id,
    driver_id,
    registration_no,
    returned_battery_serial,
    issued_battery_serial
FROM swap
WHERE swap_time >= TIMESTAMPTZ '2026-11-15 17:00:00+06'
  AND swap_time <  TIMESTAMPTZ '2026-11-15 20:00:00+06'
ORDER BY swap_time ASC, swap_id ASC;
```

---

### A7 — জাত্রাবাড়ীতে কোন মডেল ইস্যু হয়েছে / Models Issued at Jatrabari

**বাংলা:** জাত্রাবাড়ী স্টেশনে (ST-JTB) আজ পর্যন্ত কোন কোন ব্যাটারি মডেল ইস্যু করা হয়েছে? DISTINCT ব্যবহার করে ইউনিক মডেল বের করো।

**English:** Which distinct battery models have ever been issued at ST-JTB?

**Expected:** `3 rows`

```sql
SELECT DISTINCT
    b.model_code
FROM swap AS s
JOIN battery AS b
    ON s.issued_battery_serial = b.serial_no
WHERE s.station_id = 'ST-JTB'
ORDER BY b.model_code ASC;
```

---

### A8 — সবচেয়ে বেশি চার্জে ফেরত / Top 10 Highest Returned Charge

**বাংলা:** সবচেয়ে বেশি চার্জ নিয়ে ফেরত দেওয়া Top ১০ সোয়াপ — মানে ড্রাইভার তাড়াতাড়ি ব্যাটারি বদলে ফেলেছে, অপচয়মূলক সোয়াপ।

**English:** Top 10 swaps with the highest returned charge — most wasteful early swaps.

**Expected:** `10 rows`

```sql
SELECT
    swap_id,
    swap_time,
    station_id,
    driver_id,
    returned_battery_serial,
    returned_charge_pct
FROM swap
ORDER BY returned_charge_pct DESC, swap_id ASC
LIMIT 10;
```

---

## Section 2: Joins — টেবিল জোড়া লাগানো (B1–B6)

---

### B1 — স্লটে থাকা ব্যাটারি ইনভেন্টরি / Slotted Battery Inventory

**বাংলা:** এই মুহূর্তে কোন কোন ব্যাটারি স্লটে আছে — তাদের মডেল, স্টেশন, ক্যাবিনেট, স্লট নম্বর এবং SOH সহ বের করো। তিনটা টেবিল JOIN করতে হবে (`battery`, `battery_model`, `station`)।

**English:** Every battery currently in a slot with its model info, station name, cabinet/slot position, and SOH.

**Expected:** `66 rows`

```sql
SELECT
    b.serial_no,
    bm.manufacturer,
    bm.chemistry,
    st.name AS station_name,
    b.cur_cabinet_no,
    b.cur_slot_no,
    b.soh_pct
FROM battery AS b
JOIN battery_model AS bm
    ON b.model_code = bm.model_code
JOIN station AS st
    ON b.cur_station_id = st.station_id
WHERE b.status = 'IN_SLOT'
ORDER BY st.name ASC, b.cur_cabinet_no ASC, b.cur_slot_no ASC;
```

---

### B2 — সব ড্রাইভারের রোস্টার / Full Driver Roster (LEFT JOIN)

**বাংলা:** প্রতিটা ড্রাইভারের নাম, বর্তমান গাড়ি, গাড়ির ধরন, এবং বর্তমান সাবস্ক্রিপশন প্ল্যান — `LEFT JOIN` ব্যবহার করা হচ্ছে যাতে যাদের প্ল্যান বা গাড়ি নেই তারাও দেখায় (NULL হিসেবে)। ঠিক ২ জন ড্রাইভারের প্ল্যান NULL।

**English:** One row per driver: name, current vehicle, vehicle type, and active plan name. LEFT JOIN ensures drivers without a plan or vehicle still appear. Exactly 2 drivers have NULL plans.

**Expected:** `36 rows` (2 with NULL plan)

```sql
SELECT
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    va.registration_no AS current_vehicle,
    v.vehicle_type,
    sp.plan_name AS current_plan
FROM driver AS d
LEFT JOIN vehicle_assignment AS va
    ON d.driver_id = va.driver_id
   AND va.end_date IS NULL
LEFT JOIN vehicle AS v
    ON va.registration_no = v.registration_no
LEFT JOIN subscription AS sub
    ON d.driver_id = sub.driver_id
   AND sub.end_date IS NULL
LEFT JOIN subscription_plan AS sp
    ON sub.plan_code = sp.plan_code
ORDER BY d.driver_id ASC;
```

---

### B3 — রেফারেল জোড়া / Referral Self-Join

**বাংলা:** কোন ড্রাইভার কাকে রেফার করেছে — Self-Join দিয়ে একই `driver` টেবিল দুইবার ব্যবহার করে রেফার করা ড্রাইভার ও তার রেফারারের নাম পাশাপাশি দেখাও।

**English:** For every referred driver, show their name next to their referrer's name using a self-join on the `driver` table.

**Expected:** `14 rows`

```sql
SELECT
    ref_d.driver_id AS referred_driver_id,
    ref_d.first_name || ' ' || ref_d.last_name AS referred_driver,
    mgr_d.driver_id AS referrer_id,
    mgr_d.first_name || ' ' || mgr_d.last_name AS referred_by_name
FROM driver AS ref_d
JOIN driver AS mgr_d
    ON ref_d.referred_by = mgr_d.driver_id
ORDER BY ref_d.driver_id ASC;
```

---

### B4 — ভিন্ন মডেলের সোয়াপ / Cross-Model Swaps (Dual-Role Join)

**বাংলা:** যেসব সোয়াপে ফেরত দেওয়া ব্যাটারি আর ইস্যু করা ব্যাটারির মডেল আলাদা — `battery` টেবিল দুইবার JOIN হচ্ছে দুটো আলাদা ভূমিকায় (returned ও issued)। প্রথম ২০টা দেখাও।

**English:** Swaps where the returned and issued batteries are different models. The `battery` table is joined twice in two different roles. Shows first 20 rows.

**Expected:** `1,280 rows` (top 20 shown)

```sql
SELECT
    s.swap_id,
    s.swap_time,
    s.registration_no,
    s.returned_battery_serial,
    b_ret.model_code AS returned_model,
    s.issued_battery_serial,
    b_iss.model_code AS issued_model
FROM swap AS s
JOIN battery AS b_ret
    ON s.returned_battery_serial = b_ret.serial_no
JOIN battery AS b_iss
    ON s.issued_battery_serial = b_iss.serial_no
WHERE b_ret.model_code <> b_iss.model_code
ORDER BY s.swap_id ASC
LIMIT 20;
```

---

### B5a — অব্যবহৃত ব্যাটারি মডেল / Unused Battery Models (Anti-Join)

**বাংলা:** কোন ব্যাটারি মডেলের একটাও ব্যাটারি নেই? `LEFT JOIN ... WHERE IS NULL` দিয়ে Anti-Join করো। LTO-72Z নতুন মডেল, এখনো কোনো ব্যাটারি আসেনি।

**English:** Battery models that have zero batteries. Uses LEFT JOIN anti-join pattern.

**Expected:** `1 row` (LTO-72Z)

```sql
SELECT
    bm.model_code,
    bm.manufacturer,
    bm.chemistry
FROM battery_model AS bm
LEFT JOIN battery AS b
    ON bm.model_code = b.model_code
WHERE b.serial_no IS NULL;
```

---

### B5b — নিষ্ক্রিয় টেকনিশিয়ান / Idle Technicians (Anti-Join)

**বাংলা:** কোন টেকনিশিয়ান এখন পর্যন্ত একটাও মেইন্টেনেন্স টিকেট হ্যান্ডেল করেনি? টেকনিশিয়ান ১০৬ (Sadia Afrin) নতুন যোগ দিয়েছে, তার কোনো টিকেট নেই।

**English:** Technicians who have never handled a maintenance ticket. Technician 106 is newly hired.

**Expected:** `1 row` (emp_id 106)

```sql
SELECT
    t.emp_id,
    e.full_name,
    t.cert_level
FROM technician AS t
JOIN employee AS e
    ON t.emp_id = e.emp_id
LEFT JOIN maintenance_ticket AS mt
    ON t.emp_id = mt.tech_emp_id
WHERE mt.ticket_no IS NULL;
```

---

### B6 — স্টেশন ম্যানেজার ও অপারেটর সংখ্যা / Station Manager & Roster

**বাংলা:** প্রতিটা স্টেশনের নাম, ম্যানেজারের নাম ও শিফট, এবং সেই স্টেশনে মোট কতজন অপারেটর কাজ করে — GROUP BY দিয়ে গণনা করো।

**English:** Every station with its manager name, manager's shift, and total operator roster count.

**Expected:** `7 rows`

```sql
SELECT
    st.station_id,
    st.name AS station_name,
    mgr_emp.full_name AS manager_name,
    mgr_op.shift AS manager_shift,
    COUNT(roster.emp_id) AS operators_on_roster
FROM station AS st
JOIN station_operator AS mgr_op
    ON st.manager_emp_id = mgr_op.emp_id
JOIN employee AS mgr_emp
    ON mgr_op.emp_id = mgr_emp.emp_id
JOIN station_operator AS roster
    ON st.station_id = roster.station_id
GROUP BY st.station_id, st.name, mgr_emp.full_name, mgr_op.shift
ORDER BY st.station_id ASC;
```

---

## Section 3: Aggregation — গ্রুপিং ও গণনা (C1–C9)

---

### C1 — স্টেশন × মাস অনুযায়ী সোয়াপ সংখ্যা / Swaps Per Station Per Month

**বাংলা:** প্রতিটা স্টেশনে প্রতি মাসে কতগুলো সোয়াপ হয়েছে — `GROUP BY` ও `TO_CHAR` দিয়ে YYYY-MM ফর্ম্যাটে মাস বের করো। ST-NRG নতুন, তার ০টা সোয়াপ।

**English:** Swap volumes grouped by station and month (YYYY-MM format).

**Expected:** `18 rows`

```sql
SELECT
    st.station_id,
    st.name AS station_name,
    TO_CHAR(sw.swap_time AT TIME ZONE 'Asia/Dhaka', 'YYYY-MM') AS swap_month,
    COUNT(*) AS total_swaps
FROM swap AS sw
JOIN station AS st
    ON sw.station_id = st.station_id
GROUP BY st.station_id, st.name, TO_CHAR(sw.swap_time AT TIME ZONE 'Asia/Dhaka', 'YYYY-MM')
ORDER BY swap_month ASC, total_swaps DESC, st.station_id ASC;
```

---

### C2 — গাড়ির ধরন অনুযায়ী চার্জ পরিসংখ্যান / Charge Stats by Vehicle Type

**বাংলা:** E_RICKSHAW এবং E_MOTORBIKE — দুই ধরনের গাড়িতে সোয়াপ সংখ্যা, গড়/সর্বনিম্ন/সর্বোচ্চ ফেরত চার্জ কত?

**English:** Swap count with avg, min, max returned charge % grouped by vehicle type.

**Expected:** `2 rows`

```sql
SELECT
    v.vehicle_type,
    COUNT(*) AS swap_count,
    ROUND(AVG(sw.returned_charge_pct), 2) AS avg_returned_charge_pct,
    MIN(sw.returned_charge_pct) AS min_returned_charge_pct,
    MAX(sw.returned_charge_pct) AS max_returned_charge_pct
FROM swap AS sw
JOIN vehicle AS v
    ON sw.registration_no = v.registration_no
GROUP BY v.vehicle_type
ORDER BY v.vehicle_type ASC;
```

---

### C3 — অক্টোবরের ব্যস্ত ড্রাইভার / High-Frequency October Drivers

**বাংলা:** অক্টোবর ২০২৬ এ কোন কোন ড্রাইভার ৫০টার বেশি সোয়াপ করেছে? `HAVING COUNT(*) > 50` দিয়ে ফিল্টার করো।

**English:** Drivers with more than 50 swaps in October 2026, busiest first.

**Expected:** `8 rows`

```sql
SELECT
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    COUNT(*) AS oct_swaps
FROM swap AS sw
JOIN driver AS d
    ON sw.driver_id = d.driver_id
WHERE sw.swap_time >= TIMESTAMPTZ '2026-10-01 00:00:00+06'
  AND sw.swap_time <  TIMESTAMPTZ '2026-11-01 00:00:00+06'
GROUP BY d.driver_id, d.first_name, d.last_name
HAVING COUNT(*) > 50
ORDER BY oct_swaps DESC, d.driver_id ASC;
```

---

### C4 — পেমেন্ট মেথড অনুযায়ী রেভিনিউ / Revenue by Payment Method

**বাংলা:** বিকাশ, নগদ, কার্ড, ক্যাশ — কোন মেথডে কত টাকা আয় হয়েছে এবং মোট আয়ের কত % ভাগ? Window function (`OVER()`) ব্যবহার করা হচ্ছে।

**English:** Successful revenue and % share by payment method. Uses window functions for percentage calculation.

**Expected:** `4 rows` (sum = 100%)

```sql
SELECT
    method,
    COUNT(*) AS successful_tx_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS tx_share_pct,
    SUM(amount) AS total_revenue_bdt,
    ROUND(100.0 * SUM(amount) / SUM(SUM(amount)) OVER (), 2) AS revenue_share_pct
FROM payment
WHERE status = 'SUCCESS'
GROUP BY method
ORDER BY total_revenue_bdt DESC;
```

---

### C5 — নভেম্বরে জনপ্রিয় স্টেশন / November Popular Stations

**বাংলা:** নভেম্বর ২০২৬ এ কোন কোন স্টেশন কমপক্ষে ২২ জন আলাদা ড্রাইভারকে সার্ভ করেছে? `COUNT(DISTINCT)` ব্যবহার হচ্ছে।

**English:** November 2026 stations serving >= 22 distinct drivers, with total swaps and swaps-per-driver ratio.

**Expected:** `4 rows`

```sql
SELECT
    st.station_id,
    st.name AS station_name,
    COUNT(DISTINCT sw.driver_id) AS distinct_drivers,
    COUNT(*) AS total_swaps,
    ROUND(COUNT(*)::NUMERIC / COUNT(DISTINCT sw.driver_id), 2) AS swaps_per_driver
FROM swap AS sw
JOIN station AS st
    ON sw.station_id = st.station_id
WHERE sw.swap_time >= TIMESTAMPTZ '2026-11-01 00:00:00+06'
  AND sw.swap_time <  TIMESTAMPTZ '2026-12-01 00:00:00+06'
GROUP BY st.station_id, st.name
HAVING COUNT(DISTINCT sw.driver_id) >= 22
ORDER BY distinct_drivers DESC, total_swaps DESC;
```

---

### C6 — থার্মাল এলার্ট / Thermal Alert (>50°C)

**বাংলা:** কোন কোন ব্যাটারির সর্বোচ্চ তাপমাত্রা ৫০°C ছাড়িয়ে গেছে? `FILTER (WHERE ...)` clause দিয়ে ৪৫°C এর উপরে কতগুলো reading আছে সেটাও গোনা হচ্ছে।

**English:** Batteries whose max temperature exceeded 50°C, with count of readings above 45°C. Uses PostgreSQL `FILTER` clause.

**Expected:** `3 rows`

```sql
SELECT
    battery_serial,
    MAX(temp_c) AS max_temp_c,
    COUNT(*) FILTER (WHERE temp_c > 45) AS readings_above_45c
FROM telemetry_reading
GROUP BY battery_serial
HAVING MAX(temp_c) > 50
ORDER BY max_temp_c DESC, battery_serial ASC;
```

---

### C7 — মডেল অনুযায়ী গড় SOH / Average SOH Per Model

**বাংলা:** RETIRED ছাড়া বাকি ব্যাটারিগুলোর মডেল অনুযায়ী গড় SOH, সংখ্যা এবং সবচেয়ে খারাপ SOH — শুধু গড় ৯০% এর নিচে থাকলে দেখাও।

**English:** In-service batteries (not RETIRED): count, avg SOH, worst SOH per model — only models with avg SOH below 90%.

**Expected:** `3 rows`

```sql
SELECT
    model_code,
    COUNT(*) AS in_service_count,
    ROUND(AVG(soh_pct), 2) AS avg_soh_pct,
    MIN(soh_pct) AS worst_soh_pct
FROM battery
WHERE status <> 'RETIRED'
GROUP BY model_code
HAVING AVG(soh_pct) < 90
ORDER BY avg_soh_pct ASC;
```

---

### C8 — পিক সোয়াপ ঘণ্টা / Peak Swap Hours

**বাংলা:** দিনের কোন কোন ঘণ্টায় ৩০০ টার বেশি সোয়াপ হয়েছে? `EXTRACT(HOUR FROM ...)` দিয়ে ঘণ্টা বের করো। সবচেয়ে ব্যস্ত ঘণ্টা সন্ধ্যা ৬টা (18:00)।

**English:** Hours of the day with more than 300 swaps. Busiest hour is 18:00.

**Expected:** `5 rows`

```sql
SELECT
    EXTRACT(HOUR FROM swap_time AT TIME ZONE 'Asia/Dhaka')::INTEGER AS hour_of_day,
    COUNT(*) AS total_swaps
FROM swap
GROUP BY EXTRACT(HOUR FROM swap_time AT TIME ZONE 'Asia/Dhaka')
HAVING COUNT(*) > 300
ORDER BY total_swaps DESC, hour_of_day ASC;
```

---

### C9 — ড্রাইভারের মাসিক খরচ / Monthly Driver Spend

**বাংলা:** প্রতিটা ড্রাইভারের প্রতি মাসে মোট সফল খরচ (সোয়াপ ফি + সাবস্ক্রিপশন ফি মিলিয়ে) — শুধু ৫,০০০ টাকা বা তার বেশি হলে দেখাও। দুটো `LEFT JOIN` ও `COALESCE` ব্যবহার হচ্ছে কারণ payment টেবিলে swap_id অথবা sub_id থাকে (XOR)।

**English:** Monthly successful spend per driver combining swap fees and subscription fees, keeping only driver-months with spend >= 5,000 BDT. Uses dual LEFT JOIN + COALESCE for the exclusive-arc payment model.

**Expected:** `16 rows`

```sql
SELECT
    COALESCE(sw.driver_id, sb.driver_id) AS driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    TO_CHAR(p.paid_at AT TIME ZONE 'Asia/Dhaka', 'YYYY-MM') AS billing_month,
    SUM(p.amount) AS total_spend_bdt
FROM payment AS p
LEFT JOIN swap AS sw
    ON p.swap_id = sw.swap_id
LEFT JOIN subscription AS sb
    ON p.sub_id = sb.sub_id
JOIN driver AS d
    ON d.driver_id = COALESCE(sw.driver_id, sb.driver_id)
WHERE p.status = 'SUCCESS'
GROUP BY COALESCE(sw.driver_id, sb.driver_id), d.first_name, d.last_name,
         TO_CHAR(p.paid_at AT TIME ZONE 'Asia/Dhaka', 'YYYY-MM')
HAVING SUM(p.amount) >= 5000
ORDER BY billing_month ASC, total_spend_bdt DESC, driver_id ASC;
```

---

## Section 4: Management & History — ম্যানেজমেন্ট ও ইতিহাস (M1–M4)

---

### M1 — ব্যাটারির Cycle Count (Derived)

**বাংলা:** প্রতিটা ব্যাটারি কতবার সোয়াপে ফেরত এসেছে সেটা গুনে derived cycle count বের করো। ডাটাবেসে এটা সেভ করা হয় না — প্রতিবার কুয়েরি দিয়ে হিসাব করা হয়। Top ১৫ দেখাও।

**English:** Derived total cycle count per battery — the number of times it was returned in a swap. Never stored; computed at query time.

```sql
SELECT
    b.serial_no,
    b.model_code,
    b.soh_pct,
    COUNT(sw.swap_id) AS derived_cycle_count
FROM battery AS b
LEFT JOIN swap AS sw
    ON b.serial_no = sw.returned_battery_serial
GROUP BY b.serial_no, b.model_code, b.soh_pct
ORDER BY derived_cycle_count DESC, b.serial_no ASC
LIMIT 15;
```

---

### M2 — ব্যাটারি VS-B-00917 এর সম্পূর্ণ ইতিহাস / Full History of VS-B-00917

**বাংলা:** ব্যাটারি `VS-B-00917` কখন কোথায় ফেরত দেওয়া হয়েছে এবং কখন ইস্যু করা হয়েছে — `CASE WHEN` দিয়ে ভূমিকা (RETURNED/ISSUED) নির্ধারণ করো।

**English:** Full swap history of battery VS-B-00917 showing both returned and issued roles using CASE WHEN.

```sql
SELECT
    sw.swap_id,
    sw.swap_time,
    st.name AS station_name,
    d.first_name || ' ' || d.last_name AS driver_name,
    sw.registration_no,
    CASE
        WHEN sw.returned_battery_serial = 'VS-B-00917' THEN 'RETURNED'
        ELSE 'ISSUED'
    END AS battery_role,
    sw.returned_charge_pct
FROM swap AS sw
JOIN station AS st ON sw.station_id = st.station_id
JOIN driver AS d   ON sw.driver_id = d.driver_id
WHERE sw.returned_battery_serial = 'VS-B-00917'
   OR sw.issued_battery_serial   = 'VS-B-00917'
ORDER BY sw.swap_time DESC;
```

---

### M3 — রেফারেল লিডারবোর্ড / Referral Leaderboard

**বাংলা:** কোন ড্রাইভার সবচেয়ে বেশি নতুন ড্রাইভার রেফার করেছে? Self-join + GROUP BY দিয়ে গণনা করো।

**English:** Which drivers referred the most new drivers? Uses self-join with GROUP BY and COUNT.

```sql
SELECT
    r.driver_id,
    r.first_name || ' ' || r.last_name AS referrer_name,
    COUNT(ref.driver_id) AS direct_referrals
FROM driver AS r
JOIN driver AS ref
    ON ref.referred_by = r.driver_id
GROUP BY r.driver_id, r.first_name, r.last_name
ORDER BY direct_referrals DESC, r.driver_id ASC;
```

---

### M4 — নির্দিষ্ট তারিখে কার কী ছিল / Point-in-Time Historical Lookup

**বাংলা:** ২০২৬ সালের ১৫ জুলাই তারিখে কোন ড্রাইভারের কোন গাড়ি ও কোন প্ল্যান ছিল? History table-এ `start_date <= d AND (end_date IS NULL OR d < end_date)` প্যাটার্ন দিয়ে point-in-time lookup করো।

**English:** What plan and vehicle did each driver hold on 2026-07-15? Uses temporal range predicate on history tables.

```sql
SELECT
    d.driver_id,
    d.first_name || ' ' || d.last_name AS driver_name,
    va.registration_no AS vehicle_on_date,
    sub.plan_code AS plan_on_date
FROM driver AS d
LEFT JOIN vehicle_assignment AS va
    ON d.driver_id = va.driver_id
   AND va.start_date <= DATE '2026-07-15'
   AND (va.end_date IS NULL OR DATE '2026-07-15' < va.end_date)
LEFT JOIN subscription AS sub
    ON d.driver_id = sub.driver_id
   AND sub.start_date <= DATE '2026-07-15'
   AND (sub.end_date IS NULL OR DATE '2026-07-15' < sub.end_date)
WHERE va.assignment_id IS NOT NULL OR sub.sub_id IS NOT NULL
ORDER BY d.driver_id ASC;
```

---

## Section 5: DML & Transaction — ডাটা পরিবর্তন ও ট্রানজ্যাকশন

> সব কিছু `BEGIN; ... ROLLBACK;` ব্লকের মধ্যে চলে — তাই ডাটা অক্ষত থাকে, বারবার চালানো যায়।

---

### Example 1 — ওপেন টিকেট বন্ধ করা / Close an Open Ticket (UPDATE)

**বাংলা:** সবচেয়ে পুরনো ওপেন মেইন্টেনেন্স টিকেট বন্ধ করো এবং মেরামত খরচ সেট করো।

**English:** Close the oldest open maintenance ticket and set repair cost.

```sql
BEGIN;

UPDATE maintenance_ticket
SET closed_date = DATE '2026-11-30',
    repair_cost = 950.00
WHERE ticket_no = (
    SELECT ticket_no FROM maintenance_ticket WHERE closed_date IS NULL ORDER BY ticket_no LIMIT 1
);
```

---

### Example 2 — ফার্মওয়্যার আপডেট / BMS Firmware Upgrade (UPDATE)

**বাংলা:** সব LFP-48A মডেলের ব্যাটারির BMS ফার্মওয়্যার v1.2.4 এ আপগ্রেড করো।

**English:** Upgrade BMS firmware on all LFP-48A batteries.

```sql
UPDATE battery
SET bms_firmware = 'v1.2.4'
WHERE model_code = 'LFP-48A';
```

---

### Example 3 — সম্পূর্ণ সোয়াপ ট্রানজ্যাকশন / Atomic Swap Transaction (CTE + INSERT + UPDATE)

**বাংলা:** একটা সম্পূর্ণ ব্যাটারি সোয়াপ ট্রানজ্যাকশন — একটা CTE চেইনে ৪টা কাজ একসাথে হচ্ছে:
1. IN_SLOT থেকে একটা NMC-48X ব্যাটারি ইস্যু করার জন্য বাছাই
2. IN_VEHICLE থেকে একটা NMC-48X ব্যাটারি ফেরত নেওয়ার জন্য বাছাই
3. `swap` টেবিলে নতুন সোয়াপ রেকর্ড ঢোকানো
4. ইস্যু করা ব্যাটারি স্লট থেকে বের করা, ফেরত দেওয়া ব্যাটারি স্লটে বসানো, এবং পেমেন্ট রেকর্ড করা

সব কিছু atomic — হয় পুরোটা হবে, না হলে কিছুই হবে না।

**English:** Complete atomic swap transaction using a CTE chain: pick an IN_SLOT battery to issue, pick an IN_VEHICLE battery to return, record the swap, update both battery locations, and record a bKash payment — all atomically.

```sql
WITH target_issue AS (
    SELECT serial_no, cur_station_id, cur_cabinet_no, cur_slot_no
    FROM battery
    WHERE status = 'IN_SLOT' AND model_code = 'NMC-48X'
    ORDER BY serial_no
    LIMIT 1
),
target_return AS (
    SELECT serial_no
    FROM battery
    WHERE status = 'IN_VEHICLE' AND model_code = 'NMC-48X'
    ORDER BY serial_no
    LIMIT 1
),
new_swap AS (
    INSERT INTO swap (
        swap_time, station_id, driver_id, registration_no,
        returned_battery_serial, returned_charge_pct,
        issued_battery_serial, issued_cabinet_no, issued_slot_no
    )
    SELECT
        TIMESTAMPTZ '2026-11-30 09:45:00+06',
        ti.cur_station_id,
        1035,
        'DM-EV-135',
        tr.serial_no,
        18.50,
        ti.serial_no,
        ti.cur_cabinet_no,
        ti.cur_slot_no
    FROM target_issue ti, target_return tr
    RETURNING swap_id, station_id, issued_cabinet_no, issued_slot_no,
              issued_battery_serial, returned_battery_serial
),
free_issued_slot AS (
    UPDATE battery b
    SET status = 'IN_VEHICLE',
        cur_station_id = NULL,
        cur_cabinet_no = NULL,
        cur_slot_no = NULL
    FROM new_swap ns
    WHERE b.serial_no = ns.issued_battery_serial
    RETURNING b.serial_no
),
dock_returned_battery AS (
    UPDATE battery b
    SET status = 'IN_SLOT',
        cur_station_id = ns.station_id,
        cur_cabinet_no = ns.issued_cabinet_no,
        cur_slot_no = ns.issued_slot_no
    FROM new_swap ns, free_issued_slot fis
    WHERE b.serial_no = ns.returned_battery_serial
    RETURNING b.serial_no
)
INSERT INTO payment (amount, paid_at, method, status, swap_id, sub_id)
SELECT 120.00, TIMESTAMPTZ '2026-11-30 09:45:30+06', 'BKASH', 'SUCCESS', ns.swap_id, NULL
FROM new_swap ns, dock_returned_battery drb;
```

---

### Example 4 — ফোন নম্বর যোগ ও মুছে ফেলা / INSERT + DELETE

**বাংলা:** একটা ড্রাইভারের ফোন নম্বর যোগ করো তারপর সাথে সাথে মুছে দাও — INSERT ও DELETE এর ডেমো।

**English:** Insert a phone number for driver 1035, then immediately delete it — demonstrates INSERT + DELETE.

```sql
INSERT INTO driver_phone (driver_id, phone_no) VALUES (1035, '+8801600009999');
DELETE FROM driver_phone WHERE driver_id = 1035 AND phone_no = '+8801600009999';

ROLLBACK;
```

---

## Section 6: Negative Constraint Tests — ভুল ডাটা ঢোকানোর পরীক্ষা (P4.16)

> এগুলো সব **fail হওয়া উচিত** — PostgreSQL constraint কাজ করছে কিনা সেটা প্রমাণ করে।

---

### P4.16.1 — একই ড্রাইভারের দ্বিতীয় active subscription

**বাংলা:** ড্রাইভার ১০০৪ এর ইতিমধ্যে একটা active subscription আছে — আরেকটা ঢোকালে ব্লক হবে।

**English:** Insert second active subscription for driver 1004 — blocked by partial unique index.

**Blocked by:** `uq_one_active_subscription_per_driver`

```sql
INSERT INTO subscription (driver_id, plan_code, start_date, end_date)
VALUES (1004, 'FLEET', '2026-12-01', NULL);
-- ERROR: duplicate key value violates unique constraint
```

---

### P4.16.2 — Payment তে swap_id ও sub_id দুটোই

**বাংলা:** একটা payment-এ swap_id আর sub_id দুটোই দিলে CHECK constraint ব্লক করবে — payment হয় swap-এর জন্য, নাহয় subscription-এর জন্য (XOR)।

**English:** Insert payment referencing both a swap and a subscription — blocked by exclusive arc CHECK.

**Blocked by:** `chk_payment_exclusive_arc`

```sql
INSERT INTO payment (amount, paid_at, method, status, swap_id, sub_id)
VALUES (500.00, NOW(), 'BKASH', 'SUCCESS', 500001, 1);
-- ERROR: new row violates check constraint "chk_payment_exclusive_arc"
```

---

### P4.16.3 — Uncertified টেকনিশিয়ানকে টিকেট

**বাংলা:** টেকনিশিয়ান ১০৫ শুধু LFP-48A তে সার্টিফাইড — NMC-48X ব্যাটারির (BT00095) টিকেট দিলে composite FK ব্লক করবে।

**English:** Assign NMC-48X ticket to tech 105 who is only certified on LFP-48A — blocked by composite FK.

**Blocked by:** `fk_ticket_certified_tech`

```sql
INSERT INTO maintenance_ticket (battery_serial, model_code, tech_emp_id, opened_date, fault_description)
VALUES ('BT00095', 'NMC-48X', 105, '2026-12-01', 'Test violation');
-- ERROR: insert or update violates foreign key constraint "fk_ticket_certified_tech"
```

---

### P4.16.4 — IN_SLOT স্ট্যাটাস কিন্তু slot NULL

**বাংলা:** ব্যাটারি status 'IN_SLOT' দিলে slot কলামগুলো অবশ্যই non-null হতে হবে — NULL দিলে CHECK constraint ব্লক করবে।

**English:** Insert battery with status IN_SLOT but NULL slot columns — blocked by CHECK.

**Blocked by:** `chk_battery_slot_iff_in_slot`

```sql
INSERT INTO battery (serial_no, model_code, manufacture_date, soh_pct, status,
                     cur_station_id, cur_cabinet_no, cur_slot_no)
VALUES ('BT-TEST', 'LFP-48A', '2026-01-01', 95.0, 'IN_SLOT', NULL, NULL, NULL);
-- ERROR: new row violates check constraint "chk_battery_slot_iff_in_slot"
```

---

### P4.16.5 — একই ব্যাটারি return ও issue

**বাংলা:** একটা সোয়াপে একই ব্যাটারি (BT00005) ফেরত দেওয়া আর ইস্যু করা — CHECK constraint ব্লক করবে।

**English:** Swap returning and issuing the same battery BT00005 — blocked by CHECK.

**Blocked by:** `chk_swap_distinct_batteries`

```sql
INSERT INTO swap (swap_time, station_id, driver_id, registration_no,
                  returned_battery_serial, returned_charge_pct,
                  issued_battery_serial, issued_cabinet_no, issued_slot_no)
VALUES (NOW(), 'ST-JTB', 1001, 'DM-EV-101', 'BT00005', 20.0, 'BT00005', 1, 1);
-- ERROR: new row violates check constraint "chk_swap_distinct_batteries"
```

---

### P4.16.6 — অস্তিত্বহীন cabinet-এ slot

**বাংলা:** ST-DHN স্টেশনে ক্যাবিনেট ৯ নেই — সেখানে slot ঢোকালে FK ব্লক করবে।

**English:** Insert slot into non-existent cabinet 9 at ST-DHN — blocked by FK.

**Blocked by:** `fk_slot_cabinet`

```sql
INSERT INTO slot (station_id, cabinet_no, slot_no)
VALUES ('ST-DHN', 9, 1);
-- ERROR: insert or update violates foreign key constraint "fk_slot_cabinet"
```

---

### P4.16.7 — অপারেটর থাকতে স্টেশন ডিলিট

**বাংলা:** ST-NRG স্টেশনে অপারেটর কাজ করছে — স্টেশন মুছতে গেলে ON DELETE RESTRICT ব্লক করবে।

**English:** Delete station ST-NRG while operators are on its roster — blocked by RESTRICT.

**Blocked by:** `fk_operator_station` (ON DELETE RESTRICT)

```sql
DELETE FROM station WHERE station_id = 'ST-NRG';
-- ERROR: update or delete violates foreign key constraint "fk_operator_station"
```
