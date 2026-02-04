-- =============================================================================
-- Task 3.3: Conversation quality signals (short conversations)
-- Single query with subqueries/CTEs per requirement.
-- Per-session: session_id, ip_address, session_starttstamp, total messages,
--   session duration, is_short_conversation (computed in session_detail CTE).
-- Output: aggregate by website — website id, total sessions, count and %
--   flagged as is_short_conversation.
-- is_short_conversation: fewer than 3 messages OR duration < 60 seconds.
-- =============================================================================

WITH session_detail AS (
    SELECT
        s.session_id,
        s.ip_address,
        s.session_starttstamp,
        s.message_count AS total_messages,
        s.duration_seconds AS session_duration_seconds,
        (
            s.message_count < 3
            OR (s.duration_seconds IS NOT NULL AND s.duration_seconds < 60)
        ) AS is_short_conversation
    FROM session s
),
by_website AS (
    SELECT
        s.website_id,
        w.name AS website_name,
        COUNT(*) AS total_sessions,
        COUNT(*) FILTER (WHERE sd.is_short_conversation) AS short_sessions
    FROM session s
    JOIN dim_website w ON w.website_id = s.website_id
    JOIN session_detail sd ON sd.session_id = s.session_id
    GROUP BY s.website_id, w.name
)
SELECT
    website_id,
    website_name,
    total_sessions,
    short_sessions,
    ROUND(
        100.0 * short_sessions / NULLIF(total_sessions, 0),
        2
    ) AS short_conversation_pct
FROM by_website
ORDER BY website_id;
