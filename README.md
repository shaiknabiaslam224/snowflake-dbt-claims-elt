# Snowflake + dbt ELT pipeline for healthcare claims

An ELT pipeline that loads synthetic healthcare claims, deduplicates late-arriving updates, and builds tested dimensional models for claims analytics. It runs end to end on DuckDB in CI and targets Snowflake in production.

> **Independent portfolio project built with synthetic data.** Not affiliated with any employer or client, and contains no real patient, member or provider information. Written with AI-assisted tooling and reviewed by the author.

## Business problem

Claims arrive continuously and are often re-sent as their status changes (pending → paid or denied). Analysts need one current row per claim, member and provider dimensions, and monthly paid and denial metrics they can trust. Every load is tested before it reaches reporting.

## Architecture

```mermaid
flowchart LR
    A[Claims files in S3] -->|Snowpipe auto-ingest| B[RAW_CLAIMS]
    B -->|Stream| C[MERGE task]
    C --> D[CLAIMS_CURRENT]
    D --> E[dbt staging views]
    E --> F[dim_member / dim_provider]
    E --> G[fct_claims incremental]
    F --> H[agg_monthly_paid_by_specialty]
    G --> H
    G -.-> T[dbt tests]
```

| Layer | What it does | Where |
|---|---|---|
| Ingestion | Snowpipe, Streams and Tasks: continuous load and merge of the latest claim version | `snowflake/01_ingestion_snowpipe_streams_tasks.sql` |
| Staging | Typing, cleaning, CDC-style deduplication on `loaded_at` | `models/staging/` |
| Marts | Member and provider dimensions, an incremental claim fact, a monthly aggregate | `models/marts/` |
| Quality | Uniqueness, not-null, referential integrity, accepted values and business-rule tests | `models/schema.yml`, `tests/` |
| CI | Unit tests, synthetic data, `dbt build` and an incremental re-run on every push | `.github/workflows/ci.yml` |

## Tech stack

Snowflake (Snowpipe, Streams, Tasks, MERGE) · dbt Core (incremental models, data tests) · DuckDB (local and CI target) · Python · GitHub Actions

## Run it locally

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python scripts/generate_data.py --members 500 --claims 5000
export DBT_PROFILES_DIR=profiles
dbt build                     # seeds, models and 15 data tests on DuckDB
dbt build --select fct_claims # incremental run: only new loaded_at rows
```

Run against Snowflake: `pip install dbt-snowflake`, set `DBT_TARGET=snowflake` and the `SNOWFLAKE_*` variables listed in `profiles/profiles.yml` (key-pair authentication), then run `dbt build`.

## Sample output

`agg_monthly_paid_by_specialty` (first rows, synthetic):

| service_month | specialty | plan_type | claim_count | paid_amount | denial_rate |
|---|---|---|---|---|---|
| 2025-01 | Cardiology | COMMERCIAL | 16 | 972.46 | 0.1875 |
| 2025-01 | Cardiology | MEDICAID | 23 | 3641.42 | 0.3043 |
| 2025-01 | Cardiology | MEDICARE | 21 | 6996.69 | 0.1429 |
| 2025-01 | Emergency Medicine | COMMERCIAL | 19 | 3365.97 | 0.3158 |

## Security

- No credentials in the repository. Snowflake uses key-pair authentication through environment variables, and `.gitignore` blocks `.env` and `*.p8` key files.
- Data is generated at runtime from a fixed random seed. No real PHI is used or stored.
- In Snowflake, run dbt as a dedicated `TRANSFORMER` role with least-privilege grants (see the companion Terraform repository).

## Limitations and next steps

- The Snowflake ingestion SQL is reference code. CI exercises the dbt layer on DuckDB, not a live Snowflake account.
- Next: dbt snapshots for member history, source freshness checks, and a Snowflake CI target using a trial account.

## License

MIT
