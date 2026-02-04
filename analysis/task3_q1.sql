-- =============================================================================
-- Task 3.1: Long sessions by IP
-- IP addresses with average session duration greater than 15 minutes.
-- Output: IP, session count, avg duration in seconds and minutes; threshold = 15 min.
-- =============================================================================

SELECT
    ip_address,
    COUNT(*) AS session_count,
    ROUND(AVG(duration_seconds)::NUMERIC, 2) AS avg_duration_seconds,
    ROUND((AVG(duration_seconds) / 60.0)::NUMERIC, 2) AS avg_duration_minutes
FROM session
WHERE duration_seconds IS NOT NULL
GROUP BY ip_address
HAVING AVG(duration_seconds) > (15 * 60)   -- 15 minutes in seconds
ORDER BY avg_duration_seconds DESC;
