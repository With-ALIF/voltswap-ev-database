# VoltSwap Dhaka — Negative Constraint Testing Guide (`P4.16`)

এই ডকুমেন্টে **PostgreSQL constraint validation**-এর ৭টি নেগেটিভ টেস্টের বাংলা ও ইংরেজি ব্যাখ্যা, কপি-পেস্ট করার জন্য SQL কমান্ড, এবং অটোমেটেড স্ক্রিপ্ট চালানোর নিয়ম দেওয়া হলো।

> নেগেটিভ টেস্টের মূল উদ্দেশ্য হলো **ভুল ডাটা ঢোকানোর চেষ্টা করে দেখা** যে ডাটাবেস সেগুলো ব্লক করছে কিনা। প্রতিটি কমান্ড **ERROR** দিয়ে ব্যর্থ হওয়া মানেই আপনার ডাটাবেস ডিজাইন **PASS** করেছে।

---

## Automated Run (`database/tests.sql`)

সবগুলো ৭টি নেগেটিভ টেস্ট একসাথে অটোমেটিক রান করতে নিচের কমান্ডটি চালান:

```bash
psql -U postgres -d voltswap_dhaka -v ON_ERROR_STOP=1 -f database/tests.sql
```

আউটপুটে প্রতিটি টেস্টের জন্য `NOTICE: PASS [P4.16.x]: ...` দেখাবে এবং শেষে `ROLLBACK` হয়ে ডাটাবেস অক্ষত থাকবে।

---

## Individual Negative Test Commands

### P4.16.1 — একই ড্রাইভারের দ্বিতীয় active subscription

- **বাংলা:** ড্রাইভার `1004`-এর ইতিমধ্যে একটি active (`end_date IS NULL`) সাবস্ক্রিপশন আছে। আরেকটি active সাবস্ক্রিপশন ঢোকানোর চেষ্টা করলে **Partial Unique Index** সেটিকে ব্লক করবে।
- **English:** Inserting a second active (`end_date IS NULL`) subscription for driver `1004` is blocked by the partial unique index.
- **Enforcing Constraint:** `uq_one_active_subscription_per_driver`
- **Expected Error:** `ERROR: duplicate key value violates unique constraint "uq_one_active_subscription_per_driver"`

```sql
INSERT INTO subscription (driver_id, plan_code, start_date, end_date)
VALUES (1004, 'FLEET', DATE '2026-12-01', NULL);
```

---

### P4.16.2 — Payment টেবিলে `swap_id` ও `sub_id` দুটোই দেওয়া

- **বাংলা:** একটি পেমেন্ট হয় কোনো সোয়াপের (`swap_id`) জন্য হবে, নাহয় কোনো সাবস্ক্রিপশনের (`sub_id`) জন্য (Exclusive Arc / XOR)। দুটো কলামই একসাথে দিলে `CHECK` constraint ব্লক করবে।
- **English:** Inserting a payment referencing both `swap_id` and `sub_id` violates the exclusive-arc `CHECK` constraint.
- **Enforcing Constraint:** `chk_payment_exclusive_arc`
- **Expected Error:** `ERROR: new row violates check constraint "chk_payment_exclusive_arc"`

```sql
INSERT INTO payment (amount, paid_at, method, status, swap_id, sub_id)
VALUES (500.00, NOW(), 'BKASH', 'SUCCESS', 500001, 1);
```

---

### P4.16.3 — Uncertified টেকনিশিয়ানকে টিকেট অ্যাসাইন করা

- **বাংলা:** টেকনিশিয়ান `105` শুধুমাত্র `LFP-48A` মডেলের জন্য সার্টিফাইড। তাকে `NMC-48X` মডেলের ব্যাটারি (`BT00095`) এর টিকেট দিলে **Composite Foreign Key** ব্লক করবে (কোনো ট্রিগার ছাড়াই!)।
- **English:** Assigning a `NMC-48X` battery ticket (`BT00095`) to technician `105` (certified only for `LFP-48A`) is blocked declaratively by the composite FK.
- **Enforcing Constraint:** `fk_ticket_certified_tech`
- **Expected Error:** `ERROR: insert or update on table "maintenance_ticket" violates foreign key constraint "fk_ticket_certified_tech"`

