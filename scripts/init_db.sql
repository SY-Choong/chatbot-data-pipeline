-- =============================================================================
-- Chatbot Data Pipeline - Schema and Sample Data
-- Task 1: DDL + synthetic data (3-5 conversations, 2+ websites)
-- Run via: docker-compose up (runs as init script) or psql -f scripts/init_db.sql
-- =============================================================================

-- UUID generation uses built-in gen_random_uuid() (PostgreSQL 13+). No extension needed.

-- -----------------------------------------------------------------------------
-- DIMENSION TABLE
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS dim_website (
    website_id   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name         VARCHAR(255) NOT NULL,
    domain       VARCHAR(255) NOT NULL UNIQUE,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_dim_website_domain ON dim_website(domain);

-- -----------------------------------------------------------------------------
-- FACT TABLE: conversation (session lifecycle + user context)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS conversation (
    conversation_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    website_id      UUID         NOT NULL REFERENCES dim_website(website_id),
    ip_address      VARCHAR(45)  NOT NULL,
    language        VARCHAR(10),
    page_url        TEXT,
    started_at      TIMESTAMPTZ  NOT NULL,
    ended_at        TIMESTAMPTZ,
    channel         VARCHAR(50),
    intent          VARCHAR(100),
    status          VARCHAR(50)  NOT NULL DEFAULT 'active',
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_conversation_website_id ON conversation(website_id);
CREATE INDEX IF NOT EXISTS idx_conversation_ip_address ON conversation(ip_address);
CREATE INDEX IF NOT EXISTS idx_conversation_started_at ON conversation(started_at);

-- -----------------------------------------------------------------------------
-- FACT TABLE: message (message-level data)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS message (
    message_id      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    conversation_id UUID         NOT NULL REFERENCES conversation(conversation_id) ON DELETE CASCADE,
    sender_type     VARCHAR(20)  NOT NULL CHECK (sender_type IN ('agent', 'user')),
    sent_at         TIMESTAMPTZ  NOT NULL,
    content_type    VARCHAR(50),
    content         TEXT,
    nlp_metadata    JSONB,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_message_conversation_id ON message(conversation_id);
CREATE INDEX IF NOT EXISTS idx_message_sent_at ON message(sent_at);

-- =============================================================================
-- SAMPLE DATA: 2 websites, 5 conversations
-- =============================================================================

-- Websites
INSERT INTO dim_website (website_id, name, domain, created_at) VALUES
    ('a1000000-0000-0000-0000-000000000001'::UUID, 'Singapore Gov Help', 'help.gov.sg', NOW()),
    ('a1000000-0000-0000-0000-000000000002'::UUID, 'Retail Store SG', 'shop.example.sg', NOW())
ON CONFLICT (website_id) DO NOTHING;

-- Conversations (5 total: 3 on help.gov.sg, 2 on shop.example.sg)
INSERT INTO conversation (conversation_id, website_id, ip_address, language, page_url, started_at, ended_at, channel, intent, status, created_at) VALUES
    ('c2000000-0000-0000-0000-000000000001'::UUID, 'a1000000-0000-0000-0000-000000000001'::UUID, '192.168.0.10', 'en-SG', 'https://help.gov.sg/visa', '2026-01-22 08:00:00+00', '2026-01-22 08:12:00+00', 'web', 'visa_inquiry', 'completed', NOW()),
    ('c2000000-0000-0000-0000-000000000002'::UUID, 'a1000000-0000-0000-0000-000000000001'::UUID, '192.168.0.11', 'zh-SG', 'https://help.gov.sg/tax', '2026-01-22 09:00:00+00', '2026-01-22 09:05:30+00', 'web', 'tax_filing', 'completed', NOW()),
    ('c2000000-0000-0000-0000-000000000003'::UUID, 'a1000000-0000-0000-0000-000000000001'::UUID, '192.168.0.12', 'en-SG', 'https://help.gov.sg/feedback', '2026-01-22 09:01:15+00', '2026-01-22 09:45:00+00', 'web', 'general', 'completed', NOW()),
    ('c2000000-0000-0000-0000-000000000004'::UUID, 'a1000000-0000-0000-0000-000000000002'::UUID, '192.168.0.12', 'en-SG', 'https://shop.example.sg/orders', '2026-01-22 08:45:00+00', '2026-01-22 08:58:00+00', 'web', 'order_status', 'completed', NOW()),
    ('c2000000-0000-0000-0000-000000000005'::UUID, 'a1000000-0000-0000-0000-000000000002'::UUID, '10.0.0.5', 'en-SG', 'https://shop.example.sg/', '2026-01-22 10:00:00+00', '2026-01-22 10:00:45+00', 'web', NULL, 'abandoned', NOW())
ON CONFLICT (conversation_id) DO NOTHING;

-- Messages for the 5 conversations (multiple messages per conversation)
INSERT INTO message (message_id, conversation_id, sender_type, sent_at, content_type, content, nlp_metadata, created_at) VALUES
    -- Conv 1 (long, completed)
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000001'::UUID, 'user',  '2026-01-22 08:00:05+00', 'text', 'How do I extend my visa?', '{"intent":"visa_inquiry","confidence":0.92}', NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000001'::UUID, 'agent', '2026-01-22 08:00:15+00', 'text', 'You can apply online at ICA.', NULL, NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000001'::UUID, 'user',  '2026-01-22 08:01:00+00', 'text', 'What documents do I need?', '{"intent":"visa_docs","confidence":0.88}', NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000001'::UUID, 'agent', '2026-01-22 08:02:00+00', 'text', 'Passport and proof of address.', NULL, NOW()),
    -- Conv 2
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000002'::UUID, 'user',  '2026-01-22 09:00:10+00', 'text', 'When is tax filing deadline?', '{"intent":"tax_filing","confidence":0.95}', NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000002'::UUID, 'agent', '2026-01-22 09:00:25+00', 'text', 'April 18 for e-filing.', NULL, NOW()),
    -- Conv 3 (many messages, long duration)
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000003'::UUID, 'user',  '2026-01-22 09:01:20+00', 'text', 'I want to give feedback', '{"intent":"general","confidence":0.9}', NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000003'::UUID, 'agent', '2026-01-22 09:01:35+00', 'text', 'Please describe your feedback.', NULL, NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000003'::UUID, 'user',  '2026-01-22 09:02:00+00', 'text', 'The chatbot was helpful.', NULL, NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000003'::UUID, 'agent', '2026-01-22 09:02:10+00', 'text', 'Thank you!', NULL, NOW()),
    -- Conv 4
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000004'::UUID, 'user',  '2026-01-22 08:45:10+00', 'text', 'Where is my order #12345?', '{"intent":"order_status","confidence":0.93}', NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000004'::UUID, 'agent', '2026-01-22 08:45:30+00', 'text', 'It will arrive by Jan 25.', NULL, NOW()),
    -- Conv 5 (short, abandoned)
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000005'::UUID, 'user',  '2026-01-22 10:00:05+00', 'text', 'Hi', '{"intent":"greeting","confidence":0.99}', NOW()),
    (gen_random_uuid(), 'c2000000-0000-0000-0000-000000000005'::UUID, 'agent', '2026-01-22 10:00:20+00', 'text', 'Hello! How can I help?', NULL, NOW())
;

-- Update ended_at to match last message where useful (sample data already has ended_at set)
ANALYZE dim_website;
ANALYZE conversation;
ANALYZE message;
