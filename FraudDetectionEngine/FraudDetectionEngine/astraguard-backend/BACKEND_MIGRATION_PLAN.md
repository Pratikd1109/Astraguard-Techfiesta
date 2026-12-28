# AstraGuard Backend → UPI Fraud Detection Platform v1.2
## Backend Developer Migration & Implementation Plan

> **Sources referenced**
> - Current running backend: [BACKEND_DOCS.md](./BACKEND_DOCS.md) (`astraguard-backend`, Spring Boot 3.4.12 · Java 17 · Port 8083)
> - Target architecture: [UPI_Fraud_Detection_Plan-V1.md](./UPI_Fraud_Detection_Plan-V1.md) (Engineering plan v1.2)
> - Note: All proposed latencies, thresholds, and capacities below are planning targets from Plan v1.2 unless marked as existing behavior from `BACKEND_DOCS.md`.

---

## 1. Executive Summary & Architectural Gap Matrix

Your current backend (`astraguard-backend`) is already a working real-time UPI prototype with Spring Boot, PostgreSQL ledger, MongoDB operational store, Redis, Kafka, WebSocket, and an external PaySim ML endpoint. **You do not need a rewrite from scratch** — you need a structured migration across **6 core shifts**:

1. **Fix critical security & correctness bugs** (unauthenticated review endpoints, `"BLOCK"` vs `"BLOCKED"` mismatch, `StatsService` NPE, hardcoded secrets/SMS, blocking `.block()` ML call).
2. **Switch from 1-shot `/transactions/transfer` to a 2-phase flow** (`Assess → Optional Intent/Verify → Atomic Confirm`) with idempotency keys, expiry, and optimistic locking.
3. **Make PostgreSQL the authoritative system of record** using Flyway-managed schemas (`payments`, `profiles`, `ops`, `security`) instead of splitting operational truth across MongoDB + Postgres.
4. **Replace the PaySim blocking ML contract with a versioned, private, evidence-only scorer** (`POST /internal/v1/score`) returning XGBoost + Isolation Forest + optional R-GCN graph + SHAP contributions.
5. **Add reliable async delivery** via the **Transactional Outbox pattern** + idempotent Kafka consumers + **async PII-redacted Jev triage** (strictly off the payment path).
6. **Upgrade operations/security**: RBAC for analyst APIs, authenticated SSE stream (`/v1/ops/events`) with cursor resume, versioned rule engine, and opt-in breach intelligence kept outside scoring.

