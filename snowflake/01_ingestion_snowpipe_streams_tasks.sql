-- Reference Snowflake ingestion layer for the claims pipeline.
-- Run as a role with CREATE privileges in a sandbox account. Uses synthetic data only.
-- Storage integration and bucket names are placeholders.

use role SYSADMIN;
create database if not exists CLAIMS;
create schema if not exists CLAIMS.RAW;
use schema CLAIMS.RAW;

-- 1. Landing table (raw, append-only)
create table if not exists RAW_CLAIMS (
    claim_id        varchar,
    member_id       varchar,
    provider_id     varchar,
    service_date    date,
    procedure_code  varchar,
    billed_amount   number(12,2),
    paid_amount     number(12,2),
    claim_status    varchar,
    loaded_at       timestamp_ntz,
    _file_name      varchar,
    _ingested_at    timestamp_ntz default current_timestamp()
);

-- 2. External stage + file format (replace the integration and URL with your own)
create file format if not exists CSV_FMT type = csv skip_header = 1 field_optionally_enclosed_by = '"';
create stage if not exists CLAIMS_STAGE
    url = 's3://<your-bucket>/claims/'
    storage_integration = <your_storage_integration>
    file_format = CSV_FMT;

-- 3. Snowpipe: continuous, event-driven loading
create pipe if not exists CLAIMS_PIPE auto_ingest = true as
copy into RAW_CLAIMS (claim_id, member_id, provider_id, service_date, procedure_code,
                      billed_amount, paid_amount, claim_status, loaded_at, _file_name)
from (select $1, $2, $3, $4, $5, $6, $7, $8, $9, metadata$filename from @CLAIMS_STAGE);

-- 4. Stream: capture new rows since the last consumption
create stream if not exists RAW_CLAIMS_STREAM on table RAW_CLAIMS append_only = true;

-- 5. Task: run only when the stream has data, merging into a deduplicated table
create table if not exists CLAIMS_CURRENT like RAW_CLAIMS;

create task if not exists MERGE_CLAIMS_TASK
    warehouse = TRANSFORM_WH
    schedule = '5 minute'
    when system$stream_has_data('RAW_CLAIMS_STREAM')
as
merge into CLAIMS_CURRENT t
using (
    select * from RAW_CLAIMS_STREAM
    qualify row_number() over (partition by claim_id order by loaded_at desc) = 1
) s
on t.claim_id = s.claim_id
when matched and s.loaded_at > t.loaded_at then update set
    claim_status = s.claim_status, paid_amount = s.paid_amount, loaded_at = s.loaded_at
when not matched then insert
    (claim_id, member_id, provider_id, service_date, procedure_code, billed_amount,
     paid_amount, claim_status, loaded_at, _file_name, _ingested_at)
values
    (s.claim_id, s.member_id, s.provider_id, s.service_date, s.procedure_code, s.billed_amount,
     s.paid_amount, s.claim_status, s.loaded_at, s._file_name, s._ingested_at);

alter task MERGE_CLAIMS_TASK resume;
