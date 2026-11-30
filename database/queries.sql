SET TIME ZONE 'Asia/Dhaka';

-- A1: Every station in Dhaka, oldest first (6 rows)
SELECT
    name,
    area,
    opening_date
FROM station
WHERE city = 'Dhaka'
ORDER BY opening_date ASC;

-- A2: Batteries with SOH below 75%, worst first (32 rows)
SELECT
    serial_no,
    model_code,
    soh_pct,
    status
FROM battery
WHERE soh_pct < 75
ORDER BY soh_pct ASC, serial_no ASC;

-- A3: Drivers starting with S or ending with a, joined >= 2025-01-01 (10 rows)
SELECT
    driver_id,
    first_name || ' ' || last_name AS full_name,
    join_date
FROM driver
WHERE (first_name LIKE 'S%' OR first_name LIKE '%a')
  AND join_date >= DATE '2025-01-01'
ORDER BY join_date ASC, driver_id ASC;

-- A4: Drivers younger than 30 on 2026-11-30 (7 rows)
SELECT
    driver_id,
    first_name,
    last_name,
    dob,
    EXTRACT(YEAR FROM AGE(DATE '2026-11-30', dob))::INTEGER AS age_years
FROM driver
WHERE EXTRACT(YEAR FROM AGE(DATE '2026-11-30', dob)) < 30
ORDER BY dob DESC, driver_id ASC;

-- A5: Open maintenance tickets, oldest first (7 rows)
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

-- A6: Evening peak swaps on 2026-11-15 [17:00, 20:00) (14 rows)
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

-- A7: Distinct battery models issued at ST-JTB (3 rows)
SELECT DISTINCT
    b.model_code
FROM swap AS s
JOIN battery AS b
    ON s.issued_battery_serial = b.serial_no
WHERE s.station_id = 'ST-JTB'
ORDER BY b.model_code ASC;

-- A8: Top 10 swaps with highest returned charge % (10 rows)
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

-- B1: Batteries currently IN_SLOT ordered by station, cabinet, slot (66 rows)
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

-- B2: Full driver roster with active vehicle and plan via LEFT JOIN (36 rows)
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

-- B3: Referred driver and referrer pairs via self-join (14 rows)
SELECT
    ref_d.driver_id AS referred_driver_id,
    ref_d.first_name || ' ' || ref_d.last_name AS referred_driver,
    mgr_d.driver_id AS referrer_id,
    mgr_d.first_name || ' ' || mgr_d.last_name AS referred_by_name
FROM driver AS ref_d
JOIN driver AS mgr_d
    ON ref_d.referred_by = mgr_d.driver_id
ORDER BY ref_d.driver_id ASC;

-- B4: Swaps where returned and issued battery models differ (top 20 of 1,280)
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

-- B5(a): Anti-join for battery models with zero batteries (1 row: LTO-72Z)
SELECT
    bm.model_code,
    bm.manufacturer,
    bm.chemistry
FROM battery_model AS bm
LEFT JOIN battery AS b
    ON bm.model_code = b.model_code
WHERE b.serial_no IS NULL;

-- B5(b): Anti-join for technicians with zero tickets (1 row: 106)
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

-- B6: Stations with manager name, shift, and operator roster count (7 rows)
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

-- C1: Swaps per station per month YYYY-MM (18 rows)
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

-- C2: Swap count and returned charge stats by vehicle_type (2 rows)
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

-- C3: Drivers with > 50 swaps in October 2026 (8 rows)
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

-- C4: Successful revenue and % share by payment method (4 rows)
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

-- C5: November 2026 stations serving >= 22 distinct drivers (4 rows)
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

-- C6: Thermal alerts for batteries with max temp > 50 C (3 rows)
SELECT
    battery_serial,
    MAX(temp_c) AS max_temp_c,
    COUNT(*) FILTER (WHERE temp_c > 45) AS readings_above_45c
FROM telemetry_reading
GROUP BY battery_serial
HAVING MAX(temp_c) > 50
ORDER BY max_temp_c DESC, battery_serial ASC;

-- C7: In-service battery models with avg SOH < 90% (3 rows)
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

-- C8: Peak hours with > 300 swaps (5 rows)
SELECT
    EXTRACT(HOUR FROM swap_time AT TIME ZONE 'Asia/Dhaka')::INTEGER AS hour_of_day,
    COUNT(*) AS total_swaps
FROM swap
GROUP BY EXTRACT(HOUR FROM swap_time AT TIME ZONE 'Asia/Dhaka')
HAVING COUNT(*) > 300
ORDER BY total_swaps DESC, hour_of_day ASC;

-- C9: Monthly driver spend >= 5,000 BDT combining swap & sub payments (16 rows)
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

-- M1: Derived total cycle count per battery (top 15)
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

-- M2: Full swap history of battery VS-B-00917 (returned & issued roles)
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

-- M3: Referral leaderboard (most direct referrals)
SELECT
    r.driver_id,
    r.first_name || ' ' || r.last_name AS referrer_name,
    COUNT(ref.driver_id) AS direct_referrals
FROM driver AS r
JOIN driver AS ref
    ON ref.referred_by = r.driver_id
GROUP BY r.driver_id, r.first_name, r.last_name
ORDER BY direct_referrals DESC, r.driver_id ASC;

-- M4: Point-in-time vehicle & plan held by drivers on 2026-07-15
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

BEGIN;

-- Example 1 (UPDATE): Close oldest open maintenance ticket
UPDATE maintenance_ticket
SET closed_date = DATE '2026-11-30',
    repair_cost = 950.00
WHERE ticket_no = (
    SELECT ticket_no FROM maintenance_ticket WHERE closed_date IS NULL ORDER BY ticket_no LIMIT 1
);


-- Example 2 (UPDATE): Upgrade BMS firmware on LFP-48A batteries
UPDATE battery
SET bms_firmware = 'v1.2.4'
WHERE model_code = 'LFP-48A';


-- Example 3 (Atomic Swap): Pick batteries, record swap, move slots, insert payment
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

-- Example 4 (DELETE): Insert and delete temporary driver phone number
INSERT INTO driver_phone (driver_id, phone_no) VALUES (1035, '+8801600009999');
DELETE FROM driver_phone WHERE driver_id = 1035 AND phone_no = '+8801600009999';

ROLLBACK;