| Area | Current (`BACKEND_DOCS.md`) | Target (`UPI_Fraud_Detection_Plan-V1.md`) | Change Size |
|---|---|---|---|
| **Runtime** | Spring Boot 3.4.12, Java 17, single process | Spring Boot API + Spring Boot Worker (Java 21 recommended; Java 17 works short-term) + Python scorer | Medium |
| **Primary DB** | MongoDB (`users`, `transactions`, `fraud_explanations`, `fraud_reviews`) + Postgres (`ledger_entries`, `ddl-auto: validate`) | PostgreSQL authoritative (`payments`, `profiles`, `ops`, `security`) managed with **Flyway**; optional Neo4j projection | Large |
| **Money unit** | Mixed (`currentBalance` comment says paise, examples show ₹5,000 / `10000`) | Strict positive **`BIGINT` integer paise** everywhere (`amount_paise`) | Small–Med |
| **Auth / RBAC** | JWT for customer routes; dashboard, review/approve, fraud-entry, `/ml/**`, WS are **public** | RBAC (`CUSTOMER`, `ANALYST`, `ADMIN`), internal service auth for scorer, zero unauthenticated state-mutating routes | High (P0) |
| **Payment flow** | Single `POST /transactions/transfer` (checks rules + ML + settles immediately) | 2-phase: `POST /v1/assessments` → `POST /v1/assessments/{id}/intent` → `POST /v1/payments/{id}/confirm` (with idempotency key, hash check, expiry, atomic row version) | Large |
| **Deterministic rules** | Hardcoded Haversine/device/IP + 2-min micro-tx burst; `"BLOCK"` vs `"BLOCKED"` bug | Versioned, declarative rules (`draft → review → shadow → rollout → active`) + simulator/backtester + rollback | Medium |
| **Risk fusion** | Rule hard-block OR ML `action` overwrites status | Explicit policy layer combining rules + XGBoost + IF anomaly + R-GCN graph; hard overrides tracked separately; never treat missing input as zero | Medium |
| **ML scoring** | `POST http://10.154.231.105:7860/secure_predict` (PaySim features) via `WebClient.block()`; scorer calls back `GET /ml/transactions/{senderToken}` | Private `POST /internal/v1/score` (point-in-time feature vector passed directly; no callback); timeout + circuit breaker; returns component scores, versions, `missing_flags`, reason codes, SHAP | Medium–Large |
| **AI / Jev layer** | External agent writes `fraud_explanations` Mongo collection; unused `DecisionAgentClientService` | Async Kafka worker with PII redaction, strict schema/enum/evidence validation, abstention (`unknown`), and deterministic EN/HI/MR templates | Medium |
| **Redis caching** | `last_txn:<userId>` (10m) + `user:micro_tx:2min:<userId>` | Versioned keys (`profile:v3:*`, `merchant:v2:*`, `velocity:*:5m` ZSET w/ Lua, `graph:v7:*`, `rules:v12`), watermark CAS, jittered TTLs, coalescing, bounded DB fallback | Medium |
| **Kafka delivery** | Direct producer call inside `TransactionService` to `fraud-events`; no DLQ or dedup | **Transactional Outbox** (`payments.outbox`) + relay → `payment.assessed.v1`, `payment.completed.v1`, `case.reviewed.v1` + DLQ + `ops.processed_event` dedup | Medium |
| **Live dashboard feed** | Public STOMP WebSocket `/ws-fraud-monitor` (`/topic/fraud-events`) | Authenticated **SSE** `GET /v1/ops/events` with resume cursor (keep WS temporarily if Vite dashboard depends on it) | Small–Med |
| **Alerting** | `SmsAlertConsumer` sends **every** txn SMS to hardcoded `+918421497761` | Opt-in notification consumer sending only for policy-eligible events to verified user contacts | Small (P0) |
| **Breach intel** | Not present | Separate opt-in `security` module (HIBP v3 email range API, consent/revocation, excluded from scoring in v1) | Small |

---

## 2. P0 — Immediate Bug & Security Fixes (Do First, Before New Features)

These come directly from `BACKEND_DOCS.md` Section 16 and Security Section 4. Ship these as **Sprint 0**:

1. **Fix `"BLOCK"` vs `"BLOCKED"` & `STEP_UP_AUTH` fall-through** (`CompositeRiskEngineService` + `TransactionService`)
   - Currently `if ("BLOCK".equals(composite.getDecision()))` never matches `"BLOCKED"`, and `STEP_UP_AUTH` silently falls through to ML.
   - Replace raw strings with a Java `enum PolicyAction { ALLOW, VERIFY_INTENT, STEP_UP_AUTH, HOLD, BLOCK }`.
2. **Fix `NullPointerException` in `StatsService.getKpis()`**
   - Guard against `t.getRisk() == null` (happens on every rule/micro-tx blocked transaction).
   - Replace full in-memory MongoDB load with DB aggregation queries (or indexed Postgres queries after migration).
3. **Eliminate unauthenticated privileged routes** (`SecurityConfig`)
   - Lock down `POST /transactions/review/**` immediately (require `ROLE_ANALYST` / `ROLE_ADMIN` — today anyone can approve blocked transactions).
   - Lock down `GET /transactions/dashboard/**` and `GET /transactions/fraud-entry/**` to authenticated analysts.
   - Lock down `GET /ml/transactions/**` behind an internal service token (and plan to retire it once `/internal/v1/score` receives features inline).
   - Restrict WebSocket handshake origins (replace `*` with configured allowlist).
4. **Remove hardcoded secrets & hardcoded SMS target**
   - Externalize MongoDB URI, Postgres password, JWT signing secret (use ≥256-bit random key), and Twilio credentials to environment variables / secret manager; **rotate** the exposed demo credentials.
   - Stop `SmsAlertConsumer` from sending every event to `+918421497761`. Gate alerts by severity (`HOLD`/`BLOCK`) and look up verified user contact.
5. **Fix `RiskEngineClientService` blocking call**
   - Replace bare `WebClient.block()` (exhausts Tomcat threads under load) with explicit connect/read/response timeouts (target ≤55 ms scoring budget, tune during prototype), bounded connection pool, and Resilience4j circuit breaker + retry cap (max 1 retry only for idempotent reads; never blind-retry on timeout without budget).
