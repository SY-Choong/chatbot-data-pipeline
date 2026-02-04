# Sample / mock data

Synthetic conversation data for the assessment is loaded by `scripts/init_db.sql` when the database is initialised (e.g. via Docker). That script inserts:

- **2 websites:** Singapore Gov Help (`help.gov.sg`), Retail Store SG (`shop.example.sg`)
- **5 conversations:** 3 on the first website, 2 on the second, with a mix of completed and abandoned statuses
- **Multiple messages** per conversation (user and agent turns, with optional `nlp_metadata`)

No separate `mock_data.xxx` file is required; the DDL and inserts in `scripts/init_db.sql` are the single source of sample data. To export for reference, after running the pipeline you can run:

```bash
psql -h localhost -U postgres -d chatbot_db -c "\copy (SELECT * FROM conversation) TO 'conversations.csv' CSV HEADER"
```
