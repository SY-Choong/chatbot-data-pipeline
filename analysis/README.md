# Task 3: SQL Analysis

This folder contains SQL for the research questions in Task 3. Run them against the database after `scripts/init_db.sql` and `scripts/data_transformation.sql` have been executed.

## Prerequisites

- PostgreSQL up (e.g. `docker-compose up -d`)
- Schema and sample data loaded via `scripts/init_db.sql`
- Session and metrics tables built via `scripts/data_transformation.sql`

Connect: `psql -h localhost -U postgres -d chatbot_db`

## Files

| File         | Question | Description |
| -----------  | -------- | ----------- |
| task3_q1.sql | 3.1      | IP addresses with average session duration > 15 minutes |
| task3_q2.sql | 3.2      | Idle time (seconds) between consecutive sessions per IP |
| task3_q3.sql | 3.3      | Short-conversation flag and aggregate by website (count + %) |
| task3_q4.sql | 3.4      | Hourly buckets (Asia/Singapore): sessions started + sessions active (concurrency) |

## Assumptions

- **Timezone:** All stored timestamps are UTC. Task 3.4 converts to `Asia/Singapore` for hour bucketing.
- **Test users / bots:** No filtering of test users or bot IPs; add `WHERE ip_address NOT IN (...)` or exclude by `website_id` if you have a test list.
- **Missing data:** Sessions with `ended_at` NULL use `duration_seconds` NULL; Task 3.1 excludes them from the average. For Task 3.4, ongoing sessions use `session_starttstamp + 1 second` as end for overlap logic.
- **Short conversation (3.3):** Defined as **fewer than 3 messages** OR **duration &lt; 60 seconds** (when duration is available).

## Known limitations / edge cases

- **Overlapping sessions:** Same IP can have overlapping start/end; idle time (3.2) is based on strict ordering by `session_starttstamp` and may not reflect true “gap” if sessions overlap.
- **Outliers:** Very long sessions (e.g. 24h) can skew Task 3.1 averages; consider excluding duration &gt; N hours if needed.
- **Bot traffic:** High message rate or many very short sessions from the same IP may indicate bots; not filtered in these queries.
- **Task 3.4 target date:** The date is today's date in the CTE `target_day`; change it or parameterise for different days.