6. **Fix `FeatureAssemblerServiceImpl.mapTransactionType()` unchecked exception**
   - Map unknown `transactionType` to HTTP `400 Bad Request` (`INVALID_TRANSACTION`) instead of propagating `IllegalArgumentException` as HTTP `500`.
7. **Remove dead code**
   - Delete unused `DecisionAgentClientService` and unused MongoDB `LedgerRepository` / `LedgerEntryEntity` after confirming no references remain.
8. **Standardize currency unit**
   - Confirm whether `currentBalance` and `amount` are **rupees or paise** across existing Android/Vite clients. Enforce integer **`paise` (`BIGINT`)** across all new `/v1/**` APIs and DB columns (`amount > 0`).

---

## 3. Data Layer Migration (PostgreSQL + Flyway)

Add **Flyway** to manage forward-only migrations (keep `hibernate.ddl-auto: validate`). Start in **one PostgreSQL 15+ instance** separated into four schemas:

### 3.1 New PostgreSQL Schemas & Tables

| Schema | Table | Key Columns & Constraints | Replaces (MongoDB) |
|---|---|---|---|
| `payments` | `attempt` | `payment_id UUID PK`, `payer_id`, `payee_id`, `amount_paise BIGINT CHECK (>0)`, `currency CHAR(3)`, `state`, `row_version INT`, `event_time TIMESTAMPTZ`, `received_at TIMESTAMPTZ`, `created_at TIMESTAMPTZ` | `transactions` |
| `payments` | `request_key` | `(payer_id, operation, idempotency_key)` UNIQUE, `request_hash VARCHAR(64)`, `response_ref JSONB`, `created_at` | *(new)* |
| `payments` | `assessment` | `assessment_id UUID PK`, `payment_id FK`, `request_hash`, `band`, `action`, `score_index`, `reason_codes TEXT[]`, `template_id`, `rule_version`, `model_digest`, `graph_snapshot_id`, `feature_version`, `feature_available_at`, `missing_flags TEXT[]`, `fallback_flags TEXT[]`, `evidence_snapshot JSONB`, `expires_at TIMESTAMPTZ`, `decided_at TIMESTAMPTZ` | `transactions.risk` *(immutable!)* |
| `payments` | `receipt` | `receipt_id UUID PK`, `payment_id UUID UNIQUE FK`, `assessment_id FK`, `settled_at TIMESTAMPTZ` | *(guarantees single settlement)* |
| `payments` | `outbox` | `event_id UUID PK`, `aggregate_id`, `aggregate_seq BIGINT`, `event_type`, `schema_version`, `payload JSONB`, `trace_id`, `created_at`, `published_at TIMESTAMPTZ NULL` | *(new — replaces direct Kafka send)* |
| `profiles` | `snapshot` | `subject_id`, `subject_type` (`USER`/`MERCHANT`/`ACCOUNT`), `feature_version`, `source_watermark BIGINT`, `aggregates JSONB`, `captured_at` | *(new — rolling digital twin)* |
| `ops` | `case_record` | `case_id UUID PK`, `payment_id FK`, `status`, `priority`, `assignee_id`, `created_at`, `updated_at` | `fraud_reviews` |
| `ops` | `case_note` | `note_id UUID PK`, `case_id FK`, `author_id`, `body TEXT`, `created_at` *(append-only)* | `fraud_reviews.review.note` |
| `ops` | `jev_evaluation` | `eval_id UUID PK`, `case_id FK`, `schema_version`, `model_version`, `redaction_status`, `intent`, `possible_coercion`, `intent_confidence`, `abstained BOOL`, `evidence_ids TEXT[]`, `suggested_template`, `latency_ms INT`, `token_usage JSONB`, `created_at` | `fraud_explanations` |
| `ops` | `label_history` | `label_id UUID PK`, `case_id FK`, `target_entity_type` (`TXN`/`ACCOUNT`), `target_entity_id`, `outcome` (`CONFIRMED_FRAUD`/`CONFIRMED_LEGIT`/`UNRESOLVED`), `reviewer_id`, `provenance`, `event_time`, `confirmed_at` *(append-only)* | *(new — training feedback)* |
| `ops` | `processed_event` | `(consumer_name, event_id)` UNIQUE, `processed_at` | *(new — consumer idempotency)* |
| `ops` | `rule_version` | `rule_id`, `version`, `owner`, `status` (`DRAFT`/`REVIEW`/`SHADOW`/`ROLLOUT`/`ACTIVE`/`RETIRED`), `definition JSONB`, `effective_from`, `effective_to` | *(new — Rule Studio)* |
| `security` | `consent` | `consent_id UUID PK`, `user_id`, `scope`, `consent_version`, `granted_at`, `revoked_at` | *(new)* |
| `security` | `breach_metadata` | `record_id UUID PK`, `user_id`, `breach_source`, `exposure_categories TEXT[]`, `detected_at`, `last_checked_at`, `dismissed_at` *(minimal only — never store passwords or raw full emails)* | *(new)* |

