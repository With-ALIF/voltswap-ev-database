BEGIN;

-- 1. Add customer_type to driver (default PERMANENT)
ALTER TABLE driver
    ADD COLUMN IF NOT EXISTS customer_type VARCHAR(15) NOT NULL DEFAULT 'PERMANENT';

DO $$
BEGIN
    ALTER TABLE driver
        ADD CONSTRAINT chk_driver_customer_type
            CHECK (customer_type IN ('PERMANENT', 'TEMPORARY'));
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;

CREATE INDEX IF NOT EXISTS idx_driver_customer_type
    ON driver (customer_type);

-- 2. Add duration_days to subscription_plan for short-term passes (1, 2, 3+ days)
ALTER TABLE subscription_plan
    ADD COLUMN IF NOT EXISTS duration_days SMALLINT;

DO $$
BEGIN
    ALTER TABLE subscription_plan
        ADD CONSTRAINT chk_plan_duration_days
            CHECK (duration_days IS NULL OR duration_days > 0);
EXCEPTION
    WHEN duplicate_object THEN NULL;
END $$;

COMMIT;
