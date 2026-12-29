-- v4: Add medical disclaimer acknowledgement to consent logs.
-- Captures the user's explicit agreement that Diagnosis Outpost is not a
-- substitute for professional medical advice, diagnosis, or treatment.

ALTER TABLE consent_logs
    ADD COLUMN IF NOT EXISTS disclaimer_agreed BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS disclaimer_version VARCHAR(255) NOT NULL DEFAULT '';

CREATE INDEX IF NOT EXISTS ix_consent_logs_disclaimer_version
    ON consent_logs(disclaimer_version);