Keep existing `ledger_entries` table unchanged during migration (reference it from `payments.receipt` or keep it as the simulated balance ledger!).

### 3.2 Mandatory Flyway Indexes

```sql
CREATE UNIQUE INDEX uq_request_key ON payments.request_key (payer_id, operation, idempotency_key);
CREATE UNIQUE INDEX uq_receipt_payment ON payments.receipt (payment_id);
CREATE INDEX ix_attempt_history ON payments.attempt (payer_id, created_at DESC);
CREATE INDEX ix_assessment_payment ON payments.assessment (payment_id, decided_at DESC);
CREATE INDEX ix_outbox_pending ON payments.outbox (created_at, event_id) WHERE published_at IS NULL;
CREATE INDEX ix_case_queue ON ops.case_record (status, priority, created_at DESC);
CREATE UNIQUE INDEX uq_consumer_event ON ops.processed_event (consumer_name, event_id);
```

### 3.3 Atomic Confirmation Invariant (Critical!)
In `POST /v1/payments/{id}/confirm`, execute inside **one short PostgreSQL transaction** with **zero network calls** inside the transaction:
1. Verify authenticated payer owns `payment_id`.
2. Verify canonical `request_hash` matches the stored `assessment`.
3. Verify `assessment.expires_at > NOW()`, state allows confirmation (not `HOLD`, not `PENDING`, not `CANCELLED`).
4. Execute conditional update: `UPDATE payments.attempt SET state='COMPLETED', row_version=row_version+1 WHERE payment_id=:id AND row_version=:expected AND state=:allowed`.
5. If 0 rows updated → load canonical current state or return `409 Conflict` (never double-settle!).
6. Insert `payments.receipt`, ledger DEBIT/CREDIT rows, and `payments.outbox` (`payment.completed.v1`) in the **same transaction**.

---

## 4. REST API & Streaming Contract Changes

### 4.1 Mapping Old Endpoints → New `/v1/**` Endpoints

| Existing Endpoint | Action | New Endpoint / Replacement |
|---|---|---|
| `POST /auth/signup`, `login`, `set-pin` | **Keep** (add roles claim to JWT, move `users` to Postgres later, enforce fake PIN only for simulation) | Same paths (add `roles` + optional `installation_id` binding) |
| `POST /transactions/transfer` | **Deprecate** after Android migrates (keep adapter during Sprint 1–2 if needed) | `POST /v1/assessments` → `POST /v1/assessments/{id}/intent` → `POST /v1/payments/{id}/confirm` |
| `POST /transactions/override` | **Replace** (currently lets *customers* self-override `BLOCKED` txns!) | Customer intent goes through `/v1/assessments/{id}/intent`; overrides are **analyst-only** via `POST /v1/ops/cases/{id}/outcomes` |
| `GET /transactions/history` | **Keep / version** | `GET /v1/payments/{id}` (single authoritative recovery) + `GET /v1/payments` |
| *(new)* | **Add** | `POST /v1/payments/{id}/cancel` (atomic cancel vs confirm race protection) |
| *(new)* | **Add** | `POST /v1/payments/{id}/reports` (customer reports unfamiliar txn → unverified case) |
| `GET /transactions/dashboard/**`, `/stats/kpis` | **Secure (`ROLE_ANALYST`) & migrate to SQL** | `/v1/ops/metrics/**` + `GET /v1/ops/cases` |
| `POST /transactions/review/approve` | **Secure immediately & replace** | `POST /v1/ops/cases/{id}/outcomes` (append-only `ops.label_history` with provenance) |
| `GET /transactions/fraud-entry/{txnId}` | **Secure & replace** | `GET /v1/ops/cases/{id}` (returns evidence snapshot, rule/model versions, bounded 1-hop graph context, Jev evaluation) |
| *(new)* | **Add** | `POST /v1/ops/rules/backtests` (Rule Studio shadow replay) |
| `GET /ml/transactions/{senderToken}` | **Secure then retire** | Features passed inline in `POST /internal/v1/score` |
| `WS /ws-fraud-monitor` | **Deprecate after Next.js cutover** | Authenticated SSE `GET /v1/ops/events` (supports `Last-Event-ID` cursor resume) |
| *(new)* | **Add** | `/v1/security/breach-consent` & `/v1/security/breach-status` (opt-in only) |

