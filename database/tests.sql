SET TIME ZONE 'Asia/Dhaka';

BEGIN;

-- P4.16.1: Second active subscription for driver 1004 (partial unique index)
DO $$
BEGIN
    INSERT INTO subscription (driver_id, plan_code, start_date, end_date)
    VALUES (1004, 'FLEET', DATE '2026-12-01', NULL);
    RAISE EXCEPTION 'FAIL [P4.16.1]: Second active subscription was not blocked!';
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'PASS [P4.16.1]: Blocked second active subscription (uq_one_active_subscription_per_driver)';
END $$;



-- P4.16.2: Payment referencing both swap_id and sub_id (exclusive arc CHECK)
DO $$
BEGIN
    INSERT INTO payment (amount, paid_at, method, status, swap_id, sub_id)
    VALUES (500.00, NOW(), 'BKASH', 'SUCCESS', 500001, 1);
    RAISE EXCEPTION 'FAIL [P4.16.2]: Dual swap_id + sub_id payment was not blocked!';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [P4.16.2]: Blocked dual swap_id + sub_id payment (chk_payment_exclusive_arc)';
END $$;



-- P4.16.3: Uncertified technician assigned to NMC-48X battery ticket (composite FK)
DO $$
BEGIN
    INSERT INTO maintenance_ticket (battery_serial, model_code, tech_emp_id, opened_date, fault_description)
    VALUES ('BT00095', 'NMC-48X', 105, DATE '2026-12-01', 'Test uncertified tech');
    RAISE EXCEPTION 'FAIL [P4.16.3]: Uncertified technician assignment was not blocked!';
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS [P4.16.3]: Blocked uncertified technician (fk_ticket_certified_tech)';
END $$;



-- P4.16.4: Battery with status IN_SLOT but NULL slot columns (CHECK)
DO $$
BEGIN
    INSERT INTO battery (serial_no, model_code, manufacture_date, soh_pct, status, cur_station_id, cur_cabinet_no, cur_slot_no)
    VALUES ('BT-TEST', 'LFP-48A', DATE '2026-01-01', 95.0, 'IN_SLOT', NULL, NULL, NULL);
    RAISE EXCEPTION 'FAIL [P4.16.4]: IN_SLOT battery with NULL slot was not blocked!';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [P4.16.4]: Blocked IN_SLOT battery with NULL slot (chk_battery_slot_iff_in_slot)';
END $$;



-- P4.16.5: Swap returning and issuing the same battery (CHECK)
DO $$
BEGIN
    INSERT INTO swap (
        swap_time, station_id, driver_id, registration_no,
        returned_battery_serial, returned_charge_pct,
        issued_battery_serial, issued_cabinet_no, issued_slot_no
    )
    VALUES (NOW(), 'ST-JTB', 1001, 'DM-EV-101', 'BT00005', 20.0, 'BT00005', 1, 1);
    RAISE EXCEPTION 'FAIL [P4.16.5]: Swap with identical returned/issued battery was not blocked!';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [P4.16.5]: Blocked identical returned/issued battery (chk_swap_distinct_batteries)';
END $$;



-- P4.16.6: Slot inserted into non-existent cabinet 9 at ST-DHN (composite FK)
DO $$
BEGIN
    INSERT INTO slot (station_id, cabinet_no, slot_no)
    VALUES ('ST-DHN', 9, 1);
    RAISE EXCEPTION 'FAIL [P4.16.6]: Slot in non-existent cabinet was not blocked!';
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS [P4.16.6]: Blocked slot in non-existent cabinet (fk_slot_cabinet)';
END $$;



-- P4.16.7: Delete station ST-NRG while operators are on its roster (ON DELETE RESTRICT)
DO $$
BEGIN
    DELETE FROM station WHERE station_id = 'ST-NRG';
    RAISE EXCEPTION 'FAIL [P4.16.7]: Deleting station with active operators was not blocked!';
EXCEPTION
    WHEN restrict_violation OR foreign_key_violation THEN
        RAISE NOTICE 'PASS [P4.16.7]: Blocked deleting station with active operators (fk_operator_station RESTRICT)';
END $$;

ROLLBACK;
