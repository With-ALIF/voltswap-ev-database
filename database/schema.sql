DROP TABLE IF EXISTS payment CASCADE;
DROP TABLE IF EXISTS swap CASCADE;
DROP TABLE IF EXISTS subscription CASCADE;
DROP TABLE IF EXISTS subscription_plan CASCADE;
DROP TABLE IF EXISTS vehicle_assignment CASCADE;
DROP TABLE IF EXISTS vehicle_battery_compatibility CASCADE;
DROP TABLE IF EXISTS e_motorbike CASCADE;
DROP TABLE IF EXISTS e_rickshaw CASCADE;
DROP TABLE IF EXISTS vehicle CASCADE;
DROP TABLE IF EXISTS driver_phone CASCADE;
DROP TABLE IF EXISTS driver CASCADE;
DROP TABLE IF EXISTS telemetry_reading CASCADE;
DROP TABLE IF EXISTS maintenance_ticket CASCADE;
DROP TABLE IF EXISTS tech_certification CASCADE;
DROP TABLE IF EXISTS battery CASCADE;
DROP TABLE IF EXISTS battery_model CASCADE;
DROP TABLE IF EXISTS slot CASCADE;
DROP TABLE IF EXISTS cabinet CASCADE;
DROP TABLE IF EXISTS station_phone CASCADE;
DROP TABLE IF EXISTS station_operator CASCADE;
DROP TABLE IF EXISTS technician CASCADE;
DROP TABLE IF EXISTS employee CASCADE;
DROP TABLE IF EXISTS station CASCADE;
DROP FUNCTION IF EXISTS fn_set_updated_at() CASCADE;

-- ============================================================================
-- 1. STATION & INFRASTRUCTURE CLUSTER
-- ============================================================================

CREATE TABLE station (
    station_id      VARCHAR(12)     PRIMARY KEY,
    name            VARCHAR(100)    NOT NULL,
    road            VARCHAR(120)    NOT NULL,
    area            VARCHAR(80)     NOT NULL,
    city            VARCHAR(60)     NOT NULL,
    latitude        NUMERIC(9,6)    NOT NULL,
    longitude       NUMERIC(9,6)    NOT NULL,
    opening_time    TIME            NOT NULL,
    closing_time    TIME            NOT NULL,
    opening_date    DATE            NOT NULL,
    manager_emp_id  INTEGER         NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at      TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_station_manager UNIQUE (manager_emp_id),
    CONSTRAINT chk_station_latitude  CHECK (latitude BETWEEN -90 AND 90),
    CONSTRAINT chk_station_longitude CHECK (longitude BETWEEN -180 AND 180),
    CONSTRAINT chk_station_hours     CHECK (closing_time <> opening_time)
);