### 4.2 Idempotency & Customer-Safe Response Rules
- Require `Idempotency-Key` header on `POST /v1/assessments`, `POST /v1/assessments/{id}/intent`, and `POST /v1/payments/{id}/confirm`.
  - Same `(payer_id, operation, key)` + same `request_hash` → return stored prior response.
  - Same key + **different payload** → return **`409 Conflict`**.
- **Never expose raw internal risk scores, model thresholds, or fraud evidence to the customer app.** Customer response shape:

```json
{
  "payment_id": "demo_pay_014",
  "assessment_id": "demo_assess_001",
  "amount_paise": 1500000,
  "currency": "INR",
  "band": "MEDIUM",
  "action": "VERIFY_INTENT",
  "reason_codes": ["NEW_RECIPIENT", "UNUSUAL_AMOUNT"],
  "template_id": "CHECK_RECIPIENT",
  "expires_in_seconds": 90
}
```

### 4.3 Payment State Machine

```text
DRAFT → ASSESSING → READY (Allow)       → CONFIRMING → COMPLETED
                  → WARNING (Verify)    → ASSESSING (intent submitted) | CANCELLED
                  → PENDING (Hold/Down) → COMPLETED (receipt found) | ASSESSING | CANCELLED
```
Editing `amount_paise` or `payee_id` invalidates the previous `assessment_id`.

---

## 5. Risk Engine, Policy & ML Scoring Integration

### 5.1 Layer 1 — Versioned Deterministic Rules
Refactor `CompositeRiskEngineService`, `LocationRiskEvaluatorService`, `DeviceRiskEvaluatorService`, `NetworkRiskEvaluatorService`, and the Redis micro-tx check into a **versioned rule evaluator**:
- Each rule carries: `id`, `owner`, `version`, `scope`, `effective_from/to`, typed conditions (predefined operators only — **no arbitrary SpEL/script execution**), `severity`, `reason_code`, `action`.
- Support loading pinned bundles (`rules:v12`) into local Caffeine cache with immediate rollback.
- Rule families: velocity & beneficiary novelty, personal behavioral deviation (median/MAD), device/session change (distinguish upgrades), merchant cohort comparison, confirmed threat lists (with expiry & appeal path).
- **Refund-scam contradiction rule (immediate, deterministic, works without Jev):** outgoing payment + customer selected `"refund"` → return `VERIFY_INTENT` with `template_id: "OUTGOING_REFUND"` (localized EN/HI/MR message).

### 5.2 Layer 2 — New Private ML Scorer Contract (`POST /internal/v1/score`)
Replace `POST http://10.154.231.105:7860/secure_predict` (PaySim `MlRiskRequest`) with a private authenticated HTTP contract:

**Request (sent by Spring Boot, zero DB locks held):**
```json
{
  "request_id": "uuid",
  "schema_version": "upi-score-v1",
  "decision_cutoff": "2026-12-25T12:00:00Z",
  "model_bundle_pin": "champion-v1",
  "features": {
    "amount_paise": 1500000,
    "is_first_time_recipient": true,
    "tx_count_5m": 1,
    "tx_count_1h": 2,
    "tx_count_24h": 4,
    "payer_median_amt_30d": 120000,
    "payer_mad_amt_30d": 45000,
    "device_age_days": 120,
    "device_changed": false,
    "merchant_cohort_ratio": null,
    "graph_mule_score": 0.14,
    "graph_snapshot_age_sec": 180
  },
  "missing_flags": ["merchant_cohort_ratio"]
}
```

