# Chatbot Data Pipeline

Data pipeline and analytics for conversation logs from a multi-website chatbot service.

## Overview

- **Task 1:** Data model (dimension + fact tables), DDL, init script with sample data.
- **Task 2:** Success metrics (definitions, rationale, validation) and tables for session-level metrics.
- **Task 3:** SQL analysis (long sessions by IP, idle time, short-conversation signals, peak traffic/concurrency).

---

## How to run this project

| | **Local PostgreSQL** | **Docker** |
|--|------------------------|------------|
| **Use when** | You have Postgres installed (e.g. Anaconda, Postgres.app) and prefer to run scripts with `psql` on your machine. | You want a one-command database setup without installing Postgres. |
| **What you do** | Create a database, then run the SQL scripts (see Option A). | Run `docker compose up -d`, then run the scripts via `docker exec` (see Option B). |

**Local Postgres:** Do not start Docker. Run the SQL scripts against your own Postgres instance.
**Docker:** Start the container; it runs `init_db.sql` on first start. Then run the transformation and analysis scripts as shown below.

---

## Option A: Local PostgreSQL

### Step 1: PostgreSQL installed and running

**If Postgres is not installed,** see **[docs/setup_postgres_from_scratch.md](docs/setup_postgres_from_scratch.md)** for setup (Postgres.app or Anaconda). Then continue with Step 2.

- **With Anaconda:**  
  Open Terminal and run:
  ```bash
  conda install -c conda-forge postgresql
  ```
  Then start the server (how you do this depends on how you installed it — e.g. `pg_ctl -D /path/to/data start` or your usual method).


- **Or** use any Postgres you already have (e.g. Postgres.app, or a server you connect to). Just ensure it’s running and you can run `psql` from the terminal.

### Step 2: Create the database

In Terminal:

```bash
createdb chatbot_db
```

If your Postgres uses a different user: `createdb -U <username> chatbot_db`. Use the same `-U <username>` in the steps below if needed.

### Step 3: Go to the project root

From the repo root (where `README.md` and `docker-compose.yaml` are):

```bash
cd /path/to/chatbot-data-pipeline
```

### Step 4: Run the init script (creates tables and sample data)

```bash
psql -d chatbot_db -f scripts/init_db.sql
```

To specify host or user: `psql -h localhost -U <username> -d chatbot_db -f scripts/init_db.sql`

Expected output: `CREATE TABLE`, `CREATE INDEX`, and `INSERT` messages. No errors means the step succeeded.

### Step 5: Run the transformation script (Task 2 – session and metrics tables)

```bash
psql -d chatbot_db -f scripts/data_transformation.sql
```

Add `-h localhost -U <username>` if needed. Expected: `CREATE TABLE`, `INSERT`, and `ANALYZE` messages.

### Step 6: Run the analysis queries (Task 3)

Run each file one by one:

```bash
psql -d chatbot_db -f analysis/task3_q1.sql
psql -d chatbot_db -f analysis/task3_q2.sql
psql -d chatbot_db -f analysis/task3_q3.sql
psql -d chatbot_db -f analysis/task3_q4.sql
```

Each command prints the query result. Alternatively, run the `.sql` files from your IDE (e.g. VS Code with a Postgres extension) or copy-paste into `psql` or pgAdmin.

### Step 7 (optional): Explore the database

```bash
psql -d chatbot_db
```

In `psql`: `\dt` lists tables; `SELECT * FROM conversation;` (and similar) inspects data.

---

## Option B: Docker
### Step 1: Install Docker

Install Docker Desktop for your operating system:
- **macOS:** [Docker Desktop for Mac](https://docs.docker.com/desktop/install/mac-install/)
- **Windows:** [Docker Desktop for Windows](https://docs.docker.com/desktop/install/windows-install/)
- **Linux:** [Docker Engine](https://docs.docker.com/engine/install/)

Ensure Docker is running before proceeding.

### Step 2: Start the database

From the project root:

```bash
docker compose up -d
```

(Use `docker-compose up -d` if your environment uses the older command.)

Run this from the project root. This starts Postgres in a container and runs `scripts/init_db.sql` automatically. Wait a few seconds.

### Step 3: Run the transformation (Task 2)

```bash
docker exec -i chatbot_postgres psql -U postgres -d chatbot_db < scripts/data_transformation.sql
```

### Step 4: Run the analysis (Task 3)

```bash
docker exec -i chatbot_postgres psql -U postgres -d chatbot_db -f - < analysis/task3_q1.sql
docker exec -i chatbot_postgres psql -U postgres -d chatbot_db -f - < analysis/task3_q2.sql
docker exec -i chatbot_postgres psql -U postgres -d chatbot_db -f - < analysis/task3_q3.sql
docker exec -i chatbot_postgres psql -U postgres -d chatbot_db -f - < analysis/task3_q4.sql
```

To run queries interactively inside the container:

```bash
docker exec -it chatbot_postgres psql -U postgres -d chatbot_db
```

Then in `psql`, use `\i` with the path to the script (paths inside the container may differ; you may need to copy scripts in or mount the repo).

---


## Repository structure

```
.
├── README.md                    # This file
├── docker-compose.yaml          # Postgres 16 + init script
├── scripts/
│   ├── init_db.sql              # Task 1: DDL + sample data (2 sites, 5 conversations)
│   └── data_transformation.sql  # Task 2: session + session_metrics tables
├── analysis/
│   ├── README.md                # Assumptions and how to run Task 3
│   ├── task3_q1.sql              # Long sessions by IP (>15 min avg)
│   ├── task3_q2.sql              # Idle time between sessions (seconds)
│   ├── task3_q3.sql              # Short-conversation rate by website
│   └── task3_q4.sql              # Hourly traffic and concurrency (Asia/Singapore)
├── sample_data/
│   └── README.md                # Where mock data lives (in init_db.sql)
└── docs/
    ├── data_model.md            # Task 1: table descriptions and design rationale
    └── success_metrics.md       # Task 2: metric definitions and table design
```

## Documentation

| Document | Content |
|----------|--------|
| [docs/data_model.md](docs/data_model.md) | Task 1: tables (dim_website, conversation, message), keys, indexes, design rationale |
| [docs/success_metrics.md](docs/success_metrics.md) | Task 2: three success metrics, signals, validation; session and session_metrics |
| [analysis/README.md](analysis/README.md) | Task 3: assumptions, timezone, short-conversation definition, limitations |

## Database schema (summary)

- **dim_website:** Website dimension (id, name, domain).
- **conversation:** One row per conversation/session (website, IP, language, page, start/end, channel, intent, status).
- **message:** One row per message (conversation, sender_type, sent_at, content_type, content, nlp_metadata).
- **session:** Built from conversation (session_id, start/end, IP, website_id, message_count, duration_seconds, status).
- **session_metrics:** Derived flags (is_completed, is_short_conversation, etc.) for reporting.