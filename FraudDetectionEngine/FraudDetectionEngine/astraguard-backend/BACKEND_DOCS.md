# AstraGuard Backend — Full System Documentation

> Generated: December 25, 2026  
> Spring Boot 3.4.12 · Java 17 · Port 8083

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [Technology Stack](#2-technology-stack)
3. [Configuration](#3-configuration)
4. [Security & Authentication](#4-security--authentication)
5. [REST API Endpoints](#5-rest-api-endpoints)
   - 5.1 [Auth — `/auth`](#51-auth----auth)
   - 5.2 [Transactions — `/transactions`](#52-transactions----transactions)
   - 5.3 [Wallet — `/wallet`](#53-wallet----wallet)
   - 5.4 [Profile — `/profile`](#54-profile----profile)
   - 5.5 [Stats — `/stats`](#55-stats----stats)
   - 5.6 [ML History — `/ml`](#56-ml-history----ml)
   - 5.7 [Health — `/health`](#57-health----health)
6. [Transaction Processing Pipeline](#6-transaction-processing-pipeline)
7. [Services](#7-services)
8. [Risk Engine](#8-risk-engine)
9. [ML Integration](#9-ml-integration)
10. [Kafka Pipeline](#10-kafka-pipeline)
11. [WebSocket / Real-Time Feed](#11-websocket--real-time-feed)
12. [Data Models](#12-data-models)
13. [Repositories](#13-repositories)
14. [Cache Layer (Redis)](#14-cache-layer-redis)
15. [Exception Handling](#15-exception-handling)
16. [Known Issues & Design Notes](#16-known-issues--design-notes)

---

## 1. System Overview

AstraGuard is a **UPI-style payment fraud detection system**. Its backend processes financial transactions in real time through a multi-layer fraud detection pipeline:

1. **Deterministic rule engine** — geo-velocity (impossible travel), device fingerprinting, IP change detection, and micro-transaction burst detection
2. **External ML model** — a PaySim-style fraud classifier that scores each transaction
3. **Async alerting** — Kafka events trigger WebSocket push to a live dashboard and SMS alerts via Twilio

Every transaction has a final status of `SUCCESS`, `FLAGGED`, `BLOCKED`, or `FAILED`. Approved financial movements are written to an immutable PostgreSQL ledger; operational data lives in MongoDB.

---

## 2. Technology Stack

| Component | Technology |
|---|---|
| Framework | Spring Boot 3.4.12 (Java 17) |
| Primary database | MongoDB Atlas (`UPIDemo` database) |
| Financial ledger | PostgreSQL 15 (`astraguard_ledger`) |
| Authentication | Spring Security + JJWT 0.11.5 (HS256, 1hr TTL) |
| Password / PIN hashing | BCrypt strength 10 |
| Async messaging | Apache Kafka |
| Real-time push | Spring WebSocket (STOMP) |
| External ML HTTP calls | Spring WebFlux `WebClient` |
| Caching | Spring Data Redis |
| SMS alerts | Twilio SDK 9.3.0 |
| Boilerplate | Lombok |

---

## 3. Configuration

### `application.yml`

```yaml
server:
  port: 8083
  address: 0.0.0.0

spring:
  application:
    name: astraguard-backend
  data:
    mongodb:
      uri: mongodb+srv://...@upicluster.uytsshc.mongodb.net/
      database: UPIDemo
  datasource:
    postgres:
      jdbc-url: jdbc:postgresql://localhost:5432/astraguard_ledger
      username: ledger_user
      password: ledger_pass
  jpa:
    postgres:
      hibernate:
        ddl-auto: validate   # table must exist — no auto-creation

jwt:
  secret: THIS_IS_A_DEMO_SECRET_CHANGE_LATER_123456
  expiration.ms: 3600000     # 1 hour

ml:
  base-url: http://10.154.231.105:7860
  evaluate-path: /secure_predict

twilio:
  account-sid: <TWILIO_ACCOUNT_SID>
  auth-token: <TWILIO_AUTH_TOKEN>
  phone-number: +12393645297
```

### `application.properties` (Kafka + Redis)

```properties
spring.kafka.bootstrap-servers=localhost:9092
spring.kafka.producer.value-serializer=org.springframework.kafka.support.serializer.JsonSerializer

spring.data.redis.host=localhost
spring.data.redis.port=6379
spring.data.redis.timeout=2000ms
```

> `DataSourceAutoConfiguration` is explicitly excluded — the app uses a custom `PostgresJpaConfig` to wire Postgres independently from MongoDB.

---

## 4. Security & Authentication

### CORS

Allowed origin: `http://localhost:5173` (Vite/React frontend).  
Allowed methods: `GET, POST, PUT, DELETE, OPTIONS`.  
Credentials allowed.

### Public Endpoints (no token required)

| Path pattern | Reason |
|---|---|
| `POST /auth/login` | Login flow |
| `POST /auth/signup` | Registration |
| `GET /transactions/dashboard/**` | Dashboard data for the monitoring UI |
| `POST /transactions/review/**` | Manual review/approve actions |
| `GET /transactions/fraud-entry/**` | AI fraud explanation lookup |
| `/ws-fraud-monitor/**` | WebSocket handshake |
| `GET /ml/transactions/**` | Called by external ML service |

### Protected Endpoints (JWT required)

Everything else, including:
- `POST /auth/set-pin`
- `POST /transactions/transfer`
- `GET /transactions/history`
- `POST /transactions/override`
- `GET /wallet/balance`
- `GET /profile`
- `GET /stats/kpis`
- `GET /health`

### JWT Flow

1. Client sends `POST /auth/login` → receives a JWT.
2. All subsequent protected requests include `Authorization: Bearer <token>`.
3. `JwtAuthenticationFilter` (`OncePerRequestFilter`) validates the token with HMAC-SHA256, extracts `userId` (subject) and `upiId` (custom claim), and populates `SecurityContextHolder` with an `AuthUser` principal.

---

## 5. REST API Endpoints

### 5.1 Auth — `/auth`

#### `POST /auth/signup`
Create a new user account.

**Request body:**
```json
{
  "upiId": "rahul@upi",
  "name": "Rahul Sharma",
  "password": "mypassword",
  "pin": "1234",
  "mobile": "+919876543210",
  "deviceId": "device-uuid-abc"
}
```

**Behavior:**
- Hashes password and PIN with BCrypt.
- Sets initial wallet balance to **₹5,000**.
- Creates a `SYSTEM_INIT CREDIT` entry in the PostgreSQL ledger.

**Response:** `200 OK` (empty body)

---

#### `POST /auth/login`
Authenticate and receive a JWT.

**Request body:**
```json
{
  "upiId": "rahul@upi",
  "password": "mypassword"
}
```

**Response:**
```json
{
  "token": "eyJhbGc...",
  "user": {
    "upiId": "rahul@upi",
    "name": "Rahul Sharma"
  }
}
```

---

#### `POST /auth/set-pin` *(JWT required)*
Change the user's UPI PIN.

**Request body:**
```json
{
  "password": "mypassword",
  "newPin": "5678"
}
```

**Validation:** PIN must match regex `^\d{4}$`.

**Response:** `{ "message": "UPI PIN updated successfully" }`

---

### 5.2 Transactions — `/transactions`

#### `POST /transactions/transfer` *(JWT required)*
Submit a new UPI transaction. This is the core endpoint that runs the full fraud detection pipeline.

**Request body:**
```json
{
  "toUpi": "priya@upi",
  "amount": 10000,
  "pin": "1234",
  "transactionType": "TRANSFER",
  "location": {
    "city": "Mumbai",
    "country": "India",
    "latitude": 19.0760,
    "longitude": 72.8777,
    "timestamp": 1735120000000
  },
  "device": {
    "deviceId": "device-uuid-abc",
    "deviceType": "ANDROID"
  }
}
```

**Response:**
```json
{
  "transactionId": "uuid-v4",
  "status": "SUCCESS",
  "riskScore": 0.12,
  "message": "Transaction processed",
  "reasons": []
}
```

Possible `status` values: `SUCCESS`, `FLAGGED`, `BLOCKED`, `FAILED`.

---

#### `GET /transactions/history` *(JWT required)*
Returns all transactions where the authenticated user is sender or receiver, sorted newest-first.

**Response:**
```json
{
  "transactions": [
    {
      "transactionId": "...",
      "senderUpi": "rahul@upi",
      "receiverUpi": "priya@upi",
      "amount": 10000,
      "status": "SUCCESS",
      "riskScore": 0.12,
      "createdAt": "2026-12-25T10:00:00Z"
    }
  ]
}
```

---

#### `POST /transactions/override` *(JWT required)*
Manually override a `FLAGGED` or `BLOCKED` transaction and push it through to `SUCCESS`.

**Request body:**
```json
{
  "transactionId": "uuid-v4"
}
```

**Response:** Same shape as `/transfer`.

---

#### `GET /transactions/dashboard` *(Public)*
Returns recent transactions for the monitoring dashboard.

| Query param | Default | Description |
|---|---|---|
| `limit` | `150` | Max transactions to return |

**Response:** `List<DashboardTransactionDTO>`

```json
[
  {
    "id": "...",
    "senderId": "...",
    "amount": 5000,
    "city": "Delhi",
    "riskScore": 0.87,
    "status": "flagged",
    "createdAt": "2026-12-25T09:30:00Z"
  }
]
```

---

#### `GET /transactions/dashboard/latest` *(Public)*
Returns the single most recent transaction.

**Response:** `DashboardTransactionDTO`

---

#### `GET /transactions/dashboard/kpis` *(Public)*
Returns aggregated KPI metrics for the dashboard.

**Response:**
```json
{
  "total": 1240,
  "flagged": 87,
  "blocked": 23,
  "fraudRate": 8.87,
  "avgRiskScore": 0.312,
  "highRisk1h": 5
}
```

---

#### `GET /transactions/dashboard/timeseries` *(Public)*
Returns transaction counts grouped into 15-minute buckets.

**Response:** `List<TimeSeriesDTO>` — `[{ "label": "14:30", "blocked": 2, "flagged": 5 }]`

---

#### `GET /transactions/dashboard/hourly` *(Public)*
Returns transaction counts per hour for the last 12 hours.

**Response:** `List<HourlyStatsDTO>` — `[{ "hour": "14:00", "count": 48 }]`

---

#### `GET /transactions/dashboard/geo` *(Public)*
Returns transaction counts grouped by city.

**Response:** `List<GeoStatsDTO>` — `[{ "city": "Mumbai", "count": 312 }]`

---

#### `POST /transactions/review/approve` *(Public)*
Batch-approve flagged/blocked transactions.

**Request body:**
```json
{
  "transactionIds": ["uuid-1", "uuid-2"],
  "reason": "Manual review passed",
  "note": "Verified with customer"
}
```

**Response:** `"Approved successfully"`

---

#### `GET /transactions/fraud-entry/{txnId}` *(Public)*
Returns the AI-generated fraud explanation for a specific transaction.

**Response:**
```json
{
  "transactionToken": "uuid-v4",
  "aiReasoning": "Transaction originated from an unusual geo-location...",
  "aiVerdict": "FRAUD"
}
```

Returns `404` if no explanation exists.

---

### 5.3 Wallet — `/wallet`

#### `GET /wallet/balance` *(JWT required)*
Returns the current wallet balance from the most recent PostgreSQL ledger entry.

**Response:**
```json
{
  "balance": 42500
}
```

---

### 5.4 Profile — `/profile`

#### `GET /profile` *(JWT required)*
Returns basic user profile info.

**Response:**
```json
{
  "upiId": "rahul@upi",
  "name": "Rahul Sharma",
  "mobile": "+919876543210"
}
```

---

### 5.5 Stats — `/stats`

#### `GET /stats/kpis` *(JWT required)*
Server-side computed KPI stats. Loads all transactions from MongoDB and computes totals in memory.

**Response:** Same shape as `/transactions/dashboard/kpis`.

---

### 5.6 ML History — `/ml`

#### `GET /ml/transactions/{senderToken}` *(Public)*
Returns the transaction history for a user. Used by the external ML service to fetch context.

The `senderToken` is in the format `TKN_USER_<userId>`. The backend strips the prefix to resolve the real user ID.

**Response:** `List<TransactionEntity>` (full raw entities)

---

### 5.7 Health — `/health`

#### `GET /health` *(JWT required)*
Simple liveness check.

**Response:** `"AstraGuard Backend is running"`

---

## 6. Transaction Processing Pipeline

Every call to `POST /transactions/transfer` runs through the following stages in sequence:

```
1. JWT auth → extract AuthUser (userId, upiId)

2. Load sender from MongoDB
   └── throws 500 if not found

3. Validate UPI PIN (BCrypt compare)
   └── throws 401 INVALID_PIN on mismatch

4. Balance check
   └── throws 400 INSUFFICIENT_BALANCE if balance < amount

5. Load receiver by UPI ID
   └── throws 404 RECEIVER_NOT_FOUND

6. Build TransactionEntity (status = PENDING)
   ├── LocationInfo (from request body)
   ├── DeviceInfo (from request body)
   └── NetworkInfo (IP from HttpServletRequest)

7. Fetch previous transaction (for velocity checks)
   ├── Redis cache hit → reconstruct TransactionEntity from LastTransactionCache
   └── Redis miss → query MongoDB for last SUCCESS txn → cache result

8. ── Composite Rule Engine ──────────────────────────────────────
   ├── LocationRiskEvaluatorService (Haversine geo-velocity)
   ├── DeviceRiskEvaluatorService (device fingerprint change)
   └── NetworkRiskEvaluatorService (IP address change)
   
   Hard block:  locationScore ≥ 0.9 → decision = BLOCK (skips ML)
   Score:       location×0.5 + device×0.3 + network×0.2
   Decision:    ≥ 0.8 → BLOCKED | ≥ 0.5 → STEP_UP_AUTH | else → SUCCESS
   
   If BLOCK → save BLOCKED transaction → return early ✗

9. ── Micro-Transaction Fraud Check ──────────────────────────────
   If amount < 500:
     Increment Redis counter `user:micro_tx:2min:<userId>` (TTL 2 min)
     ≥ 5 → log warning (suspicious pattern)
     ≥ 8 → save BLOCKED → return early ✗ (card testing attack)

10. ── ML Feature Assembly ──────────────────────────────────────
    FeatureAssemblerService builds MlRiskRequest:
    ├── step = (dayOfMonth - 1) × 24 + hour
    ├── typeToken: PAYMENT→TYPE_TKN_01, TRANSFER→TYPE_TKN_02, etc.
    ├── nameOrig_token = TKN_USER_<senderId>
    └── nameDest_token = TKN_DEST_<receiverId>

11. ── External ML Call ─────────────────────────────────────────
    POST http://10.154.231.105:7860/secure_predict
    Returns: { risk_score, action, reasons }
    (Synchronous blocking call via WebClient)

12. Set transaction.status = ML decision
    Save transaction to MongoDB

13. If status == SUCCESS:
    ├── LedgerService → DEBIT entry in PostgreSQL (sender)
    ├── LedgerService → CREDIT entry in PostgreSQL (receiver)
    ├── sender.currentBalance -= amount (MongoDB)
    └── receiver.currentBalance += amount (MongoDB)

14. Update Redis last-transaction cache (write-through)

15. Publish FraudEvent to Kafka topic `fraud-events`

─── Async (Kafka consumers) ─────────────────────────────────────

16. FraudEventConsumer (group: astraguard-group)
    └── SimpMessagingTemplate → WebSocket /topic/fraud-events

17. SmsAlertConsumer (group: sms-alert-group)
    └── Twilio SMS → +918421497761
```

---

## 7. Services

| Service | Responsibility |
|---|---|
| `TransactionService` | Main pipeline orchestrator — coordinates all fraud checks, ML call, ledger, cache, and Kafka |
| `AuthService` | User signup, login (JWT generation), PIN update |
| `CompositeRiskEngineService` | Aggregates location, device, and network risk scores into one decision |
| `LocationRiskEvaluatorService` | Haversine-based impossible travel detection |
| `DeviceRiskEvaluatorService` | Detects device ID change between transactions |
| `NetworkRiskEvaluatorService` | Detects IP address change between transactions |
| `FeatureAssemblerServiceImpl` | Translates a `TransactionEntity` into an `MlRiskRequest` using PaySim-style encoding |
| `RiskEngineClientService` | HTTP client for the external ML fraud scoring service |
| `DecisionAgentClientService` | *(Unused/placeholder)* Weighted score combiner for a planned LLM integration |
| `LedgerService` | Writes immutable DEBIT/CREDIT entries to PostgreSQL |
| `WalletService` | Reads current balance from the latest PostgreSQL ledger entry |
| `TransactionHistoryService` | Fetches and formats per-user transaction history from MongoDB |
| `StatsService` | In-memory aggregation of KPI metrics across all transactions |
| `UserService` | Retrieves user profile data |
| `RedisCacheService` | Read/write `LastTransactionCache` with 10-minute TTL |
| `SmsService` | Sends SMS via Twilio |
| `FraudWebSocketService` | Broadcasts `FraudEvent` to WebSocket topic `/topic/fraud-events` |
| `TokenService` | Strips `TKN_USER_` prefix from ML-side sender tokens to resolve internal userId |

---

## 8. Risk Engine

### Location Risk (`LocationRiskEvaluatorService`)

Uses the **Haversine formula** to compute the great-circle distance between the current and previous transaction locations. Speed is derived from distance ÷ elapsed time.

| Condition | Score |
|---|---|
| Speed > 900 km/h (impossible travel) | **0.9** → triggers composite hard-block |
| Speed 300–900 km/h | 0.6 |
| Distance > 500 km (slow but far) | 0.35 |
| Country changed | max(score, 0.7) |
| City changed | max(score, 0.35) |
| No previous transaction | 0.0 |

### Device Risk (`DeviceRiskEvaluatorService`)

| Condition | Score | Reason |
|---|---|---|
| Device ID changed from last transaction | 0.3 | "New device detected" |
| Same device | 0.0 | — |

### Network Risk (`NetworkRiskEvaluatorService`)

| Condition | Score | Reason |
|---|---|---|
| IP address changed from last transaction | 0.2 | "IP address changed" |
| Same IP | 0.0 | — |

### Composite Scoring

```
finalScore = location×0.5 + device×0.3 + network×0.2
```

| Score range | Decision |
|---|---|
| location ≥ 0.9 | BLOCK (hard override, skips weighted sum) |
| finalScore ≥ 0.8 | BLOCKED |
| finalScore ≥ 0.5 | STEP_UP_AUTH |
| finalScore < 0.5 | SUCCESS (passes to ML) |

> **Note:** `STEP_UP_AUTH` currently falls through to the ML check because `TransactionService` only short-circuits on `"BLOCK"` (without the D). Only the hard-override path produces the string `"BLOCK"` and triggers an early return.

---

## 9. ML Integration

### Request (`MlRiskRequest`)

```json
{
  "transaction_id": "uuid",
  "step": 348,
  "prev_step": 345,
  "type_token": "TYPE_TKN_02",
  "amount": 10000.0,
  "nameOrig_token": "TKN_USER_abc123",
  "oldbalanceOrg": 50000.0,
  "newbalanceOrig": 40000.0,
  "nameDest_token": "TKN_DEST_def456",
  "oldbalanceDest": 15000.0,
  "newbalanceDest": 25000.0
}
```

**Step encoding:** `(dayOfMonth - 1) × 24 + hour` — matches the PaySim dataset's sequential step convention.

**Type token mapping:**

| Transaction type | Token |
|---|---|
| PAYMENT | TYPE_TKN_01 |
| TRANSFER | TYPE_TKN_02 |
| CASH_OUT | TYPE_TKN_03 |
| DEBIT | TYPE_TKN_04 |
| CASH_IN | TYPE_TKN_05 |

### Response (`RiskEvaluationResponse`)

```json
{
  "risk_score": 0.87,
  "action": "FLAGGED",
  "reasons": ["High amount relative to balance", "Unusual destination"]
}
```

The `action` field becomes the transaction's final `status`.

### AI Explanation Agent (`fraud_explanations` collection)

For flagged transactions, an external AI agent (not part of this backend) populates the `fraud_explanations` MongoDB collection with:
- `transaction_token` — the transaction UUID
- `ai_reasoning` — a natural-language explanation of why the transaction was flagged
- `ai_verdict` — `"FRAUD"` or `"LEGITIMATE"`

The backend exposes these via `GET /transactions/fraud-entry/{txnId}`.

---

## 10. Kafka Pipeline

**Bootstrap server:** `localhost:9092`  
**Topic:** `fraud-events`

### Producer

`FraudEventProducer.sendFraudEvent(FraudEvent)` publishes after every processed transaction.

**`FraudEvent` schema:**
```json
{
  "transactionId": "uuid",
  "senderId": "user-mongo-id",
  "receiverId": "user-mongo-id",
  "amount": 10000,
  "status": "FLAGGED",
  "riskScore": 0.87,
  "createdAt": "2026-12-25T10:00:00Z",
  "location": "Mumbai"
}
```

### Consumers

| Consumer | Group | Action |
|---|---|---|
| `FraudEventConsumer` | `astraguard-group` | Receives every event → pushes to WebSocket `/topic/fraud-events` |
| `SmsAlertConsumer` | `sms-alert-group` | Receives every event → sends Twilio SMS to hardcoded `+918421497761` |

Both consumers consume independently, so every transaction triggers both a WebSocket push and an SMS.

---

## 11. WebSocket / Real-Time Feed

**Protocol:** STOMP over WebSocket  
**Handshake endpoint:** `ws://localhost:8083/ws-fraud-monitor`  
**Allowed origins:** `*`

| Direction | Destination | Payload |
|---|---|---|
| Server → Client | `/topic/fraud-events` | `FraudEvent` JSON |

The WebSocket feed is push-only. Clients subscribe to `/topic/fraud-events` and receive a new message after every transaction is processed. The monitoring dashboard uses this to update in real time.

There are no client-to-server `@MessageMapping` handlers. The application prefix `/app` is configured but unused.

---

## 12. Data Models

### MongoDB — `users` (`UserEntity`)

| Field | Type | Description |
|---|---|---|
| `id` | String (`@Id`) | MongoDB ObjectId |
| `upiId` | String | Unique UPI identifier (e.g. `rahul@upi`) |
| `name` | String | Full name |
| `mobile` | String | Mobile number |
| `currentBalance` | Long | Wallet balance in paise/smallest unit |
| `deviceIds` | `List<String>` | Registered device IDs |
| `passwordHash` | String | BCrypt hash of password |
| `pinHash` | String | BCrypt hash of UPI PIN |
| `failedPinAttempts` | int | Consecutive wrong PIN count |
| `pinLockedUntil` | Instant | PIN lockout expiry |
| `createdAt` | Instant | — |
| `updatedAt` | Instant | — |

### MongoDB — `transactions` (`TransactionEntity`)

| Field | Type | Description |
|---|---|---|
| `id` | String | UUID v4 |
| `senderId` | String | MongoDB user ID of sender |
| `receiverId` | String | MongoDB user ID of receiver |
| `amount` | long | Transaction amount |
| `status` | String | `PENDING` / `SUCCESS` / `FLAGGED` / `BLOCKED` / `FAILED` |
| `transactionType` | String | `PAYMENT` / `TRANSFER` / `CASH_OUT` / `DEBIT` / `CASH_IN` |
| `location` | `LocationInfo` | city, country, latitude, longitude, timestamp |
| `device` | `DeviceInfo` | deviceId, deviceType |
| `network` | `NetworkInfo` | ipAddress |
| `risk` | `RiskInfo` | riskScore, decision, reasons |
| `createdAt` | Instant | — |
| `updatedAt` | Instant | — |

> Transactions blocked before the ML call (by rule engine or micro-tx check) will have `risk = null`.

### MongoDB — `fraud_explanations` (`FraudReviewExplain`)

| Field | Type | Description |
|---|---|---|
| `id` | String | — |
| `transactionToken` | String | Corresponds to `TransactionEntity.id` |
| `aiReasoning` | String | Natural-language fraud explanation |
| `aiVerdict` | String | `"FRAUD"` or `"LEGITIMATE"` |

### MongoDB — `fraud_reviews` (`FraudReviewEntity`)

| Field | Type | Description |
|---|---|---|
| `id` | String | — |
| `transactionId` | String | — |
| `snapshot` | `TransactionEntity` (embedded) | Snapshot at time of review |
| `review` | `Review` | status, overridden, decision, analyst, reviewedAt, note |
| `system` | `SystemInfo` | copiedFromLedgerAt |

### PostgreSQL — `ledger_entries` (`LedgerEntryJpaEntity`)

| Field | Type | Description |
|---|---|---|
| `id` | VARCHAR (PK) | UUID |
| `txnId` | VARCHAR | Corresponding transaction ID |
| `userId` | VARCHAR | User MongoDB ID |
| `type` | VARCHAR | `DEBIT` or `CREDIT` |
| `amount` | BIGINT | — |
| `balanceAfter` | BIGINT | Running balance snapshot |
| `createdAt` | TIMESTAMP | — |

The table must exist before startup (`ddl-auto: validate`). Every successful transaction writes exactly two rows: one DEBIT (sender) and one CREDIT (receiver).

---

## 13. Repositories

| Repository | Store | Key Custom Queries |
|---|---|---|
| `UserRepository` | MongoDB | `findByUpiId`, `existsByUpiId` |
| `TransactionRepository` | MongoDB | `findBySenderIdOrReceiverIdOrderByCreatedAtDesc`, `countBySenderId`, `findTopBySenderIdAndStatusOrderByCreatedAtDesc`, `findTopByOrderByCreatedAtDesc` |
| `FraudReviewRepository` | MongoDB | `findByTransactionIdIn(List<String>)` |
| `FraudEntryRepository` | MongoDB | `@Query("{ 'transaction_token': ?0 }") findByTransactionToken(String)` |
| `LedgerEntryJpaRepository` | PostgreSQL | `findTopByUserIdOrderByCreatedAtDesc(String)` |
| `LedgerRepository` | MongoDB *(legacy, unused)* | — |

---

## 14. Cache Layer (Redis)

### Last Transaction Cache

**Purpose:** Avoid a MongoDB round-trip on every transaction to fetch the previous transaction for velocity checks.

**Key pattern:** `last_txn:<userId>`  
**TTL:** 10 minutes  
**Serializer:** `GenericJackson2JsonRedisSerializer`

**`LastTransactionCache` fields:**
- `city`, `country`, `latitude`, `longitude`, `timestamp (epochMs)`
- `deviceId`, `deviceType`

**Write-through:** Updated after every processed transaction (whether SUCCESS, FLAGGED, or BLOCKED).  
**Read-through:** Checked before MongoDB on every new transaction.

### Micro-Transaction Fraud Counter

**Purpose:** Detect card-testing attacks (many tiny transactions in rapid succession).

**Key pattern:** `user:micro_tx:2min:<userId>`  
**TTL:** 2 minutes (auto-expires)  
**Type:** Redis increment counter

| Count | Action |
|---|---|
| ≥ 5 | Log warning — suspicious pattern |
| ≥ 8 | Hard block — `MICRO_TX_BURST_DETECTED`, riskScore = 0.98 |

---

## 15. Exception Handling

All exceptions are caught by `GlobalExceptionHandler` and return a consistent `ApiErrorResponse`:

```json
{
  "message": "Invalid UPI PIN",
  "errorCode": "INVALID_PIN",
  "timestamp": "2026-12-25T10:00:00Z"
}
```

| Exception | HTTP Status | Error Code |
|---|---|---|
| `InvalidPinException` | 401 | `INVALID_PIN` |
| `InsufficientBalanceException` | 400 | `INSUFFICIENT_BALANCE` |
| `ReceiverNotFoundException` | 404 | `RECEIVER_NOT_FOUND` |
| `UserNotFoundException` | 401 | `USER_NOT_FOUND` |
| `InvalidTransactionException` | 400 | `INVALID_TRANSACTION` |
| `RiskServiceUnavailableException` | 503 | `RISK_SERVICE_UNAVAILABLE` |
| `Exception` (fallback) | 500 | `INTERNAL_ERROR` |

---

## 16. Known Issues & Design Notes

### 1. Status string inconsistency in composite engine
`CompositeRiskEngineService` returns the string `"BLOCKED"`, but `TransactionService` checks `"BLOCK"` (no D):
```java
if ("BLOCK".equals(composite.getDecision()))  // never matches "BLOCKED"
```
Only the hard-override path (location score ≥ 0.9) produces `"BLOCK"` and triggers an early return. The weighted composite `BLOCKED` decision falls through to the ML service. This may be intentional (ML as the final arbiter) but it means `STEP_UP_AUTH` also falls through without any additional authentication step.

### 2. NPE risk in `StatsService`
`StatsService.getKpis()` calls `t.getRisk().getRiskScore()` on every transaction without null-checking `getRisk()`. Transactions blocked before the ML call (by the composite engine or micro-tx check) have `risk = null`. The `/stats/kpis` endpoint will throw a `NullPointerException` as soon as such a transaction exists.

### 3. Synchronous ML call under load
`RiskEngineClientService` uses `WebClient` but calls `.block()`, making it effectively synchronous. Under high transaction volume, this will exhaust Tomcat's thread pool as threads wait for ML responses.

### 4. `/transactions/review/approve` is unauthenticated
The security config permits all `/transactions/review/**` without authentication. Any unauthenticated caller can approve blocked transactions.

### 5. SMS destination is hardcoded
`SmsAlertConsumer` always sends alerts to `+918421497761` regardless of which user's transaction triggered the event. It does not look up the sender's or receiver's registered mobile number.

### 6. `DecisionAgentClientService` is dead code
The service exists as a Spring bean and implements a weighted `combinedRisk = mlScore×0.5 + ruleScore×0.3 + anomalyScore×0.2` formula, but it is never injected or called in the active transaction pipeline. It is a placeholder for a future LLM/LangGraph agent integration.

### 7. Dual ledger (legacy MongoDB ledger is unused)
`LedgerRepository` and `LedgerEntryEntity` (MongoDB) are still in the codebase but no service writes to them. The authoritative ledger is entirely in PostgreSQL via `LedgerEntryJpaRepository`. The MongoDB ledger code can be safely removed.

### 8. ML service feature assembly throws unchecked exception
`FeatureAssemblerServiceImpl.mapTransactionType()` throws `IllegalArgumentException` for any `transactionType` string not in its switch. This propagates as HTTP 500. Consider defaulting to a fallback token or returning 400.
