-- =============================================================================
-- Task 3.2: Idle time between sessions
-- Idle time = current session start - previous session end (for same IP).
-- idle_time is in SECONDS.
-- =============================================================================

WITH ordered_sessions AS (
    SELECT
        session_id,
        ip_address,
        session_starttstamp,
        session_endtstamp,
        LAG(session_endtstamp) OVER (
            PARTITION BY ip_address
            ORDER BY session_starttstamp
        ) AS prev_session_endtstamp
    FROM session
)
SELECT
    session_id,
    ip_address,
    session_starttstamp,
    prev_session_endtstamp,
    EXTRACT(EPOCH FROM (session_starttstamp - prev_session_endtstamp))::INTEGER AS idle_time  -- seconds
FROM ordered_sessions
WHERE prev_session_endtstamp IS NOT NULL
ORDER BY ip_address, session_starttstamp;
