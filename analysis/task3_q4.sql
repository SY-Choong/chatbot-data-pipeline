-- =============================================================================
-- Task 3.4: Peak traffic and concurrency
-- For each hour of a given day (Asia/Singapore): sessions started in that hour,
-- and sessions active during that hour (concurrency).
-- Timestamps in DB are UTC; hour buckets are Singapore hours converted to UTC,
-- =============================================================================

WITH target_day AS (
    --SELECT (NOW() AT TIME ZONE 'Asia/Singapore')::date AS d
    SELECT DATE '2026-01-22' AS d  -- hardcoded for testing
),
hours_of_day AS (
    SELECT
        ((SELECT d FROM target_day)::timestamp   
            AT TIME ZONE 'Asia/Singapore'
            ) + n * interval '1 hour' AS hour_bucket_utc
    FROM generate_series(0, 23) AS n
),
started_in_hour AS (
    SELECT
        h.hour_bucket_utc,
        COUNT(*) AS sessions_started_in_hour
    FROM hours_of_day h
    JOIN session s
        ON s.session_starttstamp >= h.hour_bucket_utc
        AND s.session_starttstamp < h.hour_bucket_utc + INTERVAL '1 hour'
    GROUP BY h.hour_bucket_utc
),
active_in_hour AS (
    SELECT
        h.hour_bucket_utc,
        COUNT(*) AS sessions_active_during_hour
    FROM hours_of_day h
    JOIN session s
        ON s.session_starttstamp < h.hour_bucket_utc + INTERVAL '1 hour'
        AND COALESCE(s.session_endtstamp, now()) >= h.hour_bucket_utc
    GROUP BY h.hour_bucket_utc
)
SELECT
    -- Hour bucket in Asia/Singapore for display
    (h.hour_bucket_utc AT TIME ZONE 'Asia/Singapore') AS hour_bucket,
    COALESCE(st.sessions_started_in_hour, 0) AS sessions_started_in_hour,
    COALESCE(ac.sessions_active_during_hour, 0) AS sessions_active_during_hour
FROM hours_of_day h
LEFT JOIN started_in_hour st ON st.hour_bucket_utc = h.hour_bucket_utc
LEFT JOIN active_in_hour ac ON ac.hour_bucket_utc = h.hour_bucket_utc
ORDER BY h.hour_bucket_utc;
