-- =============================================================
-- V1 — Initial schema: ledger_entries table
-- Applied by Flyway on first startup.
-- Subsequent startups skip this file (Flyway tracks applied versions
-- in the flyway_schema_history table it manages automatically).
--
-- To switch to a different PostgreSQL instance in the future:
--   1. Point spring.datasource.postgres.jdbc-url to the new host
--   2. Update username / password in application.yml
--   3. Start the app — Flyway recreates the schema automatically
--      on the new instance with no data loss on the old one.
-- =============================================================

CREATE TABLE IF NOT EXISTS ledger_entries (
    id           VARCHAR(255) PRIMARY KEY,
    txn_id       VARCHAR(255)        NOT NULL,
    user_id      VARCHAR(255)        NOT NULL,
    type         VARCHAR(10)         NOT NULL,   -- DEBIT | CREDIT | SYSTEM_INIT
    amount       BIGINT              NOT NULL,
    balance_after BIGINT             NOT NULL,
    created_at   TIMESTAMP WITH TIME ZONE NOT NULL
);

-- Index for the wallet balance lookup:
-- LedgerEntryJpaRepository.findTopByUserIdOrderByCreatedAtDesc()
CREATE INDEX IF NOT EXISTS idx_ledger_user_created
    ON ledger_entries (user_id, created_at DESC);

-- Index for fast per-transaction audit queries
CREATE INDEX IF NOT EXISTS idx_ledger_txn
    ON ledger_entries (txn_id);
