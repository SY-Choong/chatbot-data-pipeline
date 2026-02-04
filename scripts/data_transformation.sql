-- =============================================================================
-- Task 2: Data transformation – session and session_metrics tables
-- Builds session + session_metrics from conversation and message for success metrics.
-- Run after init_db.sql (e.g. psql -f scripts/data_transformation.sql)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Session table (aligned with assessment spec + attributes for metrics)
-- One row per conversation/session.
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS session_metrics;
DROP TABLE IF EXISTS session;

CREATE TABLE session (
    session_id          UUID PRIMARY KEY,
    session_starttstamp TIMESTAMPTZ NOT NULL,
    session_endtstamp   TIMESTAMPTZ,
    ip_address          VARCHAR(45) NOT NULL,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    -- Extra attributes for metric computation
    website_id          UUID REFERENCES dim_website(website_id),
    status              VARCHAR(50),
    message_count       INTEGER NOT NULL DEFAULT 0,
    duration_seconds    INTEGER
);

CREATE INDEX idx_session_ip ON session(ip_address);
CREATE INDEX idx_session_start ON session(session_starttstamp);
CREATE INDEX idx_session_website ON session(website_id);

-- Populate session from conversation + message counts and duration
INSERT INTO session (
    session_id,
    session_starttstamp,
    session_endtstamp,
    ip_address,
    created_at,
    website_id,
    status,
    message_count,
    duration_seconds
)
SELECT
    c.conversation_id,
    c.started_at,
    c.ended_at,
    c.ip_address,
    c.created_at,
    c.website_id,
    c.status,
    COALESCE(m.msg_count, 0)::INTEGER,
    CASE
        WHEN c.ended_at IS NOT NULL AND c.started_at IS NOT NULL
        THEN EXTRACT(EPOCH FROM (c.ended_at - c.started_at))::INTEGER
        ELSE NULL
    END
FROM conversation c
LEFT JOIN (
    SELECT conversation_id, COUNT(*) AS msg_count
    FROM message
    GROUP BY conversation_id
) m ON m.conversation_id = c.conversation_id
ON CONFLICT (session_id) DO UPDATE SET
    session_endtstamp = EXCLUDED.session_endtstamp,
    message_count = EXCLUDED.message_count,
    duration_seconds = EXCLUDED.duration_seconds;

-- -----------------------------------------------------------------------------
-- Session metrics (derived flags for success metrics)
-- -----------------------------------------------------------------------------
CREATE TABLE session_metrics (
    session_id            UUID PRIMARY KEY REFERENCES session(session_id),
    is_completed           BOOLEAN NOT NULL,
    message_count          INTEGER NOT NULL,
    duration_seconds        INTEGER,
    is_short_conversation   BOOLEAN NOT NULL,
    website_id             UUID,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Definition of "short": fewer than 3 messages OR duration < 60 seconds (when available)
INSERT INTO session_metrics (
    session_id,
    is_completed,
    message_count,
    duration_seconds,
    is_short_conversation,
    website_id,
    created_at
)
SELECT
    s.session_id,
    (s.status = 'completed'),
    s.message_count,
    s.duration_seconds,
    (
        s.message_count < 3
        OR (s.duration_seconds IS NOT NULL AND s.duration_seconds < 60)
    ),
    s.website_id,
    NOW()
FROM session s
ON CONFLICT (session_id) DO UPDATE SET
    is_completed = EXCLUDED.is_completed,
    message_count = EXCLUDED.message_count,
    duration_seconds = EXCLUDED.duration_seconds,
    is_short_conversation = EXCLUDED.is_short_conversation;

ANALYZE session;
ANALYZE session_metrics;