**Response (validated in Spring Boot — finite numbers & `[0, 1]` bounds):**
```json
{
  "request_id": "uuid",
  "schema_version": "upi-score-v1",
  "model_versions": {
    "xgboost": "xgb-upi-v1.0",
    "isolation_forest": "if-upi-v1.0",
    "rgcn": "rgcn-upi-v1.0"
  },
  "components": {
    "xgb_prob": 0.62,
    "anomaly_percentile": 0.84,
    "graph_score": 0.14
  },
  "reason_codes": ["UNUSUAL_AMOUNT", "NEW_RECIPIENT", "HIGH_ANOMALY"],
  "shap_top_contributions": [
    {"feature": "is_first_time_recipient", "value": 1, "shap_value": 0.91, "units": "log_odds"}
  ],
  "shap_base_value": -3.12,
  "missing_flags": ["merchant_cohort_ratio"],
  "fallback_flags": [],
  "latency_ms": 18
}
```

> **Reconciliation with our IEEE-CIS ML pipeline (`Fraud-Detection-Coding/`):**
> The Kaggle IEEE-CIS dataset we are building right now uses anonymized card/transaction schemas (`V1`–`V339`, `C*`, `D*`, `M*`, `id_*`), whereas the live UPI platform uses synthetic UPI behavioral/velocity/graph features. Keeping `schema_version` explicit on `/internal/v1/score` lets us serve the **offline IEEE-CIS benchmark bundle** (`ieee-cis-v1`) and the **live synthetic UPI bundle** (`upi-score-v1`) through the exact same Spring Boot client with strict version rejection on mismatch.

**Critical Spring Boot invariants on ML responses:**
- Validate every numeric score is finite and within `[0, 1]`.
- Store SHAP contributions strictly with `shap_base_value` and `units: "log_odds"` — **never display raw log-odds as points in the fused risk index**.
- **Never silently substitute `0.0` for missing model or stale graph scores.** Apply an explicit, reviewed fallback policy (e.g. graph-free model bundle) or return `PENDING`.

### 5.3 Risk Fusion & Decision Bands
- **Demonstrator baseline (explicitly labeled as an ordinal heuristic, NOT a probability):**
  ```text
  risk_index = round(100 * (0.25 * rules + 0.35 * xgb + 0.15 * anomaly + 0.25 * graph))
  ```
- Design the `RiskFusionStrategy` interface so a **calibrated logistic stacker** (trained on chronological out-of-fold predictions) can drop in without touching policy code.
- Bands: `0–29` `LOW` (`ALLOW`), `30–59` `MEDIUM` (`VERIFY_INTENT`), `60–79` `HIGH` (`STEP_UP_AUTH` / review), `80–100` `HIGH` (`HOLD`).
- Hard policy overrides (e.g. confirmed blocklist, severe velocity attack) stay separate and record `override_rule_id`.

---

## 6. Redis Redesign (Distributed Cache & Velocity)

Replace `last_txn:<userId>` and `user:micro_tx:2min:<userId>` with versioned, environment-namespaced keys using opaque IDs:

| Key Pattern | Value & Writer | TTL & Freshness Rule |
|---|---|---|
| `profile:v3:{userId}` | Rolling aggregates (`median`, `MAD`, `EWM`, usual hours, device history) + `source_watermark` (written by Profile worker) | 5 min + jitter; bypass if watermark stale |
| `merchant:v2:{merchantId}` | Cohort stats + usual volume | 15 min + jitter |
| `velocity:{userId}:5m` | Sorted Set of unique `attempt_id` scored by server event time | Atomic Lua script: prune → insert once → count; 6 min expiry |
| `graph:v7:{accountId}` | R-GCN mule score, `model_id`, `snapshot_time` (written by Graph worker) | 10 min TTL + independent max-age check |
| `rules:v12` | Immutable policy bundle | Pinned version; retire only after rollback window |

**Operational rules:**
- **Cache-aside with CAS:** Coalesce concurrent misses per instance; only write cache fill if `incoming_watermark >= cached_watermark`.
- **Redis failure behavior:** Bounded PostgreSQL fallback for profile/velocity counts if within request deadline; otherwise return `PENDING` and **never settle** (missing count ≠ `0`).
- **Isolation:** Keep evictable profile caches separate from velocity counters (separate memory policy/DB or instance). Keep multi-key Lua scripts within one hash slot.