```sql
INSERT INTO maintenance_ticket (battery_serial, model_code, tech_emp_id, opened_date, fault_description)
VALUES ('BT00095', 'NMC-48X', 105, DATE '2026-12-01', 'Test uncertified tech');
```

---

### P4.16.4 — `IN_SLOT` স্ট্যাটাস কিন্তু স্লট কলাম `NULL`

- **বাংলা:** ব্যাটারির স্ট্যাটাস `IN_SLOT` হলে অবশ্যই তার `cur_station_id`, `cur_cabinet_no` এবং `cur_slot_no` থাকতে হবে। এগুলো `NULL` রাখলে `CHECK` constraint ব্লক করবে।
- **English:** Inserting a battery with `status = 'IN_SLOT'` and `NULL` slot columns is blocked by the mutual-exclusion `CHECK` constraint.
- **Enforcing Constraint:** `chk_battery_slot_iff_in_slot`
- **Expected Error:** `ERROR: new row violates check constraint "chk_battery_slot_iff_in_slot"`

```sql
INSERT INTO battery (serial_no, model_code, manufacture_date, soh_pct, status, cur_station_id, cur_cabinet_no, cur_slot_no)
VALUES ('BT-TEST', 'LFP-48A', DATE '2026-01-01', 95.0, 'IN_SLOT', NULL, NULL, NULL);
```

---

### P4.16.5 — একই ব্যাটারি ফেরত ও ইস্যু করা

- **বাংলা:** একটি সোয়াপে ড্রাইভার যে ব্যাটারি (`BT00005`) ফেরত দিচ্ছে, সেই একই ব্যাটারিই ইস্যু করা সম্ভব নয়। এমন রেকর্ড ঢোকালে `CHECK` constraint ব্লক করবে।
- **English:** Inserting a swap where `returned_battery_serial` and `issued_battery_serial` are identical (`BT00005`) is blocked by `CHECK`.
- **Enforcing Constraint:** `chk_swap_distinct_batteries`
- **Expected Error:** `ERROR: new row violates check constraint "chk_swap_distinct_batteries"`

```sql
INSERT INTO swap (
    swap_time, station_id, driver_id, registration_no,
    returned_battery_serial, returned_charge_pct,
    issued_battery_serial, issued_cabinet_no, issued_slot_no
)
VALUES (NOW(), 'ST-JTB', 1001, 'DM-EV-101', 'BT00005', 20.0, 'BT00005', 1, 1);
```

---

### P4.16.6 — অস্তিত্বহীন ক্যাবিনেটে স্লট যোগ করা

- **বাংলা:** `ST-DHN` স্টেশনে ক্যাবিনেট নম্বর `9` নেই (শুধু ১ ও ২ আছে)। সেখানে স্লট যোগ করতে গেলে weak-of-weak **Composite Foreign Key** ব্লক করবে।
- **English:** Inserting slot `('ST-DHN', 9, 1)` when cabinet `9` does not exist is blocked by the composite FK to `cabinet`.
- **Enforcing Constraint:** `fk_slot_cabinet`
- **Expected Error:** `ERROR: insert or update on table "slot" violates foreign key constraint "fk_slot_cabinet"`

```sql
INSERT INTO slot (station_id, cabinet_no, slot_no)
VALUES ('ST-DHN', 9, 1);
```

---

### P4.16.7 — অপারেটর থাকা অবস্থায় স্টেশন ডিলিট করা

- **বাংলা:** `ST-NRG` স্টেশনে অপারেটর কাজ করছে। স্টেশনটি ডিলিট করতে গেলে `ON DELETE RESTRICT` ব্লক করবে যাতে কর্মী ও হিস্ট্রি নষ্ট না হয়।
- **English:** Deleting station `ST-NRG` while operators remain assigned to it is blocked by `ON DELETE RESTRICT`.
- **Enforcing Constraint:** `fk_operator_station` (`ON DELETE RESTRICT`)
- **Expected Error:** `ERROR: update or delete on table "station" violates foreign key constraint "fk_operator_station"`

```sql
DELETE FROM station WHERE station_id = 'ST-NRG';
```