CREATE TABLE station_phone (
    station_id      VARCHAR(12)     NOT NULL,
    phone_no        VARCHAR(20)     NOT NULL,
    CONSTRAINT pk_station_phone PRIMARY KEY (station_id, phone_no),
    CONSTRAINT fk_station_phone_station
        FOREIGN KEY (station_id) REFERENCES station (station_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- Weak Entity of STATION (partial key: cabinet_no)
CREATE TABLE cabinet (
    station_id      VARCHAR(12)     NOT NULL,
    cabinet_no      SMALLINT        NOT NULL,
    install_date    DATE            NOT NULL,
    slot_capacity   SMALLINT        NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_cabinet PRIMARY KEY (station_id, cabinet_no),
    CONSTRAINT chk_cabinet_no_pos       CHECK (cabinet_no > 0),
    CONSTRAINT chk_cabinet_capacity_pos CHECK (slot_capacity > 0),
    CONSTRAINT fk_cabinet_station
        FOREIGN KEY (station_id) REFERENCES station (station_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE slot (
    station_id      VARCHAR(12)     NOT NULL,
    cabinet_no      SMALLINT        NOT NULL,
    slot_no         SMALLINT        NOT NULL,
    CONSTRAINT pk_slot PRIMARY KEY (station_id, cabinet_no, slot_no),
    CONSTRAINT chk_slot_no_pos CHECK (slot_no > 0),
    CONSTRAINT fk_slot_cabinet
        FOREIGN KEY (station_id, cabinet_no) REFERENCES cabinet (station_id, cabinet_no)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ============================================================================
-- 2. STAFF CLUSTER (DISJOINT TOTAL SPECIALIZATION)
-- ============================================================================

CREATE TABLE employee (
    emp_id          INTEGER         PRIMARY KEY,
    full_name       VARCHAR(100)    NOT NULL,
    phone           VARCHAR(20)     NOT NULL,
    hire_date       DATE            NOT NULL,
    employee_type   VARCHAR(20)     NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_employee_phone    UNIQUE (phone),
    CONSTRAINT uq_employee_id_type  UNIQUE (emp_id, employee_type),
    CONSTRAINT chk_employee_type    CHECK (employee_type IN ('TECHNICIAN', 'STATION_OPERATOR'))
);

CREATE TABLE technician (
    emp_id          INTEGER         PRIMARY KEY,
    employee_type   VARCHAR(20)     NOT NULL DEFAULT 'TECHNICIAN',
    cert_level      SMALLINT        NOT NULL,
    CONSTRAINT chk_technician_type  CHECK (employee_type = 'TECHNICIAN'),
    CONSTRAINT chk_technician_level CHECK (cert_level BETWEEN 1 AND 3),
    CONSTRAINT fk_technician_employee
        FOREIGN KEY (emp_id, employee_type) REFERENCES employee (emp_id, employee_type)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE station_operator (
    emp_id          INTEGER         PRIMARY KEY,
    employee_type   VARCHAR(20)     NOT NULL DEFAULT 'STATION_OPERATOR',
    shift           VARCHAR(10)     NOT NULL,
    station_id      VARCHAR(12)     NOT NULL,
    CONSTRAINT uq_operator_emp_station UNIQUE (emp_id, station_id),
    CONSTRAINT chk_operator_type  CHECK (employee_type = 'STATION_OPERATOR'),
    CONSTRAINT chk_operator_shift CHECK (shift IN ('MORNING', 'EVENING', 'NIGHT')),
    CONSTRAINT fk_operator_employee
        FOREIGN KEY (emp_id, employee_type) REFERENCES employee (emp_id, employee_type)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_operator_station
        FOREIGN KEY (station_id) REFERENCES station (station_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);


ALTER TABLE station
    ADD CONSTRAINT fk_station_manager
        FOREIGN KEY (manager_emp_id, station_id)
        REFERENCES station_operator (emp_id, station_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
        DEFERRABLE INITIALLY DEFERRED;

-- ============================================================================
-- 3. BATTERY FLEET, TELEMETRY & MAINTENANCE CLUSTER
-- ============================================================================

CREATE TABLE battery_model (
    model_code          VARCHAR(20)     PRIMARY KEY,
    manufacturer        VARCHAR(80)     NOT NULL,
    chemistry           VARCHAR(10)     NOT NULL,
    nominal_voltage     NUMERIC(5,2)    NOT NULL,
    rated_capacity_kwh  NUMERIC(5,2)    NOT NULL,
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_battery_model_chem CHECK (chemistry IN ('LFP', 'NMC', 'LTO')),
    CONSTRAINT chk_battery_model_volt CHECK (nominal_voltage > 0),
    CONSTRAINT chk_battery_model_kwh  CHECK (rated_capacity_kwh > 0)
);

CREATE TABLE battery (
    serial_no           VARCHAR(20)     PRIMARY KEY,
    model_code          VARCHAR(20)     NOT NULL,
    manufacture_date    DATE            NOT NULL,
    soh_pct             NUMERIC(5,2)    NOT NULL,
    status              VARCHAR(15)     NOT NULL,
    cur_station_id      VARCHAR(12),
    cur_cabinet_no      SMALLINT,
    cur_slot_no         SMALLINT,
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_battery_serial_model UNIQUE (serial_no, model_code),
    CONSTRAINT uq_battery_current_slot UNIQUE (cur_station_id, cur_cabinet_no, cur_slot_no),
    CONSTRAINT chk_battery_soh    CHECK (soh_pct BETWEEN 0 AND 100),
    CONSTRAINT chk_battery_status CHECK (status IN ('IN_SLOT', 'IN_VEHICLE', 'MAINTENANCE', 'RETIRED')),
    CONSTRAINT chk_battery_slot_iff_in_slot CHECK (
        (status = 'IN_SLOT'
            AND cur_station_id IS NOT NULL
            AND cur_cabinet_no IS NOT NULL
            AND cur_slot_no IS NOT NULL)
        OR
        (status <> 'IN_SLOT'
            AND cur_station_id IS NULL
            AND cur_cabinet_no IS NULL
            AND cur_slot_no IS NULL)
    ),
    CONSTRAINT fk_battery_model
        FOREIGN KEY (model_code) REFERENCES battery_model (model_code)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_battery_current_slot
        FOREIGN KEY (cur_station_id, cur_cabinet_no, cur_slot_no)
        REFERENCES slot (station_id, cabinet_no, slot_no)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- Weak Entity of BATTERY
CREATE TABLE telemetry_reading (
    battery_serial  VARCHAR(20)     NOT NULL,
    reading_time    TIMESTAMPTZ     NOT NULL,
    voltage         NUMERIC(6,2)    NOT NULL,
    temp_c          NUMERIC(5,2)    NOT NULL,
    soc_pct         NUMERIC(5,2)    NOT NULL,
    CONSTRAINT pk_telemetry_reading PRIMARY KEY (battery_serial, reading_time),
    CONSTRAINT chk_telemetry_voltage CHECK (voltage > 0),
    CONSTRAINT chk_telemetry_soc     CHECK (soc_pct BETWEEN 0 AND 100),
    CONSTRAINT fk_telemetry_battery
        FOREIGN KEY (battery_serial) REFERENCES battery (serial_no)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE tech_certification (
    emp_id          INTEGER         NOT NULL,
    model_code      VARCHAR(20)     NOT NULL,
    certified_date  DATE            NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT pk_tech_certification PRIMARY KEY (emp_id, model_code),
    CONSTRAINT fk_tech_cert_technician
        FOREIGN KEY (emp_id) REFERENCES technician (emp_id)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_tech_cert_model
        FOREIGN KEY (model_code) REFERENCES battery_model (model_code)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE maintenance_ticket (
    ticket_no           INTEGER         GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    battery_serial      VARCHAR(20)     NOT NULL,
    model_code          VARCHAR(20)     NOT NULL,
    tech_emp_id         INTEGER         NOT NULL,
    opened_date         DATE            NOT NULL,
    closed_date         DATE,
    fault_description   TEXT            NOT NULL,
    repair_cost         NUMERIC(10,2),
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_ticket_dates CHECK (closed_date IS NULL OR closed_date >= opened_date),
    CONSTRAINT chk_ticket_cost  CHECK (repair_cost IS NULL OR repair_cost >= 0),
    CONSTRAINT fk_ticket_battery_model
        FOREIGN KEY (battery_serial, model_code)
        REFERENCES battery (serial_no, model_code)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_ticket_certified_tech
        FOREIGN KEY (tech_emp_id, model_code)
        REFERENCES tech_certification (emp_id, model_code)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ============================================================================
-- 4. VEHICLES & COMPATIBILITY CLUSTER (DISJOINT TOTAL SPECIALIZATION)
-- ============================================================================

CREATE TABLE vehicle (
    registration_no VARCHAR(25)     PRIMARY KEY,
    make            VARCHAR(60)     NOT NULL,
    model_year      SMALLINT        NOT NULL,
    vehicle_type    VARCHAR(15)     NOT NULL,
    created_at      TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_vehicle_reg_type  UNIQUE (registration_no, vehicle_type),
    CONSTRAINT chk_vehicle_year     CHECK (model_year BETWEEN 2000 AND 2035),
    CONSTRAINT chk_vehicle_type     CHECK (vehicle_type IN ('E_RICKSHAW', 'E_MOTORBIKE'))
);

CREATE TABLE e_rickshaw (
    registration_no     VARCHAR(25) PRIMARY KEY,
    vehicle_type        VARCHAR(15) NOT NULL DEFAULT 'E_RICKSHAW',
    passenger_capacity  SMALLINT    NOT NULL,
    route_permit_no     VARCHAR(30) NOT NULL,
    CONSTRAINT uq_rickshaw_permit   UNIQUE (route_permit_no),
    CONSTRAINT chk_rickshaw_type    CHECK (vehicle_type = 'E_RICKSHAW'),
    CONSTRAINT chk_rickshaw_cap     CHECK (passenger_capacity > 0),
    CONSTRAINT fk_rickshaw_vehicle
        FOREIGN KEY (registration_no, vehicle_type)
        REFERENCES vehicle (registration_no, vehicle_type)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE e_motorbike (
    registration_no VARCHAR(25)     PRIMARY KEY,
    vehicle_type    VARCHAR(15)     NOT NULL DEFAULT 'E_MOTORBIKE',
    top_speed_kmh   SMALLINT        NOT NULL,
    is_delivery     BOOLEAN         NOT NULL DEFAULT FALSE,
    CONSTRAINT chk_motorbike_type   CHECK (vehicle_type = 'E_MOTORBIKE'),
    CONSTRAINT chk_motorbike_speed  CHECK (top_speed_kmh > 0),
    CONSTRAINT fk_motorbike_vehicle
        FOREIGN KEY (registration_no, vehicle_type)
        REFERENCES vehicle (registration_no, vehicle_type)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE vehicle_battery_compatibility (
    registration_no VARCHAR(25)     NOT NULL,
    model_code      VARCHAR(20)     NOT NULL,
    CONSTRAINT pk_vehicle_battery_compat PRIMARY KEY (registration_no, model_code),
    CONSTRAINT fk_compat_vehicle
        FOREIGN KEY (registration_no) REFERENCES vehicle (registration_no)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_compat_model
        FOREIGN KEY (model_code) REFERENCES battery_model (model_code)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ============================================================================
-- 5. DRIVERS, ASSIGNMENTS, SUBSCRIPTIONS, SWAPS & PAYMENTS CLUSTER
-- ============================================================================

CREATE TABLE driver (
    driver_id           INTEGER         PRIMARY KEY,
    first_name          VARCHAR(50)     NOT NULL,
    last_name           VARCHAR(50)     NOT NULL,
    dob                 DATE            NOT NULL,
    join_date           DATE            NOT NULL,
    mobile_wallet_no    VARCHAR(20)     NOT NULL,
    customer_type       VARCHAR(15)     NOT NULL DEFAULT 'PERMANENT',
    referred_by         INTEGER,
    created_at          TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at          TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_driver_wallet UNIQUE (mobile_wallet_no),
    CONSTRAINT chk_driver_customer_type CHECK (customer_type IN ('PERMANENT', 'TEMPORARY')),
    CONSTRAINT chk_driver_no_self_ref CHECK (referred_by IS NULL OR referred_by <> driver_id),
    CONSTRAINT fk_driver_referrer
        FOREIGN KEY (referred_by) REFERENCES driver (driver_id)
        ON DELETE SET NULL ON UPDATE CASCADE
);

CREATE TABLE driver_phone (
    driver_id   INTEGER         NOT NULL,
    phone_no    VARCHAR(20)     NOT NULL,
    CONSTRAINT pk_driver_phone PRIMARY KEY (driver_id, phone_no),
    CONSTRAINT fk_driver_phone_driver
        FOREIGN KEY (driver_id) REFERENCES driver (driver_id)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE vehicle_assignment (
    assignment_id   BIGINT          GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    driver_id       INTEGER         NOT NULL,
    registration_no VARCHAR(25)     NOT NULL,
    start_date      DATE            NOT NULL,
    end_date        DATE,
    CONSTRAINT uq_vehicle_assignment_key UNIQUE (driver_id, registration_no, start_date),
    CONSTRAINT fk_assign_driver
        FOREIGN KEY (driver_id) REFERENCES driver (driver_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_assign_vehicle
        FOREIGN KEY (registration_no) REFERENCES vehicle (registration_no)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

CREATE TABLE subscription_plan (
    plan_code       VARCHAR(15)     PRIMARY KEY,
    plan_name       VARCHAR(60)     NOT NULL,
    monthly_fee     NUMERIC(10,2)   NOT NULL,
    included_swaps  INTEGER,
    extra_swap_fee  NUMERIC(10,2)   NOT NULL DEFAULT 0,
    duration_days   SMALLINT,
    CONSTRAINT uq_plan_name           UNIQUE (plan_name),
    CONSTRAINT chk_plan_monthly_fee   CHECK (monthly_fee >= 0),
    CONSTRAINT chk_plan_swaps         CHECK (included_swaps IS NULL OR included_swaps >= 0),
    CONSTRAINT chk_plan_extra_fee     CHECK (extra_swap_fee >= 0),
    CONSTRAINT chk_plan_duration_days CHECK (duration_days IS NULL OR duration_days > 0)
);

CREATE TABLE subscription (
    sub_id      BIGINT          GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    driver_id   INTEGER         NOT NULL,
    plan_code   VARCHAR(15)     NOT NULL,
    start_date  DATE            NOT NULL,
    end_date    DATE,
    created_at  TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_subscription_dates CHECK (end_date IS NULL OR end_date > start_date),
    CONSTRAINT fk_subscription_driver
        FOREIGN KEY (driver_id) REFERENCES driver (driver_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_subscription_plan
        FOREIGN KEY (plan_code) REFERENCES subscription_plan (plan_code)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- P4.6: At most one active subscription (end_date IS NULL) per driver
CREATE UNIQUE INDEX uq_one_active_subscription_per_driver
    ON subscription (driver_id)
    WHERE end_date IS NULL;

-- P4.7: Dual role-named FKs to BATTERY + issued slot reference
CREATE TABLE swap (
    swap_id                 BIGINT          GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    swap_time               TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    station_id              VARCHAR(12)     NOT NULL,
    driver_id               INTEGER         NOT NULL,
    registration_no         VARCHAR(25)     NOT NULL,
    returned_battery_serial VARCHAR(20)     NOT NULL,
    returned_charge_pct     NUMERIC(5,2)    NOT NULL,
    issued_battery_serial   VARCHAR(20)     NOT NULL,
    issued_cabinet_no       SMALLINT        NOT NULL,
    issued_slot_no          SMALLINT        NOT NULL,
    CONSTRAINT chk_swap_returned_charge CHECK (returned_charge_pct BETWEEN 0 AND 100),
    CONSTRAINT chk_swap_distinct_batteries CHECK (returned_battery_serial <> issued_battery_serial),
    CONSTRAINT fk_swap_station
        FOREIGN KEY (station_id) REFERENCES station (station_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_swap_driver
        FOREIGN KEY (driver_id) REFERENCES driver (driver_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_swap_vehicle
        FOREIGN KEY (registration_no) REFERENCES vehicle (registration_no)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_swap_returned_battery
        FOREIGN KEY (returned_battery_serial) REFERENCES battery (serial_no)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_swap_issued_battery
        FOREIGN KEY (issued_battery_serial) REFERENCES battery (serial_no)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_swap_issued_slot
        FOREIGN KEY (station_id, issued_cabinet_no, issued_slot_no)
        REFERENCES slot (station_id, cabinet_no, slot_no)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- P4.8: Exclusive arc payment (either swap_id or sub_id, never both, never neither)
CREATE TABLE payment (
    payment_id  BIGINT          GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    amount      NUMERIC(10,2)   NOT NULL,
    paid_at     TIMESTAMPTZ     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    method      VARCHAR(10)     NOT NULL,
    status      VARCHAR(12)     NOT NULL,
    swap_id     BIGINT,
    sub_id      BIGINT,
    CONSTRAINT uq_payment_swap_id   UNIQUE (swap_id),
    CONSTRAINT chk_payment_amount   CHECK (amount > 0),
    CONSTRAINT chk_payment_status   CHECK (status IN ('PENDING', 'SUCCESS', 'FAILED')),
    CONSTRAINT chk_payment_exclusive_arc CHECK (
        (swap_id IS NOT NULL AND sub_id IS NULL)
        OR
        (swap_id IS NULL AND sub_id IS NOT NULL)
    ),
    CONSTRAINT fk_payment_swap
        FOREIGN KEY (swap_id) REFERENCES swap (swap_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_payment_subscription
        FOREIGN KEY (sub_id) REFERENCES subscription (sub_id)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- ============================================================================
-- 6. PHASE 4.2 ALTER TABLE TASKS (P4.12 - P4.15)
-- ============================================================================

-- P4.12: VEHICLE_ASSIGNMENT end_date is NULL or strictly later than start_date
ALTER TABLE vehicle_assignment
    ADD CONSTRAINT chk_vehicle_assignment_dates
        CHECK (end_date IS NULL OR end_date > start_date);

-- P4.13: PAYMENT.status DEFAULT 'PENDING' and method restricted to BKASH/NAGAD/CARD/CASH
ALTER TABLE payment
    ALTER COLUMN status SET DEFAULT 'PENDING';

ALTER TABLE payment
    ADD CONSTRAINT chk_payment_method
        CHECK (method IN ('BKASH', 'NAGAD', 'CARD', 'CASH'));

-- P4.14: Add bms_firmware column to BATTERY
ALTER TABLE battery
    ADD COLUMN bms_firmware VARCHAR(12) NOT NULL DEFAULT 'v1.0.0';

-- P4.15: Telemetry temperature range [-20, 90] and driver >= 18 years old at join_date
ALTER TABLE telemetry_reading
    ADD CONSTRAINT chk_telemetry_temp_range
        CHECK (temp_c BETWEEN -20 AND 90);

ALTER TABLE driver
    ADD CONSTRAINT chk_driver_min_age_at_join
        CHECK (join_date >= (dob + INTERVAL '18 years')::date);

-- ============================================================================
-- 7. PERFORMANCE INDEXES
-- ============================================================================

CREATE INDEX idx_station_city               ON station (city);
CREATE INDEX idx_operator_station           ON station_operator (station_id);
CREATE INDEX idx_battery_model              ON battery (model_code);
CREATE INDEX idx_battery_status_soh         ON battery (status, soh_pct);
CREATE INDEX idx_telemetry_time             ON telemetry_reading (reading_time);
CREATE INDEX idx_ticket_open                ON maintenance_ticket (opened_date) WHERE closed_date IS NULL;
CREATE INDEX idx_ticket_tech_model          ON maintenance_ticket (tech_emp_id, model_code);
CREATE INDEX idx_driver_referred_by         ON driver (referred_by);
CREATE INDEX idx_driver_join_date           ON driver (join_date);
CREATE INDEX idx_driver_customer_type       ON driver (customer_type);
CREATE INDEX idx_assign_active_driver       ON vehicle_assignment (driver_id) WHERE end_date IS NULL;
CREATE INDEX idx_assign_vehicle             ON vehicle_assignment (registration_no);
CREATE INDEX idx_subscription_driver_dates  ON subscription (driver_id, start_date, end_date);
CREATE INDEX idx_swap_time                  ON swap (swap_time);
CREATE INDEX idx_swap_station_time          ON swap (station_id, swap_time);
CREATE INDEX idx_swap_driver_time           ON swap (driver_id, swap_time);
CREATE INDEX idx_swap_returned_bat          ON swap (returned_battery_serial);
CREATE INDEX idx_swap_issued_bat            ON swap (issued_battery_serial);
CREATE INDEX idx_payment_status_method      ON payment (status, method);
CREATE INDEX idx_payment_sub_id             ON payment (sub_id) WHERE sub_id IS NOT NULL;
CREATE INDEX idx_payment_paid_at            ON payment (paid_at);

-- ============================================================================
-- 8. AUDIT TIMESTAMP TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at := CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_station_updated_at
    BEFORE UPDATE ON station
    FOR EACH ROW EXECUTE FUNCTION fn_set_updated_at();

CREATE TRIGGER trg_battery_updated_at
    BEFORE UPDATE ON battery
    FOR EACH ROW EXECUTE FUNCTION fn_set_updated_at();

CREATE TRIGGER trg_driver_updated_at
    BEFORE UPDATE ON driver
    FOR EACH ROW EXECUTE FUNCTION fn_set_updated_at();