---

## 7. Kafka Transactional Outbox & Worker Process (`services/workers`)

Stop publishing directly from `TransactionService` to Kafka.

1. **Outbox relay:** Polling worker reads `payments.outbox WHERE published_at IS NULL` ordered by `(created_at, event_id)`, publishes to Kafka, marks `published_at` **only after broker ack**.
2. **Versioned topics (partition key = `payment_id`, or `payer_id` for ordered cross-payment projections):**
   - `payment.assessed.v1`
   - `payment.completed.v1`
   - `case.reviewed.v1`
   - `*.dlq` (restricted dead-letter topics with bounded backoff)
3. **Independent consumer groups (slow Jev must NEVER block case creation!):**
   - `profile-projection-group` → updates `profiles.snapshot` + Redis `profile:v3:*` (watermark guarded)
   - `case-creation-group` → creates `ops.case_record` for eligible decisions & reports
   - `jev-enrichment-group` → redacts PII, calls Jev, validates output, writes `ops.jev_evaluation`
   - `notification-group` → opt-in SMS/push for eligible high-risk events only
   - `graph-update-group` → updates offline/projection graph snapshots
4. **Consumer idempotency:** Insert `(consumer_name, event_id)` into `ops.processed_event` in the **same local DB transaction** as each side effect. Never assume end-to-end exactly-once across Postgres/Redis/Kafka.
5. **Kafka outage behavior:** Synchronous payment API stays healthy; unpublished events queue safely in `payments.outbox` and alert on `oldest_unpublished_age` and consumer lag.

---

## 8. Async Jev AI Investigation Layer & Breach Intelligence

### 8.1 Jev Worker Rules
- **Off the payment path:** Customer never waits for Jev.
- **Strict PII redaction before egress:** Strip raw VPAs, names, emails, device IDs, and account details. **If redaction fails, skip the call and log `redaction_status=FAILED`.**
- **Strict server-side validation:** Validate JSON schema, enum membership (`intent`, `possible_coercion`, `"unknown"` abstention), and that every `evidence_id` exists in our records. Reject embedded instructions from untrusted customer text; never allow tool/account calls from Jev output.
- **Timeout / invalid output:** Save `abstained=true` / `unavailable`, keep original decision untouched, and render approved EN/HI/MR templates.
- **Cost controls:** Log measured tokens and latency per call to `ops.jev_evaluation`, cap retries, and start in **shadow mode** against deterministic templates before enabling for triage.

### 8.2 Optional Breach Intelligence Module (`security` schema)
- Opt-in consent + verified address ownership required.
- Use **Have I Been Pwned API v3 range method** through the backend (never silently send full email).
- Keep minimal metadata (`exposure_categories`, `detected_at`, `last_checked_at`).
- Support dismissal, opt-out revocation, and deletion.
- **Strictly excluded from payment risk scoring in v1.**

---

## 9. Latency Budget & Failure-Mode Matrix

### Target Server Latency Budget (`150 ms` P95 planning goal, `100 RPS` sustained)
| Stage | Budget | Notes |
|---|---:|---|
| Auth & validation | 15 ms | JWT + Jakarta Validation + idempotency lookup |
| Feature reads (Redis / DB fallback) | 25 ms | Coalesced cache-aside, bounded pool |
| ML scoring (`POST /internal/v1/score`) | 55 ms | Propagated deadline + circuit breaker |
| Rules & fusion policy | 10 ms | Local Caffeine rule bundle |
| PostgreSQL persistence + outbox | 30 ms | Short tx, no network calls inside |
| Headroom | 15 ms | Serialization & GC margin |

*(All figures are planning targets from Plan v1.2 — measure actual P50/P95/P99 with k6 under load.)*

### Failure-Mode Behavior
| Dependency Failure | Required Backend Behavior |
|---|---|
| Jev timeout / invalid JSON | Record `unavailable`/`abstained`, preserve original decision, use fixed templates |
| Stale graph snapshot | Record snapshot age, run validated graph-free model or return `PENDING` (never zero risk) |
| Redis unavailable | Bounded DB fallback if safe; else return `PENDING` and block settlement |
| ML scorer unavailable / circuit open | Reviewed reduced policy or `PENDING`; alert operator |
| Connection lost during confirm | Client queries `GET /v1/payments/{id}` before retrying with same idempotency key |
| Audit / outbox write failure | Roll back tx; **do not** authorize execution; return retryable `503` |

