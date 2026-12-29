-- Anonymous clickwrap consent records.
-- Captured when the user agrees to the Terms of Service and Privacy Policy.

CREATE TABLE IF NOT EXISTS consent_logs (
    id SERIAL PRIMARY KEY,
    ip_address VARCHAR(255),
    user_agent TEXT,
    terms_agreed BOOLEAN NOT NULL,
    privacy_agreed BOOLEAN NOT NULL,
    terms_version VARCHAR(255) NOT NULL,
    privacy_version VARCHAR(255) NOT NULL,
    consent_timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    age_verified BOOLEAN NOT NULL DEFAULT TRUE,
    platform VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS ix_consent_logs_created_at ON consent_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS ix_consent_logs_terms_version ON consent_logs(terms_version);
CREATE INDEX IF NOT EXISTS ix_consent_logs_privacy_version ON consent_logs(privacy_version);
