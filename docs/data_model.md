# Data Model: Chatbot Conversation Logs

## Overview

This document describes the database schema for storing conversation logs between chatbot agents and users across multiple websites. The model supports analytics, success metrics, and session-level reporting.

## Entity Relationship Summary

- **dim_website** (dimension) → **conversation** (fact): one website has many conversations.
- **conversation** (fact) → **message** (fact): one conversation has many messages.

## Tables

### 1. dim_website (Dimension)

**Purpose:** Stores website/site metadata where the chatbot is embedded. Used for filtering and aggregating by product/tenant.

| Column       | Type         | Constraints | Description                    |
| ------------ | ------------ | ----------- | ------------------------------ |
| website_id   | UUID         | PRIMARY KEY | Unique identifier for website |
| name         | VARCHAR(255) | NOT NULL    | Display name                  |
| domain       | VARCHAR(255) | UNIQUE      | Domain (e.g. example.sg)      |
| created_at   | TIMESTAMPTZ  | NOT NULL    | Record creation time          |

**Indexes:** Primary key on `website_id`; unique on `domain`.

---

### 2. conversation (Fact)

**Purpose:** One row per conversation/session: lifecycle (start/end), channel, intent, status, and user context (IP, language, page).

| Column          | Type         | Constraints | Description                          |
| -------------   | ------------ | ----------- | ------------------------------------ |
| conversation_id | UUID         | PRIMARY KEY | Unique conversation/session id       |
| website_id      | UUID         | NOT NULL, FK| Reference to dim_website             |
| ip_address      | VARCHAR(45)  | NOT NULL    | User IP (IPv4 or IPv6)               |
| language        | VARCHAR(10)  |             | User language (e.g. en-SG)           |
| page_url        | TEXT         |             | Page where conversation started      |
| started_at      | TIMESTAMPTZ  | NOT NULL    | Session start                        |
| ended_at        | TIMESTAMPTZ  |             | Session end (NULL if ongoing)        |
| channel         | VARCHAR(50)  |             | Channel (e.g. web, mobile)           |
| intent          | VARCHAR(100) |             | Detected or declared intent          |
| status          | VARCHAR(50)  | NOT NULL    | e.g. completed, abandoned, escalated |
| created_at      | TIMESTAMPTZ  | NOT NULL    | Record insert time                   |

**Indexes:** `website_id`, `ip_address`, `started_at` (for time-range and IP-based analytics).

---

### 3. message (Fact)

**Purpose:** Message-level log: who sent it, when, content type, and optional NLP metadata.

| Column         | Type         | Constraints | Description                          |
| -------------- | ------------ | ----------- | ------------------------------------ |
| message_id     | UUID         | PRIMARY KEY | Unique message id                    |
| conversation_id| UUID         | NOT NULL, FK| Reference to conversation            |
| sender_type    | VARCHAR(20)  | NOT NULL    | 'agent' or 'user'                    |
| sent_at        | TIMESTAMPTZ  | NOT NULL    | Message timestamp                    |
| content_type   | VARCHAR(50)  |             | e.g. text, image, quick_reply        |
| content        | TEXT         |             | Message body or reference            |
| nlp_metadata   | JSONB        |             | Intent, entities, confidence, etc.   |
| created_at     | TIMESTAMPTZ  | NOT NULL    | Record insert time                   |

**Indexes:** `conversation_id`, `sent_at` (for per-conversation and time-based queries).

---

## Design Rationale

- **Normalization:** `dim_website` avoids repeating site metadata; conversation and message are normalized to reduce redundancy while keeping query patterns simple.
- **Timestamps:** All timestamps stored as `TIMESTAMPTZ` (UTC) for consistent analytics and timezone conversion (e.g. Asia/Singapore).
- **Identifiers:** UUIDs for `conversation_id` and `message_id` support distributed systems and avoid sequential guessing.
- **NLP metadata:** JSONB allows flexible schema for intent, entities, and confidence scores without frequent DDL changes.
- **Scale:** Indexes on `conversation_id`, `website_id`, `ip_address`, and `started_at`/`sent_at` support filters and time-range scans. For very large tables, partitioning `conversation` and `message` by `started_at`/`sent_at` (e.g. monthly) is recommended.

## Staging (optional)

Raw events can land in staging tables (e.g. `stg_conversation_events`, `stg_messages`) with minimal transformation; the DDL and `init_db.sql` focus on the core dimension and fact tables. Staging can be added later for an explicit ingest layer.