---

## 10. Phased Delivery Plan for the Backend Developer

| Sprint | Deliverable | Exit Criteria / Tests |
|---|---|---|
| **Sprint 0 · Hardening (1–2 days)** | Fix P0 bugs: `PolicyAction` enum (`BLOCK`/`BLOCKED`/`STEP_UP_AUTH`), `StatsService` NPE, RBAC on `/review/**` `/dashboard/**` `/fraud-entry/**` `/ml/**`, env secrets + rotate, fix hardcoded SMS, `WebClient` timeout/CB, remove dead code | MockMvc tests prove unauthenticated calls to review/dashboard return `401/403`; `STEP_UP_AUTH` no longer silently succeeds |
| **Sprint 1 · Shared Contract & 2-Phase Core** | Add Flyway (`payments`, `profiles`, `ops`, `security`), OpenAPI spec, `POST /v1/assessments`, `/intent`, `/payments/{id}/confirm`, `/cancel`, `GET /v1/payments/{id}`, integer paise, idempotency table + hash check | Testcontainers Postgres tests: replay same key = identical result; changed amount + same key = `409`; concurrent confirm vs confirm = **1 receipt**; confirm vs cancel race consistent |
| **Sprint 2 · Demo Milestone (Rules Only)** | Versioned rule bundle (`rules:v1`), refund-contradiction deterministic rule, EN/HI/MR template IDs, `payments.outbox` row written atomically | **Demo passes:** Two ₹15,000 scenarios (routine rent vs refund to new payee) produce auditable, distinct decisions |
| **Sprint 3 · Outbox, Kafka & Operations API** | Spring Boot worker module: outbox relay, `ops.processed_event` dedup, `case-creation-group`, `POST /v1/ops/cases/{id}/outcomes`, `GET /v1/ops/cases/{id}`, authenticated SSE `GET /v1/ops/events` | Crash test: kill relay after publish before marking `published_at` → replay yields **1 case, 0 duplicates** |
| **Sprint 4 · Redis Redesign & ML Scorer Contract** | `profile:v3`, `merchant:v2`, atomic Lua `velocity:*:5m`, `graph:v7`; integrate `POST /internal/v1/score` (`schema_version`, circuit breaker, finite-score validation, fallback flags); retire `GET /ml/transactions/**` callback | Test Redis cold start/outage, stale watermark rejection, scorer timeout → safe `PENDING` / fallback, never `0.0` risk |
| **Sprint 5 · Async Jev Worker & Security Center** | `jev-enrichment-group` with PII redaction gate, enum/evidence validation, mock-first adapter; optional `security.consent` + HIBP range mock | Fixture tests: redaction failure skips Jev; invalid enum abstains; timeout preserves case; opt-out revokes checks |
| **Sprint 6 · Rule Studio & Load Hardening** | `POST /v1/ops/rules/backtests`, OpenTelemetry traces + Micrometer/Prometheus metrics (no PII in labels!), k6 load test (target 100 RPS / 15m), rollback drill | Measured P50/P95/P99 report, zero duplicate settlements under fault injection, rollback under 5 min |

---

## 11. Open Decisions to Confirm Before Sprint 1

1. **Java version:** Stay on Java 17 (current) for Sprints 0–2, or upgrade to Java 21 (Plan v1.2 target, enables virtual threads)?
2. **MongoDB retirement:** Keep MongoDB only for `users` temporarily during Sprint 1, or migrate `users` into PostgreSQL in the same Flyway pass?
3. **Currency migration:** Are existing Android/Vite clients currently sending **rupees** (e.g., `10000`) or **paise** (`1000000`)? Add a temporary adapter if they still send rupees.
4. **Live feed cutover:** Keep STOMP WebSocket `/ws-fraud-monitor` read-only alongside SSE `/v1/ops/events` until Next.js replaces the Vite dashboard?
5. **SMS alerts:** Disable Twilio SMS in dev/simulation mode, or wire it to the user's verified mobile number for `HOLD`/`BLOCK` only?
6. **Scorer contract version:** Lock `upi-score-v1` as the live contract while keeping `ieee-cis-v1` separate for the Kaggle ML pipeline benchmark?
