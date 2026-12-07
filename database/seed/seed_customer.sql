BEGIN;

INSERT INTO subscription_plan (plan_code, plan_name, monthly_fee, included_swaps, extra_swap_fee, duration_days) VALUES
    ('PASS_1D', '1-Day Walk-In Pass', 250.00, 3, 100.00, 1),
    ('PASS_2D', '2-Day Walk-In Pass', 450.00, 6, 95.00, 2),
    ('PASS_3D', '3-Day Walk-In Pass', 600.00, 10, 90.00, 3);

INSERT INTO driver (driver_id, first_name, last_name, dob, join_date, mobile_wallet_no, customer_type, referred_by) VALUES
    (1037, 'Kamrul', 'Hasan', '1993-04-12', '2026-08-01', '01700001037', 'PERMANENT', 1001),
    (1038, 'Sajib', 'Miah', '1996-05-10', '2026-11-25', '01700001038', 'TEMPORARY', NULL),
    (1039, 'Rana', 'Babu', '1998-09-18', '2026-12-07', '01700001039', 'TEMPORARY', NULL),
    (1040, 'Noman', 'Chowdhury', '1995-02-22', '2026-12-07', '01700001040', 'TEMPORARY', NULL);

INSERT INTO driver_phone (driver_id, phone_no) VALUES
    (1037, '+8801700001037'),
    (1038, '+8801700001038'),
    (1039, '+8801700001039'),
    (1040, '+8801700001040');

INSERT INTO vehicle (registration_no, make, model_year, vehicle_type) VALUES
    ('DM-EV-201', 'Walton Takyon', 2025, 'E_RICKSHAW'),
    ('DM-EV-202', 'Yadea BD', 2025, 'E_MOTORBIKE'),
    ('DM-EV-203', 'TailG Motors', 2026, 'E_MOTORBIKE'),
    ('DM-EV-204', 'Akij Electric', 2025, 'E_RICKSHAW');

INSERT INTO e_rickshaw (registration_no, passenger_capacity, route_permit_no) VALUES
    ('DM-EV-201', 6, 'RP-DHK-4101'),
    ('DM-EV-204', 4, 'RP-DHK-4102');

INSERT INTO e_motorbike (registration_no, top_speed_kmh, is_delivery) VALUES
    ('DM-EV-202', 75, TRUE),
    ('DM-EV-203', 80, FALSE);

INSERT INTO vehicle_battery_compatibility (registration_no, model_code) VALUES
    ('DM-EV-201', 'LFP-48A'),
    ('DM-EV-201', 'NMC-48X'),
    ('DM-EV-202', 'NMC-48X'),
    ('DM-EV-202', 'LFP-60B'),
    ('DM-EV-203', 'NMC-48X'),
    ('DM-EV-204', 'LFP-48A');

INSERT INTO vehicle_assignment (assignment_id, driver_id, registration_no, start_date, end_date) OVERRIDING SYSTEM VALUE VALUES
    (101, 1037, 'DM-EV-201', '2026-08-01', NULL),
    (102, 1038, 'DM-EV-202', '2026-11-25', '2026-11-27'),
    (103, 1038, 'DM-EV-202', '2026-12-06', NULL),
    (104, 1039, 'DM-EV-203', '2026-12-07', NULL),
    (105, 1040, 'DM-EV-204', '2026-12-15', NULL);

INSERT INTO subscription (sub_id, driver_id, plan_code, start_date, end_date) OVERRIDING SYSTEM VALUE VALUES
    (101, 1037, 'BASIC', '2026-08-01', '2026-10-31'),
    (102, 1037, 'PRO', '2026-11-01', NULL),
    (103, 1038, 'PASS_2D', '2026-11-25', '2026-11-27'),
    (104, 1038, 'PASS_3D', '2026-12-06', '2026-12-09'),
    (105, 1039, 'PASS_1D', '2026-12-07', '2026-12-08'),
    (106, 1040, 'PASS_3D', '2026-12-15', '2026-12-18');

INSERT INTO swap (swap_id, swap_time, station_id, driver_id, registration_no, returned_battery_serial, returned_charge_pct, issued_battery_serial, issued_cabinet_no, issued_slot_no) OVERRIDING SYSTEM VALUE VALUES
    (600001, '2026-11-25T14:20:00+06:00', 'ST-JTB', 1038, 'DM-EV-202', 'BT00066', 16.50, 'BT00002', 1, 5),
    (600002, '2026-12-06T16:10:00+06:00', 'ST-DHN', 1038, 'DM-EV-202', 'BT00067', 21.00, 'BT00012', 1, 2),
    (600003, '2026-12-07T11:30:00+06:00', 'ST-JTB', 1039, 'DM-EV-203', 'BT00065', 14.00, 'BT00001', 1, 4);

INSERT INTO payment (payment_id, amount, paid_at, method, status, swap_id, sub_id) OVERRIDING SYSTEM VALUE VALUES
    (700001, 2500.00, '2026-08-01T09:00:00+06:00', 'BKASH', 'SUCCESS', NULL, 101),
    (700002, 4500.00, '2026-11-01T09:00:00+06:00', 'NAGAD', 'SUCCESS', NULL, 102),
    (700003, 450.00,  '2026-11-25T14:00:00+06:00', 'CASH',  'SUCCESS', NULL, 103),
    (700004, 600.00,  '2026-12-06T15:50:00+06:00', 'BKASH', 'SUCCESS', NULL, 104),
    (700005, 250.00,  '2026-12-07T11:15:00+06:00', 'CASH',  'SUCCESS', NULL, 105),
    (700006, 600.00,  '2026-12-07T12:00:00+06:00', 'CARD',  'PENDING', NULL, 106),
    (700007, 95.00,   '2026-11-25T14:21:00+06:00', 'BKASH', 'SUCCESS', 600001, NULL);

SELECT setval(pg_get_serial_sequence('vehicle_assignment', 'assignment_id'), (SELECT MAX(assignment_id) FROM vehicle_assignment));
SELECT setval(pg_get_serial_sequence('subscription', 'sub_id'), (SELECT MAX(sub_id) FROM subscription));
SELECT setval(pg_get_serial_sequence('swap', 'swap_id'), (SELECT MAX(swap_id) FROM swap));
SELECT setval(pg_get_serial_sequence('payment', 'payment_id'), (SELECT MAX(payment_id) FROM payment));

COMMIT;
