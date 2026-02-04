# Success Metrics for Chatbot Service

## Task 2.1: Proposed Success Metrics

### Metric 1: Conversation completion rate

**Definition:** Percentage of conversations that reach a terminal “completed” or “resolved” status (e.g. user thanked, task done, or explicit completion flag) out of all started conversations in a period.

**Business rationale:** Indicates whether users stay until the chatbot has addressed their need. Low completion suggests drop-off, confusion, or poor fit.

**Signals / fields required:**
- `conversation.status` (e.g. `completed`, `abandoned`, `escalated`)
- Optional: last message or user feedback (e.g. “problem solved” or thumbs up) to distinguish true resolution from system-closed.

**Validation / trust:**
- Exclude test traffic: filter by `ip_address` or `user_id` not in a test allowlist, or exclude known test websites.
- Exclude bots: exclude IPs or user agents identified as crawlers/bots if such metadata is stored; optionally exclude sessions with implausibly high message rate.
- Document rules for what counts as “completed” (e.g. only `status = 'completed'` or also “resolved” sub-status).

**Sample Query**
\`\`\`sql
SELECT 
  ROUND(100.0 * SUM(CASE WHEN is_completed THEN 1 ELSE 0 END) / COUNT(*), 2) AS completion_rate
FROM session_metrics
WHERE created_at >= CURRENT_DATE - INTERVAL '7 days';
\`\`\`

---

### Metric 2: Average messages per completed conversation (engagement depth)

**Definition:** Mean number of messages (or user messages) per conversation that ended in a “completed” status.

**Business rationale:** Too low may mean users get an answer in one turn (efficient) or leave after one exchange (poor engagement). Too high may mean long, complex queries (good) or repetitive back-and-forth (inefficiency). Used with completion rate to interpret quality.

**Signals / fields required:**
- `message.conversation_id`, `message.sender_type` (to count user vs agent messages)
- `conversation.status` and optionally `conversation.ended_at` to restrict to completed conversations.

**Validation / trust:**
- Restrict to completed conversations only; exclude abandoned and escalated if they are not “success” outcomes.
- Exclude test users/sites and known bot IPs as for Metric 1.
- Cap or winsorise extreme values (e.g. 100+ messages) to avoid skew from rare edge cases or bots.

**Sample Query**
\`\`\`sql
SELECT ROUND(AVG(message_count), 2) as Avg_Completed_Messg
FROM session_metrics
WHERE is_completed = true;
\`\`\`

---

### Metric 3: Short-conversation rate (potential poor experience)

**Definition:** Percentage of conversations that are “short” (e.g. fewer than 3 message exchanges or duration &lt; 60 seconds) and not completed, or percentage of all sessions that are short regardless of status.

**Business rationale:** Short, non-completed conversations may indicate users leaving quickly (poor experience or wrong channel). Aggregated by website or page to find where drop-off is highest.

**Signals / fields required:**
- Message count per conversation (from `message` table)
- `conversation.started_at`, `conversation.ended_at` (or last message time) for duration
- `conversation.status` and `conversation.website_id` for filtering and breakdown.

**Validation / trust:**
- Define “short” clearly (e.g. &lt; 3 messages or &lt; 60 seconds) and document in code/comments.
- Exclude test traffic and bots so metrics reflect real users.
- Consider timezone (e.g. Asia/Singapore) when aggregating by hour/day.

**Sample Query**
\`\`\`sql
SELECT 
  ROUND(100.0 * SUM(CASE WHEN is_short_conversation THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2) AS short_conversation_rate_pct
FROM session_metrics;
\`\`\`

---

## Task 2.2: Tables for metrics

- **session:** One row per conversation/session, aligned with the assessment’s suggested columns, plus optional attributes (e.g. `website_id`, `message_count`, `duration_seconds`, `status`) used for the three metrics above.
- **session_metrics:** Optional extra table storing derived metric values per session (e.g. `is_completed`, `is_short_conversation`, `message_count`) for easier reporting; can be implemented as a view or a materialised table filled by the pipeline.

See `scripts/data_transformation.sql` for DDL and logic that build `session` and `session_metrics` from the core `conversation` and `message` tables.

### Table and column relation to metrics

| Table / column | Metric 1 (completion) | Metric 2 (messages per conv) | Metric 3 (short conv) |
|----------------|------------------------|------------------------------|------------------------|
| `session.status` | Used to define “completed” | Filter to completed only | — |
| `session.message_count` | — | Numerator/denominator | Used in “&lt; 3 messages” rule |
| `session.duration_seconds` | — | — | Used in “&lt; 60 s” rule |
| `session_metrics.is_completed` | Stored flag | — | — |
| `session_metrics.is_short_conversation` | — | — | Stored flag |
| `session.website_id` | Breakdown by site | Breakdown by site | Breakdown by site |

## Assumptions

- “Session” and “conversation” are the same entity (one row per conversation).
- Timestamps are stored in UTC; reporting uses Asia/Singapore where needed.
- Test users/sites and bot IPs are identified via allowlists or metadata when available; otherwise no exclusion is applied in the provided SQL.
- Completion is defined by `conversation.status = 'completed'` unless otherwise documented.
